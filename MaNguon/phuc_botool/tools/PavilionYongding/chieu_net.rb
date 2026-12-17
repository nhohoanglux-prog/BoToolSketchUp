# encoding: UTF-8
# Chiếu nét CAD lên địa hình (từ mô hình Yongding, Claude viết), bỏ menu riêng.
module PhucBoTool
module PavilionYongding
module ChieuNet
  BUOC = 1.0 unless defined?(BUOC) # mét giữa hai điểm lấy mẫu
  NANG = 0.05 unless defined?(NANG) # mét nâng lên khỏi mặt
  def self.collect(ents, tr, out)
    ents.each do |e|
      if e.is_a?(Sketchup::Edge)
        out << [e.start.position.transform(tr), e.end.position.transform(tr)]
      elsif e.is_a?(Sketchup::Group)
        collect(e.entities, tr * e.transformation, out)
      elsif e.is_a?(Sketchup::ComponentInstance)
        collect(e.definition.entities, tr * e.transformation, out)
      end
    end
  end
  def self.ground(m, x, y)
    pt = Geom::Point3d.new(x, y, 2000.m)
    6.times do
      hit = m.raytest([pt, Geom::Vector3d.new(0, 0, -1)])
      return nil unless hit
      skip = hit[1].any? { |e| e.is_a?(Sketchup::ComponentInstance) }
      return hit[0] unless skip
      pt = Geom::Point3d.new(x, y, hit[0].z - 0.01.m)
    end
    nil
  end
  def self.run
    m = Sketchup.active_model
    segs = []
    collect(m.selection.to_a, Geom::Transformation.new, segs)
    if segs.empty?
      UI.messagebox("Hãy chọn nét (edge) hoặc group chứa nét trước.")
      return
    end
    m.start_operation("Chiếu nét lên địa hình", true)
    g = m.active_entities.add_group
    g.name = "Nét đã chiếu lên địa hình"
    tag = m.layers["Nét CAD đã chiếu"] || m.layers.add("Nét CAD đã chiếu")
    g.layer = tag
    miss = 0
    segs.each do |a, b|
      len = a.distance(b)
      n = [(len / BUOC.m).ceil, 1].max
      pts = []
      (0..n).each do |i|
        t = i.to_f / n
        x = a.x + (b.x - a.x) * t
        y = a.y + (b.y - a.y) * t
        h = ground(m, x, y)
        if h
          pts << Geom::Point3d.new(x, y, h.z + NANG.m)
        else
          miss += 1
        end
      end
      g.entities.add_curve(pts) if pts.size > 1
    end
    m.commit_operation
    UI.messagebox("Xong: #{segs.size} đoạn nét đã chiếu." + (miss > 0 ? " #{miss} điểm không chạm địa hình (ngoài vùng địa hình)." : ""))
  end
end
end
end
