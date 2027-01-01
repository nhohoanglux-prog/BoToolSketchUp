// MCP server gọn: stdio (JSON-RPC, mỗi dòng một thông điệp) <-> cầu nối trong từng phần mềm.
import net from 'node:net';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import readline from 'node:readline';
import { com } from './com.mjs';

const TIMEOUT = 60000;
const BASE = path.join(process.env.APPDATA || os.homedir(), 'BoToolSketchUp', 'mcp');

// Mỗi phần mềm một "đầu cắm". SketchUp, Revit nói chuyện qua cổng trong máy; AutoCAD, Photoshop qua COM (com.mjs).
const APPS = {
  su: { name: 'SketchUp', port: 9877, token: path.join(BASE, 'token.txt'), off: 'Chưa bật "Cầu nối Claude (MCP)" trong Bộ Tool SketchUp.' },
  revit: { name: 'Revit', port: 9878, http: true, token: path.join(BASE, 'revit', 'token.txt'), off: 'Chưa bật cầu nối: trong Revit mở tab BoTool, bấm "Cầu nối Claude".' },
  ac: { name: 'AutoCAD', com: true },
  ps: { name: 'Photoshop', com: true },
};

// Một công cụ duy nhất, mô tả ngắn: đây là phần bị tính token lại ở MỌI lượt nhắn.
const TOOLS = [
  {
    name: 'bim',
    description: 'Edit the open model/file. su=SketchUp revit ac=AutoCAD ps=Photoshop. For ac/ps send v="?" once to get their commands.\n' +
      'su/revit v: one command per line, mm, one undo. Points x,y[,z].\n' +
      'tuong p p.. day=200 cao=3000 z=0 | cot p.. c=200x200 cao= z= | san p p p.. day=150 z= | dam p p c=200x400 z=\n' +
      'lo ID pos width height be=sill (opening in wall) | doi ID dx,dy,dz | chep ID dx,dy,dz n=1 | xoay ID deg | co ID c= day= cao= size=WxDxH | xoa ID\n' +
      'ID: #123,#124 (returned on create) or sel (user selection, for "this one"). tom=model summary, chon=describe selection, ds=saved, @name k=v run saved.\n' +
      'save_as stores v or code for reuse ({k:default} placeholders). code only if no command fits: su Ruby 2.7 (model), revit IronPython (doc,uidoc,DB,mm(); print). ' +
      'No screenshots. Batch all lines in one call. Reply to the user in one short line.',
    inputSchema: { type: 'object', properties: { app: { type: 'string', enum: Object.keys(APPS) }, v: { type: 'string' }, code: { type: 'string' }, save_as: { type: 'string' } }, required: ['app'] },
  },
];

// JSON thuần ASCII để IronPython trong Revit không làm hỏng dấu tiếng Việt
const ascii = (o) => JSON.stringify(o).replace(/[\u007f-\uffff]/g, (c) => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0'));

function ask(key, body) {
  const a = APPS[key];
  return new Promise((resolve) => {
    const fail = (text) => resolve({ ok: false, text });
    if (!a) return fail(`Không có phần mềm ${key}.`);
    let token = '';
    try { token = fs.readFileSync(a.token, 'utf8').trim(); } catch { /* chưa bật */ }
    if (!token) return fail(a.off);
    const payload = ascii({ ...body, token, expires: Date.now() + TIMEOUT });
    const noLink = `Không nối được ${a.name}: mở phần mềm và bật cầu nối.`;
    const slow = `${a.name} chưa trả lời sau 60 giây. Lệnh có thể đã chạy: kiểm trong phần mềm trước khi chạy lại.`;
    const parse = (data) => {
      try {
        const r = JSON.parse(data);
        resolve(typeof r.text === 'string' ? r : { ok: false, text: `${a.name} báo lỗi: ${data.slice(0, 500)}` });
      } catch { fail(`${a.name} đóng kết nối mà không trả lời.`); }
    };
    if (a.http) {
      const req = http.request({ host: '127.0.0.1', port: a.port, method: 'POST', path: '/botool/' + body.cmd, headers: { 'content-type': 'application/json', 'content-length': Buffer.byteLength(payload) } }, (res) => {
        let data = '';
        res.setEncoding('utf8');
        res.on('data', (d) => { data += d; });
        res.on('end', () => parse(data));
      });
      req.setTimeout(TIMEOUT, () => { req.destroy(); fail(slow); });
      req.on('error', () => fail(noLink));
      return req.end(payload);
    }
    const sock = net.connect(a.port, '127.0.0.1');
    let data = '';
    sock.setEncoding('utf8');
    sock.setTimeout(TIMEOUT, () => { sock.destroy(); fail(slow); });
    sock.on('connect', () => sock.write(payload + '\n'));
    sock.on('data', (d) => { data += d; });
    sock.on('error', () => fail(noLink));
    sock.on('close', () => parse(data));
  });
}

const send = (msg) => process.stdout.write(JSON.stringify({ jsonrpc: '2.0', ...msg }) + '\n');

async function handle({ id, method, params = {} }) {
  if (id === undefined) return; // notification
  if (method === 'initialize') {
    return send({ id, result: { protocolVersion: params.protocolVersion || '2025-06-18', capabilities: { tools: {} }, serverInfo: { name: 'botool-sketchup', version: '3.0.0' } } });
  }
  if (method === 'ping') return send({ id, result: {} });
  if (method === 'tools/list') return send({ id, result: { tools: TOOLS } });
  if (method === 'tools/call') {
    const { name, arguments: a = {} } = params;
    if (!TOOLS.some((t) => t.name === name)) return send({ id, error: { code: -32602, message: `Unknown tool ${name}` } });
    const body = a.code ? { cmd: a.app === 'su' ? 'ruby' : 'chay', code: a.code, save_as: a.save_as } : { cmd: 'viec', v: a.v || 'ds', save_as: a.save_as };
    const r = APPS[a.app]?.com ? await com(a.app, a, BASE) : await ask(a.app, body);
    return send({ id, result: { content: [{ type: 'text', text: r.text }], isError: !r.ok } });
  }
  send({ id, error: { code: -32601, message: `Method not found: ${method}` } });
}

readline.createInterface({ input: process.stdin }).on('line', (line) => {
  let msg;
  try { msg = JSON.parse(line); } catch { return send({ id: null, error: { code: -32700, message: 'Parse error' } }); }
  handle(msg);
});
