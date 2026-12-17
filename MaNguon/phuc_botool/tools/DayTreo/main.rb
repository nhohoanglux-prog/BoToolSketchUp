# encoding: UTF-8
# @name: Móc dây treo (cáp căng)
# @group: Mô hình
# @desc: Treo lên trần: chọn trần rồi bấm từng điểm. Hoặc chọn nét trước để ra cáp căng.
# @version: 1.2.1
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

    def self.start_ceiling(model)
      r = UI.inputbox(['Đường kính cáp (mm, theo mô hình)'], [Sketchup.read_default('PhucDayTreo', 'd', 8.0).to_s], 'Treo lên trần')
      return unless r
      d = r[0].to_s.tr(',', '.').to_f
      return UI.messagebox('Đường kính phải lớn hơn 0.') unless d > 0
      Sketchup.write_default('PhucDayTreo', 'd', d)
      model.select_tool(CeilingTool.new(d.mm))
    end

    # cao độ trần ngay trên điểm p; trần cho bằng 1 điểm p0 và pháp tuyến n (nghiêng vẫn đúng)
    def self.ceil_z(p, p0, n)
      p0.z - (n.x * (p.x - p0.x) + n.y * (p.y - p0.y)) / n.z
    end

    # bấm trần trước, sau đó mỗi điểm bấm ra 1 dây thẳng đứng; chỉ thêm dây, không sửa hình có sẵn
    class CeilingTool
      def initialize(d)
        @d = d
        @p0 = @n = @p = nil
        @hidden = []
      end

      def activate
        say
      end

      def resume(view)
        say
        view.invalidate
      end

      def deactivate(view)
        show_ceiling(view.model)
        view.invalidate
      end

      def say(extra = nil)
        t = @p0 ? 'Bấm điểm trên vật cần treo. Xong bấm Esc hoặc Enter, trần hiện lại.' : 'Bấm vào TRẦN (mặt ngang hoặc hơi nghiêng) trước. Esc để thoát.'
        Sketchup.status_text = [extra, t].compact.join(' ')
      end

      def onCancel(reason, view)
        view.model.select_tool(nil) if reason == 0
      end

      def onReturn(view)
        view.model.select_tool(nil)
      end

      # ẩn trần để bấm điểm; các dây và lần hiện lại gộp chung 1 bước Ctrl+Z với lần ẩn
      def hide_ceiling(model, face, path)
        list = ceiling_parts(model, face, path)
        model.start_operation('Treo dây lên trần', true)
        @hidden = list.reject(&:hidden?)
        @hidden.each { |e| e.hidden = true }
        model.commit_operation
      end

      # cả tấm trần (đủ bề dày): group/component mỏng dẹt, không thì khối liền mỏng dẹt, cuối cùng mới 1 mặt
      def ceiling_parts(model, face, path)
        open = model.active_path || []
        tr = Geom::Transformation.new
        path[0...-1].each do |inst|
          tr *= inst.transformation
          next if open.include?(inst)
          bb = inst.definition.bounds
          return [inst] if flat?((0..7).map { |k| bb.corner(k).transform(tr) })
        end
        solid = face.all_connected.select { |e| e.respond_to?(:vertices) }
        pts = solid.flat_map(&:vertices).map { |v| v.position.transform(tr) }
        flat?(pts) ? solid : [face] + face.edges
      end

      # dày theo pháp tuyến trần nhỏ hơn 6% bề ngang
      def flat?(pts)
        d = pts.map { |p| @n.x * (p.x - @p0.x) + @n.y * (p.y - @p0.y) + @n.z * (p.z - @p0.z) }
        xs = pts.map(&:x)
        ys = pts.map(&:y)
        d.max - d.min < 0.06 * Math.hypot(xs.max - xs.min, ys.max - ys.min)
      end

      def show_ceiling(model)
        list = @hidden.select { |e| e.valid? && e.hidden? }
        @hidden = []
        return if list.empty?
        model.start_operation('Hiện lại trần', true, false, true)
        list.each { |e| e.hidden = false }
        model.commit_operation
      end

      def onMouseMove(_f, x, y, view)
        return unless @p0
        @p = target(view, x, y)
        view.invalidate
      end

      def onLButtonDown(_f, x, y, view)
        return pick_ceiling(view, x, y) unless @p0
        a = target(view, x, y)
        return say('Chưa trúng vật nào dưới trần.') unless a
        b = Geom::Point3d.new(a.x, a.y, DayTreo.ceil_z(a, @p0, @n))
        need = 2 * DayTreo.fit(@d)
        if b.z - a.z <= need
          UI.beep
          view.tooltip = 'Điểm quá sát trần'
          return say("Điểm quá sát trần (cần cách hơn #{(need / 1.mm).round} mm).")
        end
        model = view.model
        model.start_operation('Treo dây lên trần', true, false, true)
        DayTreo.build(model.active_entities, a, b, @d, 'Day treo tran')
        model.commit_operation
        say("Đã treo 1 dây dài #{((b.z - a.z) / 1.mm).round} mm.")
      rescue StandardError => e
        view.model.abort_operation
        UI.messagebox("Treo dây bị lỗi: #{e.message}")
      end

      def pick_ceiling(view, x, y)
        from, dir = view.pickray(x, y)
        hit = view.model.raytest([from, dir], true)
        face = hit && hit[1].last
        return say('Chưa trúng mặt, bấm vào giữa tấm trần.') unless face.respond_to?(:outer_loop)
        path = hit[1]
        tr = path[0...-1].reduce(Geom::Transformation.new) { |t, e| t * e.transformation }
        pts = face.outer_loop.vertices.map { |v| v.position.transform(tr) }
        # pháp tuyến tính từ đỉnh đã đổi toạ độ (đúng cả khi group bị co kéo lệch)
        n = Geom::Vector3d.new(0, 0, 0)
        pts.each_with_index do |p, k|
          q = pts[(k + 1) % pts.size]
          n = Geom::Vector3d.new(n.x + (p.y - q.y) * (p.z + q.z), n.y + (p.z - q.z) * (p.x + q.x), n.z + (p.x - q.x) * (p.y + q.y))
        end
        n.normalize!
        return say('Mặt này đứng quá, không làm trần được.') if n.z.abs < 0.2
        @p0 = pts[0]
        @n = n
        hide_ceiling(view.model, face, path)
        say('Đã chọn trần, đang tạm ẩn.')
      end

      # điểm trên vật nằm DƯỚI trần theo tia nhìn (xuyên qua trần), tự hít vào đỉnh gần con trỏ
      def target(view, x, y)
        from, dir = view.pickray(x, y)
        hit = nil
        50.times do
          hit = view.model.raytest([from, dir], true)
          break unless hit && hit[0].z > DayTreo.ceil_z(hit[0], @p0, @n) - 1.mm
          from = hit[0].offset(dir, 0.5.mm)
          hit = nil
        end
        return unless hit
        point, path = hit
        leaf = path.last
        return point unless leaf.respond_to?(:vertices)
        tr = path[0...-1].reduce(Geom::Transformation.new) { |t, e| t * e.transformation }
        near = leaf.vertices.map { |v| v.position.transform(tr) }.min_by { |p| dist(view, p, x, y) }
        dist(view, near, x, y) <= 12 ? near : point
      end

      def dist(view, p, x, y)
        s = view.screen_coords(p)
        Math.hypot(s.x - x, s.y - y)
      end

      def getExtents
        bb = Sketchup.active_model.bounds
        bb.add(@p, Geom::Point3d.new(@p.x, @p.y, DayTreo.ceil_z(@p, @p0, @n))) if @p
        bb
      end

      def draw(view)
        return unless @p
        top = Geom::Point3d.new(@p.x, @p.y, DayTreo.ceil_z(@p, @p0, @n))
        view.line_width = 2
        view.drawing_color = Sketchup::Color.new(230, 160, 0)
        view.draw(GL_LINES, @p, top)
        view.draw_points([@p, top], 8, 2, Sketchup::Color.new(230, 160, 0))
      end
    end

    def self.show
      model = Sketchup.active_model
      edges = model.selection.grep(Sketchup::Edge).select { |e| e.faces.empty? }
      return start_ceiling(model) if edges.empty?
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
