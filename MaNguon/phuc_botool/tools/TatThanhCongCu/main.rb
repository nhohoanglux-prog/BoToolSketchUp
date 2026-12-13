# encoding: UTF-8
# @name: Tắt thanh công cụ
# @group: Tiện ích
# @desc: Một bấm tắt hết thanh công cụ của plugin, bấm lần nữa bật lại đúng những thanh vừa tắt.
# @version: 1.0.0
# @date: 2026-12-13
# @icon: minimize
# @module: PhucBoTool::TatThanhCongCu

module PhucBoTool
  module TatThanhCongCu
    PREF = 'PhucBoTool' unless defined?(PREF)
    KEY = 'thanh_da_tat' unless defined?(KEY)

    # shortcut: chỉ thấy thanh do plugin tạo (Ruby); thanh gốc của SketchUp giữ nguyên.
    def self.show
      bars = ObjectSpace.each_object(UI::Toolbar).reject { |t| t.name == 'Bộ Tool SketchUp' }
      on = bars.select(&:visible?)
      if on.empty?
        names = Sketchup.read_default(PREF, KEY, '').to_s.unpack1('m').to_s.force_encoding('UTF-8').split("\n")
        back = bars.select { |t| names.include?(t.name) }
        back.each(&:show)
        Sketchup.status_text = "Đã bật lại #{back.size} thanh công cụ."
      else
        Sketchup.write_default(PREF, KEY, [on.map(&:name).join("\n")].pack('m0'))
        on.each(&:hide)
        Sketchup.status_text = "Đã tắt #{on.size} thanh. Bấm lần nữa để bật lại."
      end
    end
  end
end
