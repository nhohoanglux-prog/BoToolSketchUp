# encoding: UTF-8
# LENH: Xoá MỌI chú thích do tool diện tích tường tạo (2026-12-21)
# Thả file vào SketchUp. Không cần chọn gì. Ctrl+Z = trả lại. Không đụng tường hay bất cứ thứ gì khác.
# Chỉ xoá group có thuộc tính PhucDienTich/nhom (cả bản v1/v2 chữ 2D + số đo lẫn bản v3 chữ 3D),
# tìm ở cấp ngoài cùng và trong các group/component lồng nhau; xong thì gỡ tag "Chú thích diện tích tường" nếu trống.
# shortcut: CHƯA chạy trên SketchUp thật.
module PhucXoaChuThichTuong
  TAG = 'PhucDienTich'.freeze
  GR_NAME = 'Chú thích diện tích tường'.freeze

  def self.tim(entities, out, depth = 0)
    entities.each do |e|
      next unless e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
      if e.get_attribute(TAG, 'nhom')
        out << e
        next
      end
      next if depth >= 4
      es = e.is_a?(Sketchup::Group) ? e.entities : e.definition.entities
      tim(es, out, depth + 1)
    end
    out
  end

  def self.run
    model = Sketchup.active_model
    ds = tim(model.entities, [])
    if ds.empty?
      UI.messagebox('Không có chú thích diện tích tường nào để xoá.')
      return
    end
    model.start_operation('Xoá chú thích diện tích tường', true)
    begin
      n = ds.size
      ds.each { |g| g.erase! if g.valid? }
      tag = model.layers[GR_NAME]
      begin
        model.layers.remove(tag) if tag
      rescue StandardError
        nil
      end
      model.commit_operation
      UI.messagebox("Đã xoá #{n} nhóm chú thích diện tích tường. Tường không bị đụng.")
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
    end
  end
end

PhucXoaChuThichTuong.run
