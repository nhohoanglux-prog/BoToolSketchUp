# encoding: UTF-8
# @name: Khối đặc để in 3D
# @group: Mô hình
# @desc: Chọn một dãy nhà: dựng khối đặc, làm dày chi tiết mỏng, bỏ chi tiết vụn, xuất STL (mm) cho Bambu Studio.
# @version: 1.0.0
# @date: 2026-12-08
# @icon: box
# @module: PhucBoTool::KhoiIn3D
require 'json'
load File.join(__dir__, 'core.rb')

module PhucBoTool
  module KhoiIn3D
    PITCH = 0.2 unless defined?(PITCH) # cỡ ô (mm khi in), bằng nửa đầu phun 0,4
    @dlg = nil unless defined?(@dlg)
    @busy = false unless defined?(@busy)

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Khối đặc để in 3D', preferences_key: 'PhucKhoiIn3D',
                                width: 400, height: 480, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('ready') { js('load', Sketchup.read_default('PhucKhoiIn3D', 'p', '').to_s) }
      @dlg.add_action_callback('run') { |_, json| start(json.to_s) }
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
      base = model.path.to_s.empty? ? 'DayNha' : File.basename(model.path, '.*')
      dir = model.path.to_s.empty? ? nil : File.dirname(model.path)
      path = UI.savepanel('Lưu file STL', dir, "#{base}_in3D_1-#{scale.round}_#{Time.now.strftime('%d%m_%Hh%M%S')}.stl")
      return js('progFail', 'Đã huỷ.') unless path
      path += '.stl' unless path.downcase.end_with?('.stl')
      Sketchup.write_default('PhucKhoiIn3D', 'p', json.tr('"', "'"))

      tris = []
      stat = { hidden: 0 }
      surf = solid = mesh = nil
      steps = [
        ['Đọc hình khối đang chọn', lambda {
          collect(sel, Geom::Transformation.new, 25.4 / scale, tris, stat)
          raise 'Vùng chọn không có mặt nào đang hiện.' if tris.empty?
          tris = align(tris)
        }],
        ['Chia ô bề mặt (có thể mất vài chục giây)', -> { surf = voxelize(tris, PITCH, (seal / PITCH).ceil + (gap > 0 ? 4 : 0) + 8)[0] }],
        ['Đổ đặc, làm dày, bỏ chi tiết vụn (có thể mất vài phút)', -> { solid = solidify(surf, PITCH, min, seal, gap) }],
        ['Tạo lưới kín', -> { mesh = triangles(solid) }],
        ['Ghi file STL', -> { write_stl(path, mesh, PITCH) }]
      ]
      run_steps(steps) do
        size = [solid.nx, solid.ny, solid.nz]
        used = [0, 1, 2].map { |ax| span(mesh, ax) * PITCH }
        note = stat[:hidden] > 0 ? " Lưu ý: bỏ qua #{stat[:hidden]} vật đang ẩn (kiểm tra mái có bị ẩn không)." : ''
        "Xong: #{File.basename(path)}. Kích thước in #{used.map { |a| a.round(1) }.join(' × ')} mm, " \
          "#{mesh.size} tam giác, lưới #{size.join('×')}.#{note}"
      end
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
          js('progFail', "Lỗi ở bước \"#{name}\": #{e.message}")
        end
      end
    end
  end
end
