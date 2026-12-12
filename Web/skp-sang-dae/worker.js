import { convert } from './dae.js';
self.onmessage = e => {
  try {
    const inputs = e.data.files.map(f => ({ name: f.name, bytes: new Uint8Array(f.buffer) }));
    const r = convert(inputs, e.data.merge, i => self.postMessage({ progress: i }));
    self.postMessage(r, [r.zip.buffer, ...(r.dae ? [r.dae.buffer] : [])]);
  } catch (err) { self.postMessage({ error: String(err && err.message || err) }); }
};
