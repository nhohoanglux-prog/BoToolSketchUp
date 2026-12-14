# encoding: UTF-8
# Phần tính toán thuần Ruby (không gọi SketchUp) để kiểm được ngoài máy.
module PhucBoTool
  module DungBoiCanh
    module Core
      module_function

      # Link Google Maps đầy đủ hoặc "10.7769, 106.7009" -> [lat, lon]; không đọc được thì nil
      def parse_location(text)
        t = text.to_s.strip
        m = t.match(/!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)/) ||
            t.match(/@(-?\d+\.\d+),(-?\d+\.\d+)/) ||
            t.match(/[?&](?:q|query|ll)=(-?\d+\.\d+)(?:,|%2C)\s*(-?\d+\.\d+)/) ||
            t.match(/\A(-?\d+(?:\.\d+)?)\s*[,; ]\s*(-?\d+(?:\.\d+)?)\z/)
        return nil unless m
        lat, lon = m[1].to_f, m[2].to_f
        lat.abs <= 85 && lon.abs <= 180 ? [lat, lon] : nil
      end

      # khung toạ độ mét quanh tâm: x = đông, y = bắc
      def frame(lat, lon, w, h)
        kx = 111_320.0 * Math.cos(lat * Math::PI / 180)
        ky = 111_132.0
        { lat: lat, lon: lon, kx: kx, ky: ky, hw: w / 2.0, hh: h / 2.0,
          s: lat - h / 2.0 / ky, n: lat + h / 2.0 / ky, w: lon - w / 2.0 / kx, e: lon + w / 2.0 / kx }
      end

      def xy(f, lat, lon)
        [(lon - f[:lon]) * f[:kx], (lat - f[:lat]) * f[:ky]]
      end

      # lưới điểm lấy cao độ, hàng từ nam lên bắc
      def grid_spec(f)
        step = [[f[:hw], f[:hh]].max * 2 / 40.0, 15.0].max
        nx = (f[:hw] * 2 / step).ceil + 1
        ny = (f[:hh] * 2 / step).ceil + 1
        dx = f[:hw] * 2 / (nx - 1)
        dy = f[:hh] * 2 / (ny - 1)
        pts = []
        ny.times { |j| nx.times { |i| pts << [f[:lat] + (-f[:hh] + j * dy) / f[:ky], f[:lon] + (-f[:hw] + i * dx) / f[:kx]] } }
        { nx: nx, ny: ny, dx: dx, dy: dy, latlon: pts }
      end

      # cao độ tại (x,y), khớp đúng cách chia tam giác của lưới (đường chéo tây nam - đông bắc)
      def height_at(f, g, z, x, y)
        u = [[(x + f[:hw]) / g[:dx], 0.0].max, g[:nx] - 1.000001].min
        v = [[(y + f[:hh]) / g[:dy], 0.0].max, g[:ny] - 1.000001].min
        i, j = u.floor, v.floor
        a, b = u - i, v - j
        k = j * g[:nx] + i
        z00, z10, z01, z11 = z[k], z[k + 1], z[k + g[:nx]], z[k + g[:nx] + 1]
        a >= b ? z00 + (z10 - z00) * a + (z11 - z10) * b : z00 + (z11 - z01) * a + (z01 - z00) * b
      end

      # cao độ vệ tinh đo cả nóc nhà, ngọn cây: lọc trung vị 5x5 để bỏ gai; đất bằng thì lấy một số chung
      def smooth(g, z, flat)
        return Array.new(z.size, z.sort[z.size / 4]) if flat
        nx, ny = g[:nx], g[:ny]
        Array.new(z.size) do |k|
          j, i = k.divmod(nx)
          near = []
          ([j - 2, 0].max..[j + 2, ny - 1].min).each { |b| ([i - 2, 0].max..[i + 2, nx - 1].min).each { |a| near << z[b * nx + a] } }
          near.sort[near.size / 2]
        end
      end

      def inside?(poly, x, y)
        c = false
        j = poly.size - 1
        poly.each_with_index do |(xi, yi), i|
          xj, yj = poly[j]
          c = !c if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi
          j = i
        end
        c
      end

      # cắt đa giác theo khung chữ nhật (Sutherland-Hodgman)
      def clip_poly(poly, hw, hh)
        [[0, hw, 1], [0, -hw, -1], [1, hh, 1], [1, -hh, -1]].reduce(poly) do |pts, (ax, lim, sg)|
          out = []
          pts.each_with_index do |p, i|
            q = pts[i - 1]
            pin = (p[ax] - lim) * sg <= 0
            qin = (q[ax] - lim) * sg <= 0
            if pin != qin
              t = (lim - q[ax]) / (p[ax] - q[ax]).to_f
              out << [q[0] + (p[0] - q[0]) * t, q[1] + (p[1] - q[1]) * t]
            end
            out << p if pin
          end
          out
        end
      end

      # chia nhỏ đường để bám địa hình, trả về các đoạn nằm trong khung
      def segments(line, hw, hh, step)
        out = []
        line.each_cons(2) do |a, b|
          n = [(Math.hypot(b[0] - a[0], b[1] - a[1]) / step).ceil, 1].max
          pts = (0..n).map { |i| [a[0] + (b[0] - a[0]) * i / n.to_f, a[1] + (b[1] - a[1]) * i / n.to_f] }
          pts.each_cons(2) { |p, q| out << [p, q] if [p, q].all? { |x, y| x.abs <= hw && y.abs <= hh } }
        end
        out
      end

      # ghép các đoạn "outer" của quan hệ OSM thành vòng kín (đoạn hở ở mép dữ liệu thì tự đóng)
      def stitch(ways)
        pool = ways.map(&:dup)
        rings = []
        until pool.empty?
          r = pool.shift
          loop do
            break if r.first == r.last
            i = pool.index { |w| w.first == r.last || w.last == r.last }
            break unless i
            w = pool.delete_at(i)
            w = w.reverse if w.last == r.last
            r += w[1..-1]
          end
          r.pop if r.first == r.last
          rings << r if r.size >= 3
        end
        rings
      end

      def building_height(tags)
        h = tags['height'].to_s.tr(',', '.').to_f
        return [h, false] if h > 0
        lv = tags['building:levels'].to_f
        return [lv * 3.3, false] if lv > 0
        [7.0, true]
      end

      ROAD_W = { 'motorway' => 14, 'trunk' => 12, 'primary' => 11, 'secondary' => 9, 'tertiary' => 8,
                 'residential' => 6, 'service' => 4, 'footway' => 2, 'path' => 1.5, 'cycleway' => 2.5,
                 'pedestrian' => 5, 'track' => 3, 'steps' => 2 }.freeze
      FOOT = %w[footway path cycleway pedestrian steps].freeze
      WATER_W = { 'river' => 25, 'canal' => 12, 'stream' => 3, 'drain' => 2, 'ditch' => 1.5 }.freeze

      # phân loại dữ liệu Overpass (out geom) thành toạ độ mét
      def classify(f, elements)
        r = { buildings: [], water: [], green: [], lines: [] }
        conv = ->(g) { g.to_a.compact.map { |p| xy(f, p['lat'], p['lon']) } }
        elements.each do |e|
          t = e['tags'] || {}
          rel = e['type'] == 'relation'
          rings = if rel
                    stitch(e['members'].to_a.select { |m| m['role'] == 'outer' }.map { |m| conv.call(m['geometry']) }.reject(&:empty?))
                  else
                    line = conv.call(e['geometry'])
                    line.size >= 4 && line.first == line.last ? [line[0..-2]] : []
                  end
          if t['building'] && t['building'] != 'no'
            h, guess = building_height(t)
            rings.each { |p| r[:buildings] << { id: e['id'], pts: p, h: h, guess: guess, name: t['name'] } }
          elsif t['natural'] == 'water' || t['waterway'] == 'riverbank'
            rings.each { |p| r[:water] << p }
          elsif t['landuse'] =~ /\A(grass|forest|meadow)\z/ || t['leisure'] =~ /\A(park|pitch|garden)\z/ || t['natural'] == 'wood'
            rings.each { |p| r[:green] << p }
          elsif !rel && t['highway'] && t['tunnel'] != 'yes'
            k = t['highway'].sub(/_link\z/, '')
            r[:lines] << { pts: conv.call(e['geometry']), w: ROAD_W[k] || 4, kind: FOOT.include?(k) ? :foot : :road }
          elsif !rel && t['railway'] == 'rail'
            r[:lines] << { pts: conv.call(e['geometry']), w: 3, kind: :rail }
          elsif !rel && WATER_W[t['waterway']] && t['tunnel'] != 'yes'
            r[:lines] << { pts: conv.call(e['geometry']), w: WATER_W[t['waterway']], kind: :stream }
          end
        end
        r
      end

      # Delaunay (Bowyer-Watson). Bỏ tam giác có cạnh dài hơn max_edge (vùng không có số liệu).
      # shortcut: O(n^2), giới hạn khoảng 5000 điểm; cần hơn thì chia vùng chọn.
      def delaunay(points, max_edge)
        return [] if points.size < 3
        xs, ys = points.map { |p| p[0] }, points.map { |p| p[1] }
        cx, cy = (xs.min + xs.max) / 2.0, (ys.min + ys.max) / 2.0
        d = [xs.max - xs.min, ys.max - ys.min, 1.0].max * 20
        pts = points + [[cx - d, cy - d], [cx + d, cy - d], [cx, cy + d]]
        n = points.size
        circ = lambda do |a, b, c|
          ax, ay = pts[a][0], pts[a][1]
          bx, by, qx, qy = pts[b][0] - ax, pts[b][1] - ay, pts[c][0] - ax, pts[c][1] - ay
          den = 2.0 * (bx * qy - by * qx)
          return nil if den.abs < 1e-9
          ux = (qy * (bx * bx + by * by) - by * (qx * qx + qy * qy)) / den
          uy = (bx * (qx * qx + qy * qy) - qx * (bx * bx + by * by)) / den
          [a, b, c, ax + ux, ay + uy, ux * ux + uy * uy]
        end
        tris = [circ.call(n, n + 1, n + 2)]
        (0...n).sort_by { |i| points[i][0] }.each do |i|
          px, py = pts[i][0], pts[i][1]
          bad, keep = tris.partition { |t| (px - t[3])**2 + (py - t[4])**2 <= t[5] * (1 + 1e-12) }
          edges = Hash.new(0)
          bad.each { |t| [[t[0], t[1]], [t[1], t[2]], [t[2], t[0]]].each { |e| edges[e.minmax] += 1 } }
          edges.each { |(a, b), c| next if c > 1; t = circ.call(a, b, i); keep << t if t }
          tris = keep
        end
        lim = max_edge * max_edge
        tris.map { |t| t[0, 3] }.select do |t|
          t.max < n && [[0, 1], [1, 2], [2, 0]].all? { |a, b| (points[t[a]][0] - points[t[b]][0])**2 + (points[t[a]][1] - points[t[b]][1])**2 <= lim }
        end
      end
    end
  end
end
