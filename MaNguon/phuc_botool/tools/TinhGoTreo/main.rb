# encoding: UTF-8
# @name: Tính gỗ dàn tấm và khung treo
# @group: Mô hình
# @desc: Từ kích thước khối đế: dàn tấm gỗ lên các mặt (số tấm, hao hụt, sơ đồ cắt, khối lượng) và kiểm tra dầm khung treo vật nặng. Có ô nhập khổ tấm.
# @version: 1.0.0
# @date: 2026-12-07
# @icon: layout-grid
# @module: PhucBoTool::TinhGoTreo
require 'json'
require 'base64'

module PhucBoTool
  module TinhGoTreo
    DIR = __dir__ unless defined?(DIR)
    PREF = 'PhucTinhGoTreo'.freeze unless defined?(PREF)
    MAX_TILES = 600 unless defined?(MAX_TILES)
    @dlg = nil unless defined?(@dlg)
    @box = nil unless defined?(@box)
    @op_open = false unless defined?(@op_open)

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.guard
      yield
    rescue StandardError => e
      js("note(#{e.message.to_json})")
    end

    # đo vùng chọn theo trục mô hình; nhớ góc nhỏ nhất (inch) để dựng tấm đúng chỗ
    def self.measure
      list = Sketchup.active_model.selection.to_a.select { |e| e.respond_to?(:bounds) }
      raise 'Chưa chọn vật. Chọn group hoặc component (hình rời thì Make Group trước).' if list.empty?
      b = Geom::BoundingBox.new
      list.each { |e| b.add(e.bounds) }
      @box = { ox: b.min.x.to_f, oy: b.min.y.to_f, oz: b.min.z.to_f }
      { x: (b.width.to_f * 25.4).round(2), y: (b.height.to_f * 25.4).round(2), z: (b.depth.to_f * 25.4).round(2) }
    end

    # điểm trong không gian mô hình (inch) của toạ độ (u, v) trên mỗi mặt; out = hướng ra ngoài
    def self.mapper(id, o, d)
      case id
      when 'top'    then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + v, o[2] + d[2]) }, Geom::Vector3d.new(0, 0, 1)]
      when 'bottom' then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + v, o[2]) }, Geom::Vector3d.new(0, 0, -1)]
      when 'front'  then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1], o[2] + v) }, Geom::Vector3d.new(0, -1, 0)]
      when 'back'   then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + d[1], o[2] + v) }, Geom::Vector3d.new(0, 1, 0)]
      when 'left'   then [->(u, v) { Geom::Point3d.new(o[0], o[1] + u, o[2] + v) }, Geom::Vector3d.new(-1, 0, 0)]
      when 'right'  then [->(u, v) { Geom::Point3d.new(o[0] + d[0], o[1] + u, o[2] + v) }, Geom::Vector3d.new(1, 0, 0)]
      else raise "Mặt không biết: #{id}"
      end
    end

    def self.abort_if_open(model)
      model.abort_operation if @op_open
      @op_open = false
    end

    def self.build(p)
      raise 'Bấm "Đo vật đang chọn" trước, để biết đặt tấm ở đâu.' unless @box
      n = p['N'].to_f
      n = 1.0 if n <= 0
      k = 1.0 / 25.4 / n # mm cỡ thật -> inch trong mô hình
      d = [p['L'].to_f * k, p['W'].to_f * k, p['H'].to_f * k]
      o = [@box[:ox], @box[:oy], @box[:oz]]
      thick = p['st'].to_f * k
      raise 'Nhập độ dày tấm lớn hơn 0.' unless thick > 0
      total = p['faces'].map { |f| f['tiles'].size }.sum
      raise "Có #{total} tấm, quá nhiều (tối đa #{MAX_TILES}). Kiểm tra tỷ lệ N và khổ tấm." if total > MAX_TILES
      model = Sketchup.active_model
      model.start_operation('Dựng tấm ốp gỗ', true)
      @op_open = true
      Sketchup.status_text = "Đang dựng #{total} tấm gỗ…"
      wrap = model.active_entities.add_group
      wrap.name = 'Ốp gỗ (tool Tính gỗ)'
      count = 0
      p['faces'].each do |f|
        mp, out = mapper(f['id'], o, d)
        fg = wrap.entities.add_group
        fg.name = f['name'].to_s
        f['tiles'].each_with_index do |t, i|
          u = t['u'].to_f * k
          v = t['v'].to_f * k
          w = t['w'].to_f * k
          h = t['h'].to_f * k
          g = fg.entities.add_group
          g.name = format('%s - tấm %02d (%d x %d mm)', f['name'], i + 1, t['w'].round, t['h'].round)
          face = g.entities.add_face(mp.call(u, v), mp.call(u + w, v), mp.call(u + w, v + h), mp.call(u, v + h))
          face.pushpull(face.normal.dot(out) > 0 ? thick : -thick)
          count += 1
        end
      end
      model.commit_operation
      @op_open = false
      Sketchup.status_text = ''
      js("note(#{"Đã dựng #{count} tấm trong group \"Ốp gỗ\". Bấm Hoàn tác để bỏ.".to_json})")
    rescue StandardError => e
      abort_if_open(Sketchup.active_model)
      Sketchup.status_text = ''
      js("note(#{e.message.to_json})")
    end

    def self.save(json)
      Sketchup.write_default(PREF, 'state', Base64.strict_encode64(json.to_s))
    rescue StandardError
      nil
    end

    def self.load_state
      s = Sketchup.read_default(PREF, 'state', nil)
      s ? Base64.decode64(s).force_encoding('UTF-8') : nil
    rescue StandardError
      nil
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Tính gỗ dàn tấm và khung treo', preferences_key: PREF,
                                resizable: true, width: 470, height: 780)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('measure') { |_c, _a| guard { js("measured(#{measure.to_json})") } }
      @dlg.add_action_callback('build') { |_c, json| guard { build(JSON.parse(json)) } }
      @dlg.add_action_callback('save') { |_c, json| save(json) }
      @dlg.add_action_callback('ready') do |_c, _a|
        s = load_state
        js("loadState(#{s})") if s && !s.empty?
      end
      @dlg.show
    end
  end
end
