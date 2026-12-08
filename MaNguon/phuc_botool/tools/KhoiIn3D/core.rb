# encoding: UTF-8
# Lõi dựng khối đặc để in 3D: Ruby thuần (không gọi SketchUp) nên thử được ngoài SketchUp.
# Cách làm: chia không gian thành ô vuông (voxel). Mỗi hàng ô theo trục X là MỘT số nguyên (mỗi bit = 1 ô),
# grid[z * ny + y]. Nhờ vậy dày/mỏng/lấp đầy chỉ là phép OR, AND, dịch bit nên chạy nhanh.
module PhucBoTool
  module KhoiIn3D
    class Grid
      attr_reader :nx, :ny, :nz, :v

      def initialize(nx, ny, nz, v = nil)
        @nx = nx
        @ny = ny
        @nz = nz
        @full = (1 << nx) - 1
        @v = v || Array.new(ny * nz, 0)
      end

      def like(v)
        Grid.new(@nx, @ny, @nz, v)
      end

      def set(x, y, z)
        @v[z * @ny + y] |= (1 << x)
      end

      def get(x, y, z)
        return false if x < 0 || y < 0 || z < 0 || x >= @nx || y >= @ny || z >= @nz
        @v[z * @ny + y][x] == 1
      end

      def count
        @v.sum { |a| a.to_s(2).count('1') }
      end

      def or(o)
        like(@v.each_with_index.map { |a, i| a | o.v[i] })
      end

      def and(o)
        like(@v.each_with_index.map { |a, i| a & o.v[i] })
      end

      def minus(o)
        like(@v.each_with_index.map { |a, i| a & (@full ^ o.v[i]) })
      end

      # gộp (dilate: any) hoặc co (erode) theo một trục với cửa sổ lệch [lo..hi]
      # border: giá trị coi như nằm ngoài lưới khi co
      def morph(axis, lo, hi, any, border = 0)
        out = Array.new(@v.size, 0)
        edge = border == 1 ? @full : 0
        if axis == 0
          @v.each_with_index do |a, i|
            r = any ? 0 : @full
            (lo..hi).each do |d|
              s = d >= 0 ? (a >> d) : ((a << -d) & @full)
              if !any && border == 1
                s |= d >= 0 ? (@full ^ (@full >> d)) : ((1 << -d) - 1)
              end
              any ? (r |= s) : (r &= s)
            end
            out[i] = r
          end
        else
          len = axis == 1 ? @ny : @nz
          step = axis == 1 ? 1 : @ny
          @v.size.times do |i|
            p = axis == 1 ? i % @ny : i / @ny
            r = any ? 0 : @full
            (lo..hi).each do |d|
              q = p + d
              s = q < 0 || q >= len ? (any ? 0 : edge) : @v[i + d * step]
              any ? (r |= s) : (r &= s)
            end
            out[i] = r
          end
        end
        like(out)
      end

      def dilate(r)
        [0, 1, 2].reduce(self) { |g, ax| g.morph(ax, -r, r, true) }
      end

      # mặt đất (dưới z = 0) coi là đặc để đáy không bị co lên
      def erode(r)
        g = morph(0, -r, r, false).morph(1, -r, r, false)
        out = Array.new(@v.size, 0)
        g.v.size.times do |i|
          z = i / @ny
          a = @full
          (-r..r).each do |d|
            q = z + d
            a &= q < 0 ? @full : (q >= @nz ? 0 : g.v[i + d * @ny])
          end
          out[i] = a
        end
        like(out)
      end

      # chỉ giữ phần chứa được đoạn dài k ô theo một trục
      def open_line(axis, k)
        morph(axis, 0, k - 1, false).morph(axis, -(k - 1), 0, true)
      end

      # chỉ giữ phần chứa được khối vuông k ô
      def open_box(k)
        g = [0, 1, 2].reduce(self) { |a, ax| a.morph(ax, 0, k - 1, false, 0) }
        [0, 1, 2].reduce(g) { |a, ax| a.morph(ax, -(k - 1), 0, true) }
      end

      # lấp khe hở dài tối đa gap ô theo một trục
      def close_line(axis, gap)
        morph(axis, 0, gap, true).morph(axis, -gap, 0, false, 0).or(self)
      end

      def spread(seed, free)
        up = seed & free
        up |= ((free + up) ^ free) & free
        down = up
        pro = free
        s = 1
        while s < @nx
          down |= pro & (down >> s)
          pro &= pro >> s
          s <<= 1
        end
        down
      end

      # vùng "ngoài trời": loang từ 4 bên và từ trên xuống, không loang từ mặt đất
      def outside
        free = @v.map { |a| @full ^ a }
        out = Array.new(@v.size, 0)
        ends = 1 | (1 << (@nx - 1))
        @v.size.times do |i|
          y = i % @ny
          z = i / @ny
          seed = y == 0 || y == @ny - 1 || z == @nz - 1 ? free[i] : ends & free[i]
          out[i] = spread(seed, free[i])
        end
        order = (0...@v.size).to_a
        loop do
          changed = false
          [order.reverse, order].each do |list|
            list.each do |i|
              y = i % @ny
              z = i / @ny
              s = out[i]
              s |= out[i - 1] if y > 0
              s |= out[i + 1] if y < @ny - 1
              s |= out[i - @ny] if z > 0
              s |= out[i + @ny] if z < @nz - 1
              s &= free[i]
              next if s == out[i]
              n = spread(s, free[i])
              next if n == out[i]
              out[i] = n
              changed = true
            end
          end
          break unless changed
        end
        like(out)
      end

      def invert
        like(@v.map { |a| @full ^ a })
      end

      # lấp các ô chỉ chạm nhau theo cạnh chéo (gây lỗi non-manifold khi in)
      def fix_diagonals
        loop do
          changed = false
          @nz.times do |z|
            @ny.times do |y|
              i = z * @ny + y
              [(y + 1 < @ny ? i + 1 : nil), (z + 1 < @nz ? i + @ny : nil)].each do |j|
                next unless j
                a = @v[i]
                b = @v[j]
                d1 = a & (b >> 1) & ~(a >> 1) & ~b
                d2 = (a >> 1) & b & ~a & ~(b >> 1)
                next if d1 == 0 && d2 == 0
                m = d1 | d2
                @v[i] |= m | (m << 1)
                @v[j] |= m | (m << 1)
                changed = true
              end
              next unless y + 1 < @ny && z + 1 < @nz
              [[i, i + @ny + 1, i + 1, i + @ny], [i + 1, i + @ny, i, i + @ny + 1]].each do |p, q, r, s|
                m = @v[p] & @v[q] & ~@v[r] & ~@v[s]
                next if m == 0
                @v[r] |= m
                @v[s] |= m
                changed = true
              end
            end
          end
          break unless changed
        end
        self
      end
    end

    # tris: mảng tam giác [[x,y,z],[x,y,z],[x,y,z]] đã đổi sang MM KHI IN. Trả về [grid, gốc]
    def self.voxelize(tris, pitch, pad)
      mn = [1e18] * 3
      mx = [-1e18] * 3
      tris.each do |t|
        t.each do |p|
          3.times do |k|
            mn[k] = p[k] if p[k] < mn[k]
            mx[k] = p[k] if p[k] > mx[k]
          end
        end
      end
      org = [mn[0] - pad * pitch, mn[1] - pad * pitch, mn[2]]
      n = [0, 1, 2].map { |k| ((mx[k] - org[k]) / pitch - 1e-6).floor + 1 + pad }
      n.map! { |a| [a, 1].max }
      raise ArgumentError, 'Vùng chọn quá lớn so với tỷ lệ này. Chọn một dãy mỗi lần.' if n[0] * n[1] * n[2] > 80_000_000
      g = Grid.new(*n)
      tris.each { |a, b, c| raster(g, a, b, c, org, pitch) }
      [g, org]
    end

    def self.raster(g, a, b, c, org, pitch)
      len = [Math.sqrt((0..2).sum { |k| (a[k] - b[k])**2 }), Math.sqrt((0..2).sum { |k| (a[k] - c[k])**2 }),
             Math.sqrt((0..2).sum { |k| (b[k] - c[k])**2 })].max
      s = [(len / (pitch * 0.6)).ceil, 1].max
      lim = [g.nx - 1, g.ny - 1, g.nz - 1]
      (0..s).each do |i|
        (0..(s - i)).each do |j|
          u = i.to_f / s
          w = j.to_f / s
          c3 = (0..2).map do |k|
            q = a[k] + (b[k] - a[k]) * u + (c[k] - a[k]) * w
            # dịch vào trong một chút để mặt nằm đúng ranh ô không nhảy qua lại do sai số
            n = ((q - org[k]) / pitch - 1e-4).floor
            n < 0 ? 0 : (n > lim[k] ? lim[k] : n)
          end
          g.set(*c3)
        end
      end
    end

    # xoay cho tường thẳng theo lưới, cạnh dài của dãy nằm theo X (khe giữa hai hàng nằm theo Y)
    def self.align(tris)
      align_angle(tris)[0]
    end

    # trả [tam giác đã xoay, góc đã xoay (độ)] để đặt bản xem trước đúng hướng cũ
    def self.align_angle(tris)
      bins = Array.new(180, 0.0)
      sums = Array.new(180, 0.0)
      tris.each do |a, b, c|
        u = (0..2).map { |k| b[k] - a[k] }
        w = (0..2).map { |k| c[k] - a[k] }
        n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
        area = Math.sqrt(n.sum { |x| x * x })
        next if area <= 0 || (n[2] / area).abs > 0.2
        deg = (Math.atan2(n[1], n[0]) * 180 / Math::PI) % 90
        i = (deg * 2).floor % 180
        bins[i] += area
        sums[i] += area * deg
      end
      top = (0...180).max_by { |i| bins[i] }
      ang = bins[top] > 0 ? sums[top] / bins[top] : 0.0
      out = rotate(tris, -ang)
      xs = out.flat_map { |t| t.map { |p| p[0] } }.minmax
      ys = out.flat_map { |t| t.map { |p| p[1] } }.minmax
      turn = ys[1] - ys[0] > xs[1] - xs[0] ? 90 : 0
      out = rotate(out, 90) if turn == 90
      [out, turn - ang]
    end

    def self.rotate(tris, deg)
      r = deg * Math::PI / 180
      c = Math.cos(r)
      s = Math.sin(r)
      tris.map { |t| t.map { |x, y, z| [x * c - y * s, x * s + y * c, z] } }
    end

    # surf: ô bề mặt. min/seal/gap tính bằng mm khi in.
    def self.solidify(surf, pitch, min, seal, gap)
      k = [(min / pitch).round, 1].max
      r = (seal / pitch / 2.0).ceil
      # 1) bịt lỗ cửa, rãnh hẹp rồi đổ đặc mọi thứ kín bên trong
      solid = surf.dilate(r).outside.invert.erode(r).or(surf)
      # 2) dính hai hàng nhà: chỉ lấp khe ở phần giữa bề sâu (trục Y)
      if gap > 0
        filled = solid.close_line(1, (gap / pitch).round).minus(solid)
        lo = (solid.ny * 0.3).floor
        hi = (solid.ny * 0.7).ceil
        filled.v.each_index { |i| y = i % solid.ny; filled.v[i] = 0 if y < lo || y > hi }
        solid = solid.or(filled)
      end
      # 3) phần mỏng hơn nét tối thiểu: dài thì làm dày, vụn thì bỏ
      body = solid.open_box(k)
      thin = solid.minus(body)
      long = thin.open_line(0, k).or(thin.open_line(1, k)).or(thin.open_line(2, k))
      thick = long.dilate(k / 2)
      body.or(thick).fix_diagonals
    end

    # ---------- lưới tam giác kín ----------
    # gom các mặt ô cùng mặt phẳng thành hình chữ nhật: [trục, hướng, lớp, u0, u1, v0, v1]
    def self.rects(g)
      out = []
      dims = [g.nx, g.ny, g.nz]
      [0, 1, 2].each do |ax|
        ua, va = [[1, 2], [2, 0], [0, 1]][ax]
        [-1, 1].each do |dir|
          planes = Hash.new { |h, key| h[key] = Hash.new(0) }
          g.v.each_with_index do |a, i|
            next if a == 0
            y = i % g.ny
            z = i / g.ny
            nb = case ax
                 when 0 then dir > 0 ? a >> 1 : a << 1
                 when 1 then q = y + dir
                             q < 0 || q >= g.ny ? 0 : g.v[i + dir]
                 else q = z + dir
                      q < 0 || q >= g.nz ? 0 : g.v[i + dir * g.ny]
                 end
            m = a & ~nb
            while m > 0
              low = m & -m
              x = low.bit_length - 1
              m ^= low
              c = [x, y, z]
              planes[c[ax]][c[va]] |= (1 << c[ua])
            end
          end
          planes.each do |layer, rows|
            (0...dims[va]).each do |v|
              while (m = rows.fetch(v, 0)) > 0
                u0 = (m & -m).bit_length - 1
                t = m >> u0
                w = (~t & (t + 1)).bit_length - 1
                mask = ((1 << w) - 1) << u0
                v1 = v + 1
                v1 += 1 while rows.fetch(v1, 0) & mask == mask
                (v...v1).each { |q| rows[q] = rows[q] & ~mask }
                out << [ax, dir, layer + (dir > 0 ? 1 : 0), u0, u0 + w, v, v1]
              end
            end
          end
        end
      end
      out
    end

    # mỗi hình chữ nhật thành một đa giác, thêm đủ điểm của hàng xóm (không hở lưới). Toạ độ theo ô.
    def self.rings(g)
      list = rects(g)
      verts = {}
      corners = list.map do |ax, dir, d, u0, u1, v0, v1|
        ua, va = [[1, 2], [2, 0], [0, 1]][ax]
        cs = [[u0, v0], [u1, v0], [u1, v1], [u0, v1]].map do |u, v|
          p = [0, 0, 0]
          p[ax] = d
          p[ua] = u
          p[va] = v
          verts[p] = true
          p
        end
        dir > 0 ? cs : cs.reverse
      end
      corners.map do |cs|
        ring = []
        4.times do |i|
          a = cs[i]
          b = cs[(i + 1) % 4]
          k = (0..2).find { |q| a[q] != b[q] }
          s = b[k] > a[k] ? 1 : -1
          ring << a
          t = a[k] + s
          while t != b[k]
            p = a.dup
            p[k] = t
            ring << p if verts[p]
            t += s
          end
        end
        ring
      end
    end

    def self.fan(rings)
      tris = []
      rings.each do |ring|
        if ring.size == 4
          tris << [ring[0], ring[1], ring[2]] << [ring[0], ring[2], ring[3]]
        else
          mn, mx = ring.transpose.map(&:minmax).transpose
          c = (0..2).map { |q| (mn[q] + mx[q]) / 2.0 }
          ring.each_index { |i| tris << [c, ring[i], ring[(i + 1) % ring.size]] }
        end
      end
      tris
    end

    def self.triangles(g)
      fan(rings(g))
    end

    def self.write_stl(path, tris, pitch)
      File.open(path, 'wb') do |f|
        f.write(['KhoiIn3D mm'].pack('a80'))
        f.write([tris.size].pack('V'))
        tris.each do |a, b, c|
          u = (0..2).map { |k| b[k] - a[k] }
          w = (0..2).map { |k| c[k] - a[k] }
          n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
          l = Math.sqrt(n.sum { |x| x * x })
          n = n.map { |x| l > 0 ? x / l : 0.0 }
          f.write((n + [a, b, c].flat_map { |p| p.map { |q| q * pitch } }).pack('e12') + "\0\0".b)
        end
      end
    end
  end
end
