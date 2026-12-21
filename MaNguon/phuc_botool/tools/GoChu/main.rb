# encoding: UTF-8
# @name: Gõ chữ theo font
# @group: Mô hình
# @desc: Gõ chữ, chọn font (Montserrat, LHanoienne...), bấm Tạo rồi rê chuột đặt chỗ và kéo scale ngay trên màn hình.
# @version: 1.3.1
# @date: 2026-12-21
# @icon: type
# @module: PhucBoTool::GoChu
# @keywords: text, chu, font, montserrat, lhanoienne, chu 3d, tieu de, scale chu
# shortcut: font phải đã cài trong Windows (SketchUp không báo lỗi nếu thiếu, tự dùng font khác); chữ một dòng.

require 'json'
require 'tmpdir'

module PhucBoTool
  module GoChu
    DEF = { 'text' => 'Chữ mẫu', 'font' => 'Montserrat', 'bold' => false, 'italic' => false,
            'height' => 100.0, 'depth' => 5.0, 'upright' => false, 'onface' => true }

    def self.prefs
      s = Sketchup.read_default('PhucBoTool', 'GoChu', '')
      DEF.merge(JSON.parse(s.to_s))
    rescue StandardError
      DEF.dup
    end

    def self.show
      @dlg.close if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Gõ chữ theo font', preferences_key: 'PhucGoChu',
                                width: 340, height: 430, resizable: true)
      file = File.join(File.dirname(__FILE__.dup.force_encoding('UTF-8')), 'dialog.html')
      @dlg.set_html(File.read(file, encoding: 'utf-8'))
      @dlg.add_action_callback('ready') do |*|
        @dlg.execute_script("setState(#{prefs.to_json})")
        @dlg.execute_script("setFonts(#{fonts.to_json})")
      end
      @dlg.add_action_callback('create') { |_c, js| create(JSON.parse(js)) }
      @dlg.show
    end

    # Font đã cài trong Windows (đọc 1 lần bằng PowerShell, nhớ lại); lỗi thì trả [] để hộp thoại dùng danh sách gợi ý.
    def self.fonts
      return @fonts if @fonts
      f = File.join(Dir.tmpdir, 'PhucGoChu_fonts.txt')
      File.delete(f) if File.exist?(f)
      cmd = "Add-Type -AssemblyName System.Drawing; (New-Object System.Drawing.Text.InstalledFontCollection).Families | ForEach-Object { $_.Name } | Out-File -Encoding utf8 '#{f}'"
      system('powershell', '-NoProfile', '-Command', cmd, err: File::NULL, out: File::NULL)
      @fonts = File.exist?(f) ? File.read(f, encoding: 'bom|utf-8').split(/\r?\n/).map(&:strip).reject(&:empty?).uniq.sort_by(&:downcase) : []
    rescue StandardError
      @fonts = []
    end

    def self.create(p)
      text = p['text'].to_s.strip
      return UI.messagebox('Chưa gõ chữ.') if text.empty?
      Sketchup.write_default('PhucBoTool', 'GoChu', p.to_json)
      model = Sketchup.active_model
      model.start_operation('Gõ chữ', true)
      g = model.active_entities.add_group
      ok = g.entities.add_3d_text(text, TextAlignLeft, p['font'].to_s, p['bold'] ? true : false,
                                  p['italic'] ? true : false, p['height'].to_f.mm, 0.0, 0.0, true,
                                  p['depth'].to_f.mm)
      if !ok || g.entities.count == 0
        model.abort_operation
        return UI.messagebox('SketchUp không tạo được chữ này.')
      end
      g.name = 'Chữ: ' + text[0, 30]
      model.select_tool(Placer.new(g, p['upright'] ? true : false, p['onface'] == false ? false : true))
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      UI.messagebox('Lỗi: ' + e.message)
    end

    # Bước 1: chữ đi theo chuột, bấm để đặt. Bước 2: kéo chuột để scale (đầu phải của chữ bám theo chuột), bấm để xong.
    # Gõ số rồi Enter = chiều cao chữ (mm). Esc = huỷ hẳn.
    class Placer
      def initialize(group, upright, onface = true)
        @g = group
        @onface = onface
        @upright = upright
        @frame = nil # [x, y, n] của mặt đang trỏ (hệ toạ độ thế giới)
        @face_loop = nil
        @rot = upright ? Geom::Transformation.rotation(ORIGIN, X_AXIS, 90.degrees) : Geom::Transformation.new
        @ip = Sketchup::InputPoint.new
        @phase = 0
        @done = false
        b = group.definition.bounds
        @w0 = [b.width, 1.mm].max
        @h0 = [b.height, 1.mm].max
        @pos = ORIGIN
        @s = 1.0
        @depth0 = group.definition.bounds.depth > 0.01.mm
      end

      def activate
        Sketchup.status_text = @onface ? 'Rê chuột lên MẶT cần đặt chữ (kể cả mặt xiên), bấm để đặt. Esc = huỷ.' : 'Rê chuột đặt chữ, bấm để đặt. Esc = huỷ.'
        apply
      end

      def deactivate(view)
        Sketchup.active_model.abort_operation unless @done
        view.invalidate
      end

      def onCancel(_reason, view)
        Sketchup.active_model.select_tool(nil)
      end

      def apply
        base = if @frame
                 off = @depth0 ? 0 : 0.1.mm # chữ phẳng nhích 0,1 mm khỏi mặt để không z-fighting
                 Geom::Transformation.axes(@pos.offset(@frame[2], off), @frame[0], @frame[1], @frame[2])
               else
                 Geom::Transformation.translation(@pos.to_a) * @rot
               end
        @g.transformation = base * Geom::Transformation.scaling(@s)
      end

      # Dựng đứng không có mặt: chữ đứng, quay mặt chữ về phía người xem (đọc đúng chiều, không lật gương).
      def upright_frame(view)
        n = Geom::Vector3d.new(-view.camera.direction.x, -view.camera.direction.y, 0)
        return nil if n.length < 1e-3
        n.normalize!
        x = Z_AXIS.cross(n)
        x.normalize!
        [x, Z_AXIS.clone, n]
      end

      # Mặt đang trỏ -> khung chữ: x nằm ngang trên mặt (chữ đọc từ trái sang phải), y dốc theo mặt, z = pháp tuyến hướng về người xem.
      def face_frame(view)
        face = @ip.face
        return nil unless face
        tr = @ip.respond_to?(:transformation) ? @ip.transformation : Geom::Transformation.new
        n = face.normal.transform(tr)
        return nil if n.length < 1e-6
        n.normalize!
        n.reverse! if n.dot(view.camera.direction) > 0
        x = Z_AXIS.cross(n)
        x = view.camera.xaxis.clone if x.length < 1e-3 # mặt nằm ngang: theo phương ngang của màn hình
        x.normalize!
        y = n.cross(x)
        y.normalize!
        loop = face.outer_loop.vertices.map { |v| v.position.transform(tr) }
        [[x, y, n], loop]
      rescue StandardError
        nil
      end

      def onMouseMove(_f, x, y, view)
        @ip.pick(view, x, y)
        return unless @ip.valid?
        if @phase == 0
          @pos = @ip.position
          @frame, @face_loop = @onface ? face_frame(view) : nil
          @frame = upright_frame(view) if @frame.nil? && @upright
        else
          v = @ip.position - @pos
          if @frame
            d = v.dot(@frame[2])
            v = Geom::Vector3d.new(v.x - @frame[2].x * d, v.y - @frame[2].y * d, v.z - @frame[2].z * d)
          end
          @s = [v.length / @w0, 0.01].max
          Sketchup.vcb_label = 'Cao chữ (mm)'
          Sketchup.vcb_value = format('%.1f', @h0 * @s / 1.mm)
        end
        apply
        view.invalidate
      end

      def onLButtonDown(_f, x, y, view)
        onMouseMove(0, x, y, view)
        if @phase == 0
          @phase = 1
          @face_loop = nil
          Sketchup.status_text = 'Kéo chuột để scale, bấm để xong. Gõ số = chiều cao chữ (mm). Esc = huỷ.'
        else
          finish
        end
      end

      def onUserText(text, _view)
        h = text.to_f.mm
        return UI.beep if h <= 0
        @s = h / @h0
        apply
        finish
      end

      def finish
        m = Sketchup.active_model
        m.commit_operation
        @done = true
        m.selection.clear
        m.selection.add(@g)
        m.select_tool(nil)
      end

      def draw(view)
        @ip.draw(view) if @ip.valid?
        return unless @face_loop && @face_loop.size > 2
        view.line_width = 3
        view.drawing_color = Sketchup::Color.new(0, 120, 255)
        view.draw(GL_LINE_LOOP, @face_loop)
      end
    end
  end
end
