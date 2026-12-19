# encoding: UTF-8
# @name: Gõ chữ theo font
# @group: Mô hình
# @desc: Gõ chữ, chọn font (Montserrat, LHanoienne...), bấm Tạo rồi rê chuột đặt chỗ và kéo scale ngay trên màn hình.
# @version: 1.1.0
# @date: 2026-12-19
# @icon: type
# @module: PhucBoTool::GoChu
# @keywords: text, chu, font, montserrat, lhanoienne, chu 3d, tieu de, scale chu
# shortcut: font phải đã cài trong Windows (SketchUp không báo lỗi nếu thiếu, tự dùng font khác); chữ một dòng.

require 'json'
require 'tmpdir'

module PhucBoTool
  module GoChu
    DEF = { 'text' => 'Chữ mẫu', 'font' => 'Montserrat', 'bold' => false, 'italic' => false,
            'height' => 100.0, 'depth' => 5.0, 'upright' => false }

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
      model.select_tool(Placer.new(g, p['upright'] ? true : false))
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      UI.messagebox('Lỗi: ' + e.message)
    end

    # Bước 1: chữ đi theo chuột, bấm để đặt. Bước 2: kéo chuột để scale (đầu phải của chữ bám theo chuột), bấm để xong.
    # Gõ số rồi Enter = chiều cao chữ (mm). Esc = huỷ hẳn.
    class Placer
      def initialize(group, upright)
        @g = group
        @rot = upright ? Geom::Transformation.rotation(ORIGIN, X_AXIS, 90.degrees) : Geom::Transformation.new
        @ip = Sketchup::InputPoint.new
        @phase = 0
        @done = false
        b = group.definition.bounds
        @w0 = [b.width, 1.mm].max
        @h0 = [b.height, 1.mm].max
        @pos = ORIGIN
        @s = 1.0
      end

      def activate
        Sketchup.status_text = 'Rê chuột đặt chữ, bấm để đặt. Esc = huỷ.'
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
        @g.transformation = Geom::Transformation.translation(@pos.to_a) * @rot * Geom::Transformation.scaling(@s)
      end

      def onMouseMove(_f, x, y, view)
        @ip.pick(view, x, y)
        return unless @ip.valid?
        if @phase == 0
          @pos = @ip.position
        else
          @s = [(@ip.position - @pos).length / @w0, 0.01].max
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
      end
    end
  end
end
