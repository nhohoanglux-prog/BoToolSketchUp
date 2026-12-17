# encoding: UTF-8
# @name: Diễn họa nét nhạt
# @group: Diễn họa
# @keywords: đẹp, tinh tế, x-ray, xray, mờ, mảnh, màu nhạt, thể hiện, bóng đổ, style
# @desc: Nét mảnh xám nhạt, màu nhạt, mặt đặc không nhìn xuyên. Bật tắt bóng đổ.
# @version: 1.0.1
# @date: 2026-12-17
# @icon: layers
# @module: PhucBoTool::NetNhat
require 'sketchup.rb'
require 'json'

module PhucBoTool
  module NetNhat
    TONES = { 'be' => [238, 226, 208], 'go' => [230, 207, 176], 'trang' => [248, 247, 244], 'xam' => [224, 224, 222] }.freeze unless defined?(TONES)
    RO_KEYS = %w[RenderMode ModelTransparency FaceFrontColor FaceBackColor EdgeColorMode ForegroundColor DrawSilhouettes
                 ExtendLines DrawDepthQue DrawLineEnds JitterEdges BackgroundColor DrawHorizon DrawGround DisplayFog].freeze unless defined?(RO_KEYS)
    SH_KEYS = %w[DisplayShadows UseSunForAllShading Light Dark].freeze unless defined?(SH_KEYS)
    DICT = 'PhucNetNhat'.freeze unless defined?(DICT)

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
      old = { 'ro' => RO_KEYS.map { |k| [k, pack(ro[k])] }, 'sh' => SH_KEYS.map { |k| [k, sh[k]] } }
      model.set_attribute(DICT, 'old', JSON.generate(old))
    end

    def self.put(target, key, value)
      target[key] = value
    rescue StandardError => e
      puts "NetNhat: không đặt được #{key}: #{e.message}"
    end

    def self.apply(tone, line, shadow)
      model = Sketchup.active_model
      save_old(model)
      ro = model.rendering_options
      face = Sketchup::Color.new(*TONES.fetch(tone, TONES['be']))
      g = [[line.to_i, 60].max, 210].min
      {
        'RenderMode' => 5, 'ModelTransparency' => false, 'FaceFrontColor' => face, 'FaceBackColor' => face,
        'EdgeColorMode' => 1, 'ForegroundColor' => Sketchup::Color.new(g, g, g), 'DrawSilhouettes' => false,
        'ExtendLines' => false, 'DrawDepthQue' => false, 'DrawLineEnds' => false, 'JitterEdges' => false,
        'BackgroundColor' => Sketchup::Color.new(255, 255, 255), 'DrawHorizon' => false, 'DrawGround' => false,
        'DisplayFog' => false
      }.each { |k, v| put(ro, k, v) }
      sh = model.shadow_info
      { 'UseSunForAllShading' => true, 'Light' => 35, 'Dark' => 70, 'DisplayShadows' => shadow ? true : false }
        .each { |k, v| put(sh, k, v) }
      model.active_view.invalidate
    end

    def self.shadow(on)
      model = Sketchup.active_model
      save_old(model)
      put(model.shadow_info, 'DisplayShadows', on ? true : false)
      model.active_view.invalidate
    end

    def self.restore
      model = Sketchup.active_model
      raw = model.get_attribute(DICT, 'old')
      return false unless raw
      old = JSON.parse(raw)
      old['ro'].each { |k, v| put(model.rendering_options, k, unpack(v)) }
      old['sh'].each { |k, v| put(model.shadow_info, k, v) }
      model.delete_attribute(DICT, 'old')
      model.active_view.invalidate
      true
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Diễn họa nét nhạt', preferences_key: 'PhucNetNhat',
                                width: 300, height: 380, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('apply') { |_, tone, line, shadow| apply(tone.to_s, line, shadow) }
      @dlg.add_action_callback('shadow') { |_, on| shadow(on) }
      @dlg.add_action_callback('restore') do |_|
        UI.messagebox('Chưa có gì để trả lại.') unless restore
      end
      @dlg.add_action_callback('ready') do |_|
        @dlg.execute_script("setShadow(#{Sketchup.active_model.shadow_info['DisplayShadows'] ? 'true' : 'false'})")
      end
      @dlg.show
    end
  end
end
