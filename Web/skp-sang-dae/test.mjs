// Phép tự kiểm: node test.mjs <file.skp ...>  (ghi ra /tmp/skp-test/)
import fs from 'node:fs';
import { build } from 'esbuild';
await build({ entryPoints: ['dae.js'], bundle: true, format: 'esm', platform: 'node', outfile: '/tmp/skp-test/dae.mjs', logLevel: 'error' });
const { skpToDae } = await import('/tmp/skp-test/dae.mjs');
let bad = 0;
for (const f of process.argv.slice(2)) {
  const name = f.split('/').pop().replace(/\.sk[pb]$/i, '');
  try {
    const r = skpToDae(new Uint8Array(fs.readFileSync(f)), name);
    fs.writeFileSync(`/tmp/skp-test/${name}.zip`, r.zip);
    console.log('OK  ', name, r.triangles, 'tam giác', r.textures, 'ảnh', r.size?.map(v => v.toFixed(3)).join('x'));
  } catch (e) { bad++; console.log('LỖI ', name, e.message); }
}
process.exitCode = bad ? 1 : 0;
