# encoding: UTF-8
# @name: Chỉnh ống kính (như D5)
# @group: Diễn họa
# @desc: Kéo tiêu cự / góc nhìn, dựng thẳng đường đứng, trả lại góc cũ.
# @version: 1.0.0
# @date: 2026-12-14
# @icon: camera
# @module: PhucBoTool::OngKinh
# shortcut: tiêu cự quy theo cạnh ngang 36 mm (suy đoán D5 cũng vậy); không chỉnh được độ sáng.

module PhucBoTool
  module OngKinh
    def self.show
      @dlg.close if @dlg && @dlg.visible?
      @old = nil
      @dlg = UI::HtmlDialog.new(dialog_title: 'Ống kính', preferences_key: 'PhucOngKinh',
                                width: 320, height: 300, resizable: true)
      file = File.join(File.dirname(__FILE__.dup.force_encoding('UTF-8')), 'dialog.html')
      @dlg.set_html(File.read(file, encoding: 'utf-8'))
      @dlg.add_action_callback('ready') { |*| send_state }
      @dlg.add_action_callback('mm') { |_c, v| set_mm(v.to_f) }
      @dlg.add_action_callback('fov') { |_c, v| set_mm(mm_from_fov(v.to_f)) }
      @dlg.add_action_callback('level') { |*| level }
      @dlg.add_action_callback('back') { |*| back }
      @dlg.show
    end

    def self.mm_from_fov(deg)
      18.0 / Math.tan(deg * Math::PI / 360)
    end

    def self.fov_from_mm(mm)
      Math.atan(18.0 / mm) * 360 / Math::PI
    end

    # Bề ngang / bề cao của khung nhìn (SketchUp giữ góc nhìn đứng hoặc ngang tuỳ camera)
    def self.aspect(view)
      a = view.camera.aspect_ratio
      a > 0 ? a : view.vpwidth.to_f / view.vpheight
    end

    def self.hfov(view)
      c = view.camera
      return c.fov unless c.fov_is_height?
      Math.atan(Math.tan(c.fov * Math::PI / 360) * aspect(view)) * 360 / Math::PI
    end

    def self.set_mm(mm)
      return if mm < 8 || mm > 300
      view = Sketchup.active_model.active_view
      c = view.camera
      remember(c)
      c.perspective = true
      h = fov_from_mm(mm)
      c.fov = c.fov_is_height? ? Math.atan(Math.tan(h * Math::PI / 360) / aspect(view)) * 360 / Math::PI : h
      view.invalidate
      send_state
    end

    # Đường đứng hết chụm: ngắm ngang đúng tầm mắt, giữ vị trí đứng
    def self.level
      view = Sketchup.active_model.active_view
      c = view.camera
      e = c.eye
      t = c.target
      return UI.beep if (t.x - e.x).abs < 0.001 && (t.y - e.y).abs < 0.001
      remember(c)
      c.set(e, Geom::Point3d.new(t.x, t.y, e.z), Geom::Vector3d.new(0, 0, 1))
      view.invalidate
      send_state
    end

    def self.remember(c)
      @old ||= [c.eye, c.target, c.up, c.perspective?, c.perspective? ? c.fov : nil]
    end

    def self.back
      return unless @old
      view = Sketchup.active_model.active_view
      c = view.camera
      eye, target, up, persp, fov = @old
      c.set(eye, target, up)
      c.perspective = persp
      c.fov = fov if fov
      @old = nil
      view.invalidate
      send_state
    end

    def self.send_state
      view = Sketchup.active_model.active_view
      return unless view.camera.perspective?
      h = hfov(view)
      @dlg.execute_script("state(#{mm_from_fov(h).round(1)},#{h.round(1)})")
    end
  end
end
