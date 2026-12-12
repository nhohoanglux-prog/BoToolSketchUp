import { skpToDae } from './dae.js';
self.onmessage = e => {
  try {
    const r = skpToDae(new Uint8Array(e.data.buffer), e.data.name);
    self.postMessage(r, [r.zip.buffer]);
  } catch (err) { self.postMessage({ error: String(err && err.message || err) }); }
};
