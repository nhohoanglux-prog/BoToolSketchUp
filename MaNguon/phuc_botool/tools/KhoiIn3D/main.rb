# encoding: UTF-8
# @name: Khối đặc để in 3D
# @group: Mô hình
# @keywords: giản lược nét, ẩn nét, tắt nét, nét thừa, cạnh, edges, profile, hidden
# @desc: Chọn một dãy nhà: xem trước khối đặc ngay trong SketchUp, cắt thử, xuất STL cho Bambu Studio. Có nút giản lược nét.
# @version: 1.2.0
# @date: 2026-12-17
# @icon: box
# @module: PhucBoTool::KhoiIn3D
require 'json'
load File.join(__dir__, 'core.rb')

module PhucBoTool
  module KhoiIn3D
    PITCH = 0.2 unless defined?(PITCH) # cỡ ô (mm khi in), bằng nửa đầu phun 0,4
    @dlg = nil unless defined?(@dlg)
    @busy = false unless defined?(@busy)
    @last = nil unless defined?(@last)
    @preview = nil unless defined?(@preview)
    @op_open = false unless defined?(@op_open)
    TAG = 'PhucKhoiIn3D'.freeze unless defined?(TAG)

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Khối đặc để in 3D', preferences_key: 'PhucKhoiIn3D',
                                width: 400, height: 600, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('ready') { js('load', Sketchup.read_default('PhucKhoiIn3D', 'p', '').to_s) }
      @dlg.add_action_callback('run') { |_, json| start(json.to_s) }
      @dlg.add_action_callback('save') { save_stl }
      @dlg.add_action_callback('cut') { |_, axis, pos, flip| cut(axis.to_s, pos.to_f, flip == true) }
      @dlg.add_action_callback('nets') { |_, mode| nets(mode.to_s) }
      @last = nil
      @dlg.show
    end

    def self.js(fn, arg)
      @dlg.execute_script("#{fn}(#{arg.to_json})") if @dlg
    end

    # gom tam giác của phần đang chọn (bỏ vật ẩn và tag đang tắt), đổi sang mm khi in
    def self.collect(entities, tr, k, out, stat)
      entities.each do |e|
        next unless e.respond_to?(:layer)
        if e.hidden? || !e.layer.visible?
          stat[:hidden] += 1
          next
        end
        case e
        when Sketchup::Face
          m = e.mesh(0)
          pts = (1..m.count_points).map do |i|
            p = m.point_at(i).transform(tr)
            [p.x.to_f * k, p.y.to_f * k, p.z.to_f * k]
          end
          m.polygons.each { |poly| out << poly.map { |i| pts[i.abs - 1] } }
        when Sketchup::Group, Sketchup::ComponentInstance
          collect(e.definition.entities, tr * e.transformation, k, out, stat)
        end
      end
    end

    def self.start(json)
      return if @busy
      p = JSON.parse(json)
      scale = p['scale'].to_f
      min = p['min'].to_f
      seal = p['seal'].to_f
      gap = p['gap'].to_f
      return js('progFail', 'Số nhập chưa hợp lệ.') unless scale >= 1 && min > 0 && seal >= 0 && gap >= 0
      model = Sketchup.active_model
      sel = model.selection.to_a
      return js('progFail', 'Chưa chọn gì. Chọn một dãy nhà (cả hai hàng, có mái) rồi bấm lại.') if sel.empty?
      Sketchup.write_default('PhucKhoiIn3D', 'p', json.tr('"', "'"))

      @last = nil
      tris = []
      stat = { hidden: 0 }
      angle = 0
      surf = org = solid = rings = nil
      steps = [
        ['Đọc hình khối đang chọn', lambda {
          collect(sel, Geom::Transformation.new, 25.4 / scale, tris, stat)
          raise 'Vùng chọn không có mặt nào đang hiện.' if tris.empty?
          tris, angle = align_angle(tris)
        }],
        ['Chia ô bề mặt (có thể mất vài chục giây)', -> { surf, org = voxelize(tris, PITCH, (seal / PITCH).ceil + (gap > 0 ? 4 : 0) + 8) }],
        ['Đổ đặc, làm dày, bỏ chi tiết vụn (có thể mất vài phút)', -> { solid = solidify(surf, PITCH, min, seal, gap) }],
        ['Tạo lưới kín', -> { rings = self.rings(solid) }],
        ['Dựng bản xem trước trong SketchUp (có thể mất vài phút)', -> { build_preview(model, rings, org, angle, scale) }]
      ]
      run_steps(steps) do
        mesh = fan(rings)
        size = [0, 1, 2].map { |ax| (span(rings, ax) * PITCH).round(1) }
        @last = { mesh: mesh, scale: scale, size: size }
        note = stat[:hidden] > 0 ? " Lưu ý: bỏ qua #{stat[:hidden]} vật đang ẩn (kiểm tra mái có bị ẩn không)." : ''
        js('ready_save', true)
        "Bản xem trước nằm ngay phía trên dãy gốc. Kích thước khi in #{size.join(' × ')} mm. " \
          "Cắt thử ở dưới; ưng thì bấm Xuất STL.#{note}"
      end
    end

    # điểm theo ô -> điểm trong SketchUp (cỡ thật, đúng hướng cũ), nâng lên trên dãy gốc
    def self.to_model(p, org, angle, scale, lift)
      x, y, z = (0..2).map { |k| org[k] + p[k] * PITCH }
      r = -angle * Math::PI / 180
      [(x * Math.cos(r) - y * Math.sin(r)) * scale / 25.4,
       (x * Math.sin(r) + y * Math.cos(r)) * scale / 25.4,
       (z + lift) * scale / 25.4]
    end

    def self.build_preview(model, rings, org, angle, scale)
      zs = rings.flat_map { |r| r.map { |p| p[2] } }.minmax
      lift = (zs[1] - zs[0]) * PITCH + 8.0
      model.start_operation('Xem trước khối in 3D', true)
      @op_open = true
      # bản xem trước cũ chỉ ẩn đi, không xoá
      model.entities.grep(Sketchup::Group).each { |g| g.hidden = true if g.get_attribute(TAG, 'preview') }
      group = model.entities.add_group
      pm = Geom::PolygonMesh.new
      rings.each { |ring| pm.add_polygon(ring.map { |p| Geom::Point3d.new(*to_model(p, org, angle, scale, lift)) }) }
      group.entities.add_faces_from_mesh(pm, 0)
      # làm mờ cạnh chia giữa hai mặt cùng mặt phẳng cho dễ nhìn
      group.entities.grep(Sketchup::Edge).each do |e|
        f = e.faces
        next unless f.size == 2 && f[0].normal.samedirection?(f[1].normal)
        e.soft = true
        e.smooth = true
      end
      group.name = 'Xem trước in 3D'
      group.set_attribute(TAG, 'preview', true)
      model.commit_operation
      @op_open = false
      all = rings.flat_map { |r| r }
      @preview = { group: group, org: org, angle: angle, scale: scale, lift: lift,
                   box: all.transpose.map(&:minmax), plane: nil }
      model.selection.clear
      model.active_view.zoom(group)
    end

    # cắt thử CHỈ bản xem trước: mặt cắt nằm bên trong group
    def self.cut(axis, pos, flip)
      pv = @preview
      return js('progFail', 'Chưa có bản xem trước. Bấm Xem trước.') unless pv && pv[:group].valid?
      model = Sketchup.active_model
      ents = pv[:group].entities
      model.start_operation('Cắt thử khối in 3D', true)
      @op_open = true
      old = pv[:plane]
      if axis == 'off'
        ents.active_section_plane = nil
        old.hidden = true if old && old.valid?
      else
        ax = { 'ngang' => 0, 'doc' => 1, 'bang' => 2 }.fetch(axis)
        mn, mx = pv[:box][ax]
        p = (0..2).map { |k| (pv[:box][k][0] + pv[:box][k][1]) / 2.0 }
        p[ax] = mn + (mx - mn) * [[pos, 2].max, 98].min / 100.0
        q = p.dup
        q[ax] += flip ? -1 : 1
        a = to_model(p, pv[:org], pv[:angle], pv[:scale], pv[:lift])
        b = to_model(q, pv[:org], pv[:angle], pv[:scale], pv[:lift])
        local = pv[:group].transformation.inverse
        pt = Geom::Point3d.new(*a)
        normal = Geom::Point3d.new(*b) - pt
        plane = [pt.transform(local), normal.transform(local)]
        if old && old.valid?
          old.set_plane(plane)
          old.hidden = false
        else
          old = pv[:plane] = ents.add_section_plane(plane)
        end
        ents.active_section_plane = old
        model.rendering_options['DisplaySectionCuts'] = true
        model.rendering_options['SectionCutFilled'] = true
      end
      model.commit_operation
      @op_open = false
    rescue StandardError => e
      model.abort_operation if @op_open
      @op_open = false
      js('progFail', "Không cắt được: #{e.message}")
    end

    def self.save_stl
      return js('progFail', 'Bấm Xem trước trước khi xuất.') unless @last
      model = Sketchup.active_model
      base = model.path.to_s.empty? ? 'DayNha' : File.basename(model.path, '.*')
      dir = model.path.to_s.empty? ? nil : File.dirname(model.path)
      path = UI.savepanel('Lưu file STL', dir, "#{base}_in3D_1-#{@last[:scale].round}_#{Time.now.strftime('%d%m_%Hh%M%S')}.stl")
      return js('progFail', 'Đã huỷ.') unless path
      path += '.stl' unless path.downcase.end_with?('.stl')
      write_stl(path, @last[:mesh], PITCH)
      js('progDone', "Đã xuất #{File.basename(path)} (#{@last[:size].join(' × ')} mm).")
    rescue StandardError => e
      js('progFail', "Không ghi được file: #{e.message}")
    end

    # ---- Giản lược nét (v1.2.0) ----
    NET_KEYS = %w[EdgeDisplayMode DrawSilhouettes ExtendLines DrawLineEnds JitterEdges DrawDepthQue].freeze unless defined?(NET_KEYS)
    NET_DICT = 'PhucGianLuocNet'.freeze unless defined?(NET_DICT)

    # mode: 'tat' tắt nét khi hiển thị, 'bat' trả lại; 'an' ẩn nét thừa (cạnh giữa hai mặt cùng phẳng), 'hien' hiện lại đúng các nét đã ẩn
    def self.nets(mode)
      return js('netMsg', 'Đang bận, đợi chạy xong.') if @busy
      model = Sketchup.active_model
      case mode
      when 'tat' then net_view(model, false)
      when 'bat' then net_view(model, true)
      when 'an' then net_hide(model)
      when 'hien' then net_show(model)
      end
    rescue StandardError => e
      model.abort_operation if @op_open
      @op_open = false
      @busy = false
      js('netMsg', "Lỗi: #{e.message}")
    end

    def self.net_view(model, on)
      ro = model.rendering_options
      if on
        raw = model.get_attribute(NET_DICT, 'old')
        return js('netMsg', 'Chưa tắt nét lần nào nên không có gì để trả lại.') unless raw
        JSON.parse(raw).each { |k, v| (ro[k] = v) rescue nil }
        model.delete_attribute(NET_DICT, 'old')
        js('netMsg', 'Đã trả nét hiển thị như cũ.')
      else
        unless model.get_attribute(NET_DICT, 'old')
          model.set_attribute(NET_DICT, 'old', JSON.generate(NET_KEYS.map { |k| [k, ro[k]] }.to_h))
        end
        { 'EdgeDisplayMode' => false, 'DrawSilhouettes' => false, 'ExtendLines' => false,
          'DrawLineEnds' => false, 'JitterEdges' => false, 'DrawDepthQue' => false }.each { |k, v| (ro[k] = v) rescue nil }
        js('netMsg', 'Đã tắt nét khi hiển thị (hình không đổi). Bấm "Hiện nét lại" để trả.')
      end
      model.active_view.invalidate
    end

    def self.net_edges(ents, seen, out)
      ents.each do |e|
        if e.is_a?(Sketchup::Edge)
          out << e
        elsif e.is_a?(Sketchup::Group)
          net_edges(e.entities, seen, out) if seen[e.entities.parent.object_id].nil? && (seen[e.entities.parent.object_id] = true)
        elsif e.is_a?(Sketchup::ComponentInstance)
          d = e.definition
          net_edges(d.entities, seen, out) if seen[d.object_id].nil? && (seen[d.object_id] = true)
        end
      end
    end

    def self.coplanar_edge?(e)
      f = e.faces
      return false unless f.size == 2
      return false unless f[0].normal.dot(f[1].normal) > 0.9999
      p0 = f[0].vertices.first.position
      (f[1].plane[0] * p0.x + f[1].plane[1] * p0.y + f[1].plane[2] * p0.z + f[1].plane[3]).abs < 0.01.mm
    end

    def self.net_hide(model)
      sel = model.selection.to_a
      src = sel.empty? ? model.entities : sel
      edges = []
      if sel.empty?
        net_edges(src, {}, edges)
      else
        sel.each do |s|
          if s.is_a?(Sketchup::Edge) then edges << s
          elsif s.respond_to?(:entities) then net_edges([s], {}, edges)
          elsif s.is_a?(Sketchup::ComponentInstance) then net_edges([s], {}, edges)
          end
        end
      end
      edges.uniq!
      hidden_ids = []
      steps = []
      steps << ['Mở thao tác', -> { model.start_operation('Giản lược nét', true); @op_open = true }]
      per = 20000
      ((edges.size + per - 1) / per).times do |i|
        steps << ["Ẩn nét thừa, đợt #{i + 1} (#{edges.size} nét)", lambda {
          edges[i * per, per].each do |e|
            next if !e.valid? || e.hidden? || !coplanar_edge?(e)
            e.hidden = true
            hidden_ids << e.persistent_id
          end
        }]
      end
      steps << ['Lưu danh sách nét đã ẩn', lambda {
        old = model.get_attribute(NET_DICT, 'ids').to_s
        model.set_attribute(NET_DICT, 'ids', [old, hidden_ids.join(',')].reject(&:empty?).join(','))
        model.commit_operation
        @op_open = false
      }]
      run_steps(steps) { "Đã ẩn #{hidden_ids.size} nét thừa (không xoá, bấm \"Hiện lại nét đã ẩn\" để trả; hoặc Ctrl+Z)." }
    end

    def self.net_show(model)
      raw = model.get_attribute(NET_DICT, 'ids').to_s
      return js('netMsg', 'Chưa ẩn nét nào bằng nút này.') if raw.empty?
      want = {}
      raw.split(',').each { |s| want[s.to_i] = true }
      edges = []
      net_edges(model.entities, {}, edges)
      n = 0
      model.start_operation('Hiện lại nét', true)
      edges.uniq.each do |e|
        next unless e.valid? && e.hidden? && want[e.persistent_id]
        e.hidden = false
        n += 1
      end
      model.commit_operation
      model.delete_attribute(NET_DICT, 'ids')
      js('netMsg', "Đã hiện lại #{n} nét.")
    end

    def self.span(mesh, ax)
      mn, mx = mesh.flat_map { |t| t.map { |p| p[ax] } }.minmax
      mx - mn
    end

    # mỗi bước một nhịp hẹn giờ để hộp thoại kịp vẽ lại tiến độ
    def self.run_steps(steps, i = 0, &done)
      @busy = true
      if i >= steps.size
        @busy = false
        return js('progDone', done.call)
      end
      name, work = steps[i]
      @dlg.execute_script("progStep(#{i + 1},#{steps.size},#{name.to_json})") if @dlg
      Sketchup.status_text = "Khối in 3D: #{name}"
      tid = nil
      tid = UI.start_timer(0.1, false) do
        UI.stop_timer(tid)
        begin
          work.call
          run_steps(steps, i + 1, &done)
        rescue StandardError, NoMemoryError => e
          @busy = false
          Sketchup.active_model.abort_operation if @op_open
          @op_open = false
          js('progFail', "Lỗi ở bước \"#{name}\": #{e.message}")
        end
      end
    end
  end
end
