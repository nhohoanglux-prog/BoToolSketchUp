// MCP server gọn: stdio (JSON-RPC, mỗi dòng một thông điệp) <-> tool "Cầu nối Claude (MCP)" trong SketchUp.
import net from 'node:net';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import readline from 'node:readline';

const PORT = 9877;
const TIMEOUT = 60000;
const TOKEN_FILE = path.join(process.env.APPDATA || os.homedir(), 'BoToolSketchUp', 'mcp', 'token.txt');

const TOOLS = [
  {
    name: 'ruby',
    description: 'Run Ruby (2.7, SketchUp API) on the open model; one undo step. Locals: model, args. Use 100.mm for lengths. ' +
      'Do not require a selection; add new geometry beside originals unless asked. Return a short value. ' +
      'For repeatable jobs pass save_as (read parameters from args) and reuse with lenh.',
    inputSchema: { type: 'object', properties: { code: { type: 'string' }, save_as: { type: 'string' }, desc: { type: 'string' } }, required: ['code'] },
  },
  {
    name: 'lenh',
    description: 'Saved commands. No name: list them. With name: run it with args. Check here before writing new code.',
    inputSchema: { type: 'object', properties: { name: { type: 'string' }, args: { type: 'object' } } },
  },
];

function ask(body) {
  return new Promise((resolve) => {
    const fail = (text) => resolve({ ok: false, text });
    let token;
    try { token = fs.readFileSync(TOKEN_FILE, 'utf8').trim(); } catch { return fail('Chưa bật "Cầu nối Claude (MCP)" trong Bộ Tool SketchUp.'); }
    const sock = net.connect(PORT, '127.0.0.1');
    let data = '';
    sock.setEncoding('utf8');
    sock.setTimeout(TIMEOUT, () => { sock.destroy(); fail('SketchUp chưa trả lời sau 60 giây. Lệnh có thể đã chạy: kiểm trong SketchUp trước khi chạy lại.'); });
    sock.on('connect', () => sock.write(JSON.stringify({ ...body, token, expires: Date.now() + TIMEOUT }) + '\n'));
    sock.on('data', (d) => { data += d; });
    sock.on('error', () => fail('Không nối được SketchUp: mở SketchUp và bật "Cầu nối Claude (MCP)".'));
    sock.on('close', () => {
      try { resolve(JSON.parse(data)); } catch { fail('SketchUp đóng kết nối mà không trả lời.'); }
    });
  });
}

const send = (msg) => process.stdout.write(JSON.stringify({ jsonrpc: '2.0', ...msg }) + '\n');

async function handle({ id, method, params = {} }) {
  if (id === undefined) return; // notification
  if (method === 'initialize') {
    return send({ id, result: { protocolVersion: params.protocolVersion || '2025-06-18', capabilities: { tools: {} }, serverInfo: { name: 'botool-sketchup', version: '1.0.0' } } });
  }
  if (method === 'ping') return send({ id, result: {} });
  if (method === 'tools/list') return send({ id, result: { tools: TOOLS } });
  if (method === 'tools/call') {
    const { name, arguments: a = {} } = params;
    if (!TOOLS.some((t) => t.name === name)) return send({ id, error: { code: -32602, message: `Unknown tool ${name}` } });
    const r = await ask(name === 'ruby' ? { cmd: 'ruby', code: a.code, save_as: a.save_as, desc: a.desc } : { cmd: 'lenh', name: a.name, args: a.args });
    return send({ id, result: { content: [{ type: 'text', text: r.text }], isError: !r.ok } });
  }
  send({ id, error: { code: -32601, message: `Method not found: ${method}` } });
}

readline.createInterface({ input: process.stdin }).on('line', (line) => {
  let msg;
  try { msg = JSON.parse(line); } catch { return send({ id: null, error: { code: -32700, message: 'Parse error' } }); }
  handle(msg);
});
