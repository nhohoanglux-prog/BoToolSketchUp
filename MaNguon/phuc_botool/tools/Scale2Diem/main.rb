# encoding: UTF-8
# @name: Scale ảnh theo 2 điểm
# @group: Mô hình
# @desc: Bấm 2 điểm trên ảnh/group, gõ kích thước thật, vật tự phóng thu cho đúng.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: ruler
# @module: PhucBoTool::Scale2Diem

module PhucBoTool
  module Scale2Diem
    PREF_S2 = 'PhucScale2Diem' unless defined?(PREF_S2)
    UNITS = { 'mm' => 1.0, 'cm' => 10.0, 'm' => 1000.0 } unless defined?(UNITS)

    def self.supported?(e)
      return false unless e
      return false unless e.is_a?(Sketchup::Image) || e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
      !(e.respond_to?(:locked?) && e.locked?)
    end

    # vật sẽ scale: vật được bấm (nếu nó nằm trong vùng đang chọn thì cả vùng chọn)
    def self.targets_for(clicked, selection)
      sel = selection.select { |e| supported?(e) }
      return sel.include?(clicked) ? sel : [clicked] if supported?(clicked)
      sel
    end

    # "4,5" -> 4.5 ; sai thì nil
    def self.number(text)
      s = text.to_s.strip.tr(',', '.')
      return nil unless s =~ /\A\d*\.?\d+\z/ || s =~ /\A\d+\.\z/
      v = s.to_f
      v > 0 ? v : nil
    end

    # trả về độ dài thật theo inch (đơn vị trong của SketchUp)
    def self.to_inch(value, unit)
      value * UNITS[unit] / 25.4
    end

    def self.show_len(inch)
      mm = inch.to_f * 25.4
      return "#{(mm / 1000.0).round(3)} m" if mm >= 1000
      return "#{(mm / 10.0).round(2)} cm" if mm >= 10
      "#{mm.round(2)} mm"
    end

    def self.ask(current)
      unit = Sketchup.read_default(PREF_S2, 'unit', 'cm').to_s
      unit = 'cm' unless UNITS.key?(unit)
      r = UI.inputbox(["Kích thước THẬT giữa 2 điểm (đang là #{show_len(current)})", 'Đơn vị'],
                      ['', unit], ['', UNITS.keys.join('|')], 'Scale theo 2 điểm')
      return nil unless r
      v = number(r[0])
      unless v
        UI.messagebox('Hãy gõ một số lớn hơn 0, ví dụ 4 hoặc 4,5.')
        return nil
      end
      Sketchup.write_default(PREF_S2, 'unit', r[1].to_s)
      to_inch(v, r[1].to_s)
    end

    # đang ở trong component có nhiều bản copy thì hỏi trước
    def self.shared_context_ok?(model)
      path = model.active_path
      return true unless path
      shared = path.any? { |i| i.respond_to?(:definition) && i.definition.instances.size > 1 }
      return true unless shared
      UI.messagebox("Bạn đang ở trong một group/component có nhiều bản copy.\nScale ở đây thì các bản copy cũng đổi theo. Tiếp tục?", MB_YESNO) == IDYES
    end

    def self.apply(model, targets, origin, factor)
      model.start_operation('Scale theo 2 điểm', true)
      model.active_entities.transform_entities(Geom::Transformation.scaling(origin, factor), targets)
      model.commit_operation
    rescue StandardError
      model.abort_operation
      raise
    end

    class Picker
      def activate
        @ip = Sketchup::InputPoint.new
        @ip1 = Sketchup::InputPoint.new
        restart('')
      end

      def restart(note)
        @p1 = nil
        @targets = []
        @ip1.clear
        @note = note
        status
      end

      def status
        t = @p1 ? 'Bấm điểm THỨ HAI (Esc: chọn lại)' : 'Bấm điểm THỨ NHẤT trên ảnh/group cần scale (Space: thoát)'
        Sketchup.status_text = "#{@note} #{t}".strip
      end

      def resume(view)
        status
        view.invalidate
      end

      def deactivate(view)
        view.invalidate
      end

      def onCancel(_reason, view)
        restart('')
        view.invalidate
      end

      def onMouseMove(_flags, x, y, view)
        @p1 ? @ip.pick(view, x, y, @ip1) : @ip.pick(view, x, y)
        view.tooltip = @p1 ? Scale2Diem.show_len(@p1.distance(@ip.position)) : @ip.tooltip
        view.invalidate
      end

      def clicked_entity(view, x, y)
        ph = view.pick_helper
        ph.do_pick(x, y)
        ph.best_picked
      end

      def onLButtonDown(_flags, x, y, view)
        @p1 ? @ip.pick(view, x, y, @ip1) : @ip.pick(view, x, y)
        return unless @ip.valid?
        model = view.model
        hit = clicked_entity(view, x, y)
        if !@p1
          @targets = Scale2Diem.targets_for(hit, model.selection.to_a)
          if @targets.empty?
            restart('Chỗ đó không phải ảnh, group hay component (hoặc đang bị khoá).')
          else
            @p1 = @ip.position
            @ip1.copy!(@ip)
            model.selection.clear
            model.selection.add(@targets)
            @note = "Sẽ scale #{@targets.size} vật đang được tô xanh."
            status
          end
        else
          finish(view, @ip.position)
        end
        view.invalidate
      end

      def finish(view, p2)
        dist = @p1.distance(p2).to_f
        return restart('Hai điểm trùng nhau, bấm lại.') if dist < 0.0001
        model = view.model
        real = Scale2Diem.ask(dist)
        return restart('Đã bỏ qua.') unless real
        return restart('Đã bỏ qua.') unless Scale2Diem.shared_context_ok?(model)
        factor = real / dist
        Scale2Diem.apply(model, @targets, @p1, factor)
        restart("Xong: phóng ×#{factor.round(4)}, 2 điểm giờ cách nhau #{Scale2Diem.show_len(real)} (Ctrl+Z để hoàn tác).")
      rescue StandardError => e
        UI.messagebox("Không scale được: #{e.message}")
        restart('')
      end

      def draw(view)
        if @p1
          view.line_width = 2
          view.drawing_color = Sketchup::Color.new(255, 0, 0)
          view.draw(GL_LINES, [@p1, @ip.position]) if @ip.valid?
          view.draw_points([@p1], 10, 2, Sketchup::Color.new(255, 0, 0))
        end
        @ip.draw(view) if @ip.valid? && @ip.display?
      end

      def getExtents
        bb = Geom::BoundingBox.new
        bb.add(@p1) if @p1
        bb.add(@ip.position) if @ip.valid?
        bb
      end
    end

    def self.show
      Sketchup.active_model.select_tool(Picker.new)
    end
  end
end
