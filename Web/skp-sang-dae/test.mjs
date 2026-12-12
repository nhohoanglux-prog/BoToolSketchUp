// Phép tự kiểm: node test.mjs <file.skp ...>  (đổi tách riêng và gộp, ghi ra /tmp/skp-test/)
import fs from 'node:fs';
import { build } from 'esbuild';
await build({ entryPoints: ['dae.js'], bundle: true, format: 'esm', platform: 'node', outfile: '/tmp/skp-test/dae.mjs', logLevel: 'error' });
const { convert } = await import('/tmp/skp-test/dae.mjs');
for (const merge of [false, true]) {
  const inputs = process.argv.slice(2).map(f => ({ name: f.split('/').pop().replace(/\.sk[pb]$/i, ''), bytes: new Uint8Array(fs.readFileSync(f)) }));
  const r = convert(inputs, merge);
  const out = `/tmp/skp-test/${merge ? 'gop' : 'tach'}.zip`;
  fs.writeFileSync(out, r.zip);
  console.log(out, r.models.length, 'mô hình', r.failed.map(f => 'LỖI ' + f.name).join(' '));
  if (!r.models.length) process.exitCode = 1;
}
