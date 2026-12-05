# encoding: UTF-8
# @name: Chỉnh hướng vân
# @group: Diễn họa
# @desc: Kéo chuột chỉ hướng, cho vân vật liệu trên các mặt đang chọn chạy cùng một hướng và liền mạch.
# @version: 1.2.0
# @date: 2026-12-05
# @icon: rotate-cw
# @module: PhucBoTool::HuongVan
require 'json'
load File.join(File.dirname(__FILE__), '..', '..', 'tach_rieng.rb')

module PhucBoTool
  module HuongVan
    DIR = File.dirname(__FILE__) unless defined?(DIR)

    # ---------- toán (Ruby thuần) ----------
    def self.dot(a, b); a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; end
    def self.cross(a, b); [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; end
    def self.unit(a)
      n = Math.sqrt(dot(a, a))
      n < 1e-9 ? nil : a.map { |v| v / n }
    end

    def self.dir_of(deg)
      a = deg * Math::PI / 180
      [Math.cos(a), Math.sin(a), 0.0]
    end

    # n: pháp tuyến (hướng ra phía được sơn), point: một điểm trên mặt, want: hướng vân mong muốn,
    # tw/th: khổ một ô ảnh. Trả về 3 điểm thế giới ứng với uv (0,0), (1,0), (0,1).
    # Gốc là hình chiếu của gốc toạ độ lên mặt phẳng nên các mặt đồng phẳng nối vân liền nhau.
    def self.mapping(n, point, want, tw, th)
      k = dot(want, n)
      u = unit((0..2).map { |i| want[i] - n[i] * k })
      u ||= [0.0, 0.0, 1.0] # mặt đứng vuông góc với hướng chọn: cho vân chạy đứng
      v = unit(cross(n, u))
      d = dot(point, n)
      o = n.map { |x| x * d }
      [o, (0..2).map { |i| o[i] + u[i] * tw }, (0..2).map { |i| o[i] + v[i] * th }]
    end

    # ---------- SketchUp ----------
    # các mặt trong vùng chọn, kèm phép biến đổi ra thế giới và vật liệu thừa hưởng từ group cha
    def self.collect(list, tr, inherited, out, seen)
      list.each do |e|
        if e.is_a?(Sketchup::Face)
          next if seen[e]
          seen[e] = true
          out << [e, tr, inherited]
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          next if e.locked?
          collect(e.definition.entities, tr * e.transformation, e.material || inherited, out, seen)
        end
        raise 'Quá 20.000 mặt. Chọn ít hơn.' if out.size > 20_000
      end
      out
    end

    def self.selected_faces
      model = Sketchup.active_model
      list = model.selection.to_a
      # tách khỏi các bản copy khác trước khi sửa, để chỉ vật đang chọn thay đổi
      model.start_operation('Tách riêng vùng chọn', true)
      PhucBoTool::TachRieng.run(list)
      model.commit_operation
      collect(list, Geom::Transformation.new, nil, [], {})
    end

    # các mặt cần vẽ lại: [face, tr, vật liệu, mặt trước?]
    def self.jobs(faces)
      list = []
      faces.each do |f, tr, inh|
        sides = [[f.material, true], [f.back_material, false]].select { |m, _| m && m.texture }
        sides = [[inh, true]] if sides.empty? && !f.material && !f.back_material && inh && inh.texture
        sides.each { |m, front| list << [f, tr, m, front] }
      end
      list
    end

    def self.paint(face, tr, mat, front, want)
      local = face.normal.axes # hai trục nằm trên mặt và pháp tuyến
      x = local[0].transform(tr).to_a.map(&:to_f)
      y = local[1].transform(tr).to_a.map(&:to_f)
      n = unit(cross(x, y))
      n = n.map { |v| -v } if mirrored?(tr)
      n = n.map { |v| -v } unless front
      point = face.vertices[0].position.transform(tr).to_a.map(&:to_f)
      pts = mapping(n, point, want, mat.texture.width.to_f, mat.texture.height.to_f)
      inv = tr.inverse
      pairs = []
      pts.zip([[0, 0], [1, 0], [0, 1]]).each do |p, uv|
        pairs << Geom::Point3d.new(*p).transform(inv) << Geom::Point3d.new(uv[0], uv[1], 0)
      end
      face.position_material(mat, pairs, front)
    end

    def self.mirrored?(tr)
      dot(cross(tr.xaxis.to_a, tr.yaxis.to_a), tr.zaxis.to_a) < 0
    end

    def self.apply(p)
      deg = p['angle'].to_s.tr(',', '.').to_f
      @same = p['same']
      run(jobs(selected_faces), dir_of(deg), "góc #{deg.round(1)}°")
    end

    def self.run(list, want, label)
      return report('Chưa có mặt nào dùng vật liệu có ảnh vân. Chọn các mặt (hoặc group chứa chúng) rồi làm lại.') if list.empty?
      if list.size > 500 && UI.messagebox("Sắp xoay vân #{list.size} mặt (có thể gồm cả thạch cao, màu khác). Tiếp tục?", MB_YESNO) != IDYES
        return report('Đã huỷ. Chỉ chọn những mặt cần chỉnh rồi làm lại.')
      end
      one = nil
      one = list.max_by { |f, _, _, _| f.area }[2] if @same
      model = Sketchup.active_model
      model.start_operation('Chỉnh hướng vân', true)
      done = 0
      failed = 0
      list.each do |f, tr, mat, front|
        begin
          paint(f, tr, one || mat, front, want)
          done += 1
        rescue ArgumentError, RuntimeError
          failed += 1
        end
      end
      model.commit_operation
      names = list.map { |j| (one || j[2]).display_name }.uniq
      t = "Đã xoay vân #{done} mặt theo #{label} (#{names.first(4).join(', ')})."
      t << " #{failed} mặt không chỉnh được." if failed > 0
      t << ' Chưa vừa ý thì kéo lại hoặc Ctrl+Z.'
      report(t)
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      report("Lỗi: #{e.message}")
    end

    # ---------- kéo chuột để chỉ hướng ----------
    def self.drag(p)
      @same = p['same']
      Sketchup.active_model.select_tool(DragTool.new)
      report('Kéo chuột trong mô hình theo hướng vân bạn muốn (hoặc bấm điểm đầu rồi bấm điểm cuối). Phím Esc để huỷ, phím cách để thoát.')
    end

    # mặt đang nằm dưới con trỏ, kèm phép biến đổi và vật liệu thừa hưởng
    def self.face_at(view, x, y)
      ph = view.pick_helper
      ph.do_pick(x, y)
      face = ph.picked_face
      return nil unless face
      i = (0...ph.count).find { |k| ph.leaf_at(k) == face }
      return nil unless i
      parents = ph.path_at(i)[0...-1]
      return nil if parents.any? { |e| e.respond_to?(:locked?) && e.locked? }
      [face, ph.transformation_at(i), parents.reverse.map(&:material).compact.first]
    end

    def self.dragged(from, to, under)
      want = unit((to - from).to_a.map(&:to_f))
      return report('Đường kéo ngắn quá, kéo lại.') unless want
      faces = selected_faces
      faces = [under].compact if faces.empty?
      deg = (Math.atan2(want[1], want[0]) * 180 / Math::PI) % 360
      @dlg.execute_script("setAngle(#{deg.round(2)})") if @dlg && @dlg.visible?
      run(jobs(faces), want, "hướng vừa kéo (#{deg.round(1)}°)")
    end

    class DragTool
      def activate
        @point = Sketchup::InputPoint.new
        @first = Sketchup::InputPoint.new
        reset
        Sketchup.status_text = 'Kéo theo hướng vân. Chưa chọn mặt nào thì chỉnh mặt ở điểm bắt đầu kéo.'
      end

      def reset
        @start = nil
        @under = nil
        @down = nil
      end

      def deactivate(view)
        view.invalidate
      end

      def resume(view)
        view.invalidate
      end

      def onCancel(_reason, view)
        reset
        view.invalidate
      end

      def onMouseMove(_flags, x, y, view)
        @start ? @point.pick(view, x, y, @first) : @point.pick(view, x, y)
        view.tooltip = @point.tooltip
        view.invalidate
      end

      def onLButtonDown(_flags, x, y, view)
        return finish(view) if @start
        @point.pick(view, x, y)
        return unless @point.valid?
        @first.copy!(@point)
        @start = @point.position
        @under = HuongVan.face_at(view, x, y)
        @down = [x, y]
      end

      def onLButtonUp(_flags, x, y, view)
        return unless @start && @down
        moved = Math.hypot(x - @down[0], y - @down[1])
        @down = nil
        return if moved < 10 # chỉ bấm: chờ điểm thứ hai
        @point.pick(view, x, y, @first)
        finish(view)
      end

      def finish(view)
        from = @start
        to = @point.position
        under = @under
        reset
        HuongVan.dragged(from, to, under)
        view.invalidate
      end

      def getExtents
        box = Geom::BoundingBox.new
        box.add(@start, @point.position) if @start
        box
      end

      def draw(view)
        @point.draw(view) if @point.valid? && @point.display?
        return unless @start
        to = @point.position
        view.line_width = 4
        view.drawing_color = 'blue'
        view.draw(GL_LINES, [@start, to])
        view.draw_points([to], 14, 2, 'blue')
        view.draw_text(view.screen_coords(to), '  hướng vân')
      end
    end

    def self.from_edge
      edge = Sketchup.active_model.selection.grep(Sketchup::Edge).first
      return report('Chọn một cạnh chạy theo hướng vân bạn muốn rồi bấm lại.') unless edge
      d = edge.line[1].to_a
      return report('Cạnh này đứng thẳng, hãy chọn cạnh nằm trên mặt bằng.') if Math.hypot(d[0], d[1]) < 1e-6
      deg = (Math.atan2(d[1], d[0]) * 180 / Math::PI) % 180
      @dlg.execute_script("setAngle(#{deg.round(2)})") if @dlg && @dlg.visible?
      report("Đã lấy góc #{deg.round(2)}° từ cạnh. Giờ chọn các mặt rồi bấm Áp dụng.")
    end

    def self.report(text)
      @dlg.execute_script("show(#{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text
      text
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Chỉnh hướng vân', preferences_key: 'PhucHuongVan',
                                resizable: true, width: 360, height: 420)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('apply') { |_c, json| apply(JSON.parse(json)) }
      @dlg.add_action_callback('drag') { |_c, json| drag(JSON.parse(json)) }
      @dlg.add_action_callback('edge') { |_c, _a| from_edge }
      @dlg.show
    end
  end
end
