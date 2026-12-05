# encoding: UTF-8
# @name: Sửa 1 thanh gỗ
# @group: Kiến thức kiến trúc › 324 Praxis
# @desc: Bấm vào thanh gỗ bị sai, gõ số mới: khối, dim, chữ của riêng thanh đó đổi tại chỗ.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: ruler
# @module: PhucBoTool::SuaThanhGo

module PhucBoTool
  module SuaThanhGo
    NAME_RE = /\A([AB]\d+) - (\d+)x(\d+)x(\d+)\z/ unless defined?(NAME_RE)

    def self.parse(name)
      m = NAME_RE.match(name.to_s)
      m && [m[1], m[2].to_i, m[3].to_i, m[4].to_i]
    end

    def self.whole(text)
      s = text.to_s.strip
      s =~ /\A\d+\z/ && s.to_i > 0 ? s.to_i : nil
    end

    # đường dẫn từ ngoài vào tới group thanh gỗ (dựa theo tên "A096 - 50x70x4900")
    def self.plank_path(path)
      i = Array(path).index { |e| e.is_a?(Sketchup::Group) && parse(e.name) }
      i && path[0..i]
    end

    # nếu bộ gỗ đã bị copy (dùng chung định nghĩa) thì tách riêng, để bản khác không đổi theo
    def self.isolate(path)
      # vị trí của từng cấp con, ghi lại trước khi tách
      steps = (1...path.size).map { |i| path[i - 1].definition.entities.to_a.index(path[i]) }
      cur = path[0]
      cur.make_unique if cur.definition.instances.size > 1
      steps.each do |idx|
        cur = cur.definition.entities.to_a[idx]
        cur.make_unique if cur.definition.instances.size > 1
      end
      cur
    end

    def self.layer(model, name)
      model.layers[name] || model.layers.add(name)
    end

    # sửa tại chỗ; phần cũ (chữ, dim) chỉ ẨN đi, không xoá
    def self.apply(model, g, a, b, len, note)
      code, olda, oldb, oldl = parse(g.name)
      ents = g.entities
      box = ents.grep(Sketchup::Group).find { |x| x.name == code }
      raise "Không tìm thấy khối #{code}." unless box
      o = box.bounds.min
      x0 = o.x.to_f
      y0 = o.y.to_f
      z0 = o.z.to_f
      box.make_unique if box.definition.instances.size > 1
      bb = box.bounds
      box.transform!(Geom::Transformation.scaling(o, len.mm / bb.width.to_f, a.mm / bb.height.to_f, b.mm / bb.depth.to_f))

      old = ents.grep(Sketchup::DimensionLinear) + ents.grep(Sketchup::Group).reject { |x| x.name == code }
      old.each { |e| e.hidden = true }

      pt = ->(dx, dy, dz) { Geom::Point3d.new(x0 + dx.mm, y0 + dy.mm, z0 + dz.mm) }
      [[pt.(0, 0, b), pt.(len, 0, b), Geom::Vector3d.new(0, -110.mm, 0)],
       [pt.(len, 0, b), pt.(len, a, b), Geom::Vector3d.new(260.mm, 0, 0)],
       [pt.(len, 0, 0), pt.(len, 0, b), Geom::Vector3d.new(620.mm, 0, 0)]].each do |p1, p2, off|
        ents.add_dimension_linear(p1, p2, off).layer = layer(model, 'GO_DIM')
      end

      text = "#{code}  |  #{a} x #{b} x #{len}"
      text += "  (#{note})" unless note.empty?
      t = ents.add_group
      t.entities.add_3d_text(text, TextAlignLeft, 'Arial', false, false, 110.mm, 1.0.mm, 0, true, 0)
      tb = t.bounds
      t.transform!(Geom::Transformation.translation([x0 - tb.min.x.to_f, y0 + (a + 60).mm - tb.min.y.to_f, z0]))
      t.layer = layer(model, 'GO_NHAN')
      t.material = model.materials['Chu_den'] if model.materials['Chu_den']
      g.name = "#{code} - #{a}x#{b}x#{len}"
      "#{code}: #{olda}x#{oldb}x#{oldl} → #{a}x#{b}x#{len}"
    end

    def self.ask(code, a, b, len)
      r = UI.inputbox(["Cạnh 1 (mm)", "Cạnh 2 (mm)", "Dài (mm)", 'Ghi chú (có thể để trống)'],
                      [a.to_s, b.to_s, len.to_s, 'đã sửa'], "Sửa thanh #{code}")
      return nil unless r
      v = r[0..2].map { |s| whole(s) }
      if v.include?(nil)
        UI.messagebox('Ba ô kích thước phải là số nguyên lớn hơn 0 (mm).')
        return nil
      end
      v + [r[3].to_s.strip]
    end

    def self.fix(model, path)
      code, a, b, len = parse(path.last.name)
      r = ask(code, a, b, len)
      return nil unless r
      model.start_operation("Sửa thanh #{code}", true)
      begin
        msg = apply(model, isolate(path), *r)
        model.commit_operation
        msg
      rescue StandardError
        model.abort_operation
        raise
      end
    end

    class Picker
      def activate
        @note = ''
        status
      end

      def status
        Sketchup.status_text = "#{@note} Bấm vào thanh gỗ cần sửa (Space: thoát)".strip
      end

      def resume(_view)
        status
      end

      def find(view, x, y)
        ph = view.pick_helper
        ph.do_pick(x, y)
        (0...ph.count).each do |i|
          p = SuaThanhGo.plank_path(ph.path_at(i))
          return p if p
        end
        nil
      end

      def onMouseMove(_f, x, y, view)
        p = find(view, x, y)
        view.tooltip = p ? p.last.name : ''
      end

      def onLButtonDown(_f, x, y, view)
        model = view.model
        if model.active_path
          UI.messagebox('Bạn đang ở trong group. Bấm Esc / bấm ra ngoài để thoát hết rồi dùng tool.')
          return
        end
        p = find(view, x, y)
        if p
          msg = SuaThanhGo.fix(model, p)
          @note = msg ? "Đã sửa #{msg} (Ctrl+Z để hoàn tác)." : ''
        else
          @note = 'Chỗ đó không phải thanh gỗ. Bấm đúng vào khối gỗ.'
        end
        status
        view.invalidate
      rescue StandardError => e
        UI.messagebox("Không sửa được: #{e.message}")
      end
    end

    def self.show
      Sketchup.active_model.select_tool(Picker.new)
    end
  end
end
