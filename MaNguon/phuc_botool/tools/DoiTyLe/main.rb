# encoding: UTF-8
# @name: Đổi tỷ lệ 1/N
# @group: Mô hình
# @desc: Chọn vật rồi bấm Thu nhỏ nhanh về 1/N (vd 1/150), hoặc đo cạnh a để biết đang 1/mấy rồi scale về 1/N.
# @version: 1.1.0
# @date: 2026-12-07
# @icon: scaling
# @module: PhucBoTool::DoiTyLe
require 'json'

module PhucBoTool
  module DoiTyLe
    DIR = __dir__ unless defined?(DIR)
    PREF = 'PhucDoiTyLe'.freeze unless defined?(PREF)
    @dlg = nil unless defined?(@dlg)

    # hệ số cần nhân vào vật: (gốc / n) / hiện tại
    def self.factor(orig, cur, n)
      raise 'Kích thước gốc, kích thước hiện tại và số N phải lớn hơn 0.' unless [orig, cur, n].all? { |v| v > 0 }
      orig / n / cur
    end

    def self.fmt(v)
      format('%.2f', v).sub(/\.?0+$/, '').tr('.', ',')
    end

    def self.objects(model)
      model.selection.to_a.select { |e| e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance) }
    end

    def self.box_of(list)
      box = Geom::BoundingBox.new
      list.each { |e| box.add(e.bounds) }
      box
    end

    # đọc kích thước (mm) từ 1 cạnh, hoặc khung bao của group/component đang chọn
    def self.measure
      model = Sketchup.active_model
      sel = model.selection.to_a
      if sel.size == 1 && sel[0].is_a?(Sketchup::Edge)
        e = sel[0]
        return { edge: (e.start.position.distance(e.end.position).to_f * 25.4).round(3) }
      end
      list = objects(model)
      raise 'Hãy chọn 1 cạnh, hoặc chọn group/component rồi bấm lại.' if list.empty?
      b = box_of(list)
      { x: (b.width.to_f * 25.4).round(3), y: (b.height.to_f * 25.4).round(3), z: (b.depth.to_f * 25.4).round(3) }
    end

    # thu nhỏ nhanh: không cần cạnh a. Vật đang ở 1/from -> 1/n, hệ số = from / n
    def self.apply_quick(p)
      from = p['from'].to_f
      n = p['n'].to_f
      raise 'Số tỷ lệ phải lớn hơn 0.' unless from > 0 && n > 0
      f = from / n
      raise 'Vật đã đúng tỷ lệ này rồi, không cần scale.' if (f - 1).abs < 1e-6
      model = Sketchup.active_model
      raise 'Chưa chọn gì. Bấm chọn vật (hoặc quét chọn cả khối) rồi bấm lại.' if model.selection.empty?
      list = objects(model)
      loose = list.empty? # chọn mặt/cạnh rời: gom thành group khi làm
      keep = p['keep'] == true
      return js("done(#{'Đã huỷ.'.to_json}, null)") unless UI.messagebox("Thu nhỏ vật đang chọn từ 1/#{fmt(from)} về 1/#{fmt(n)} (nhân #{fmt(f)} lần).\n#{keep ? 'Giữ bản gốc, bản thu nhỏ đặt cạnh.' : 'Vật đang chọn bị scale trực tiếp (Ctrl+Z để trả lại).'}\nTiếp tục?", MB_YESNO) == IDYES
      Sketchup.write_default(PREF, 'quick', { qfrom: p['from'], qn: p['n'], qkeep: keep }.to_json.tr('"', "'"))
      sel = model.selection.to_a
      box = Geom::BoundingBox.new
      sel.each { |e| box.add(e.bounds) }
      anchor = box.min
      model.start_operation("Thu nhỏ nhanh 1/#{fmt(n)}", true)
      begin
        ents = model.active_entities
        list = [ents.add_group(sel)] if loose
        targets = list.map do |e|
          next e unless keep
          c = e.is_a?(Sketchup::Group) ? e.copy : ents.add_instance(e.definition, e.transformation)
          c.material = e.material
          c.layer = e.layer
          c.name = "#{e.name.to_s.empty? ? 'Vat' : e.name} 1-#{fmt(n)}"
          c
        end
        tr = Geom::Transformation.scaling(anchor, f)
        tr = Geom::Transformation.translation(Geom::Vector3d.new(box.width.to_f * 1.1, 0, 0)) * tr if keep
        ents.transform_entities(tr, targets)
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end
      model.selection.clear
      model.selection.add(targets)
      model.active_view.zoom(targets)
      js("done(#{"Xong: #{list.size} vật thu nhỏ từ 1/#{fmt(from)} về 1/#{fmt(n)}.#{keep ? ' Bản gốc giữ nguyên, bản nhỏ đặt cạnh theo trục đỏ.' : ' Muốn trả lại: Ctrl+Z.'}".to_json}, null)")
    end

    def self.apply(p)
      return apply_quick(p) if p['quick']
      orig = p['orig'].to_f
      cur = p['cur'].to_f
      n = p['n'].to_f
      f = factor(orig, cur, n)
      model = Sketchup.active_model
      list = objects(model)
      raise 'Chưa chọn vật. Thoát ra ngoài, bấm chọn group hoặc component cần scale (hình rời thì Make Group trước).' if list.empty?
      raise 'Vật đã đúng tỷ lệ này rồi, không cần scale.' if (f - 1).abs < 1e-6
      msg = "Scale #{list.size} vật, nhân #{fmt(f)} lần.\nCạnh a: #{fmt(cur)} mm → #{fmt(orig / n)} mm (tỷ lệ 1/#{fmt(n)}).\nTiếp tục?"
      return js("done(#{'Đã huỷ.'.to_json})") unless UI.messagebox(msg, MB_YESNO) == IDYES
      Sketchup.write_default(PREF, 'params', p.to_json.tr('"', "'"))
      keep = p['keep'] == true
      box = box_of(list)
      anchor = box.min
      model.start_operation("Đổi tỷ lệ 1/#{fmt(n)}", true)
      begin
        ents = model.active_entities
        targets = list.map do |e|
          next e unless keep
          c = if e.is_a?(Sketchup::Group)
                e.copy
              else
                ents.add_instance(e.definition, e.transformation)
              end
          c.material = e.material
          c.layer = e.layer
          c.name = "#{e.name.to_s.empty? ? 'Vat' : e.name} 1-#{fmt(n)}"
          c
        end
        tr = Geom::Transformation.scaling(anchor, f)
        # bản sao đặt cạnh bản gốc, theo trục đỏ
        tr = Geom::Transformation.translation(Geom::Vector3d.new(box.width.to_f * 1.1, 0, 0)) * tr if keep
        ents.transform_entities(tr, targets)
        model.commit_operation
      rescue StandardError
        model.abort_operation
        raise
      end
      model.selection.clear
      model.selection.add(targets)
      model.active_view.zoom(targets)
      text = "Xong: tỷ lệ 1/#{fmt(n)}, cạnh a giờ là #{fmt(orig / n)} mm."
      text << (keep ? ' Bản gốc giữ nguyên, bản thu nhỏ đặt bên cạnh theo trục đỏ.' : ' Muốn trả lại: Ctrl+Z.')
      # giữ bản gốc thì cạnh a của bản gốc không đổi
      js("done(#{text.to_json}, #{keep ? 'null' : (orig / n).round(3)})")
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.guard
      yield
    rescue StandardError => e
      js("done(#{e.message.to_json})")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Đổi tỷ lệ 1/N', preferences_key: PREF,
                                resizable: true, width: 360, height: 680)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') do |_c, _a|
        saved = Sketchup.read_default(PREF, 'params', '').to_s
        js("setParams(#{saved.tr("'", '"')})") unless saved.empty?
        q = Sketchup.read_default(PREF, 'quick', '').to_s
        js("setQuick(#{q.tr("'", '"')})") unless q.empty?
      end
      @dlg.add_action_callback('measure') { |_c, _a| guard { js("measured(#{measure.to_json})") } }
      @dlg.add_action_callback('apply') { |_c, json| guard { apply(JSON.parse(json)) } }
      @dlg.show
    end
  end
end
