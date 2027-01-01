// AutoCAD và Photoshop: không cần cài gì trong phần mềm, gọi qua COM chính thức của Windows bằng PowerShell.
import { execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

export const HELP = {
  ac: 'AutoCAD, đơn vị bản vẽ, mọi dòng nhận lop=tên:\nline p p.. | rect p1 p2 | tron tâm bk | chu p cao nội_dung | lop tên mau=1..255\n' +
    'doi ID dx,dy | chep ID dx,dy n=1 | xoay ID độ [tâm] | xoa ID | tom | chon. ID: #2A3,#2A4 hoặc sel (đang chọn).\ncode = AutoLISP, giá trị cuối được trả về.',
  ps: 'Photoshop, px, LAYER là tên (có dấu cách thì đặt trong "") hoặc sel:\ntom | chon | chu x y cỡ nội_dung | an L | hien L | ten L mới | mo L 0-100\n' +
    'doi L dx dy | co L % | xoa L | luu đường_dẫn.jpg|png (bản sao).\ncode = ExtendScript, giá trị cuối được trả về.',
};

const q = (s) => `'${String(s).replace(/['‘’‚‛]/g, '$&$&')}'`; // chuỗi PowerShell không nội suy
const num = (s) => { const n = Number(s); if (s === undefined || s === '' || !Number.isFinite(n)) throw new Error(`số sai: ${s}`); return n; };
const pt = (s) => { const a = String(s).split(',').map(num); if (a.length < 2) throw new Error(`điểm sai: ${s}`); return `(P ${a[0]} ${a[1]} ${a[2] ?? 0})`; };
const arr = (pts) => `([double[]]@(${pts.flatMap((s) => { const a = String(s).split(',').map(num); return [a[0], a[1]]; }).join(',')}))`;

// Mỗi dòng lệnh -> vài dòng PowerShell dùng $doc, $ms
export function acadLine(line) {
  const t = line.split(/\s+/);
  const verb = t.shift();
  const kv = {};
  const pos = t.filter((x) => { const m = /^(lop|mau|n)=(.*)$/.exec(x); if (m) kv[m[1]] = m[2]; return !m; });
  const made = (expr) => `$e = ${expr}` + (kv.lop ? `; $null = $doc.Layers.Add(${q(kv.lop)}); $e.Layer = ${q(kv.lop)}` : '') + '; Made $e';
  const ids = () => (pos[0] === 'sel' ? '(Sel)' : `(Ids ${q(pos[0] ?? '')})`);
  switch (verb) {
    case 'line': {
      if (pos.length < 2) throw new Error('line cần 2 điểm');
      const closed = pos.length > 3 && pos[0] === pos[pos.length - 1];
      const pts = closed ? pos.slice(0, -1) : pos;
      return made(`$ms.AddLightWeightPolyline(${arr(pts)})`) + (closed ? '; $e.Closed = $true' : '');
    }
    case 'rect': {
      const [a, b] = [pos[0], pos[1]].map((s) => String(s).split(',').map(num));
      return made(`$ms.AddLightWeightPolyline(([double[]]@(${a[0]},${a[1]},${b[0]},${a[1]},${b[0]},${b[1]},${a[0]},${b[1]})))`) + '; $e.Closed = $true';
    }
    case 'tron': return made(`$ms.AddCircle(${pt(pos[0])}, ${num(pos[1])})`);
    case 'chu': return made(`$ms.AddText(${q(pos.slice(2).join(' '))}, ${pt(pos[0])}, ${num(pos[1])})`);
    case 'lop': return `$l = $doc.Layers.Add(${q(pos[0])})` + (kv.mau ? `; $l.color = ${num(kv.mau)}` : '') + '; $doc.ActiveLayer = $l';
    case 'doi': return `foreach ($e in ${ids()}) { $e.Move((P 0 0 0), ${pt(pos[1])}) }`;
    case 'chep': {
      const [dx, dy] = String(pos[1]).split(',').map(num);
      return `foreach ($e in ${ids()}) { for ($i = 1; $i -le ${num(kv.n ?? 1)}; $i++) { $c = $e.Copy(); $c.Move((P 0 0 0), (P (${dx} * $i) (${dy} * $i) 0)); Made $c } }`;
    }
    case 'xoay': return `foreach ($e in ${ids()}) { $e.Rotate(${pos[2] ? pt(pos[2]) : '(Mid $e)'}, ${num(pos[1]) * Math.PI / 180}) }`;
    case 'xoa': return `foreach ($e in @(${ids()})) { $e.Delete() }`;
    case 'tom': return '$g = @{}; foreach ($e in $ms) { $k = "$($e.Layer) $($e.ObjectName -replace \'AcDb\',\'\')"; $g[$k] = 1 + $g[$k] }; $doc.Name; $g.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 40 | ForEach-Object { "$($_.Key) x$($_.Value)" }';
    case 'chon': return 'foreach ($e in @(Sel) | Select-Object -First 30) { "#$($e.Handle) $($e.ObjectName -replace \'AcDb\',\'\') $($e.Layer) " + (Box $e) }';
    default: throw new Error(`không hiểu lệnh ${verb}`);
  }
}

const AC_HEAD = `$acad = [Runtime.InteropServices.Marshal]::GetActiveObject('AutoCAD.Application')
$doc = $acad.ActiveDocument; $ms = $doc.ModelSpace; $new = New-Object System.Collections.ArrayList
function P($x, $y, $z) { ,([double[]]@($x, $y, $z)) }
function Made($e) { $null = $new.Add("#$($e.Handle)") }
function Ids($s) { $s.Split(',') | ForEach-Object { $doc.HandleToObject($_.TrimStart('#')) } }
function Sel { $s = $doc.PickfirstSelectionSet; if ($s.Count -eq 0) { throw 'chua chon vat nao' }; @($s) }
function Corners($e) { $a = $null; $b = $null; $e.GetBoundingBox([ref]$a, [ref]$b); ,@($a, $b) }
function Mid($e) { $c = Corners $e; P (($c[0][0] + $c[1][0]) / 2) (($c[0][1] + $c[1][1]) / 2) 0 }
function Box($e) { $c = Corners $e; "$([math]::Round($c[0][0])),$([math]::Round($c[0][1])) $([math]::Round($c[1][0] - $c[0][0]))x$([math]::Round($c[1][1] - $c[0][1]))" }`;

export function acadScript(v) {
  const rows = v.split('\n').map((s) => s.trim()).filter((s) => s && !s.startsWith('#'));
  const body = rows.map((line, i) => {
    try { return `$at = ${q(`dong ${i + 1} (${line})`)}\n${acadLine(line)}`; } catch (e) { throw new Error(`dòng ${i + 1} (${line}): ${e.message}`); }
  });
  return `${AC_HEAD}
$doc.StartUndoMark(); $at = ''
try {
${body.join('\n')}
if ($new.Count) { 'ok ' + ($new -join ' ') }
} catch { "LOI: $at $($_.Exception.Message)" } finally { $doc.EndUndoMark() }`;
}

// AutoLISP chạy bất đồng bộ: gói lại, ghi kết quả ra file rồi chờ file
export function lispScript(code, tmp) {
  const out = tmp.replace(/\\/g, '/');
  const lisp = `(progn (vl-load-com) (setq r (vl-catch-all-apply (function (lambda () ${code.replace(/\r?\n/g, ' ')})))) ` +
    `(setq f (open "${out}" "w")) (write-line (if (vl-catch-all-error-p r) (strcat "LOI: " (vl-catch-all-error-message r)) (vl-prin1-to-string r)) f) (close f) (princ))`;
  return `${AC_HEAD}
$doc.SendCommand(${q(lisp + '\n')})
for ($i = 0; $i -lt 200 -and -not (Test-Path ${q(tmp)}); $i++) { Start-Sleep -Milliseconds 100 }
if (Test-Path ${q(tmp)}) { Start-Sleep -Milliseconds 100; Get-Content ${q(tmp)} -Raw } else { 'LOI: AutoCAD chua tra loi (dang co lenh do dang?)' }`;
}

export const psScript = (jsxFile) => `$ps = New-Object -ComObject Photoshop.Application
$ps.DoJavaScript([IO.File]::ReadAllText(${q(jsxFile)}, [Text.Encoding]::UTF8))`;

function powershell(script) {
  const full = `$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'; [Console]::OutputEncoding = [Text.Encoding]::UTF8\n${script}`;
  return new Promise((resolve) => {
    execFile('powershell.exe', ['-NoProfile', '-NonInteractive', '-EncodedCommand', Buffer.from(full, 'utf16le').toString('base64')],
      { timeout: 60000, encoding: 'utf8', windowsHide: true, maxBuffer: 1e6 }, (err, stdout, stderr) => {
        if (err) resolve({ ok: false, text: err.killed ? 'Chưa trả lời sau 60 giây: kiểm trong phần mềm trước khi chạy lại.' : (stderr || err.message).slice(0, 600) });
        else resolve({ ok: !/^LOI|^LỖI/.test(stdout), text: stdout.trim().slice(0, 1200) || 'ok' });
      });
  });
}

const fill = (text, args) => text.replace(/\{(\w+)(?::([^}]*))?\}/g, (_, k, d) => { const x = args[k] ?? d; if (x === undefined) throw new Error(`thiếu tham số ${k}`); return x; });

export async function com(app, { v, code, save_as }, base) {
  const dir = path.join(base, app, 'lenh');
  const file = (n) => { if (!/^[A-Za-z0-9_-]{1,60}$/.test(n)) throw new Error('tên lệnh chỉ gồm chữ không dấu, số, _ và -'); return path.join(dir, `${n}.json`); };
  try {
    if (save_as) file(save_as);
    const rows = (v || '').trim();
    if (!code && (rows === '?' || rows === '')) return { ok: true, text: HELP[app] };
    if (!code && rows === 'ds') return { ok: true, text: (fs.existsSync(dir) ? fs.readdirSync(dir) : []).map((f) => '@' + f.replace(/\.json$/, '')).join('\n') || 'Chưa có lệnh nào.' };
    let job = code ? { code } : { v: rows };
    const saved = /^@(\S+)(.*)$/s.exec(code ? '' : rows);
    if (saved) {
      const args = Object.fromEntries(saved[2].trim().split(/\s+/).filter(Boolean).map((x) => x.split('=')));
      const old = JSON.parse(fs.readFileSync(file(saved[1]), 'utf8'));
      job = old.code ? { code: fill(old.code, args) } : { v: fill(old.v, args) };
    }
    const run = job.code ? job : { v: fill(job.v, {}) };
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'botool-'));
    let script;
    if (app === 'ac') script = run.code ? lispScript(run.code, path.join(tmp, 'kq.txt')) : acadScript(run.v);
    else {
      const jsx = path.join(tmp, 'lenh.jsx');
      const lib = run.code ? '' : fs.readFileSync(new URL('./photoshop.jsx', import.meta.url), 'utf8');
      fs.writeFileSync(jsx, run.code ? run.code : `${lib}\nbotool(${JSON.stringify(run.v)});`, 'utf8');
      script = psScript(jsx);
    }
    const r = await powershell(script);
    fs.rmSync(tmp, { recursive: true, force: true }); // chỉ file tạm do chính cầu nối tạo
    if (r.ok && save_as) {
      fs.mkdirSync(dir, { recursive: true });
      if (fs.existsSync(file(save_as))) { // không xoá: cất bản cũ
        const old = path.join(base, app, '_to_delete');
        fs.mkdirSync(old, { recursive: true });
        fs.renameSync(file(save_as), path.join(old, `${save_as}_${Date.now()}.json`));
      }
      fs.writeFileSync(file(save_as), JSON.stringify(code ? { code } : { v }), 'utf8');
      r.text += `\nĐã lưu: @${save_as}`;
    }
    return r;
  } catch (e) {
    return { ok: false, text: e.code === 'ENOENT' ? 'Không có lệnh đó.' : e.message };
  }
}
