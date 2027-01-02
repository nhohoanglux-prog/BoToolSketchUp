// MCP "ai-phu": Antigravity hỏi Groq / Gemini / OpenRouter free bằng khóa đã lưu ở %APPDATA%\BoTool\khoa. Mỗi hãng một khóa.
// shortcut: chỉ hỏi-đáp chữ, không gửi file/ảnh; cần thì thêm sau.
import fs from 'node:fs';
import path from 'node:path';
import readline from 'node:readline';
import assert from 'node:assert';
import { execFileSync } from 'node:child_process';

const HANG = [
  { id: 'groq', models: ['openai/gpt-oss-120b', 'openai/gpt-oss-20b'] },
  { id: 'gemini', models: ['gemini-flash-latest', 'gemini-3.5-flash-lite'] },
  { id: 'openrouter', models: ['openrouter/free'] }, // chỉ model free; có model ghi lại câu hỏi
  { id: 'anthropic', models: ['claude-sonnet-5-6'], rieng: true }, // tính tiền theo lượt: chỉ gọi khi được chọn đích danh
];

// Khóa mã hóa DPAPI (cùng định dạng ConvertFrom-SecureString), chỉ tài khoản Windows này mở được.
function khoa(id) {
  const tep = path.join(process.env.APPDATA || '', 'BoTool', 'khoa', id + '.txt');
  if (!fs.existsSync(tep)) return '';
  const lenh = '$s=(Get-Content -Raw -LiteralPath $env:TEP).Trim()|ConvertTo-SecureString;(New-Object Net.NetworkCredential("",$s)).Password';
  try {
    return execFileSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', lenh],
      { env: { ...process.env, TEP: tep }, encoding: 'utf8', windowsHide: true, stdio: ['ignore', 'pipe', 'ignore'] }).trim();
  } catch { return ''; }
}

function goi(id, model, cau, k) {
  if (id === 'anthropic') return ['https://api.anthropic.com/v1/messages', { 'x-api-key': k, 'anthropic-version': '2023-06-01' },
    { model, max_tokens: 4096, messages: [{ role: 'user', content: cau }] },
    (d) => d.content?.filter((p) => p.type === 'text').map((p) => p.text).join('')];
  if (id === 'groq') return ['https://api.groq.com/openai/v1/chat/completions', { Authorization: 'Bearer ' + k },
    { model, messages: [{ role: 'user', content: cau }] }, (d) => d.choices?.[0]?.message?.content];
  if (id === 'openrouter') return ['https://openrouter.ai/api/v1/chat/completions', { Authorization: 'Bearer ' + k },
    { model, messages: [{ role: 'user', content: cau }] }, (d) => d.choices?.[0]?.message?.content];
  return [`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, { 'x-goog-api-key': k },
    { contents: [{ role: 'user', parts: [{ text: cau }] }] },
    (d) => d.candidates?.[0]?.content?.parts?.filter((p) => !p.thought).map((p) => p.text || '').join('')];
}

export async function hoi(cau, chon, layKhoa = khoa, tai = fetch) {
  const loi = [];
  for (const h of HANG.filter((x) => chon ? x.id === chon : !x.rieng)) {
    const k = layKhoa(h.id);
    if (!k) { loi.push(`${h.id}: chưa lưu khóa (chạy CaiDat.bat)`); continue; }
    for (const model of h.models) {
      const [url, dau, than, doc] = goi(h.id, model, cau, k);
      try {
        const r = await tai(url, { method: 'POST', headers: { 'content-type': 'application/json', ...dau }, body: JSON.stringify(than), signal: AbortSignal.timeout(60000) });
        if (!r.ok) { loi.push(`${model}: lỗi ${r.status}`); if (r.status === 401 || r.status === 403) break; continue; }
        const chu = doc(await r.json());
        if (chu) return { ok: true, text: `[${h.id} ${model}]\n${chu}` };
        loi.push(`${model}: trả lời rỗng`);
      } catch (e) { loi.push(`${model}: ${e.name}`); }
    }
  }
  return { ok: false, text: 'Không hỏi được AI phụ. ' + loi.join('; ') };
}

const CONG_CU = [{
  name: 'hoi',
  description: 'Ask a side AI: Groq, Gemini, OpenRouter (free), or Anthropic Claude (PAID, only when the user asks for Claude). Use for summarising, translating, drafting. Its links may be invented: verify. Never send private or internship (324 Praxis) material.',
  inputSchema: { type: 'object', properties: { cau: { type: 'string', description: 'Full question with context' }, hang: { type: 'string', enum: ['groq', 'gemini', 'openrouter', 'anthropic'], description: 'Optional; default Groq, Gemini, OpenRouter. anthropic costs money' } }, required: ['cau'] },
}];

const gui = (m) => process.stdout.write(JSON.stringify({ jsonrpc: '2.0', ...m }) + '\n');

async function xuLy({ id, method, params = {} }) {
  if (id === undefined) return;
  if (method === 'initialize') return gui({ id, result: { protocolVersion: params.protocolVersion || '2025-06-18', capabilities: { tools: {} }, serverInfo: { name: 'ai-phu', version: '1.0.0' } } });
  if (method === 'ping') return gui({ id, result: {} });
  if (method === 'tools/list') return gui({ id, result: { tools: CONG_CU } });
  if (method === 'tools/call' && params.name === 'hoi') {
    const r = await hoi(String(params.arguments?.cau || ''), params.arguments?.hang);
    return gui({ id, result: { content: [{ type: 'text', text: r.text }], isError: !r.ok } });
  }
  gui({ id, error: { code: -32601, message: 'Method not found' } });
}

if (process.argv[2] === '--kiem') { // tự kiểm, không cần mạng
  const tai = async (url) => url.includes('groq') ? { ok: false, status: 429 }
    : { ok: true, json: async () => ({ candidates: [{ content: { parts: [{ text: 'được' }] } }] }) };
  assert.match((await hoi('x', undefined, () => 'k', tai)).text, /^\[gemini .*\]\nđược$/);
  assert.equal((await hoi('x', undefined, () => '', tai)).ok, false);
  assert.match((await hoi('x', 'openrouter', () => 'k', async () => ({ ok: true, json: async () => ({ choices: [{ message: { content: 'ok' } }] }) }))).text, /openrouter/);
  const goiDi = [];
  await hoi('x', undefined, () => 'k', async (u) => { goiDi.push(u); return { ok: false, status: 429 }; });
  assert.ok(!goiDi.some((u) => u.includes('anthropic'))); // không tự gọi loại tính tiền
  console.log('Tự kiểm: đạt');
} else {
  readline.createInterface({ input: process.stdin }).on('line', (dong) => {
    let m;
    try { m = JSON.parse(dong); } catch { return; }
    xuLy(m);
  });
}
