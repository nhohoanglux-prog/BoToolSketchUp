# encoding: UTF-8
# @name: Tắt thanh công cụ
# @group: Tiện ích
# @desc: Một bấm tắt hết thanh công cụ plugin, tắt luôn cả lần mở sau. Bấm lần nữa để bật lại.
# @version: 1.1.2
# @date: 2026-12-13
# @icon: minimize
# @module: PhucBoTool::TatThanhCongCu

module PhucBoTool
  module TatThanhCongCu
    PREF = 'PhucBoTool' unless defined?(PREF)
    KEY = 'thanh_da_tat' unless defined?(KEY)

    HOLD = 'thanh_giu_tat' unless defined?(HOLD)

    # shortcut: chỉ thấy thanh do plugin tạo (Ruby); thanh gốc của SketchUp giữ nguyên.
    def self.bars
      ObjectSpace.each_object(UI::Toolbar).reject { |t| t.name == 'Bộ Tool SketchUp' }
    end

    def self.saved
      Sketchup.read_default(PREF, KEY, '').to_s.unpack1('m').to_s.force_encoding('UTF-8').split("\n")
    end

    def self.hide_on
      on = bars.select(&:visible?)
      Sketchup.write_default(PREF, KEY, [(saved | on.map(&:name)).join("\n")].pack('m0')) unless on.empty?
      bars.each(&:hide) # tắt cả thanh báo "đang ẩn" mà vẫn còn trên màn hình
      on.size
    end

    # Gọi lúc mở SketchUp: plugin nào tự bật thanh lại thì tắt tiếp.
    def self.keep_off
      return unless Sketchup.read_default(PREF, HOLD, false) == true
      hide_on
    end

    def self.show
      if bars.any?(&:visible?) || Sketchup.read_default(PREF, HOLD, false) != true
        n = hide_on
        Sketchup.write_default(PREF, HOLD, true)
        PhucBoTool.once(1.5) { keep_off } if PhucBoTool.respond_to?(:once) # quét lại lần nữa
        Sketchup.status_text = "Đã tắt #{n} thanh, lần mở sau cũng tắt. Bấm lần nữa để bật lại."
      else
        names = saved
        back = bars.select { |t| names.include?(t.name) }
        back.each(&:show)
        Sketchup.write_default(PREF, HOLD, false)
        Sketchup.write_default(PREF, KEY, '')
        Sketchup.status_text = "Đã bật lại #{back.size} thanh công cụ."
      end
    end
  end
end
