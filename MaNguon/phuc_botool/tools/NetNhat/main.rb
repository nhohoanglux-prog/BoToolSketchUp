# encoding: UTF-8
# @name: Diễn họa nét nhạt
# @group: Diễn họa
# @keywords: màu nét, độ dày nét, nét mảnh, nét đậm, isometric, trục đo, điểm tụ, góc nhìn, phong cách, đẹp, tinh tế, x-ray, xray, mờ, mảnh, màu nhạt, thể hiện, bóng đổ, style
# @desc: Góc trục đo (isometric), style diễn họa, đổi màu và độ dày nét cả mô hình.
# @version: 1.2.0
# @date: 2026-12-30
# @icon: layers
# @module: PhucBoTool::NetNhat
require 'sketchup.rb'
require 'json'

module PhucBoTool
  module NetNhat
    DICT = 'PhucNetNhat'.freeze unless defined?(DICT)
    SH_KEYS = %w[DisplayShadows UseSunForAllShading Light Dark].freeze unless defined?(SH_KEYS)

    # Là hàm (không phải hằng số) để cập nhật nóng trong SketchUp nhận danh sách mới.
    def self.ro_keys
      %w[RenderMode ModelTransparency FaceFrontColor FaceBackColor EdgeColorMode ForegroundColor DrawSilhouettes
         SilhouetteWidth ExtendLines DrawDepthQue DrawLineEnds JitterEdges BackgroundColor DrawHorizon DrawGround DisplayFog DisplaySketchAxes DepthQueWidth EdgeDisplayMode]
    end

    def self.pack(v)
      v.is_a?(Sketchup::Color) ? { 'c' => v.to_a } : v
    end

    def self.unpack(v)
      v.is_a?(Hash) ? Sketchup::Color.new(*v['c']) : v
    end

    # Lưu trạng thái cũ vào model (một lần), để "Trả lại" được cả sau khi tắt SketchUp.
    def self.save_old(model)
      return if model.get_attribute(DICT, 'old')
      ro = model.rendering_options
      sh = model.shadow_info
      old = { 'ro' => ro_keys.map { |k| [k, pack(ro[k])] }, 'sh' => SH_KEYS.map { |k| [k, sh[k]] },
              'time' => sh['ShadowTime'].to_i }
      model.set_attribute(DICT, 'old', JSON.generate(old))
    end

    def self.put(target, key, value)
      target[key] = value
    rescue StandardError => e
      puts "NetNhat: không đặt được #{key}: #{e.message}"
    end

    def self.color(hex, fallback)
      h = hex.to_s =~ /\A#[0-9a-fA-F]{6}\z/ ? hex : fallback
      Sketchup::Color.new(h[1, 2].to_i(16), h[3, 2].to_i(16), h[5, 2].to_i(16))
    end

    def self.clamp(v, lo, hi)
      [[v.to_i, lo].max, hi].min
    end

    # Chỉ phần nét (màu, dày, viền), dùng cho mọi nét trong mô hình.
    # SketchUp không có độ dày chung cho nét: dày hơn 1 thì dùng Depth cue (nét gần dày, xa mảnh dần).
    def self.edge_options(p)
      prof = clamp(p['prof'], 0, 6)
      thick = clamp(p['thick'] || 1, 1, 8)
      opts = { 'EdgeDisplayMode' => 1, 'EdgeColorMode' => 1, 'ForegroundColor' => color(p['line'], '#8c8c8c'),
               'DrawSilhouettes' => prof > 0, 'DrawDepthQue' => thick > 1 }
      opts['SilhouetteWidth'] = prof if prof > 0
      opts['DepthQueWidth'] = thick if thick > 1
      opts
    end

    def self.edges(p)
      model = Sketchup.active_model
      save_old(model)
      edge_options(p).each { |k, v| put(model.rendering_options, k, v) }
      model.active_view.invalidate
    end

    # p = thông số style lấy từ bảng: face, line, bg (mã #rrggbb), mode (mot/mau/van), prof, shadow, light, dark
    def self.apply(p)
      model = Sketchup.active_model
      save_old(model)
      ro = model.rendering_options
      face = color(p['face'], '#eee2d0')
      opts = {
        'RenderMode' => { 'mau' => 2, 'van' => 3 }.fetch(p['mode'], 5), 'ModelTransparency' => false,
        'FaceFrontColor' => face, 'FaceBackColor' => face,
        'ExtendLines' => false, 'DrawLineEnds' => false, 'JitterEdges' => false,
        'BackgroundColor' => color(p['bg'], '#ffffff'), 'DrawHorizon' => false, 'DrawGround' => false,
        'DisplayFog' => false, 'DisplaySketchAxes' => false
      }.merge(edge_options(p))
      opts.each { |k, v| put(ro, k, v) }
      sh = model.shadow_info
      if p['hour']
        t = sh['ShadowTime']
        hour = [[p['hour'].to_f, 6].max, 18].min
        put(sh, 'ShadowTime', Time.utc(t.year, t.month, t.day, hour.to_i, ((hour % 1) * 60).to_i))
      end
      { 'UseSunForAllShading' => true, 'Light' => clamp(p['light'], 0, 100), 'Dark' => clamp(p['dark'], 0, 100),
        'DisplayShadows' => p['shadow'] ? true : false }.each { |k, v| put(sh, k, v) }
      model.active_view.invalidate
    end

    # Hướng nhìn trục đo: az = góc xoay quanh trục đứng, el = độ cao nhìn xuống (độ). Nét đứng luôn đứng.
    def self.direction(az, el)
      a = az * Math::PI / 180
      e = el * Math::PI / 180
      [-Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), -Math.sin(e)]
    end

    def self.save_cam(model)
      return if model.get_attribute(DICT, 'cam')
      c = model.active_view.camera
      size = c.perspective? ? c.fov : c.height
      model.set_attribute(DICT, 'cam', JSON.generate([c.eye.to_a, c.target.to_a, c.up.to_a, c.perspective?, size.to_f]))
    end

    # Góc xoay hiện tại của camera (cùng quy ước với direction).
    def self.heading(cam)
      v = cam.direction
      v = cam.up if v.x.abs < 0.001 && v.y.abs < 0.001
      (Math.atan2(-v.x, v.y) * 180 / Math::PI) % 360
    end

    # Góc mẫu: lấy hướng bạn đang nhìn làm gốc, chỉ cộng độ lệch của mẫu (isometric lệch 0 nên không xoay).
    # Bấm qua lại nhiều mẫu vẫn về đúng hướng gốc; tự xoay bằng chuột thì hướng mới thành gốc.
    def self.preset(offset, el, fit)
      now = heading(Sketchup.active_model.active_view.camera)
      same = @last && ((now - @last[0] + 180) % 360 - 180).abs < 0.5
      base = same ? @last[1] : now
      az = (base + offset.to_f) % 360
      @last = [az, base]
      view_iso(az, el, fit)
      az
    end

    def self.turn(delta, el, fit)
      now = heading(Sketchup.active_model.active_view.camera)
      az = delta.to_f == 0 ? (360 - now) % 360 : (now + delta.to_f) % 360
      view_iso(az, el, fit)
      az
    end

    def self.send_az(az)
      @dlg.execute_script("setAz(#{az.round})")
    end

    # Giữ nguyên chỗ đang xem và mức phóng (cách làm đã thử trên SU 2021); fit = thu cả mô hình vào màn hình.
    def self.view_iso(az, el, fit)
      model = Sketchup.active_model
      view = model.active_view
      save_cam(model)
      cam = view.camera
      d = direction(az ? az.to_f : heading(cam), [[el.to_f, 5.0].max, 89.0].min)
      hit = model.raytest(view.pickray(view.vpwidth / 2, view.vpheight / 2))
      target = hit ? hit[0] : cam.eye.offset(cam.direction, cam.eye.distance(model.bounds.center))
      height = cam.perspective? ? 2 * cam.eye.distance(target) * Math.tan(cam.fov * Math::PI / 360) : cam.height
      dist = [model.bounds.diagonal.to_f * 1.5, 1000.0].max
      eye = Geom::Point3d.new(target.x - d[0] * dist, target.y - d[1] * dist, target.z - d[2] * dist)
      fresh = Sketchup::Camera.new(eye, target, Geom::Vector3d.new(0, 0, 1), false)
      fresh.height = height
      view.camera = fresh
      view.zoom_extents if fit
      view.invalidate
    end

    # line_scale: hệ số độ dày nét trên ảnh xuất (1 = mảnh nhất).
    def self.export(line_scale = 2)
      path = UI.savepanel('Xuất ảnh diễn họa', '', 'dien_hoa.png')
      return unless path
      path += '.png' unless path.downcase.end_with?('.png')
      view = Sketchup.active_model.active_view
      height = (4000 * view.vpheight / view.vpwidth.to_f).round
      opts = { filename: path, width: 4000, height: height, antialias: true }
      begin
        view.write_image(opts.merge(scale_factor: [[line_scale.to_f, 1.0].max, 6.0].min))
      rescue StandardError
        view.write_image(opts)
      end
    end

    # model.delete_attribute không xoá được trên SU 2021 (thử thật) nên xoá khoá trong từ điển.
    def self.forget_key(model, key)
      dict = model.attribute_dictionary(DICT)
      dict.delete_key(key) if dict
    end

    def self.restore_cam(model)
      raw = model.get_attribute(DICT, 'cam')
      return false unless raw
      eye, target, up, persp, size = JSON.parse(raw)
      cam = Sketchup::Camera.new(Geom::Point3d.new(*eye), Geom::Point3d.new(*target), Geom::Vector3d.new(*up), persp)
      persp ? cam.fov = size : cam.height = size
      model.active_view.camera = cam
      forget_key(model, 'cam')
      true
    end

    # Style của người dùng: lưu base64 để dấu ngoặc kép không làm hỏng write_default.
    def self.mine
      raw = Sketchup.read_default(DICT, 'mine', '').to_s
      raw.empty? ? {} : JSON.parse(raw.unpack1('m').force_encoding('UTF-8'))
    rescue StandardError
      {}
    end

    def self.save_mine(list)
      Sketchup.write_default(DICT, 'mine', [JSON.generate(list)].pack('m0'))
    end

    def self.shadow(on)
      model = Sketchup.active_model
      save_old(model)
      put(model.shadow_info, 'DisplayShadows', on ? true : false)
      model.active_view.invalidate
    end

    # Trả cây, người đã thay bằng tool "Cây, người trắng đen" (bản mới xoá, bản cũ hiện lại).
    def self.restore_people(model)
      file = File.expand_path('../CayNguoi/main.rb', __dir__)
      return 0 unless File.exist?(file)
      load file unless defined?(PhucBoTool::CayNguoi)
      model.start_operation('Trả lại cây, người', true)
      n = PhucBoTool::CayNguoi.undo_own(model, 'cay') + PhucBoTool::CayNguoi.undo_own(model, 'nguoi')
      model.commit_operation
      n
    end

    # Về như trước khi diễn họa: góc nhìn, style, bóng đổ, cây và người.
    def self.restore
      model = Sketchup.active_model
      swapped = restore_people(model) > 0
      cam = restore_cam(model) || swapped
      @last = nil
      raw = model.get_attribute(DICT, 'old')
      return cam unless raw
      old = JSON.parse(raw)
      old['ro'].each { |k, v| put(model.rendering_options, k, unpack(v)) }
      put(model.shadow_info, 'ShadowTime', Time.at(old['time']).utc) if old['time']
      old['sh'].each { |k, v| put(model.shadow_info, k, v) }
      forget_key(model, 'old')
      model.active_view.invalidate
      true
    end

    def self.send_mine
      @dlg.execute_script("setMine(#{JSON.generate(mine)})")
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Diễn họa nét nhạt', preferences_key: 'PhucNetNhat2',
                                width: 340, height: 680, resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('apply') { |_, json| apply(JSON.parse(json.to_s)) }
      @dlg.add_action_callback('iso') { |_, az, el, fit| view_iso(az, el, fit) }
      @dlg.add_action_callback('preset') { |_, offset, el, fit| send_az(preset(offset, el, fit)) }
      @dlg.add_action_callback('turn') { |_, delta, el, fit| send_az(turn(delta, el, fit)) }
      @dlg.add_action_callback('export') { |_, scale| export(scale) }
      @dlg.add_action_callback('edges') { |_, json| edges(JSON.parse(json.to_s)) }
      @dlg.add_action_callback('shadow') { |_, on| shadow(on) }
      @dlg.add_action_callback('save') do |_, name, json|
        save_mine(mine.merge(name.to_s => JSON.parse(json.to_s)))
        send_mine
      end
      @dlg.add_action_callback('forget') do |_, name|
        save_mine(mine.reject { |k, _| k == name.to_s })
        send_mine
      end
      @dlg.add_action_callback('restore') do |_|
        restore ? send_az(heading(Sketchup.active_model.active_view.camera)) : UI.messagebox('Chưa có gì để trả lại.')
      end
      @dlg.add_action_callback('ready') do |_|
        @dlg.execute_script("setShadow(#{Sketchup.active_model.shadow_info['DisplayShadows'] ? 'true' : 'false'})")
        send_mine
        send_az(heading(Sketchup.active_model.active_view.camera))
      end
      @dlg.show
    end
  end
end
