// Tính dàn tấm gỗ + kiểm tra khung treo. Hàm thuần (không đụng giao diện) để thử bằng node. Đơn vị: mm, kg, N, MPa.
(function (root) {
  var G = 9.81;

  // chia một cạnh dài a thành các đoạn p (có khe gap), đoạn cuối là phần dư
  function split(a, p, gap) {
    var out = [];
    var n = Math.floor((a + gap) / (p + gap) + 1e-9);
    var pos = 0, i;
    for (i = 0; i < n; i++) { out.push({ p: pos, s: p, full: true }); pos += p + gap; }
    var r = a - pos;
    if (r > 0.5) out.push({ p: pos, s: r, full: false });
    return out;
  }

  // dàn mặt a x b bằng tấm khổ sl x sw; tự chọn chiều đặt ít mảnh nhất
  function layoutFace(a, b, sheet, gap) {
    var best = null, o;
    for (o = 1; o <= 2; o++) {
      var pa = o === 1 ? sheet.sl : sheet.sw, pb = o === 1 ? sheet.sw : sheet.sl;
      var cols = split(a, pa, gap), rows = split(b, pb, gap), tiles = [], full = 0, i, j;
      for (j = 0; j < rows.length; j++) for (i = 0; i < cols.length; i++) {
        var w = cols[i].s, h = rows[j].s, isFull = cols[i].full && rows[j].full;
        if (isFull) full++;
        tiles.push({ u: cols[i].p, v: rows[j].p, w: w, h: h, full: isFull,
                     len: o === 1 ? w : h, wid: o === 1 ? h : w });
      }
      var cand = { orient: o, tiles: tiles, full: full, cut: tiles.length - full };
      if (!best || cand.tiles.length < best.tiles.length ||
          (cand.tiles.length === best.tiles.length && cand.cut < best.cut)) best = cand;
    }
    return best;
  }

  // xếp các mảnh lên tấm (hàng ngang), len chạy theo chiều dài tấm (theo vân), có hao cắt kerf
  function pack(pieces, sheet, kerf, rotate) {
    var list = pieces.slice().sort(function (p, q) { return q.wid - p.wid || q.len - p.len; });
    var sheets = [];
    function tryPlace(sh, it, len, wid) {
      var k;
      for (k = 0; k < sh.shelves.length; k++) {
        var s = sh.shelves[k];
        if (wid <= s.h + 1e-6 && s.x + len <= sheet.sl + 1e-6) {
          sh.items.push({ x: s.x, y: s.y, len: len, wid: wid, face: it.face, rot: len !== it.len });
          s.x += len + kerf; return true;
        }
      }
      if (sh.y + wid <= sheet.sw + 1e-6 && len <= sheet.sl + 1e-6) {
        sh.shelves.push({ y: sh.y, h: wid, x: len + kerf });
        sh.items.push({ x: 0, y: sh.y, len: len, wid: wid, face: it.face, rot: len !== it.len });
        sh.y += wid + kerf; return true;
      }
      return false;
    }
    list.forEach(function (it) {
      var placed = false, i;
      for (i = 0; i < sheets.length && !placed; i++) {
        placed = tryPlace(sheets[i], it, it.len, it.wid) || (rotate && tryPlace(sheets[i], it, it.wid, it.len));
      }
      if (!placed) {
        var sh = { items: [], shelves: [], y: 0 };
        sheets.push(sh);
        placed = tryPlace(sh, it, it.len, it.wid) || (rotate && tryPlace(sh, it, it.wid, it.len));
        if (!placed) throw new Error('Mảnh ' + Math.round(it.len) + ' x ' + Math.round(it.wid) + ' mm lớn hơn khổ tấm.');
      }
    });
    return sheets;
  }

  var FACES = [
    { id: 'top', name: 'Mặt trên', a: 'L', b: 'W' },
    { id: 'front', name: 'Mặt trước (−Y)', a: 'L', b: 'H' },
    { id: 'back', name: 'Mặt sau (+Y)', a: 'L', b: 'H' },
    { id: 'left', name: 'Mặt trái (−X)', a: 'W', b: 'H' },
    { id: 'right', name: 'Mặt phải (+X)', a: 'W', b: 'H' },
    { id: 'bottom', name: 'Đáy', a: 'L', b: 'W' }
  ];

  // p: {L,W,H, sl,sw,st, gap, kerf, rotate, rho, faces:{top:true,...}}
  function plan(p) {
    var dims = { L: p.L, W: p.W, H: p.H }, sheet = { sl: p.sl, sw: p.sw };
    var faces = [], pieces = [], areaFace = 0;
    // ghép thực tế (mối nối giáp mí): mặt trên/đáy và trước/sau phủ qua mép dày của tấm trái/phải/trước/sau,
    // tấm trái/phải nằm giữa trước-sau và cao bằng khối; mỗi tấm nhô ra ngoài khối đúng bằng độ dày st.
    var st = p.st > 0 ? p.st : 0, F = p.faces;
    var eL = F.left ? st : 0, eR = F.right ? st : 0, eF = F.front ? st : 0, eB = F.back ? st : 0;
    var outer = { L: p.L + eL + eR, W: p.W + eF + eB, H: p.H + (F.top ? st : 0) + (F.bottom ? st : 0) };
    FACES.forEach(function (f) {
      if (!p.faces[f.id]) return;
      var a = dims[f.a], b = dims[f.b], ou = 0, ov = 0;
      if (f.id === 'top' || f.id === 'bottom') { a = p.L + eL + eR; b = p.W + eF + eB; ou = -eL; ov = -eF; }
      else if (f.id === 'front' || f.id === 'back') { a = p.L + eL + eR; ou = -eL; }
      if (!(a > 0 && b > 0)) return;
      var lay = layoutFace(a, b, sheet, p.gap);
      lay.tiles.forEach(function (t) { t.gu = t.u + ou; t.gv = t.v + ov; });
      lay.id = f.id; lay.name = f.name; lay.a = a; lay.b = b;
      faces.push(lay);
      areaFace += a * b;
      lay.tiles.forEach(function (t, i) { pieces.push({ len: t.len, wid: t.wid, face: f.id, idx: i }); });
    });
    var sheets = pieces.length ? pack(pieces, sheet, p.kerf, p.rotate) : [];
    var areaPieces = 0;
    pieces.forEach(function (q) { areaPieces += q.len * q.wid; });
    var areaSheets = sheets.length * sheet.sl * sheet.sw;
    var vol = areaPieces * p.st / 1e9; // m3
    return { outer: outer, faces: faces, pieces: pieces.length, sheets: sheets, nSheets: sheets.length,
             areaFace: areaFace / 1e6, areaPieces: areaPieces / 1e6, areaSheets: areaSheets / 1e6,
             waste: areaSheets > 0 ? 1 - areaPieces / areaSheets : 0,
             vol: vol, mass: vol * p.rho };
  }

  // khung đỡ nằm sát mặt trên khối. p: {L,W,H,bw,bh,sp,sp2,dir,rhoK} mm.
  // dir: 'auto' (thanh đỡ chạy theo cạnh NGẮN), 'x' (thanh đỡ chạy ngang, theo trục X), 'y' (chạy dọc, theo trục Y),
  //      'grid' (lưới: thanh dài cách nhau sp2 và thanh nối ngắn cách nhau sp, cả hai chiều).
  // "Thanh dài" (biên) nằm vuông góc với thanh đỡ; thanh đỡ nối giữa các thanh dài.
  function frame(p) {
    var L = p.L, W = p.W, bw = p.bw, sp = p.sp, dir = p.dir || 'auto';
    var ncFix = Math.round(p.nc) >= 2 ? Math.round(p.nc) : 0, nrFix = Math.round(p.nr) >= 2 ? Math.round(p.nr) : 0;
    if (!(L > 0 && W > 0 && bw > 0 && p.bh > 0 && (sp > 0 || ncFix))) return null;
    if (2 * bw >= Math.min(L, W)) return null;
    var bh = p.H > 0 ? Math.min(p.bh, p.H) : p.bh;
    var railsX;                                   // true: thanh dài chạy theo X, thanh đỡ theo Y
    if (dir === 'x') railsX = false; else if (dir === 'y') railsX = true; else railsX = L >= W;
    var lg = railsX ? L : W, sh = railsX ? W : L, sp2 = p.sp2 > 0 ? p.sp2 : sp;
    var nr = dir === 'grid' ? (nrFix || Math.max(2, Math.ceil((sh - bw) / sp2) + 1)) : 2;
    var stepR = (sh - bw) / (nr - 1);
    var c = ncFix ? ncFix - 2 : Math.max(0, Math.ceil((lg - bw) / sp) - 1);   // số thanh đỡ ở giữa mỗi ô
    var step = (lg - bw) / (c + 1), gap = stepR - bw;
    if (!(gap > 0) || !(step > bw)) return null;
    var z0 = Math.max(0, p.H - bh), bars = [], i, j;
    for (j = 0; j < nr; j++) {
      var o = j * stepR;
      bars.push(railsX ? { x: 0, y: o, z: z0, dx: L, dy: bw, dz: bh, kind: 'rail' }
                       : { x: o, y: 0, z: z0, dx: bw, dy: W, dz: bh, kind: 'rail' });
      if (j < nr - 1) for (i = 0; i <= c + 1; i++) {
        bars.push(railsX ? { x: i * step, y: o + bw, z: z0, dx: bw, dy: gap, dz: bh, kind: 'cross' }
                         : { x: o + bw, y: i * step, z: z0, dx: gap, dy: bw, dz: bh, kind: 'cross' });
      }
    }
    var len = 0;
    bars.forEach(function (b) { len += Math.max(b.dx, b.dy); });
    var vol = len * bw * bh / 1e9;
    return { bars: bars, nRail: nr, nCross: (c + 2) * (nr - 1), perRow: c + 2, nLoad: Math.max(1, (c + 1) * (nr - 1)),
             step: step, stepR: stepR, clear: step - bw, span: gap, railsX: railsX, grid: nr > 2 || dir === 'grid',
             bw: bw, bh: bh, clipped: p.bh > bh, len: len, vol: vol, mass: vol * (p.rhoK || 0) };
  }

  // dầm đơn giản trên 2 gối. q: {b,h,L,n,mode('point'|'udl'),E,fmd,fvd,rhoK,total(kg trừ dầm),dyn,kload,limit}
  function beam(q) {
    var I = q.b * Math.pow(q.h, 3) / 12, Wm = q.b * q.h * q.h / 6;
    var self = q.n * q.b * q.h * q.L / 1e9 * q.rhoK;           // kg
    var serv = (q.total + self) * q.dyn * G;                     // N, tải sử dụng
    var des = serv * q.kload;                                    // N, tải tính
    var Ps = serv / q.n, Pd = des / q.n;                         // trên 1 dầm
    var M, d;
    if (q.mode === 'point') { M = Pd * q.L / 4; d = Ps * Math.pow(q.L, 3) / (48 * q.E * I); }
    else { M = Pd * q.L / 8; d = 5 * Ps * Math.pow(q.L, 3) / (384 * q.E * I); }
    var V = Pd / 2;
    var sigma = M / Wm, tau = 1.5 * V / (q.b * q.h), dlim = q.L / q.limit;
    return { self: self, serv: serv, des: des, Pd: Pd, M: M, V: V, sigma: sigma, tau: tau, delta: d, dlim: dlim,
             rb: sigma / q.fmd, rv: tau / q.fvd, rd: d / dlim,
             ok: sigma <= q.fmd && tau <= q.fvd && d <= dlim };
  }

  var SECTIONS = [[30, 50], [40, 60], [40, 80], [50, 70], [50, 100], [50, 150], [60, 120], [70, 140], [100, 100], [100, 150], [100, 200]];
  function suggest(q) {
    var best = null;
    SECTIONS.forEach(function (s) {
      var r = beam({ b: s[0], h: s[1], L: q.L, n: q.n, mode: q.mode, E: q.E, fmd: q.fmd, fvd: q.fvd, rhoK: q.rhoK,
                     total: q.total, dyn: q.dyn, kload: q.kload, limit: q.limit });
      if (r.ok && (!best || s[0] * s[1] < best.b * best.h)) best = { b: s[0], h: s[1], r: r };
    });
    return best;
  }

  var api = { split: split, layoutFace: layoutFace, pack: pack, plan: plan, frame: frame, beam: beam, suggest: suggest, FACES: FACES, SECTIONS: SECTIONS, G: G };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.Tinh = api;
})(this);
