// MCP server gọn: stdio (JSON-RPC, mỗi dòng một thông điệp) <-> cầu nối trong từng phần mềm.
import net from 'node:net';
import http from 'node:http';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import readline from 'node:readline';

const TIMEOUT = 60000;
const BASE = path.join(process.env.APPDATA || os.homedir(), 'BoToolSketchUp', 'mcp');

// Mỗi phần mềm một "đầu cắm": thêm AutoCAD, Photoshop sau này chỉ thêm một dòng ở đây.
const APPS = {
  su: { name: 'SketchUp', port: 9877, token: path.join(BASE, 'token.txt'), off: 'Chưa bật "Cầu nối Claude (MCP)" trong Bộ Tool SketchUp.' },
  revit: { name: 'Revit', port: 9878, http: true, token: path.join(BASE, 'revit', 'token.txt'), off: 'Chưa bật cầu nối: trong Revit mở tab BoTool, bấm "Cầu nối Claude".' },
};

const app = { type: 'string', enum: Object.keys(APPS) };
const TOOLS = [
  {
    name: 'chay',
    description: 'Run code on the open model; one undo step. su: Ruby 2.7, locals model,args; lengths 100.mm. ' +
      'revit: IronPython 2.7, locals doc,uidoc,DB,args,mm(),eid(); print() or set ket_qua. ' +
      'Add beside originals unless asked to change them. Keep output short. ' +
      'Repeatable job: pass save_as (parameters from args, with defaults).',
    inputSchema: { type: 'object', properties: { app, code: { type: 'string' }, save_as: { type: 'string' }, desc: { type: 'string' } }, required: ['app', 'code'] },
  },
  {
    name: 'lenh',
    description: 'Saved commands. No name: list. With name: run with args. Check before writing code. ' +
      'tom_tat = model summary, dang_chon = what the user selected ("this one"). No screenshots.',
    inputSchema: { type: 'object', properties: { app, name: { type: 'string' }, args: { type: 'object' } }, required: ['app'] },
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
    return send({ id, result: { protocolVersion: params.protocolVersion || '2025-06-18', capabilities: { tools: {} }, serverInfo: { name: 'botool-sketchup', version: '2.0.0' } } });
  }
  if (method === 'ping') return send({ id, result: {} });
  if (method === 'tools/list') return send({ id, result: { tools: TOOLS } });
  if (method === 'tools/call') {
    const { name, arguments: a = {} } = params;
    if (!TOOLS.some((t) => t.name === name)) return send({ id, error: { code: -32602, message: `Unknown tool ${name}` } });
    // SketchUp giữ giao thức cũ (cmd 'ruby') nên không phải cập nhật cầu nối bên SketchUp mới dùng được
    const run = a.app === 'su' ? 'ruby' : 'chay';
    const r = await ask(a.app, name === 'chay' ? { cmd: run, code: a.code, save_as: a.save_as, desc: a.desc } : { cmd: 'lenh', name: a.name, args: a.args });
    return send({ id, result: { content: [{ type: 'text', text: r.text }], isError: !r.ok } });
  }
  send({ id, error: { code: -32601, message: `Method not found: ${method}` } });
}

readline.createInterface({ input: process.stdin }).on('line', (line) => {
  let msg;
  try { msg = JSON.parse(line); } catch { return send({ id: null, error: { code: -32700, message: 'Parse error' } }); }
  handle(msg);
});
