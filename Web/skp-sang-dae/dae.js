// Một hoặc nhiều .skp/.skb -> .zip(.dae + textures), tách riêng hoặc gộp. Đọc file: openskp (MIT). Xuất DAE: phần này.
import { buildInstancedScene } from 'openskp';
import { zipSync, strToU8 } from 'fflate';
import { summarize } from './summary.js';

const esc = s => String(s).replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '')
  .replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
const num = v => +v.toFixed(6);
const list = a => { let s = ''; for (let i = 0; i < a.length; i++) s += (i ? ' ' : '') + num(a[i]); return s; };

const source = (id, data, params) => `<source id="${id}"><float_array id="${id}-a" count="${data.length}">${list(data)}</float_array>` +
  `<technique_common><accessor source="#${id}-a" count="${data.length / params.length}" stride="${params.length}">` +
  params.map(p => `<param name="${p}" type="float"/>`).join('') + `</accessor></technique_common></source>`;

const GAP = 1; // mét, khoảng hở giữa các mô hình khi gộp

// Đọc một file, trả về các mảnh COLLADA; k làm tiền tố để id và ảnh của các file không đụng nhau.
export function readModel(bytes, name, k) {
  const scene = buildInstancedScene(bytes, { includeCurveSets: false });
  const files = {}, images = [], effects = [], materials = [], geometries = [], byResource = new Map();
  let triangles = 0;

  const texFile = scene.textures.map((t, i) => {
    const f = `textures/m${k}_${i}.${t.mimeType === 'image/png' ? 'png' : 'jpg'}`;
    files[f] = t.data;
    images.push(`<image id="m${k}img${i}" name="m${k}img${i}"><init_from>${f}</init_from></image>`);
    return f;
  });

  scene.gltfMaterials.forEach((m, i) => {
    const pbr = m.pbrMetallicRoughness || {};
    const c = pbr.baseColorFactor || [0.8, 0.8, 0.8, 1];
    const t = pbr.baseColorTexture?.index;
    const tex = t != null && texFile[t];
    const params = tex ? `<newparam sid="surf"><surface type="2D"><init_from>m${k}img${t}</init_from></surface></newparam>` +
      `<newparam sid="samp"><sampler2D><source>surf</source></sampler2D></newparam>` : '';
    const diffuse = tex ? `<texture texture="samp" texcoord="UV"/>` : `<color>${list([c[0], c[1], c[2], 1])}</color>`;
    const alpha = c[3] < 1 ? `<transparent opaque="A_ONE"><color>1 1 1 1</color></transparent><transparency><float>${num(c[3])}</float></transparency>` : '';
    effects.push(`<effect id="m${k}fx${i}"><profile_COMMON>${params}<technique sid="common"><lambert><diffuse>${diffuse}</diffuse>${alpha}</lambert></technique></profile_COMMON></effect>`);
    materials.push(`<material id="m${k}mat${i}" name="${esc(m.name || 'Material_' + i)}"><instance_effect url="#m${k}fx${i}"/></material>`);
  });

  for (const res of scene.meshResources) {
    const out = [];
    res.primitives.forEach((p, j) => {
      if (p.unpaintedBack) return; // bản sao mặt sau, trùng mặt trước
      const back = new Set(p.backTriangles || []);
      const idx = [];
      for (let t = 0; t < p.indices.length / 3; t++)
        if (!back.has(t)) idx.push(p.indices[3 * t], p.indices[3 * t + 1], p.indices[3 * t + 2]);
      if (!idx.length) return;
      triangles += idx.length / 3;
      const g = `m${k}_${res.id}_${j}`;
      let tri = '';
      for (let i = 0; i < idx.length; i++) tri += (i ? ' ' : '') + idx[i] + ' ' + idx[i] + ' ' + idx[i];
      geometries.push(`<geometry id="${g}" name="${esc(res.definitionName)}"><mesh>` +
        source(g + '-p', p.positions, ['X', 'Y', 'Z']) + source(g + '-n', p.normals, ['X', 'Y', 'Z']) + source(g + '-t', p.uvs, ['S', 'T']) +
        `<vertices id="${g}-v"><input semantic="POSITION" source="#${g}-p"/></vertices>` +
        `<triangles material="m${p.materialIndex}" count="${idx.length / 3}"><input semantic="VERTEX" source="#${g}-v" offset="0"/>` +
        `<input semantic="NORMAL" source="#${g}-n" offset="1"/><input semantic="TEXCOORD" source="#${g}-t" offset="2" set="0"/><p>${tri}</p></triangles></mesh></geometry>`);
      out.push(`<instance_geometry url="#${g}"><bind_material><technique_common><instance_material symbol="m${p.materialIndex}" target="#m${k}mat${p.materialIndex}">` +
        `<bind_vertex_input semantic="UV" input_semantic="TEXCOORD" input_set="0"/></instance_material></technique_common></bind_material></instance_geometry>`);
    });
    byResource.set(res.id, out.join(''));
  }

  let n = 0;
  const node = (nd) => {
    if (nd.hidden) return '';
    // shortcut: chặn ở 200.000 nhóm để trình duyệt không hết bộ nhớ; nâng nếu gặp mô hình thật lớn hơn
    if (n > 200000) throw new Error('Mô hình có quá nhiều nhóm/component lồng nhau, trình duyệt không xử lý nổi.');
    const m = nd.matrix, rows = [];
    for (let r = 0; r < 4; r++) rows.push(m[r], m[r + 4], m[r + 8], m[r + 12]); // cột -> hàng
    const label = esc(nd.name || nd.definitionName || 'node');
    return `<node id="m${k}n${n++}" name="${label}"><matrix>${list(rows)}</matrix>${byResource.get(nd.meshResourceId) || ''}${nd.children.map(node).join('')}</node>`;
  };
  const tree = node(scene.sceneHierarchy);
  if (!triangles) throw new Error('Không đọc được mặt nào trong file này.');

  const b = scene.bounds; // mét, trục Y hướng lên
  return {
    name, summary: summarize(scene), files, images, effects, materials, geometries, tree, triangles, textures: texFile.length, bounds: b,
    size: b ? [b.max[0] - b.min[0], b.max[2] - b.min[2], b.max[1] - b.min[1]] : null
  };
}

function writeDae(parts, library, scene) {
  const now = new Date().toISOString();
  const all = key => parts.flatMap(p => p[key]);
  const chunks = [`<?xml version="1.0" encoding="utf-8"?>\n<COLLADA xmlns="http://www.collada.org/2005/11/COLLADASchema" version="1.4.1">` +
    `<asset><created>${now}</created><modified>${now}</modified><unit name="meter" meter="1"/><up_axis>Y_UP</up_axis></asset>`,
    '<library_images>', ...all('images'), '</library_images><library_effects>', ...all('effects'),
    '</library_effects><library_materials>', ...all('materials'), '</library_materials><library_geometries>', ...all('geometries'),
    '</library_geometries>', library ? `<library_nodes>${library}</library_nodes>` : '',
    `<library_visual_scenes><visual_scene id="scene">${scene}</visual_scene></library_visual_scenes>` +
    `<scene><instance_visual_scene url="#scene"/></scene></COLLADA>`].map(strToU8);
  const out = new Uint8Array(chunks.reduce((n, c) => n + c.length, 0));
  let at = 0;
  for (const c of chunks) { out.set(c, at); at += c.length; }
  return out;
}

// inputs: [{name, bytes}]. File lỗi thì bỏ qua và báo tên, các file còn lại vẫn đổi.
export function convert(inputs, merge, onProgress) {
  const parts = [], failed = [], used = new Set();
  inputs.forEach((input, k) => {
    onProgress?.(k);
    let name = input.name, i = 2;
    while (used.has(name.toLowerCase())) name = `${input.name}-${i++}`;
    used.add(name.toLowerCase());
    try { parts.push(readModel(input.bytes, name, k)); }
    catch (e) { failed.push({ name: input.name, error: String(e && e.message || e) }); }
  });
  if (!parts.length) throw new Error(failed.map(f => `${f.name}: ${f.error}`).join(' | '));

  const files = {};
  const merged = merge && parts.length > 1;
  if (merged) {
    // Mỗi file thành một component riêng, xếp thành hàng theo trục X, đáy giữ nguyên cao độ gốc.
    let x = 0;
    const library = [], scene = [];
    parts.forEach((p, i) => {
      library.push(`<node id="model${i}" name="${esc(p.name)}">${p.tree}</node>`);
      const dx = x - p.bounds.min[0];
      scene.push(`<node id="place${i}" name="${esc(p.name)}"><matrix>${list([1, 0, 0, dx, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])}</matrix><instance_node url="#model${i}"/></node>`);
      x += p.bounds.max[0] - p.bounds.min[0] + GAP;
      Object.assign(files, p.files);
    });
    files['gop-chung.dae'] = writeDae(parts, library.join(''), scene.join(''));
  } else {
    for (const p of parts) {
      const dir = parts.length > 1 ? p.name + '/' : '';
      for (const f in p.files) files[dir + f] = p.files[f];
      files[dir + p.name + '.dae'] = writeDae([p], '', p.tree);
    }
  }
  const daes = Object.keys(files).filter(f => f.endsWith('.dae'));
  const text = `# Mô hình SketchUp đã đổi (${parts.length})\n` +
    (merged ? 'Trong file gộp, các mô hình xếp theo trục X cách nhau 1 m; toạ độ dưới đây là toạ độ riêng của từng mô hình.\n' : '') +
    parts.map(p => `\n## ${p.name}\n${p.summary}`).join('') +
    failed.map(f => `\nKHÔNG đọc được ${f.name}: ${f.error}\n`).join('');
  return {
    text, dae: daes.length === 1 ? files[daes[0]].slice() : null,
    zip: zipSync(files), merged, failed,
    filename: (parts.length === 1 ? parts[0].name : merged ? 'gop-chung' : `${parts.length}-mo-hinh`) + '-dae.zip',
    models: parts.map(p => ({ name: p.name, size: p.size, materials: p.materials.length, textures: p.textures }))
  };
}
