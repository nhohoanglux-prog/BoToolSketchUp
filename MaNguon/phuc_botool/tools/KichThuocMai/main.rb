# encoding: UTF-8
# @name: Ghi kích thước mái
# @group: Làm mô hình
# @desc: Tự tìm khối mái chưa ghi số, copy ra kế bên, tô mỗi mái một màu và ghi kích thước cùng màu.
# @version: 1.0.2
# @date: 2026-12-30
# @icon: ruler
# @module: PhucBoTool::KichThuocMai
# @keywords: mai, kich thuoc, dinh vi, mo hinh, dim
require 'sketchup.rb'
load File.join(File.dirname(__FILE__), 'core.rb')

module PhucBoTool
  module KichThuocMai
    DICT = 'PhucKichThuocMai' unless defined?(DICT)

    def self.colors
      [['đỏ', [220, 40, 40]], ['xanh lá', [30, 150, 60]], ['xanh dương', [30, 90, 220]],
       ['tím', [140, 50, 180]], ['cam', [235, 130, 20]], ['hồng', [220, 60, 140]]]
    end

    def self.mm(p)
      [p.x.to_mm, p.y.to_mm, p.z.to_mm]
    end

    def self.point(p)
      Geom::Point3d.new(p[0].mm, p[1].mm, p[2].mm)
    end

    def self.box3(bounds)
      a = mm(bounds.min)
      b = mm(bounds.max)
      (0..2).map { |k| [a[k], b[k]] }
    end

    def self.group?(e)
      e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
    end

    # bản copy do tool tạo (kể cả bản làm thử có nhãn PhucKichThuoc pa=3) thì không quét
    def self.copy?(e)
      return true if e.get_attribute(DICT, 'key') || e.name.to_s.start_with?('Ban copy')
      # bản copy làm tay (có hình khối) thì bỏ; nhóm chỉ chứa kích thước vẫn đọc để biết khối đã ghi
      e.get_attribute('PhucKichThuoc', 'pa') && e.definition.entities.any? { |c| c.is_a?(Sketchup::Face) || group?(c) } ? true : false
    end

    def self.shown?(e)
      !e.hidden? && !(e.respond_to?(:layer) && e.layer && !e.layer.visible?)
    end

    def self.faces(entities, tr)
      entities.grep(Sketchup::Face).select { |f| shown?(f) }.map do |f|
        [f, f.outer_loop.vertices.map { |v| mm(v.position.transform(tr)) }]
      end
    end

    # gom tường, tấm mái và đầu mút kích thước đã có, theo toạ độ thế giới
    def self.scan(entities, tr, data)
      own = faces(entities, tr).map { |_, p| p }
      roof = Core.roof_polys(own)
      data[:roofs] << roof.flatten(1) if roof
      own.each { |p| (w = Core.wall(p)) && data[:walls] << w }
      entities.each do |e|
        next unless shown?(e)
        if e.is_a?(Sketchup::DimensionLinear)
          [e.start, e.end].each { |end_| data[:dims] << mm(end_[1].transform(tr)) }
        elsif group?(e) && !copy?(e)
          scan(e.definition.entities, tr * e.transformation, data)
        end
      end
    end

    # tách riêng bản copy (không đụng bản gốc) rồi gom các tấm mái trong đó
    def self.roofs_in(inst, tr, out)
      inst.make_unique
      ents = inst.definition.entities
      own = faces(ents, tr)
      if Core.roof_polys(own.map { |_, p| p })
        tilted = own.select { |_, p| Core.normal(p)[2].abs > 0.2 }
        Core.components(tilted.map { |_, p| p }).each do |ids|
          out << { faces: ids.map { |i| tilted[i][0] }, polys: ids.map { |i| tilted[i][1] } }
        end
      end
      ents.to_a.each { |e| roofs_in(e, tr * e.transformation, out) if group?(e) && shown?(e) }
    end

    def self.material(model, i)
      name, rgb = i < 0 ? ['đen', [20, 20, 20]] : colors[i % colors.size]
      mat = model.materials["KTMai #{name}"] || model.materials.add("KTMai #{name}")
      mat.color = Sketchup::Color.new(*rgb)
      mat.alpha = i < 0 ? 1.0 : 0.55
      [name, mat]
    end

    def self.build(model, box)
      reg = Core.region(box)
      key = [box[:ax], box[:s0].round, box[:s1].round, box[:top].round, box[:a].round].join(',')
      model.entities.grep(Sketchup::Group).select { |g| g.get_attribute(DICT, 'key') == key }.each(&:erase!)
      all = model.entities.to_a.select { |e| e.respond_to?(:bounds) && shown?(e) }
      parts = all.select { |e| group?(e) && !copy?(e) && Core.inside?(box3(e.bounds), reg) }
      return 0 if parts.empty?
      others = (all - parts).reject { |e| e.is_a?(Sketchup::DimensionLinear) || e.is_a?(Sketchup::Text) }.map { |e| box3(e.bounds) }
      vec = Core.spot(reg, others)
      shift = Geom::Transformation.translation(Geom::Vector3d.new(vec[0].mm, vec[1].mm, vec[2].mm))

      copy = model.entities.add_group
      copy.name = 'Ban copy mai + kich thuoc'
      copy.set_attribute(DICT, 'key', key)
      roofs = []
      parts.each do |e|
        inst = copy.entities.add_instance(e.definition, shift * e.transformation)
        inst.material = e.material
        inst.layer = e.layer
        roofs_in(inst, inst.transformation, roofs)
      end
      roofs.sort_by! { |r| -Core.range(r[:polys].flatten(1), 2)[1] }

      moved = box.dup
      o = 1 - box[:ax]
      [:s0, :s1, :e0, :e1].each { |k| moved[k] += vec[box[:ax]] }
      [:a, :b, :back].each { |k| moved[k] += vec[o] }

      holder = copy.entities.add_group
      holder.name = 'Kich thuoc'
      groups = {}
      roofs.each_with_index do |r, i|
        name, mat = material(model, i)
        r[:faces].each { |f| f.material = mat; f.back_material = mat }
        groups[i] = [holder.entities.add_group, mat]
        groups[i][0].name = "Mai #{i + 1} - #{name}"
      end
      groups[-1] = [holder.entities.add_group, material(model, -1)[1]]
      groups[-1][0].name = 'De'

      total = 0
      Core.dims(moved, roofs.map { |r| r[:polys] }).each do |a, b, off, i, text|
        g, mat = groups[i]
        d = g.entities.add_dimension_linear(point(a), point(b), Geom::Vector3d.new(off[0].mm, off[1].mm, off[2].mm))
        d.has_aligned_text = false
        d.arrow_type = Sketchup::Dimension::ARROW_CLOSED
        d.material = mat
        if text
          d.text_position = text == :end ? Sketchup::DimensionLinear::TEXT_OUTSIDE_END : Sketchup::DimensionLinear::TEXT_OUTSIDE_START
        end
        total += 1
      end
      total
    end

    def self.find(model)
      data = { walls: [], roofs: [], dims: [] }
      scan(model.entities, Geom::Transformation.new, data)
      all = Core.boxes(data[:roofs], data[:walls])
      [all, all.reject { |b| Core.done?(b, data[:dims]) }]
    end

    def self.nearest_view(model, boxes)
      t = mm(model.active_view.camera.target)
      boxes.min_by do |b|
        r = Core.region(b)
        Core.dist(t, r.map { |lo, hi| (lo + hi) / 2.0 })
      end
    end

    def self.show
      model = Sketchup.active_model
      all, todo = find(model)
      if todo.empty?
        UI.messagebox(all.empty? ? 'Không thấy khối mái nào (cần mái dốc nằm giữa hai tường bên, đang hiện).' : "Thấy #{all.size} khối mái, khối nào cũng đã có kích thước.")
        return
      end
      if todo.size > 1
        ans = UI.messagebox("Thấy #{todo.size} khối mái chưa ghi kích thước.\nCó = làm tất cả.\nKhông = chỉ khối gần tâm màn hình.", MB_YESNOCANCEL)
        return if ans == IDCANCEL
        todo = [nearest_view(model, todo)] if ans == IDNO
      end
      model.start_operation('Ghi kích thước mái', true)
      begin
        counts = todo.map { |box| build(model, box) }
        model.commit_operation
      rescue StandardError => e
        model.abort_operation
        UI.messagebox("Không ghi được: #{e.message}")
        return
      end
      UI.messagebox("Đã copy #{counts.count { |n| n > 0 }} khối ra kế bên, ghi #{counts.sum} kích thước. Ctrl+Z một lần là mất.")
    end
  end
end
