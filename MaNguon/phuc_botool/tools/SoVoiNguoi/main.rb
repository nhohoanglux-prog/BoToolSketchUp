# encoding: UTF-8
# @name: So với người (mang vác)
# @group: Kiến thức kiến trúc › 324 Praxis
# @desc: So mô hình với người thật: kích thước, khối lượng ước tính, qua cửa được không, mấy người khiêng; đặt hình người cạnh vật.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: ruler
# @module: PhucBoTool::SoVoiNguoi
require 'json'

module PhucBoTool
  module SoVoiNguoi
    DIR = __dir__ unless defined?(DIR)
    PREF = 'PhucSoVoiNguoi'.freeze unless defined?(PREF)
    @dlg = nil unless defined?(@dlg)

    # hình người đơn giản, theo phần của chiều cao: [ngang, cao]
    BODY = [[-0.09, 0], [-0.02, 0], [0, 0.44], [0.02, 0], [0.09, 0], [0.085, 0.48], [0.10, 0.50], [0.15, 0.48],
            [0.13, 0.80], [0.08, 0.825], [0.025, 0.83], [0.025, 0.855], [-0.025, 0.855], [-0.025, 0.83],
            [-0.08, 0.825], [-0.13, 0.80], [-0.15, 0.48], [-0.10, 0.50], [-0.085, 0.48]].freeze unless defined?(BODY)
    HEAD = (0...12).map { |i| a = i * Math::PI / 6; [0.062 * Math.cos(a), 0.93 + 0.07 * Math.sin(a)] }.freeze unless defined?(HEAD)

    def self.objects(model)
      model.selection.to_a.select { |e| e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance) }
    end

    # định thức phần xoay/co giãn = hệ số nhân thể tích
    def self.det(m)
      w = m[15]
      (m[0] * (m[5] * m[10] - m[6] * m[9]) - m[1] * (m[4] * m[10] - m[6] * m[8]) +
       m[2] * (m[4] * m[9] - m[5] * m[8])).abs / (w.abs**3)
    end

    # thể tích (inch khối); nil nếu có phần không phải khối kín
    def self.volume(e)
      v = e.respond_to?(:volume) ? e.volume.to_f : -1.0
      return v if v > 0
      ents = e.definition.entities
      kids = ents.grep(Sketchup::Group) + ents.grep(Sketchup::ComponentInstance)
      return nil if kids.empty? || !ents.grep(Sketchup::Face).empty?
      parts = kids.map { |k| volume(k) }
      return nil if parts.include?(nil)
      parts.sum * det(e.transformation.to_a)
    end

    def self.selection_box(model)
      list = objects(model)
      raise 'Chưa chọn vật. Bấm chọn group hoặc component (hình rời thì Make Group trước).' if list.empty?
      box = Geom::BoundingBox.new
      list.each { |e| box.add(e.bounds) }
      [list, box]
    end

    def self.measure
      list, b = selection_box(Sketchup.active_model)
      vols = list.map { |e| volume(e) }
      { x: (b.width.to_f * 25.4).round(2), y: (b.height.to_f * 25.4).round(2), z: (b.depth.to_f * 25.4).round(2),
        vol: vols.include?(nil) ? nil : vols.sum * 25.4**3 }
    end

    # đặt hình người cạnh vật; vật đang xem thu 1/n thì người vẽ lớn gấp n để so đúng
    def self.place(p)
      h = p['person'].to_f
      n = p['n'].to_f
      raise 'Chiều cao người và N phải lớn hơn 0.' unless h > 0 && n > 0
      model = Sketchup.active_model
      _list, box = selection_box(model)
      size = (h * n).mm
      x0 = box.max.x + size * 0.35
      y0 = box.center.y
      z0 = box.min.z
      model.start_operation('Đặt hình người so sánh', true)
      begin
        g = model.active_entities.add_group
        g.name = "Nguoi #{h.round} mm" + (n == 1 ? '' : " (so voi ty le 1-#{p['n']})")
        mat = model.materials['Nguoi so sanh'] || model.materials.add('Nguoi so sanh')
        mat.color = Sketchup::Color.new(230, 120, 60)
        [BODY, HEAD].each do |poly|
          f = g.entities.add_face(poly.map { |u, v| Geom::Point3d.new(x0 + u * size, y0, z0 + v * size) })
          f.material = mat
          f.back_material = mat
        end
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end
      model.active_view.zoom_extents
      js("note(#{'Đã đặt hình người bên cạnh (Ctrl+Z để bỏ).'.to_json})")
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.guard
      yield
    rescue StandardError => e
      js("note(#{e.message.to_json})")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'So với người (mang vác)', preferences_key: PREF,
                                resizable: true, width: 380, height: 680)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('measure') { |_c, _a| guard { js("measured(#{measure.to_json})") } }
      @dlg.add_action_callback('place') { |_c, json| guard { place(JSON.parse(json)) } }
      @dlg.show
    end
  end
end
