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
    var topIn = !!p.topIn, rec = p.rec > 0 ? p.rec : 0, run = p.run === 'y' ? 'y' : 'x';
    var outer = { L: p.L + eL + eR, W: p.W + eF + eB, H: p.H + ((F.top && !topIn) ? st : 0) + (F.bottom ? st : 0) };
    FACES.forEach(function (f) {
      if (!p.faces[f.id]) return;
      var a = dims[f.a], b = dims[f.b], ou = 0, ov = 0;
      if (f.id === 'top' && topIn) { a = p.L; b = p.W; ou = 0; ov = 0; }
      else if (f.id === 'top' || f.id === 'bottom') { a = p.L + eL + eR; b = p.W + eF + eB; ou = -eL; ov = -eF; }
      else if (f.id === 'front' || f.id === 'back') { a = p.L + eL + eR; ou = -eL; }
      if (run === 'y') { // kiểu C: tấm trái/phải chạy suốt, đầu tấm trước/sau bị che
        if (f.id === 'left' || f.id === 'right') { a = p.W + eF + eB; ou = -eF; }
        else if (f.id === 'front' || f.id === 'back') { a = p.L; ou = 0; }
      }
      if (!(a > 0 && b > 0)) return;
      var lay = layoutFace(a, b, sheet, p.gap);
      lay.tiles.forEach(function (t) { t.gu = t.u + ou; t.gv = t.v + ov; });
      lay.id = f.id; lay.name = f.name; lay.a = a; lay.b = b;
      faces.push(lay);
      areaFace += a * b;
      lay.tiles.forEach(function (t, i) { pieces.push({ len: t.len, wid: t.wid, face: f.id, idx: i }); });
    });
    var nPanel = pieces.length, areaPanel = 0;
    pieces.forEach(function (q) { areaPanel += q.len * q.wid; });
    // dải cắt cho thanh khung ghép (cắt chung trên các tấm, xếp lấp chỗ trống)
    var extra = p.extra || [];
    extra.forEach(function (e) { pieces.push({ len: e.len, wid: e.wid, face: e.face || 'khung', idx: 0 }); });
    var sheets = pieces.length ? pack(pieces, sheet, p.kerf, p.rotate) : [];
    var areaPieces = 0;
    pieces.forEach(function (q) { areaPieces += q.len * q.wid; });
    var areaSheets = sheets.length * sheet.sl * sheet.sw;
    var vol = areaPanel * p.st / 1e9; // m3 (chỉ tấm ốp; khung tính riêng)
    return { outer: outer, faces: faces, pieces: pieces.length, nPanel: nPanel, nStrip: extra.length, sheets: sheets, nSheets: sheets.length,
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
    var nyFix = p.ny >= 1 ? Math.max(2, Math.round(p.ny)) : 0, nxFix = p.nx >= 1 ? Math.max(2, Math.round(p.nx)) : 0, counted = !!(nyFix || nxFix);
    if (!(L > 0 && W > 0 && bw > 0 && p.bh > 0 && (sp > 0 || nyFix))) return null;
    if (2 * bw >= Math.min(L, W)) return null;
    var drop = p.drop > 0 ? p.drop : 0;
    if (p.H > 0 && p.H - drop <= 0) return null;
    var bh = p.H > 0 ? Math.min(p.bh, p.H - drop) : p.bh;
    var railsX;                                   // true: thanh dài chạy theo X, thanh đỡ theo Y
    if (counted) railsX = true; else if (dir === 'x') railsX = false; else if (dir === 'y') railsX = true; else railsX = L >= W;
    var lg = railsX ? L : W, sh = railsX ? W : L, sp2 = p.sp2 > 0 ? p.sp2 : sp;
    if (p.walls) {                                // vách ván 4 cạnh đã là thanh biên: bỏ thanh biên + thanh sát vách, giữ vách ngăn giữa như bản bạn sửa tay
      var cw = nyFix ? nyFix - 2 : Math.max(0, Math.ceil((lg - bw) / sp) - 1), stw = (lg - bw) / (cw + 1), zw = Math.max(0, p.H - drop - bh), bw2 = [], k2;
      for (k2 = 1; k2 <= cw; k2++) bw2.push(railsX ? { x: k2 * stw, y: bw, z: zw, dx: bw, dy: sh - 2 * bw, dz: bh, kind: 'cross' } : { x: bw, y: k2 * stw, z: zw, dx: sh - 2 * bw, dy: bw, dz: bh, kind: 'cross' });
      var lw = cw * (sh - 2 * bw), vw = lw * bw * bh / 1e9;
      return { bars: bw2, nRail: 0, nCross: cw, perRow: cw, nLoad: cw + 1, step: stw, stepR: sh, clear: stw - bw, span: Math.max(1, sh - 2 * bw), railsX: railsX, grid: false, counted: counted,
               bw: bw, bh: bh, clipped: p.bh > bh, len: lw, vol: vw, mass: vw * (p.rhoK || 0), walls: true };
    }
    var nr = counted ? (nxFix || 2) : (dir === 'grid' ? Math.max(2, Math.ceil((sh - bw) / sp2) + 1) : 2);
    var stepR = (sh - bw) / (nr - 1);
    var c = nyFix ? nyFix - 2 : Math.max(0, Math.ceil((lg - bw) / sp) - 1);   // số thanh đỡ ở giữa mỗi ô
    var step = (lg - bw) / (c + 1), gap = stepR - bw;
    if (!(gap > 0) || !(step > bw)) return null;
    var z0 = Math.max(0, p.H - drop - bh), bars = [], i, j;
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
             step: step, stepR: stepR, clear: step - bw, span: gap, railsX: railsX, grid: nr > 2 || dir === 'grid', counted: counted,
             bw: bw, bh: bh, clipped: p.bh > bh, len: len, vol: vol, mass: vol * (p.rhoK || 0) };
  }


  // ---- vít liên kết (mm, toạ độ so với góc khối đế) ----
  var STD_LEN = [16, 20, 25, 30, 35, 40, 45, 50, 60, 70, 80, 90, 100, 120];
  function stdLen(need, cap) {
    var i, best = 0;
    for (i = 0; i < STD_LEN.length; i++) if (STD_LEN[i] <= cap) best = STD_LEN[i];
    for (i = 0; i < STD_LEN.length; i++) if (STD_LEN[i] >= need && STD_LEN[i] <= cap) return STD_LEN[i];
    return best;
  }
  function spread(a, b, sp) {                       // các vị trí đều nhau trên đoạn [a,b], có cả 2 đầu
    var len = b - a; if (len < 0) return [];
    var n = Math.max(2, Math.ceil(len / sp) + 1), out = [], i;
    if (len === 0) return [a];
    for (i = 0; i < n; i++) out.push(a + len * i / (n - 1));
    return out;
  }
  // p: {L,W,H,st,faces}, fr: kết quả frame() hoặc null, o: {sp,m}
  function screws(p, fr, o) {
    var st = p.st, F = p.faces, L = p.L, W = p.W, H = p.H, sp = o.sp > 0 ? o.sp : 150, m = o.m > 0 ? o.m : 20;
    var need = 2.5 * st, list = [], res = { list: list, byClass: {} };
    var topIn = !!p.topIn, rec = p.rec > 0 ? p.rec : 0, zTop = topIn ? H - rec : H + st;
    function add(c, x, y, z, dx, dy, dz, cap) {
      var len = stdLen(need, cap);
      if (!(len > 0)) return;
      list.push({ c: c, x: x, y: y, z: z, dx: dx, dy: dy, dz: dz, len: len });
      var b = res.byClass[c] || (res.byClass[c] = { n: 0, len: len }); b.n++; if (len < b.len) b.len = len;
    }
    var zs = spread(m, H - m, sp), i, k;
    // 1. mối giáp mí ở 4 cạnh đứng: vít xuyên tấm trước/sau vào đầu tấm trái/phải
    if (p.run === 'y') {
      ['left', 'right'].forEach(function (fid) {
        if (!F[fid]) return;
        [['front', -st / 2], ['back', W + st / 2]].forEach(function (s) {
          if (!F[s[0]]) return;
          for (i = 0; i < zs.length; i++)
            add('Cạnh đứng (tấm trái/phải vít vào đầu tấm trước/sau)', fid === 'left' ? -st : L + st, s[1], zs[i], fid === 'left' ? 1 : -1, 0, 0, L - 5);
        });
      });
    } else
    ['front', 'back'].forEach(function (fid) {
      if (!F[fid]) return;
      [['left', -st / 2], ['right', L + st / 2]].forEach(function (s) {
        if (!F[s[0]]) return;
        for (i = 0; i < zs.length; i++)
          add('Cạnh đứng (tấm trước/sau vít vào đầu tấm trái/phải)', s[1], fid === 'front' ? -st : W + st, zs[i], 0, fid === 'front' ? 1 : -1, 0, W - 5);
      });
    });
    // 2. mép tấm trên/đáy xuống đầu 4 tấm vách
    if (topIn && F.top) {                           // tấm trên lọt giữa 4 vách: vít xuyên vách vào mép tấm trên
      var zt = H - rec - st / 2, cl = 'Tấm vách vào mép tấm trên (tấm trên lọt trong)';
      if (F.front) spread(m, L - m, sp).forEach(function (x) { add(cl, x, -st, zt, 0, 1, 0, 100) });
      if (F.back) spread(m, L - m, sp).forEach(function (x) { add(cl, x, W + st, zt, 0, -1, 0, 100) });
      if (F.left) spread(m, W - m, sp).forEach(function (y) { add(cl, -st, y, zt, 1, 0, 0, 100) });
      if (F.right) spread(m, W - m, sp).forEach(function (y) { add(cl, L + st, y, zt, -1, 0, 0, 100) });
    }
    [['top', H + st, -1], ['bottom', -st, 1]].forEach(function (tb) {
      if (!F[tb[0]] || (tb[0] === 'top' && topIn)) return;
      var cls = 'Mép tấm ' + (tb[0] === 'top' ? 'trên' : 'đáy') + ' xuống đầu tấm vách';
      var xs = spread(m, L - m, sp), ys = spread(m, W - m, sp);
      if (F.front) xs.forEach(function (x) { add(cls, x, -st / 2, tb[1], 0, 0, tb[2], H - 5) });
      if (F.back) xs.forEach(function (x) { add(cls, x, W + st / 2, tb[1], 0, 0, tb[2], H - 5) });
      if (F.left) ys.forEach(function (y) { add(cls, -st / 2, y, tb[1], 0, 0, tb[2], H - 5) });
      if (F.right) ys.forEach(function (y) { add(cls, L + st / 2, y, tb[1], 0, 0, tb[2], H - 5) });
    });
    if (fr) {
      // 3. tấm trên xuống khung: dọc tim mỗi thanh
      if (F.top) fr.bars.forEach(function (b) {
        var cx = b.x + b.dx / 2, cy = b.y + b.dy / 2, cap = st + b.dz - 3, pos, j;
        if (b.dx >= b.dy) { pos = spread(b.x + m, b.x + b.dx - m, sp); for (j = 0; j < pos.length; j++) add('Tấm trên xuống khung', pos[j], cy, zTop, 0, 0, -1, cap); }
        else { pos = spread(b.y + m, b.y + b.dy - m, sp); for (j = 0; j < pos.length; j++) add('Tấm trên xuống khung', cx, pos[j], zTop, 0, 0, -1, cap); }
      });
      // 4. tấm vách vào khung: mỗi vị trí dọc vách mà phía trong có thanh
      var zmid = H - (topIn ? rec + st : 0) - fr.bh / 2;
      function hit(x, y) { for (var q = 0; q < fr.bars.length; q++) { var b = fr.bars[q]; if (x >= b.x && x <= b.x + b.dx && y >= b.y && y <= b.y + b.dy && zmid >= b.z - 1e-6) return b } return null }
      var xs2 = spread(m, L - m, sp), ys2 = spread(m, W - m, sp);
      if (F.front) xs2.forEach(function (x) { var b = hit(x, 3); if (b) add('Tấm vách vào khung', x, -st, zmid, 0, 1, 0, st + b.dy - 3) });
      if (F.back) xs2.forEach(function (x) { var b = hit(x, W - 3); if (b) add('Tấm vách vào khung', x, W + st, zmid, 0, -1, 0, st + b.dy - 3) });
      if (F.left) ys2.forEach(function (y) { var b = hit(3, y); if (b) add('Tấm vách vào khung', -st, y, zmid, 1, 0, 0, st + b.dx - 3) });
      if (F.right) ys2.forEach(function (y) { var b = hit(L - 3, y); if (b) add('Tấm vách vào khung', L + st, y, zmid, -1, 0, 0, st + b.dx - 3) });
    }
    return res;
  }

  // ---- sức chịu của 1 vít/đinh nhỏ (d <= 6 mm) theo mô hình Johansen kiểu EN 1995-1-1 cho đinh ----
  // o: {d (mm), t1 (dày chi tiết bị bắt, mm), t2 (chiều sâu vào chi tiết nhận, mm), rho1, rho2 (kg/m3), fu (MPa), panel ('pb'|'ply'|'wood')}
  // Trả về Rk (N, giá trị đặc trưng). Chưa tính hiệu ứng dây (Fax/4) nên thiên về an toàn.
  function screwRk(o) {
    var d = o.d, t1 = o.t1, t2 = o.t2;
    if (!(d > 0 && t1 > 0 && t2 > 0)) return null;
    var fh1 = o.panel === 'pb' ? 65 * Math.pow(d, -0.7) * Math.pow(t1, 0.1)
            : (o.panel === 'ply' ? 0.11 * o.rho1 * Math.pow(d, -0.3) : 0.082 * o.rho1 * Math.pow(d, -0.3));
    var fh2 = 0.082 * o.rho2 * Math.pow(d, -0.3);
    var My = 0.3 * o.fu * Math.pow(d, 2.6);                 // N.mm
    var fax = 20e-6 * o.rho2 * o.rho2;                      // N/mm2, đinh trơn
    var Fax = fax * d * t2;
    var b = fh2 / fh1, r = t2 / t1, M = [];
    M.push(['a', fh1 * t1 * d]);
    M.push(['b', fh2 * t2 * d]);
    M.push(['c', fh1 * t1 * d / (1 + b) * (Math.sqrt(b + 2 * b * b * (1 + r + r * r) + b * b * b * r * r) - b * (1 + r))]);
    M.push(['d', 1.05 * fh1 * t1 * d / (2 + b) * (Math.sqrt(2 * b * (1 + b) + 4 * b * (2 + b) * My / (fh1 * d * t1 * t1)) - b)]);
    M.push(['e', 1.05 * fh1 * t2 * d / (1 + 2 * b) * (Math.sqrt(2 * b * b * (1 + b) + 4 * b * (1 + 2 * b) * My / (fh1 * d * t2 * t2)) - b)]);
    M.push(['f', 1.15 * Math.sqrt(2 * b / (1 + b)) * Math.sqrt(2 * My * fh1 * d)]);
    var best = M[0], i;
    for (i = 1; i < M.length; i++) if (M[i][1] < best[1]) best = M[i];
    return { fh1: fh1, fh2: fh2, My: My, fax: fax, Fax: Fax, Fv: best[1], mode: best[0] };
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

  var api = { split: split, layoutFace: layoutFace, pack: pack, plan: plan, frame: frame, screws: screws, screwRk: screwRk, beam: beam, suggest: suggest, FACES: FACES, SECTIONS: SECTIONS, G: G };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.Tinh = api;
})(this);
