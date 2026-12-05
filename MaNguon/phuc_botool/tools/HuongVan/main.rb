# encoding: UTF-8
# @name: Chỉnh hướng vân
# @group: Diễn họa
# @desc: Cho vân vật liệu trên các mặt đang chọn chạy cùng một hướng và liền mạch.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: rotate-cw
# @module: PhucBoTool::HuongVan
require 'json'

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

    # n: pháp tuyến (hướng ra phía được sơn), point: một điểm trên mặt, deg: góc trên mặt bằng,
    # tw/th: khổ một ô ảnh. Trả về 3 điểm thế giới ứng với uv (0,0), (1,0), (0,1).
    # Gốc là hình chiếu của gốc toạ độ lên mặt phẳng nên các mặt đồng phẳng nối vân liền nhau.
    def self.mapping(n, point, deg, tw, th)
      a = deg * Math::PI / 180
      want = [Math.cos(a), Math.sin(a), 0.0]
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
      collect(Sketchup.active_model.selection.to_a, Geom::Transformation.new, nil, [], {})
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

    def self.paint(face, tr, mat, front, deg)
      local = face.normal.axes # hai trục nằm trên mặt và pháp tuyến
      x = local[0].transform(tr).to_a.map(&:to_f)
      y = local[1].transform(tr).to_a.map(&:to_f)
      n = unit(cross(x, y))
      n = n.map { |v| -v } if mirrored?(tr)
      n = n.map { |v| -v } unless front
      point = face.vertices[0].position.transform(tr).to_a.map(&:to_f)
      pts = mapping(n, point, deg, mat.texture.width.to_f, mat.texture.height.to_f)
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
      list = jobs(selected_faces)
      return report('Chưa có mặt nào dùng vật liệu có ảnh vân trong vùng chọn. Chọn các mặt (hoặc group chứa chúng) rồi bấm lại.') if list.empty?
      one = nil
      if p['same']
        one = list.max_by { |f, _, _, _| f.area }[2]
      end
      model = Sketchup.active_model
      model.start_operation('Chỉnh hướng vân', true)
      done = 0
      failed = 0
      list.each do |f, tr, mat, front|
        begin
          paint(f, tr, one || mat, front, deg)
          done += 1
        rescue ArgumentError, RuntimeError
          failed += 1
        end
      end
      model.commit_operation
      names = list.map { |j| (one || j[2]).display_name }.uniq
      t = "Đã xoay vân #{done} mặt về góc #{deg.round(1)}° (#{names.first(4).join(', ')})."
      t << " #{failed} mặt không chỉnh được." if failed > 0
      t << ' Chưa vừa ý thì bấm +90° hoặc Ctrl+Z.'
      report(t)
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      report("Lỗi: #{e.message}")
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
      @dlg.add_action_callback('edge') { |_c, _a| from_edge }
      @dlg.show
    end
  end
end
