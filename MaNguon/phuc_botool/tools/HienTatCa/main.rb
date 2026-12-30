# encoding: UTF-8
# @name: Hiện hết vật bị ẩn
# @group: Tiện ích
# @keywords: bỏ ẩn, unhide, mất vật, không thấy, tag, layer, ẩn
# @desc: Một bấm hiện lại mọi vật bị ẩn, kể cả trong group/component, và bật lại các tag đang tắt. Ctrl+Z trả lại.
# @version: 1.0.0
# @date: 2026-12-30
# @icon: eye
# @module: PhucBoTool::HienTatCa
require 'sketchup.rb'

module PhucBoTool
  module HienTatCa
    # Danh sách cần làm: [vật đang ẩn, nét ẩn trên mặt còn hiện (nét giấu cố ý), tag/thư mục tag đang tắt]
    def self.scan(model)
      items = []
      lines = []
      lists = [model.entities] + model.definitions.reject { |d| d.instances.empty? }.map(&:entities)
      lists.each do |ents|
        ents.each do |e|
          next unless e.respond_to?(:hidden?) && e.hidden?
          if e.is_a?(Sketchup::Edge) && !e.faces.empty? && e.faces.none?(&:hidden?)
            lines << e
          else
            items << e
          end
        end
      end
      off = model.layers.to_a.reject(&:visible?)
      off += folders(model.layers).reject(&:visible?)
      [items, lines, off]
    end

    def self.folders(parent) # thư mục tag (SketchUp 2021 trở lên)
      return [] unless parent.respond_to?(:folders)
      parent.folders.to_a.flat_map { |f| [f] + folders(f) }
    end

    # Trả số vật không hiện được.
    def self.apply(model, items, off)
      failed = 0
      model.start_operation('Hiện hết vật bị ẩn', true)
      begin
        off.each { |t| t.visible = true }
        items.each do |e|
          begin
            e.hidden = false if e.valid?
          rescue StandardError => err
            failed += 1
            puts "HienTatCa: #{err.message}"
          end
        end
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end
      model.active_view.invalidate
      failed
    end

    def self.show
      return if @busy
      @busy = true
      model = Sketchup.active_model
      items, lines, off = scan(model)
      if !lines.empty? && UI.messagebox(
        "Có #{lines.size} nét đang ẩn nằm trên mặt đang hiện (thường là nét giấu cho đẹp mặt cong, địa hình).\n\n" \
        "Hiện luôn các nét này?\n(Chọn Không nếu chỉ cần lấy lại vật thể bị ẩn.)", MB_YESNO) == IDYES
        items += lines
      end
      if items.empty? && off.empty?
        UI.messagebox('Không có vật nào đang bị ẩn, không có tag nào đang tắt.')
      else
        failed = apply(model, items, off)
        msg = "Đã hiện lại #{items.size - failed} vật bị ẩn, bật lại #{off.size} tag."
        msg += "\nTag vừa bật: #{off.map(&:name).first(10).join(', ')}#{off.size > 10 ? '...' : ''}" unless off.empty?
        msg += "\n#{failed} vật không hiện được (có thể đang khóa)." if failed > 0
        UI.messagebox("#{msg}\n\nBấm Ctrl+Z một lần để trả lại như trước.")
      end
    ensure
      @busy = false
    end
  end
end
