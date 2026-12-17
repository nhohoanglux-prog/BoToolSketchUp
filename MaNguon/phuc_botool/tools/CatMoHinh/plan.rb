# encoding: UTF-8
# Phần Ruby thuần (không gọi SketchUp) của tool Cắt mô hình: tính đường cắt, các nửa mặt phẳng, phần nào bị cắt.
# Toạ độ là mảng [x, y] (inch, nhìn từ trên xuống). Thử riêng bằng Ruby thường.
module PhucBoTool
  module CatMoHinh
    module Plan
      def self.unit(dx, dy)
        l = Math.sqrt(dx * dx + dy * dy)
        l < 1e-9 ? nil : [dx / l, dy / l]
      end

      # kéo dài hai đầu đường vẽ theo hướng đoạn đầu/đoạn cuối thêm d (để cắt hết mô hình)
      def self.extend_line(pts, d)
        u0 = unit(pts[0][0] - pts[1][0], pts[0][1] - pts[1][1])
        u1 = unit(pts[-1][0] - pts[-2][0], pts[-1][1] - pts[-2][1])
        return nil unless u0 && u1
        [[pts[0][0] + u0[0] * d, pts[0][1] + u0[1] * d]] + pts + [[pts[-1][0] + u1[0] * d, pts[-1][1] + u1[1] * d]]
      end

      # đa giác khép kín nằm một phía của đường ext (side +1 = bên trái khi đi theo chiều vẽ, -1 = bên phải)
      def self.side_polygon(ext, side, d)
        a = unit(ext[1][0] - ext[0][0], ext[1][1] - ext[0][1])
        b = unit(ext[-1][0] - ext[-2][0], ext[-1][1] - ext[-2][1])
        na = [-a[1] * side, a[0] * side]
        nb = [-b[1] * side, b[0] * side]
        ext + [[ext[-1][0] + nb[0] * d, ext[-1][1] + nb[1] * d], [ext[0][0] + na[0] * d, ext[0][1] + na[1] * d]]
      end

      def self.inside?(pt, poly)
        x, y = pt
        c = false
        j = poly.size - 1
        poly.each_index do |i|
          xi, yi = poly[i]
          xj, yj = poly[j]
          if (yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi
            c = !c
          end
          j = i
        end
        c
      end

      def self.dist_seg(pt, a, b)
        dx = b[0] - a[0]
        dy = b[1] - a[1]
        l2 = dx * dx + dy * dy
        t = l2 < 1e-12 ? 0.0 : [[((pt[0] - a[0]) * dx + (pt[1] - a[1]) * dy) / l2, 0.0].max, 1.0].min
        Math.sqrt((pt[0] - a[0] - t * dx)**2 + (pt[1] - a[1] - t * dy)**2)
      end

      def self.dist_line(pt, pts)
        (0...pts.size - 1).map { |i| dist_seg(pt, pts[i], pts[i + 1]) }.min
      end

      # từ các đường người dùng vẽ -> danh sách phát cắt theo thứ tự vẽ
      def self.cuts(lines, reach)
        lines.map do |pts|
          ext = extend_line(pts, reach)
          next nil unless ext
          probes = (0...pts.size - 1).map { |i| [(pts[i][0] + pts[i + 1][0]) / 2.0, (pts[i][1] + pts[i + 1][1]) / 2.0] }
          { pts: pts, ext: ext, left: side_polygon(ext, 1, reach), right: side_polygon(ext, -1, reach), probes: probes }
        end.compact
      end

      def self.in_piece?(pt, cons)
        cons.all? { |poly| inside?(pt, poly) }
      end

      # phát cắt này rơi vào phần có ràng buộc cons không (đoạn vẽ nằm trong phần đó)
      def self.hits?(cut, cons)
        cut[:probes].any? { |p| in_piece?(p, cons) }
      end

      # mô phỏng: trả về danh sách ràng buộc của từng phần cuối cùng
      def self.simulate(cuts)
        pieces = [[]]
        cuts.each do |c|
          nxt = []
          pieces.each do |cons|
            if hits?(c, cons)
              nxt << cons + [c[:left]]
              nxt << cons + [c[:right]]
            else
              nxt << cons
            end
          end
          pieces = nxt
        end
        pieces
      end
    end
  end
end
