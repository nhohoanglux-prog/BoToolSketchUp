// Bản tóm tắt chữ cho AI đọc: kích thước, cây group/component, vật liệu. Không chứa toạ độ lưới.
const mul = (a, b) => { // ma trận 4x4 theo cột
  const r = new Array(16);
  for (let c = 0; c < 4; c++) for (let i = 0; i < 4; i++)
    r[c * 4 + i] = a[i] * b[c * 4] + a[4 + i] * b[c * 4 + 1] + a[8 + i] * b[c * 4 + 2] + a[12 + i] * b[c * 4 + 3];
  return r;
};
const grow = (box, x, y, z) => {
  const v = [x, y, z];
  for (let i = 0; i < 3; i++) { if (v[i] < box.min[i]) box.min[i] = v[i]; if (v[i] > box.max[i]) box.max[i] = v[i]; }
};
const empty = () => ({ min: [Infinity, Infinity, Infinity], max: [-Infinity, -Infinity, -Infinity] });
const f = v => v.toFixed(2);

export function summarize(scene, maxLines = 250) {
  const res = new Map(scene.meshResources.map(r => {
    const box = empty(); let tri = 0; const mats = new Set();
    for (const p of r.primitives) {
      if (p.unpaintedBack) continue;
      for (let i = 0; i < p.positions.length; i += 3) grow(box, p.positions[i], p.positions[i + 1], p.positions[i + 2]);
      tri += p.indices.length / 3 - (p.backTriangles?.length || 0);
      mats.add(scene.gltfMaterials[p.materialIndex]?.name || 'mặc định');
    }
    return [r.id, { box, tri, mats }];
  }));
  let total = 0;
  const walk = (nd, parent) => {
    const m = mul(parent, nd.matrix), box = empty(), own = res.get(nd.meshResourceId), mats = new Set(own?.mats);
    if (own && own.box.min[0] <= own.box.max[0]) {
      total += own.tri;
      for (let k = 0; k < 8; k++) {
        const x = own.box[k & 1 ? 'max' : 'min'][0], y = own.box[k & 2 ? 'max' : 'min'][1], z = own.box[k & 4 ? 'max' : 'min'][2];
        grow(box, m[0] * x + m[4] * y + m[8] * z + m[12], m[1] * x + m[5] * y + m[9] * z + m[13], m[2] * x + m[6] * y + m[10] * z + m[14]);
      }
    }
    const children = nd.children.filter(c => !c.hidden).map(c => walk(c, m));
    for (const c of children) if (c.box.min[0] <= c.box.max[0]) { grow(box, ...c.box.min); grow(box, ...c.box.max); }
    return { name: nd.name || nd.definitionName || 'nhóm', layer: nd.layer, box, mats, children };
  };
  const root = walk(scene.sceneHierarchy, [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
  const size = b => b.min[0] > b.max[0] ? 'không có mặt' : `${f(b.max[0] - b.min[0])}×${f(b.max[2] - b.min[2])}×${f(b.max[1] - b.min[1])}`;
  const lines = [];
  let cut = 0;
  const print = (nodes, depth) => {
    // Gộp các vật giống hệt (cùng tên, cùng cỡ, không có con) thành một dòng "×N".
    const groups = new Map();
    nodes.forEach((n, i) => {
      const key = n.children.length ? 'con' + i : `${n.name}|${size(n.box)}|${n.layer}`;
      if (!groups.has(key)) groups.set(key, []);
      groups.get(key).push(n);
    });
    for (const g of groups.values()) {
      if (lines.length >= maxLines) { cut += g.length; continue; }
      const n = g[0];
      const at = n.box.min[0] > n.box.max[0] ? '' : ` tại (${f(n.box.min[0])}, ${f(-n.box.max[2])}, ${f(n.box.min[1])})`;
      lines.push(`${'  '.repeat(depth)}- ${n.name}${g.length > 1 ? ` ×${g.length}` : ''}: ${size(n.box)}${at}${n.layer && n.layer !== 'Layer0' ? ` [tag ${n.layer}]` : ''}${n.mats.size ? ` {${[...n.mats].slice(0, 4).join(', ')}}` : ''}`);
      print(n.children, depth + 1);
    }
  };
  print(root.children, 0);
  if (cut) lines.push(`(còn ${cut} vật nữa, đã lược để file gọn)`);
  const materials = scene.gltfMaterials.map((m, i) => {
    const c = m.pbrMetallicRoughness?.baseColorFactor || [0.8, 0.8, 0.8, 1];
    const hex = '#' + c.slice(0, 3).map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
    return `${m.name || 'Material_' + i} ${hex}${c[3] < 1 ? ` trong ${f(c[3])}` : ''}${m.pbrMetallicRoughness?.baseColorTexture ? ' (có ảnh vân)' : ''}`;
  });
  return `Kích thước tổng: ${size(root.box)} m. Số tam giác: ${total}.\nVật liệu (${materials.length}): ${materials.join('; ') || 'không có'}\n` +
    `Cây vật thể (tên: rộng×sâu×cao m, góc nhỏ nhất x, y, z theo trục SketchUp):\n${lines.join('\n') || '(hình rời, không chia group/component)'}\n`;
}
