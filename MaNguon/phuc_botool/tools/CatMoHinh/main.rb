# encoding: UTF-8
# @name: Cắt mô hình
# @group: Mô hình
# @keywords: cắt, chia, tách, phần, in 3d, bambu, khổ bàn, đường cắt, vách
# @desc: Chọn khối (group/component), vẽ đường cắt trên mặt bằng; mô hình tách thành các phần group riêng (cắt thẳng đứng, nhánh chữ T/Y được).
# @version: 1.0.0
# @date: 2026-12-17
# @icon: scissors
# @module: PhucBoTool::CatMoHinh
load File.join(__dir__, 'plan.rb')
load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module CatMoHinh
    PL = Plan unless defined?(PL)

    def self.fl(p)
      [p.x.to_f, p.y.to_f]
    end

    # điểm nằm sâu trong mặt (trọng tâm tam giác lớn nhất), dùng để biết mặt ở phía nào của đường cắt
    def self.inner_xy(face)
      m = face.mesh(0)
      best = nil
      area = -1.0
      m.polygons.each do |t|
        a, b, c = t.map { |i| m.points[i.abs - 1] }
        n = (b - a).cross(c - a)
        s = n.length
        if s > area
          area = s
          best = [(a.x + b.x + c.x) / 3.0, (a.y + b.y + c.y) / 3.0]
        end
      end
      best || fl(face.vertices[0].position)
    end

    # nhóm lồng nhau -> tách phẳng thành mặt + cạnh (chỉ làm trên bản sao)
    def self.flatten(ents)
      loop do
        nested = (ents.grep(Sketchup::Group) + ents.grep(Sketchup::ComponentInstance)).select { |n| n.valid? && !n.locked? }
        break if nested.empty?
        nested.each { |n| n.explode if n.valid? }
      end
    end

    # bản sao phẳng, đặt ở gốc toạ độ (local = thế giới), từ nhóm/component nguồn
    def self.working_copy(model, src)
      g = model.active_entities.add_group
      g.entities.add_instance(src.definition, src.transformation)
      flatten(g.entities)
      g
    end

    def self.cut_piece(piece, cut, z0, z1, cap)
      g = piece[:group]
      ents = g.entities
      knife = ents.add_group
      e = cut[:ext]
      (0...e.size - 1).each do |i|
        a = Geom::Point3d.new(e[i][0], e[i][1], z0)
        b = Geom::Point3d.new(e[i + 1][0], e[i + 1][1], z0)
        c = Geom::Point3d.new(e[i + 1][0], e[i + 1][1], z1)
        d = Geom::Point3d.new(e[i][0], e[i][1], z1)
        knife.entities.add_face(a, b, c, d)
      end
      same = Geom::Transformation.new
      ents.intersect_with(false, same, ents, same, false, [knife])
      knife.erase!
      other = g.copy
      other.make_unique if other.respond_to?(:make_unique)
      [[g, cut[:left]], [other, cut[:right]]].map do |grp, poly|
        keep_side(grp, poly, cut, cap)
        { group: grp, cons: piece[:cons] + [poly] }
      end
    end

    def self.keep_side(grp, poly, cut, cap)
      ents = grp.entities
      gone = ents.grep(Sketchup::Face).select { |f| !PL.inside?(inner_xy(f), poly) }
      ents.erase_entities(gone) unless gone.empty?
      loose = ents.grep(Sketchup::Edge).select { |ed| ed.faces.empty? }
      ents.erase_entities(loose) unless loose.empty?
      return unless cap
      open = ents.grep(Sketchup::Edge).select do |ed|
        ed.faces.size == 1 &&
          PL.dist_line(fl(ed.start.position), cut[:pts] + [cut[:ext][-1]]) < 0.02 &&
          PL.dist_line(fl(ed.end.position), cut[:pts] + [cut[:ext][-1]]) < 0.02
      end
      open.each { |ed| ed.find_faces if ed.valid? }
    end

    def self.ask
      r = UI.inputbox(['Bịt kín mặt cắt (thử; mô hình hở có thể bịt sai)', 'Ẩn mô hình gốc sau khi cắt'],
                      ['Không', 'Có'], ['Không|Có', 'Có|Không'], 'Cắt mô hình')
      r ? { cap: r[0] == 'Có', hide: r[1] == 'Có' } : nil
    end

    def self.run(model, sources, lines, opt)
      bb = Geom::BoundingBox.new
      sources.each { |s| bb.add(s.bounds) }
      reach = bb.diagonal * 4
      cuts = PL.cuts(lines, reach)
      return UI.messagebox('Cần ít nhất một đường cắt có 2 điểm trở lên.') if cuts.empty?
      z0 = bb.min.z - 100.0
      z1 = bb.max.z + 100.0
      steps = []
      model.start_operation('Cắt mô hình', true)
      @op_open = true
      made = []
      sources.each_with_index do |src, si|
        pieces = nil
        steps << ["Chép và làm phẳng #{si + 1}/#{sources.size}", lambda do
          pieces = [{ group: working_copy(model, src), cons: [] }]
        end]
        cuts.each_with_index do |cut, ci|
          steps << ["Cắt #{si + 1}/#{sources.size}: đường #{ci + 1}/#{cuts.size} (có thể mất vài chục giây)", lambda do
            nxt = []
            pieces.each do |pc|
              if PL.hits?(cut, pc[:cons])
                nxt.concat(cut_piece(pc, cut, z0, z1, opt[:cap]))
              else
                nxt << pc
              end
            end
            pieces = nxt
          end]
        end
        steps << ["Đặt tên #{si + 1}/#{sources.size}", lambda do
          base = src.name.to_s.empty? ? 'Khoi' : src.name
          pieces.each_with_index do |pc, i|
            pc[:group].name = "#{base}_Phan#{i + 1}"
            pc[:group].layer = src.layer
            made << pc[:group]
          end
          src.visible = false if opt[:hide]
        end]
      end
      chain(model, steps, made)
    end

    def self.chain(model, steps, made)
      n = steps.size
      i = 0
      began = Time.now
      runner = nil
      runner = lambda do
        if i >= n
          model.commit_operation
          @op_open = false
          Sketchup.status_text = ''
          model.selection.clear
          model.selection.add(made.select(&:valid?))
          UI.messagebox("Xong (#{(Time.now - began).round(1)} giây): tách thành #{made.size} phần, đang được chọn.\nMỗi phần là một group tên *_Phan1, *_Phan2... Ctrl+Z để hoàn tác cả lần cắt.\nBản gốc đã ẩn (không xoá); mô hình hở thì mặt cắt chưa bịt kín.")
          return
        end
        Sketchup.status_text = "Cắt mô hình: #{steps[i][0]}  [#{i * 100 / n}%]"
        PhucBoTool.once(0.2) do
          begin
            steps[i][1].call
            i += 1
            runner.call
          rescue StandardError => e
            model.abort_operation if @op_open
            @op_open = false
            Sketchup.status_text = ''
            UI.messagebox("Không cắt được: #{e.message}")
          end
        end
      end
      runner.call
    end

    class Drawer
      def initialize(sources)
        @sources = sources
        bb = Geom::BoundingBox.new
        sources.each { |s| bb.add(s.bounds) }
        @bb = bb
        @lines = []
        @cur = []
        @ip = Sketchup::InputPoint.new
      end

      def activate
        status
      end

      def status
        Sketchup.status_text = if @cur.empty?
          @lines.empty? ? 'Bấm các điểm của đường cắt thứ nhất (vẽ đường CHÍNH trước, nhánh sau). Enter hoặc bấm đúp: xong đường.' :
                          "Đã có #{@lines.size} đường. Vẽ đường tiếp, hoặc Enter lần nữa để CẮT (Esc: xoá hết)."
        else
          'Bấm điểm tiếp theo. Enter / bấm đúp: xong đường này. Esc: bỏ đường đang vẽ.'
        end
      end

      def onCancel(_reason, view)
        if !@cur.empty?
          @cur = []
        else
          @lines = []
        end
        status
        view.invalidate
      end

      def pick(view, x, y)
        @ip.pick(view, x, y)
        return @ip.position if @ip.valid?
        ray = view.pickray(x, y)
        plane = [Geom::Point3d.new(0, 0, @bb.max.z), Geom::Vector3d.new(0, 0, 1)]
        Geom.intersect_line_plane(ray, plane)
      end

      def onMouseMove(_flags, x, y, view)
        @mouse = pick(view, x, y)
        view.invalidate
      end

      def onLButtonDown(_flags, x, y, view)
        p = pick(view, x, y)
        return unless p
        @cur << Geom::Point3d.new(p.x, p.y, @bb.max.z) unless !@cur.empty? && @cur.last.distance(Geom::Point3d.new(p.x, p.y, @cur.last.z)) < 0.01
        status
        view.invalidate
      end

      def onLButtonDoubleClick(_flags, _x, _y, view)
        finish_line
        view.invalidate
      end

      def onReturn(view)
        if @cur.size >= 2
          finish_line
        elsif @cur.empty? && !@lines.empty?
          go(view)
        end
        view.invalidate
      end

      def finish_line
        if @cur.size >= 2
          @lines << @cur
          @cur = []
        end
        status
      end

      def go(view)
        opt = CatMoHinh.ask
        return unless opt
        pts = @lines.map { |l| l.map { |p| CatMoHinh.fl(p) } }
        reach = @bb.diagonal * 4
        n = PL.simulate(PL.cuts(pts, reach)).size
        if UI.messagebox("Sẽ tách #{@sources.size} khối thành #{n} phần mỗi khối. Tiếp tục?", MB_YESNO) != IDYES
          return
        end
        model = view.model
        model.select_tool(nil)
        CatMoHinh.run(model, @sources, pts, opt)
      end

      def draw(view)
        view.line_width = 3
        view.drawing_color = Sketchup::Color.new(255, 0, 0)
        @lines.each { |l| view.draw_polyline(l) }
        pts = @cur.dup
        pts << @mouse if @mouse && !@cur.empty?
        view.draw_polyline(pts) if pts.size >= 2
        view.draw_points(@cur, 8, 2, Sketchup::Color.new(255, 0, 0)) unless @cur.empty?
        reach = @bb.diagonal * 4
        view.line_width = 1
        view.line_stipple = '-'
        view.drawing_color = Sketchup::Color.new(255, 140, 0)
        (@lines + (@cur.size >= 2 ? [@cur] : [])).each do |l|
          e = PL.extend_line(l.map { |p| CatMoHinh.fl(p) }, reach)
          next unless e
          z = @bb.max.z
          view.draw_polyline(Geom::Point3d.new(e[0][0], e[0][1], z), l.first)
          view.draw_polyline(l.last, Geom::Point3d.new(e[-1][0], e[-1][1], z))
        end
        view.line_stipple = ''
      end
    end

    def self.show
      model = Sketchup.active_model
      src = model.selection.select { |e| e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance) }
      if src.empty?
        UI.messagebox('Chọn trước một hay nhiều group/component (khối cần cắt), rồi bấm lại tool.')
        return
      end
      model.select_tool(Drawer.new(src))
    end
  end
end
