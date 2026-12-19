# encoding: UTF-8
# Phần tính toán thuần Ruby của "Giao cắt nâng cao" (không gọi SketchUp, thử được bằng Ruby thường).
# Điểm = [x, y, z] (inch). Tam giác = [a, b, c].
module PhucBoTool
  module GiaoCatNangCao
    module Core
      EPS = 1e-5 unless defined?(EPS)
      # 3 lệch nhỏ (inch) của tia thẳng đứng: tránh trúng đúng cạnh/đỉnh, bỏ phiếu 2/3
      JIT = [[0.00137, 0.00071], [-0.00093, 0.00151], [0.00061, -0.00129]].freeze unless defined?(JIT)

      def self.sub(a, b)
        [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
      end

      def self.dot(a, b)
        a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
      end

      def self.cross(a, b)
        [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
      end

      def self.lerp(a, b, t)
        [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]
      end

      def self.len(a)
        Math.sqrt(dot(a, a))
      end

      def self.bbox(tris)
        mn = [Float::INFINITY] * 3
        mx = [-Float::INFINITY] * 3
        tris.each { |t| t.each { |p| 3.times { |i| mn[i] = p[i] if p[i] < mn[i]; mx[i] = p[i] if p[i] > mx[i] } } }
        [mn, mx]
      end

      # ---------- đoạn giao hai tam giác ----------
      # Đoạn tam giác nằm trên mặt phẳng (n, d); nil nếu không cắt hoặc nằm trọn trong mặt phẳng.
      def self.plane_clip(tri, n, d)
        ds = tri.map { |p| dot(n, p) - d }
        return nil if ds.all? { |x| x.abs <= EPS }
        return nil if ds.all? { |x| x > EPS } || ds.all? { |x| x < -EPS }
        pts = []
        3.times do |i|
          j = (i + 1) % 3
          pts << tri[i] if ds[i].abs <= EPS
          if (ds[i] > EPS && ds[j] < -EPS) || (ds[i] < -EPS && ds[j] > EPS)
            pts << lerp(tri[i], tri[j], ds[i] / (ds[i] - ds[j]))
          end
        end
        out = []
        pts.each { |p| out << p unless out.any? { |q| len(sub(p, q)) <= EPS } }
        out.size >= 2 ? [out[0], out[1]] : nil
      end

      def self.tri_tri(t1, t2)
        n1 = cross(sub(t1[1], t1[0]), sub(t1[2], t1[0]))
        n2 = cross(sub(t2[1], t2[0]), sub(t2[2], t2[0]))
        l1 = len(n1)
        l2 = len(n2)
        return nil if l1 < 1e-12 || l2 < 1e-12
        n1 = n1.map { |v| v / l1 }
        n2 = n2.map { |v| v / l2 }
        dir = cross(n1, n2)
        return nil if len(dir) < 1e-9 # song song hoặc cùng phẳng: bỏ qua
        s1 = plane_clip(t1, n2, dot(n2, t2[0]))
        s2 = plane_clip(t2, n1, dot(n1, t1[0]))
        return nil unless s1 && s2
        k = ->(p) { dot(dir, p) }
        a1, b1 = s1.sort_by(&k)
        a2, b2 = s2.sort_by(&k)
        lo = [k.call(a1), k.call(a2)].max
        hi = [k.call(b1), k.call(b2)].min
        return nil if hi - lo <= EPS
        span = k.call(b1) - k.call(a1)
        return nil if span.abs < 1e-12
        at = ->(u) { lerp(a1, b1, (u - k.call(a1)) / span) }
        [at.call(lo), at.call(hi)]
      end

      # Lưới 3D cho tam giác. cell = cạnh ô.
      def self.grid3(tris, cell)
        cells = {}
        big = []
        tris.each_with_index do |t, i|
          mn, mx = bbox([t])
          lo = mn.map { |v| (v / cell).floor }
          hi = mx.map { |v| (v / cell).floor }
          if (hi[0] - lo[0] + 1) * (hi[1] - lo[1] + 1) * (hi[2] - lo[2] + 1) > 1500
            big << i
            next
          end
          (lo[0]..hi[0]).each { |x| (lo[1]..hi[1]).each { |y| (lo[2]..hi[2]).each { |z| (cells[[x, y, z]] ||= []) << i } } }
        end
        { cells: cells, big: big, cell: cell }
      end

      # Mọi đoạn giao giữa tam giác của A và của B. Trả [đoạn[], bị_cắt_bớt?]
      def self.pair_segments(ta, tb, limit = 200_000)
        return [[], false] if ta.empty? || tb.empty?
        mn, mx = bbox(tb)
        ext = (0..2).map { |i| mx[i] - mn[i] }.max
        cell = [ext / 60.0, 1e-3].max
        g = grid3(tb, cell)
        segs = []
        cut = false
        ta.each do |t|
          a0, a1 = bbox([t])
          lo = a0.map { |v| (v / cell).floor }
          hi = a1.map { |v| (v / cell).floor }
          ids = g[:big].dup
          if (hi[0] - lo[0] + 1) * (hi[1] - lo[1] + 1) * (hi[2] - lo[2] + 1) > 1500
            ids = (0...tb.size).to_a
          else
            (lo[0]..hi[0]).each { |x| (lo[1]..hi[1]).each { |y| (lo[2]..hi[2]).each { |z| ids.concat(g[:cells][[x, y, z]] || []) } } }
          end
          ids.uniq.each do |i|
            s = tri_tri(t, tb[i])
            segs << s if s
          end
          if segs.size >= limit
            cut = true
            break
          end
        end
        [segs, cut]
      end

      # ---------- điểm có nằm trong khối không (tia thẳng đứng, chẵn lẻ) ----------
      # Một "vỏ" = các tam giác của một mảng mặt liền nhau; nhiều vỏ chồng nhau thì kiểm từng vỏ rồi hợp lại.
      def self.shell(tris)
        mn, mx = bbox(tris)
        ext = [mx[0] - mn[0], mx[1] - mn[1]].max
        s = [ext / 64.0, 1e-3].max
        cells = {}
        tris.each do |a, b, c|
          det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
          next if det.abs < 1e-12 # tam giác thẳng đứng: tia thẳng đứng không cắt
          rec = [a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2], det]
          x0 = ([a[0], b[0], c[0]].min / s).floor
          x1 = ([a[0], b[0], c[0]].max / s).floor
          y0 = ([a[1], b[1], c[1]].min / s).floor
          y1 = ([a[1], b[1], c[1]].max / s).floor
          (x0..x1).each { |x| (y0..y1).each { |y| (cells[[x, y]] ||= []) << rec } }
        end
        { bb: [mn, mx], s: s, cells: cells }
      end

      def self.inside?(pt, sh)
        mn, mx = sh[:bb]
        return false if pt[0] < mn[0] - EPS || pt[0] > mx[0] + EPS || pt[1] < mn[1] - EPS || pt[1] > mx[1] + EPS ||
                        pt[2] < mn[2] - EPS || pt[2] > mx[2] + EPS
        votes = 0
        JIT.each do |jx, jy|
          px = pt[0] + jx
          py = pt[1] + jy
          cell = sh[:cells][[(px / sh[:s]).floor, (py / sh[:s]).floor]]
          next unless cell
          n = 0
          cell.each do |r|
            det = r[9]
            l1 = ((r[4] - r[7]) * (px - r[6]) + (r[6] - r[3]) * (py - r[7])) / det
            l2 = ((r[7] - r[1]) * (px - r[6]) + (r[0] - r[6]) * (py - r[7])) / det
            l3 = 1.0 - l1 - l2
            next if l1 < 0 || l2 < 0 || l3 < 0
            n += 1 if l1 * r[2] + l2 * r[5] + l3 * r[8] > pt[2] + 1e-9
          end
          votes += 1 if n.odd?
        end
        votes >= 2
      end

      def self.inside_any?(pt, shells)
        shells.any? { |s| inside?(pt, s) }
      end
    end
  end
end
