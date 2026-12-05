# encoding: UTF-8
# @name: Ghi chú: tắt, bật, xoá
# @group: Mô hình
# @desc: Tắt, bật hoặc xoá chữ ghi chú và đường kích thước trong từng vật đang chọn hoặc cả mô hình.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: eye
# @module: PhucBoTool::GhiChu
require 'json'
load File.join(File.dirname(__FILE__), '..', '..', 'tach_rieng.rb')

module PhucBoTool
  module GhiChu
    DIR = File.dirname(__FILE__) unless defined?(DIR)

    def self.wanted?(e, opt)
      (opt[:text] && e.is_a?(Sketchup::Text)) || (opt[:dim] && e.is_a?(Sketchup::Dimension))
    end

    def self.holder?(e)
      e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
    end

    # definition này (kể cả con) có ghi chú cần xử lý không
    def self.has_notes?(d, opt, memo)
      return memo[d] if memo.key?(d)
      memo[d] = false
      memo[d] = d.entities.any? { |e| wanted?(e, opt) || (holder?(e) && has_notes?(e.definition, opt, memo)) }
    end

    def self.collect(list, opt, out = {}, seen = {})
      list.to_a.each do |e|
        if wanted?(e, opt)
          out[e] = true
        elsif holder?(e) && !e.locked? && !seen[e.definition]
          seen[e.definition] = true
          collect(e.definition.entities, opt, out, seen)
        end
      end
      out.keys
    end

    def self.apply(p)
      model = Sketchup.active_model
      opt = { text: p['text'], dim: p['dim'] }
      return report('Hãy tick "Chữ ghi chú" hoặc "Đường kích thước".') unless opt[:text] || opt[:dim]
      whole = p['scope'] == 'all'
      list = whole ? model.entities.to_a : model.selection.to_a
      return report('Chưa chọn vật nào. Kéo khung quanh phương án cần chỉnh rồi bấm lại.') if list.empty?
      act = p['act']
      count = collect(list, opt).size
      return report('Không thấy ghi chú nào trong vùng này.') if count == 0
      if act == 'erase'
        where = whole ? 'CẢ MÔ HÌNH' : 'vật đang chọn'
        return report('Đã huỷ.') unless UI.messagebox("XOÁ #{count} ghi chú trong #{where}? Chỉ muốn giấu đi thì chọn No rồi bấm \"Tắt\".", MB_YESNO) == IDYES
      end
      model.start_operation('Ghi chú', true)
      unless whole
        memo = {}
        # tách khỏi bản copy khác, chỉ những group có chứa ghi chú
        PhucBoTool::TachRieng.run(list, ->(d) { has_notes?(d, opt, memo) })
      end
      notes = collect(list, opt)
      if act == 'erase'
        notes.group_by(&:parent).each do |parent, items|
          parent.entities.erase_entities(items) # parent là mô hình hoặc definition
        end
      else
        notes.each { |e| e.hidden = (act == 'off') }
      end
      model.commit_operation
      word = { 'off' => 'Đã tắt', 'on' => 'Đã bật', 'erase' => 'Đã xoá' }[act]
      report("#{word} #{notes.size} ghi chú. Ctrl+Z để hoàn tác.")
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      report("Lỗi: #{e.message}")
    end

    def self.report(text)
      @dlg.execute_script("show(#{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text
      text
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Ghi chú', preferences_key: 'PhucGhiChu',
                                resizable: true, width: 360, height: 440)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('apply') { |_c, json| apply(JSON.parse(json)) }
      @dlg.show
    end
  end
end
