# encoding: UTF-8
# @name: Tô đỏ chỗ mỏng (in 3D)
# @group: In 3D
# @desc: Chọn nhà, bấm nút: chỗ tường mỏng hoặc khe hẹp dưới mức in được sẽ tô đỏ. Không sửa mô hình.
# @version: 1.0.0
# @date: 2026-12-09
# @icon: ruler
# @module: PhucBoTool::TuongMong

require 'json'
load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module TuongMong
    PREF_TM = 'PhucTuongMong' unless defined?(PREF_TM)
    MAX_TRI = 120_000 unless defined?(MAX_TRI)
    EPS = 0.04 unless defined?(EPS)   # inch, khoảng 1 mm: bỏ qua hai mặt trùng nhau

    # ---------- phần tính (Ruby thuần, điểm là [x,y,z] theo inch) ----------
    def self.sub(a, b) [a[0] - b[0], a[1] - b[1], a[2] - b[2]] end
    def self.dot(a, b) a[0] * b[0] + a[1] * b[1] + a[2] * b[2] end
    def self.cross(a, b) [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]] end

    def self.normal(t)
      n = cross(sub(t[1], t[0]), sub(t[2], t[0]))
      l = Math.sqrt(dot(n, n))
      l < 1e-9 ? nil : [n[0] / l, n[1] / l, n[2] / l]
    end

    # tia từ o theo hướng d cắt tam giác t: trả khoảng cách, không cắt thì nil
    def self.hit(o, d, t)
      e1 = sub(t[1], t[0]); e2 = sub(t[2], t[0])
      p = cross(d, e2); det = dot(e1, p)
      return nil if det.abs < 1e-9
      s = sub(o, t[0]); u = dot(s, p) / det
      return nil if u < -1e-6 || u > 1 + 1e-6
      q = cross(s, e1); v = dot(d, q) / det
      return nil if v < -1e-6 || u + v > 1 + 1e-6
      dot(e2, q) / det
    end

    class Grid
      def initialize(tris, cell)
        @cell = cell; @map = {}; @big = []
        tris.each_with_index do |t, i|
          r = range(t)
          if r.map { |a| a.size }.inject(:*) > 3000
            @big << i
          else
            r[0].each { |x| r[1].each { |y| r[2].each { |z| (@map[[x, y, z]] ||= []) << i } } }
          end
        end
      end

      def range(points)
        (0..2).map do |k|
          v = points.map { |p| p[k] }
          ((v.min / @cell).floor)..((v.max / @cell).floor)
        end
      end

      def near(a, b)
        r = range([a, b]); out = {}
        r[0].each { |x| r[1].each { |y| r[2].each { |z| (@map[[x, y, z]] || []).each { |i| out[i] = true } } } }
        @big.each { |i| out[i] = true }
        out.keys
      end
    end

    # chia tam giác lớn ra mảnh nhỏ để tô đúng chỗ
    def self.pieces(t, max_len, depth = 0, out = [])
      l = [[0, 1], [1, 2], [2, 0]].map { |a, b| d = sub(t[a], t[b]); [dot(d, d), a, b] }.max_by { |x| x[0] }
      if depth >= 7 || l[0] <= max_len * max_len
        out << t
      else
        a = t[l[1]]; b = t[l[2]]; c = t[3 - l[1] - l[2]]
        m = [(a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0, (a[2] + b[2]) / 2.0]
        pieces([a, m, c], max_len, depth + 1, out)
        pieces([m, b, c], max_len, depth + 1, out)
      end
      out
    end

    # khoảng cách nhỏ nhất (< limit) từ mảnh tam giác tới một mặt song song đối diện; nil nếu đủ dày
    def self.thin_at(piece, own, tris, normals, grid, limit)
      n = normals[own]
      best = nil
      [[0.34, 0.33, 0.33], [0.8, 0.1, 0.1], [0.1, 0.8, 0.1], [0.1, 0.1, 0.8]].each do |w|
        o = (0..2).map { |k| piece[0][k] * w[0] + piece[1][k] * w[1] + piece[2][k] * w[2] }
        [1.0, -1.0].each do |s|
          d = [n[0] * s, n[1] * s, n[2] * s]
          far = (0..2).map { |k| o[k] + d[k] * limit }
          grid.near(o, far).each do |j|
            m = normals[j]
            next if j == own || m.nil? || dot(n, m).abs < 0.9
            x = hit(o, d, tris[j])
            next unless x && x > EPS && x < limit - 0.02
            best = x if best.nil? || x < best
          end
        end
        break if best
      end
      best
    end

    # ---------- phần SketchUp ----------
    def self.collect(entities, tr, out)
      entities.each do |e|
        break if out.size > MAX_TRI
        next if e.respond_to?(:hidden?) && e.hidden?
        next if e.respond_to?(:layer) && e.layer && !e.layer.visible?
        if e.is_a?(Sketchup::Face)
          mesh = e.mesh(0)
          (1..mesh.count_polygons).each do |i|
            pts = mesh.polygon_points_at(i).map { |p| q = p.transform(tr); [q.x.to_f, q.y.to_f, q.z.to_f] }
            out << pts if pts.size == 3
          end
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          collect(e.definition.entities, tr * e.transformation, out)
        end
      end
      out
    end

    class Marker
      def initialize(tris) @tris = tris end
      def activate; Sketchup.active_model.active_view.invalidate end
      def resume(view) view.invalidate end
      def deactivate(view) view.invalidate end
      def onCancel(_reason, _view) Sketchup.active_model.select_tool(nil) end

      def getExtents
        bb = Geom::BoundingBox.new
        @tris.each { |t| t.each { |p| bb.add(Geom::Point3d.new(p[0], p[1], p[2])) } }
        bb
      end

      def draw(view)
        eye = view.camera.eye
        pts = []
        @tris.each do |t|
          t.each do |p|
            d = [eye.x - p[0], eye.y - p[1], eye.z - p[2]]
            l = Math.sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2])
            k = l < 1e-6 ? 0 : [2.0, l * 0.002].min / l
            pts << Geom::Point3d.new(p[0] + d[0] * k, p[1] + d[1] * k, p[2] + d[2] * k)
          end
        end
        return if pts.empty?
        view.drawing_color = Sketchup::Color.new(230, 0, 0, 190)
        view.draw(GL_TRIANGLES, pts)
        edges = []
        pts.each_slice(3) { |a, b, c| edges.push(a, b, b, c, c, a) }
        view.drawing_color = Sketchup::Color.new(255, 0, 0)
        view.line_width = 2
        view.draw(GL_LINES, edges)
      end
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.fail_msg(text)
      @busy = false
      Sketchup.status_text = ''
      js("fail(#{text.to_json})")
    end

    def self.run(print_mm, ratio)
      return if @busy
      p = print_mm.to_s.tr(',', '.').to_f
      r = ratio.to_s.tr(',', '.').to_f
      return js("fail('Hãy gõ số lớn hơn 0.')") unless p > 0 && r > 0
      model = Sketchup.active_model
      sel = model.selection.to_a
      return js("fail('Chưa chọn gì. Hãy chọn một dãy nhà hoặc một căn rồi bấm lại.')") if sel.empty?
      Sketchup.write_default(PREF_TM, 'print', p)
      Sketchup.write_default(PREF_TM, 'ratio', r)
      model.select_tool(nil)
      @busy = true
      js("prog(0, 'Đang đọc mặt đã chọn...')")
      limit = p * r / 25.4
      PhucBoTool.once(0.05) do
        begin
          tr = model.respond_to?(:edit_transform) && model.active_path ? model.edit_transform : Geom::Transformation.new
          tris = collect(sel, tr, [])
          if tris.size > MAX_TRI
            fail_msg("Chọn nhiều quá (hơn #{MAX_TRI} tam giác). Hãy chọn từng dãy.")
          elsif tris.empty?
            fail_msg('Vùng chọn không có mặt nào.')
          else
            normals = tris.map { |t| normal(t) }
            grid = Grid.new(tris, [limit * 3, 40.0].max)
            step(0, tris, normals, grid, limit, [], nil, p, r)
          end
        rescue StandardError => e
          fail_msg("Lỗi: #{e.message}")
        end
      end
    end

    def self.step(i, tris, normals, grid, limit, red, min, p, r)
      t0 = Time.now
      while i < tris.size && Time.now - t0 < 0.4
        if normals[i]
          pieces(tris[i], [limit * 2, 24.0].max).each do |piece|
            x = thin_at(piece, i, tris, normals, grid, limit)
            next unless x
            red << piece
            min = x if min.nil? || x < min
          end
        end
        i += 1
      end
      pct = (i * 100.0 / tris.size).round
      js("prog(#{pct}, 'Đang đo: #{i}/#{tris.size} mặt, đã thấy #{red.size} chỗ mỏng')")
      Sketchup.status_text = "Tô đỏ chỗ mỏng: #{pct}%"
      if i < tris.size
        PhucBoTool.once(0.02) do
          begin
            step(i, tris, normals, grid, limit, red, min, p, r)
          rescue StandardError => e
            fail_msg("Lỗi: #{e.message}")
          end
        end
      else
        @busy = false
        Sketchup.status_text = ''
        if red.empty?
          js("done('Không thấy chỗ nào mỏng hơn #{(p * r).round} mm.')")
        else
          Sketchup.active_model.select_tool(Marker.new(red))
          js("done('Tô đỏ #{red.size} mảnh mỏng hơn #{(p * r).round} mm. Chỗ mỏng nhất: #{(min * 25.4).round} mm (in ra #{(min * 25.4 / r).round(2)} mm). Xoay xem bình thường, bấm Esc để tắt.')")
        end
      end
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @busy = false
      @dlg = UI::HtmlDialog.new(dialog_title: 'Tô đỏ chỗ mỏng (in 3D)', preferences_key: PREF_TM,
                                width: 340, height: 420, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('ready') do |_|
        js("init(#{Sketchup.read_default(PREF_TM, 'print', 0.45).to_f}, #{Sketchup.read_default(PREF_TM, 'ratio', 1000).to_f})")
      end
      @dlg.add_action_callback('run') { |_, p, r| run(p, r) }
      @dlg.add_action_callback('off') { |_| Sketchup.active_model.select_tool(nil) }
      @dlg.show
    end
  end
end
