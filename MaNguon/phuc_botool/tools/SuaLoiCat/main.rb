# encoding: UTF-8
# @name: Sửa lỗi cắt hình
# @group: Mô hình
# @desc: Khắc phục hình bị cắt ngang khi xoay, zoom (camera lọt vào mô hình, mặt cắt, vật lạc xa).
# @version: 1.0.0
# @date: 2026-12-05
# @icon: scan-line
# @module: PhucBoTool::SuaLoiCat
require 'json'

module PhucBoTool
  module SuaLoiCat
    DIR = File.dirname(__FILE__) unless defined?(DIR)

    # khoảng lùi dọc hướng nhìn để góc gần nhất của mô hình nằm trước camera một đoạn margin (Ruby thuần)
    def self.shift_for(eye, dir, corners, margin)
      near = corners.map { |c| (0..2).inject(0.0) { |s, i| s + (c[i] - eye[i]) * dir[i] } }.min
      [margin - near, near]
    end

    # góc ống kính mới (độ) giữ nguyên khung hình tại điểm nhìn sau khi lùi
    def self.dolly_fov(fov, dist, newdist)
      2 * Math.atan(dist * Math.tan(fov * Math::PI / 360) / newdist) * 180 / Math::PI
    end

    # vị trí tâm [x,y,z] của các vật -> chỉ số những vật nằm xa bất thường
    def self.strays(centers, min_far)
      return [] if centers.size < 3
      mid = (0..2).map { |i| centers.map { |c| c[i] }.sort[centers.size / 2] }
      d = centers.map { |c| Math.sqrt((0..2).inject(0.0) { |s, i| s + (c[i] - mid[i])**2 }) }
      limit = [d.sort[d.size / 2] * 10, min_far].max
      (0...d.size).select { |i| d[i] > limit }
    end

    def self.copy_camera(c, eye = c.eye, fov = nil)
      n = Sketchup::Camera.new(eye, c.target, c.up)
      n.perspective = c.perspective?
      if c.perspective?
        n.fov = fov || c.fov
      else
        n.height = c.height
      end
      n.aspect_ratio = c.aspect_ratio if c.aspect_ratio > 0
      n
    end

    def self.fix
      model = Sketchup.active_model
      view = model.active_view
      cam = view.camera
      return report('Đang ở chế độ phối cảnh 2 điểm. Vào Camera > Perspective rồi bấm lại.') if cam.respond_to?(:is_2d?) && cam.is_2d?
      bb = model.bounds
      return report('Mô hình đang trống.') if bb.empty?
      eye = cam.eye.to_a.map(&:to_f)
      dir = cam.direction.to_a.map(&:to_f)
      corners = (0..7).map { |i| bb.corner(i).to_a.map(&:to_f) }
      margin = bb.diagonal.to_f * 0.5 + 40.0 # đơn vị inch
      shift, near = shift_for(eye, dir, corners, margin)
      if cam.perspective? && near > 0
        return report('Camera phối cảnh đang đứng ngoài mô hình nên mình không đổi góc nhìn. ' + extra(model))
      end
      @old = copy_camera(cam)
      neweye = Geom::Point3d.new(*(0..2).map { |i| eye[i] - dir[i] * shift })
      fov = nil
      if cam.perspective?
        dist = cam.eye.distance(cam.target).to_f
        fov = [dolly_fov(cam.fov, dist, dist + shift), 1.0].max
      end
      view.camera = copy_camera(cam, neweye, fov)
      view.invalidate
      how = cam.perspective? ? 'Đã lùi camera ra ngoài mô hình và thu ống kính (phối cảnh sẽ phẳng hơn một chút).' : 'Đã lùi camera ra xa theo đúng hướng nhìn, giữ nguyên khung hình.'
      report("#{how} #{extra(model)}")
    end

    def self.extra(model)
      t = []
      t << 'Mô hình đang bật mặt cắt: nếu vẫn bị cắt, bấm "Tắt mặt cắt".' if section_on?(model)
      n = stray_entities(model).size
      t << "Có #{n} vật nằm xa bất thường, bấm \"Chọn vật lạc xa\" để xem." if n > 0
      t.join(' ')
    end

    def self.section_on?(model)
      return false if model.rendering_options['DisplaySectionCuts'] == false
      !model.entities.active_section_plane.nil? || model.definitions.any? { |d| d.entities.active_section_plane }
    end

    def self.toggle_section
      model = Sketchup.active_model
      ro = model.rendering_options
      if section_on?(model)
        ro['DisplaySectionCuts'] = false
        report('Đã tắt hiển thị mặt cắt (không xoá mặt cắt nào). Bấm lần nữa để bật lại.')
      elsif ro['DisplaySectionCuts'] == false
        ro['DisplaySectionCuts'] = true
        report('Đã bật lại hiển thị mặt cắt.')
      else
        report('Không có mặt cắt nào đang bật.')
      end
    end

    def self.stray_entities(model)
      list = model.entities.select { |e| e.respond_to?(:bounds) && !e.bounds.empty? && !e.hidden? }
      idx = strays(list.map { |e| e.bounds.center.to_a.map(&:to_f) }, 20_000.0) # ít nhất khoảng 500 m
      idx.map { |i| list[i] }
    end

    def self.select_strays
      model = Sketchup.active_model
      found = stray_entities(model)
      return report('Không thấy vật nào nằm xa bất thường.') if found.empty?
      model.selection.clear
      model.selection.add(found)
      model.active_view.zoom(found)
      report("Đã chọn và zoom tới #{found.size} vật nằm xa. Tool không xoá gì; bạn tự xem rồi ẩn hoặc kéo về.")
    end

    def self.undo
      return report('Chưa có góc nhìn cũ để trả lại.') unless @old
      Sketchup.active_model.active_view.camera = @old
      @old = nil
      report('Đã trả góc nhìn trước khi sửa.')
    end

    def self.save_scene
      page = Sketchup.active_model.pages.selected_page
      return report('Chưa có scene nào đang chọn.') unless page
      return report('Đã huỷ.') unless UI.messagebox("Lưu góc nhìn hiện tại đè lên scene \"#{page.name}\"?", MB_YESNO) == IDYES
      page.update(1) # chỉ cập nhật camera
      report("Đã lưu góc nhìn vào scene \"#{page.name}\".")
    end

    def self.report(text)
      @dlg.execute_script("show(#{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text
      text
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Sửa lỗi cắt hình', preferences_key: 'PhucSuaLoiCat',
                                resizable: true, width: 360, height: 420)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      { 'fix' => :fix, 'section' => :toggle_section, 'stray' => :select_strays, 'undo' => :undo, 'scene' => :save_scene }.each do |name, m|
        @dlg.add_action_callback(name) do |_c, _a|
          begin
            send(m)
          rescue StandardError => e
            report("Lỗi: #{e.message}")
          end
        end
      end
      @dlg.show
    end
  end
end
