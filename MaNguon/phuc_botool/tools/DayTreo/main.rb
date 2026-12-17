# encoding: UTF-8
# @name: Móc dây treo (cáp căng)
# @group: Mô hình
# @desc: Chọn nét, ra đoạn cáp căng có móc treo, khuyên và ống kẹp ở hai đầu.
# @version: 1.0.0
# @date: 2026-12-17
# @icon: layers
# @module: PhucBoTool::DayTreo
require 'sketchup.rb'

module PhucBoTool
  module DayTreo
    # dùng lại hàm dựng trụ, vòng, ống cong, vật liệu của bộ Pavilion Yongding
    load File.join(File.dirname(__FILE__.dup.force_encoding('UTF-8')), '..', 'PavilionYongding', 'mai.rb')
    M = PhucBoTool::PavilionYongding::Mai unless defined?(M)
    K = 100.0 unless defined?(K) # dựng to 100 lần rồi thu lại, tránh SketchUp mất mặt khi cáp rất nhỏ

    # chiều dài một đầu (móc + khuyên + ống kẹp)
    def self.fit(d)
      10.5 * d
    end

    # móc tại điểm p, hướng u chạy vào dây
    def self.end_fitting(ents, p, u, d)
      r = 1.5 * d
      v = M.perp(u)
      w = (u * v).normalize
      M.cyl(ents, p, u, 2.5 * d, 0.5 * d, 24)                                   # bản đế
      M.cyl(ents, p, u, 0.4 * d, r)                                             # cổ móc
      M.bent_tube(ents, p.offset(u, 2 * r), w, u.reverse, r, 0.0, 270.degrees, 0.4 * d) # móc hở
      M.torus(ents, p.offset(u, 4 * r), v, r, d / 2.0)                          # khuyên cáp móc vào
      M.cyl(ents, p.offset(u, 5 * r), u, 0.9 * d, 3 * d)                        # ống kẹp
    end

    def self.build(ents, a, b, d, name)
      s = Geom::Transformation.scaling(ORIGIN, K)
      a = a.transform(s); b = b.transform(s); d *= K
      u = b - a
      len = u.length
      u.normalize!
      g = ents.add_group
      g.name = name
      end_fitting(g.entities, a, u, d)
      end_fitting(g.entities, b, u.reverse, d)
      M.cyl(g.entities, a.offset(u, fit(d)), u, d / 2.0, len - 2 * fit(d))      # đoạn cáp căng
      M.paint_deep!(g, M.steel_mat)
      g.transform!(Geom::Transformation.scaling(ORIGIN, 1.0 / K))
      g
    end

    def self.show
      model = Sketchup.active_model
      edges = model.selection.grep(Sketchup::Edge).select { |e| e.faces.empty? }
      if edges.empty?
        UI.messagebox("Chọn các NÉT rời (không dính mặt) rồi bấm lại tool.\nNét nằm trong group thì mở group ra rồi chọn.")
        return
      end
      r = UI.inputbox(['Đường kính cáp (mm, theo mô hình)', 'Giữ nét cũ (ẩn đi)'],
                      [Sketchup.read_default('PhucDayTreo', 'd', 8.0).to_s, 'Có'], ['', 'Có|Không'], 'Móc dây treo')
      return unless r
      d = r[0].to_s.tr(',', '.').to_f
      return UI.messagebox('Đường kính phải lớn hơn 0.') unless d > 0
      Sketchup.write_default('PhucDayTreo', 'd', d)
      short = edges.select { |e| e.length <= 2 * fit(d.mm) }
      ok = edges - short
      model.start_operation('Móc dây treo', true)
      ok.each_with_index do |e, i|
        a, b = e.vertices.map(&:position)
        build(e.parent.entities, a, b, d.mm, format('Day treo %03d', i + 1))
        e.layer = M.backup_layer if r[1] == 'Có'
      end
      model.commit_operation
      msg = "Đã dựng #{ok.size} dây cáp Ø#{d} mm."
      msg += "\n#{short.size} nét quá ngắn (cần dài hơn #{(21 * d).round} mm), chưa dựng." unless short.empty?
      UI.messagebox(msg)
    rescue StandardError => e
      model.abort_operation
      UI.messagebox("Móc dây treo bị lỗi: #{e.message}")
    end
  end
end
