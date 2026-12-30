# encoding: UTF-8
# Phần tính thuần Ruby của "Ghi kích thước mái". Toạ độ mm: [x, y, z].
# shortcut: chỉ nhận tường vuông theo trục đỏ/xanh lá; hộp xoay xiên thì bỏ qua.
module PhucBoTool
  module KichThuocMai
    module Core
      # pháp tuyến (Newell) của đa giác
      def self.normal(pts)
        n = [0.0, 0.0, 0.0]
        pts.each_with_index do |a, i|
          b = pts[(i + 1) % pts.size]
          3.times { |k| u = (k + 1) % 3; v = (k + 2) % 3; n[k] += (a[u] - b[u]) * (a[v] + b[v]) }
        end
        len = Math.sqrt(n.sum { |c| c * c })
        len.zero? ? n : n.map { |c| c / len }
      end

      def self.range(pts, k)
        pts.map { |p| p[k] }.minmax
      end

      # mặt đứng vuông góc trục x hoặc y => tường
      def self.wall(pts)
        n = normal(pts)
        ax = [0, 1].find { |k| n[k].abs > 0.999 }
        return nil unless ax
        o = 1 - ax
        lo, hi = range(pts, o)
        zmin, zmax = range(pts, 2)
        { axis: ax, coord: pts.sum { |p| p[ax] } / pts.size, min: lo, max: hi, zmin: zmin, zmax: zmax }
      end

      # các mặt dốc/bằng của một nhóm, nếu nhóm đó là tấm mái (không có mặt đứng cao)
      def self.roof_polys(polys)
        tilted = []
        polys.each do |p|
          z = normal(p)[2].abs
          if z > 0.2 then tilted << p
          else
            lo, hi = range(p, 2)
            return nil if hi - lo > 5.0
          end
        end
        tilted.any? { |p| normal(p)[2].abs < 0.999 } ? tilted : nil
      end

      # tách các mặt thành từng "mái": cụm mặt dính cạnh nhau. Trả danh sách nhóm số thứ tự.
      def self.components(polys)
        groups = []
        polys.each_with_index do |p, i|
          hit, rest = groups.partition do |g|
            g.any? { |j| p.count { |v| polys[j].any? { |w| dist(v, w) < 0.3 } } >= 2 }
          end
          groups = rest << (hit.flatten(1) << i)
        end
        groups
      end

      def self.nearest_wall(walls, ax, edge, side, lo, hi, ztop)
        ok = walls.select do |w|
          gap = (w[:coord] - edge) * side # side: -1 mép dưới, +1 mép trên
          w[:axis] == ax && gap >= -0.6 && gap <= 3.0 && w[:zmax] >= ztop - 15 && # đỉnh chóp được nhô cao hơn tường một chút
            [w[:max], hi].min - [w[:min], lo].max >= (hi - lo) * 0.5
        end
        ok.min_by { |w| (w[:coord] - edge).abs }
      end

      # hai tường bên song song ôm hai mép mái; trả nil nếu không phải hộp mô hình
      def self.limits
        { wide: 80.0..120.0, long: 100.0..200.0, deep: 30.0..80.0 } # cỡ hộp mô hình; ngoài khoảng là chi tiết công trình
      end

      # mặt ngoài của tường (tường có bề dày): mặt song song xa nhất trong 3 mm
      def self.outer(walls, ax, coord, side, lo, hi)
        near = walls.select do |w|
          gap = (w[:coord] - coord) * side
          w[:axis] == ax && gap >= 0 && gap <= 3.0 && [w[:max], hi].min - [w[:min], lo].max > 0
        end
        near.map { |w| w[:coord] }.max_by { |v| (v - coord) * side } || coord
      end

      def self.sides(pts, walls)
        ztop = range(pts, 2)[1]
        [1, 0].each do |ax|
          o = 1 - ax
          lo, hi = range(pts, ax)
          a, b = range(pts, o)
          next unless (hi - lo).between?(30.0, 400.0) && (b - a).between?(15.0, 600.0)
          w0 = nearest_wall(walls, ax, lo, -1, a, b, ztop)
          w1 = nearest_wall(walls, ax, hi, 1, a, b, ztop)
          next unless w0 && w1
          box = { ax: ax, s0: w0[:coord], s1: w1[:coord], top: [w0[:zmax], w1[:zmax]].max,
                  zmin: [w0[:zmin], w1[:zmin]].min, a: [w0[:min], w1[:min], a].min, b: [w0[:max], w1[:max], b].max }
          next unless limits[:wide].cover?(box[:s1] - box[:s0]) && limits[:long].cover?(box[:b] - box[:a]) &&
                      limits[:deep].cover?(box[:top] - box[:zmin])
          box[:e0] = outer(walls, ax, box[:s0], -1, a, b)
          box[:e1] = outer(walls, ax, box[:s1], 1, a, b)
          return box
        end
        nil
      end

      # tường sau: đầu có tường; nếu cả hai hoặc không đầu nào có thì lấy đầu mái cao hơn
      def self.back(box, pts, walls)
        o = 1 - box[:ax]
        a, b = range(pts, o)
        ztop = range(pts, 2)[1]
        found = [[a, -1], [b, 1]].map { |edge, side| nearest_wall(walls, o, edge, side, box[:s0], box[:s1], ztop - 30) }
        high = [a, b].map { |edge| z = pts.select { |p| (p[o] - edge).abs < 1.0 }.map { |p| p[2] }; z.sum / z.size }
        i = found.compact.size == 1 ? found.index { |w| w } : (high[0] > high[1] ? 0 : 1)
        found[i] ? found[i][:coord] : [a, b][i]
      end

      def self.overlap?(a, b)
        (0..1).all? do |k|
          p = range(a, k)
          q = range(b, k)
          [p[1], q[1]].min - [p[0], q[0]].max > 0.5
        end && (range(a, 2)[0] - range(b, 2)[1]) < 60 && (range(b, 2)[0] - range(a, 2)[1]) < 60
      end

      # roofs: danh sách điểm của từng tấm => danh sách hộp. Chóp nhỏ không chạm tường đi theo mái nằm dưới.
      def self.boxes(roofs, walls)
        clusters = []
        roofs.each do |pts|
          hit, rest = clusters.partition { |c| c.any? { |q| overlap?(pts, q) } }
          clusters = rest << hit.flatten(1).push(pts)
        end
        groups = {}
        clusters.each do |c|
          pts = c.flatten(1)
          s = sides(pts, walls)
          next unless s
          key = [s[:ax], s[:s0].round, s[:s1].round, s[:top].round]
          # cùng tường nhưng nằm cách nhau dọc theo hộp thì là hai hộp khác nhau
          mid = range(pts, 1 - s[:ax]).sum / 2.0
          list = (groups[key] ||= [])
          g = list.find { |x| mid.between?(x[:a] - 2, x[:b] + 2) }
          list << (g = s.merge(pts: [])) unless g
          g[:pts] += pts
          g[:a] = [g[:a], s[:a]].min
          g[:b] = [g[:b], s[:b]].max
        end
        groups.values.flatten(1).map { |g| g.merge(back: back(g, g[:pts], walls)) }
      end

      # vùng bao của hộp: [[x0, x1], [y0, y1], [z0, z1]]
      def self.region(box)
        r = [nil, nil, [box[:zmin] - 15, box[:top] + 25]]
        r[box[:ax]] = [box[:s0] - 8, box[:s1] + 8]
        r[1 - box[:ax]] = [box[:a] - 8, box[:b] + 8]
        r
      end

      # một vật (bao [[x0,x1],...]) có thuộc hộp không
      def self.inside?(bb, reg)
        (0..2).all? do |k|
          c = (bb[k][0] + bb[k][1]) / 2.0
          c >= reg[k][0] && c <= reg[k][1] && bb[k][1] - bb[k][0] <= (reg[k][1] - reg[k][0]) + 40
        end
      end

      def self.hit?(a, b)
        (0..2).all? { |k| a[k][0] < b[k][1] && b[k][0] < a[k][1] }
      end

      # chỗ trống kế bên để đặt bản copy
      def self.spot(reg, others)
        size = [0, 1].map { |k| reg[k][1] - reg[k][0] + 40 }
        (1..6).each do |n|
          [[1, 0], [-1, 0], [0, 1], [0, -1]].each do |dx, dy|
            v = [dx * size[0] * n, dy * size[1] * n, 0.0]
            moved = (0..2).map { |k| [reg[k][0] + v[k], reg[k][1] + v[k]] }
            return v if others.none? { |o| hit?(moved, o) }
          end
        end
        [size[0] * 7, 0.0, 0.0]
      end

      def self.set(p, i, v)
        q = p.dup
        q[i] = v
        q
      end

      def self.dist(a, b)
        Math.sqrt((0..2).sum { |k| (a[k] - b[k])**2 })
      end

      # roofs: các tấm mái (mỗi tấm là danh sách đa giác), xếp từ trên xuống.
      # => [[điểm đầu, điểm cuối, độ lệch [dx,dy,dz], số thứ tự mái (-1 = đế)], ...]
      def self.dims(box, roofs)
        ax = box[:ax]
        o = 1 - ax
        unit = ->(k, v) { set([0.0, 0.0, 0.0], k, v) }
        tiny = 0.001
        level = Hash.new(0) # xếp tầng cho số ngang, riêng từng tường
        seen = []
        out = []
        roofs.each_with_index do |polys, i|
          verts = []
          polys.flatten(1).each { |p| verts << p unless verts.any? { |v| dist(v, p) < 1.2 } }
          walls = [box[:s0], box[:s1]].map { |w| [w, verts.select { |p| (p[ax] - w).abs < 2.0 }] }
          walls.each do |w, pts|
            used = []
            pts.sort_by { |p| [(p[o] - box[:back]).abs, -p[2]] }.each do |p|
              next if used.any? { |u| (u - p[o]).abs < 4 }
              used << p[o]
              q = set(set(p, ax, w), 2, box[:top])
              if (p[o] - box[:back]).abs > 1
                out << [set(q, o, box[:back]), q, unit.call(2, 4.0 + 5 * level[w]), i]
                level[w] += 1
              end
              out << [q, set(p, ax, w), unit.call(ax, tiny), i] if box[:top] - p[2] > 1
            end
          end
          # đỉnh chóp / góc không chạm tường
          free = verts - walls.flat_map { |_, pts| pts }
          high = range(verts, 2)[1]
          apex = free.select { |p| p[2] > high - 0.5 }
          apex += free.sort_by { |p| -(p[o] - box[:back]).abs }.first(2) if walls.all? { |_, pts| pts.empty? }
          apex.uniq.first(3).each_with_index do |p, j|
            q = set(p, 2, box[:top])
            out << [set(q, o, box[:back]), q, unit.call(2, 3.0 + 4 * j), i] if (p[o] - box[:back]).abs > 1
            out << [set(q, ax, box[:s0]), q, unit.call(2, 3.0 + 4 * j), i] if p[ax] - box[:s0] > 1.5
            out << [q, p, unit.call(ax, tiny), i] if box[:top] - p[2] > 1
          end
          # chiều dài thật của cạnh tấm (để cắt)
          polys.each do |poly|
            poly.each_with_index do |a, k|
              b = poly[(k + 1) % poly.size]
              len = dist(a, b)
              next if len < 15
              next if seen.any? { |s, t, l| (l - len).abs < 0.6 || [dist(s, a) + dist(t, b), dist(s, b) + dist(t, a)].min < 2.5 }
              seen << [a, b, len]
              d = [b[1] - a[1], a[0] - b[0]]
              n = Math.sqrt(d[0]**2 + d[1]**2)
              off = n < 1e-6 ? unit.call(ax, 2.0) : [d[0] / n * 2, d[1] / n * 2, 0.0]
              out << [a, b, off, i]
            end
          end
        end
        # đế: dài và rộng lọt lòng
        w = set(set([0.0, 0.0, box[:zmin]], ax, box[:e0] || box[:s0]), o, box[:a])
        out << [w, set(w, o, box[:b]), unit.call(ax, -6.0), -1]
        out << [w, set(w, ax, box[:e1] || box[:s1]), unit.call(o, box[:back] > box[:a] + 1 ? -6.0 : 6.0), -1]
        spread(out.reject { |a, b, _, _| dist(a, b) < 1 }.uniq { |a, b, _, _| [a, b].map { |p| p.map(&:round) }.sort }, ax)
      end

      # tách chữ đè nhau: số dọc sát nhau trên cùng tường thì đẩy chữ ra ngoài mũi tên;
      # cạnh gần trùng (dài lệch < 2 mm, giữa cách < 6 mm) thì dời đường sau thêm 6 mm.
      def self.spread(list, ax)
        o = 1 - ax
        vertical = []
        edges = []
        list.map do |a, b, off, i|
          text = nil
          mid = (0..2).map { |k| (a[k] + b[k]) / 2.0 }
          if (a[0] - b[0]).abs < 0.01 && (a[1] - b[1]).abs < 0.01
            near = vertical.count { |m| (m[ax] - mid[ax]).abs < 1 && (m[o] - mid[o]).abs < 4 }
            vertical << mid
            text = [nil, :end, :start][near % 3]
          elsif off.map(&:abs).max > 1.5 && off[2].abs < 0.5 && i >= 0
            len = dist(a, b)
            n = edges.count { |m, l| dist(m, mid) < 3 || ((l - len).abs < 2 && dist(m, mid) < 6) }
            edges << [mid, len]
            off = off.map { |v| v * (1 + 2.5 * n) }
          end
          [a, b, off, i, text]
        end
      end

      def self.done?(box, dim_points)
        o = 1 - box[:ax]
        dim_points.any? do |p|
          p[box[:ax]].between?(box[:s0] - 2, box[:s1] + 2) && p[o].between?(box[:a] - 2, box[:b] + 2) &&
            p[2].between?(box[:zmin] - 2, box[:top] + 30)
        end
      end
    end
  end
end
