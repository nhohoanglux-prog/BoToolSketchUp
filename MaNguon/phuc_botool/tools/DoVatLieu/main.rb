# encoding: UTF-8
# @name: Đổ một vật liệu
# @group: Diễn họa
# @desc: Hút hoặc chọn rồi áp một vật liệu cho mọi mặt trong vật đang chọn hoặc cả mô hình, kể cả group, component lồng nhau. Có thư viện mẫu: thép, phun sơn, phun hạt, màu.
# @version: 1.5.0
# @date: 2026-12-07
# @icon: paintbrush
# @module: PhucBoTool::DoVatLieu
require 'json'
load File.join(File.dirname(__FILE__), '..', '..', 'tach_rieng.rb')

module PhucBoTool
  module DoVatLieu
    DIR = File.dirname(__FILE__) unless defined?(DIR)
    KEEP = /(\A|[^a-z])(cay|tree|trees|bush|plant|shrub|nguoi|people|person|human|man|woman|girl|boy)([^a-z]|\z)/ unless defined?(KEEP)

    # Thư viện vật liệu mẫu [nhóm, [[tên, màu hex], ...]]. Màu ước lượng bằng mắt (không có ảnh vân), sửa được trong Materials của SketchUp.
    PRESETS = [
      ['Thép', [['Thép đen', '#2b2d30'], ['Thép xám', '#8a8f94'], ['Thép inox xước', '#c3c7ca'],
                ['Thép gỉ corten', '#8a4b2a'], ['Thép sơn xanh ngọc', '#7fb3ad'], ['Thép sơn trắng', '#e9eaea']]],
      ['Phun sơn', [['Phun sơn trắng', '#f2f2ef'], ['Phun sơn xám nhạt', '#b9bbbc'], ['Phun sơn xám bê tông', '#9a9a97'],
                    ['Phun sơn đen mờ', '#1f1f20'], ['Phun sơn xanh ngọc', '#86b8b0'], ['Phun sơn đỏ gạch', '#a8392b'],
                    ['Phun sơn cam đất nung', '#d9703a'], ['Phun sơn vàng kem', '#e6d3a3']]],
      ['Phun hạt màu', [['Phun hạt xám đá', '#a7a9aa'], ['Phun hạt cát vàng', '#cdb88f'], ['Phun hạt đất nung', '#c4683c'],
                        ['Phun hạt trắng ngà', '#e8e2d3'], ['Phun hạt đen', '#3a3a3c'], ['Phun hạt xanh rêu', '#7c8a6b']]],
      ['Màu', [['Màu đất nung', '#c8693a'], ['Màu đỏ gạch', '#9e3b2c'], ['Màu cam', '#e8772e'], ['Màu vàng đất', '#c9a25c'],
               ['Màu nâu', '#6b4a33'], ['Màu xanh ngọc', '#7fb3ad'], ['Màu xanh lá', '#5f8f4e'], ['Màu xanh dương', '#3f6fb5'],
               ['Màu xám', '#9a9a9a'], ['Màu trắng', '#f4f4f2'], ['Màu đen', '#202020'], ['Màu hồng', '#e59aa8'], ['Màu kem', '#eadfc6']]]
    ].freeze unless defined?(PRESETS)

    def self.plain(name)
      name.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').tr('đĐ', 'dd').downcase
    end

    def self.tree?(d)
      return false if d.group?
      d.behavior.always_face_camera? || !(plain(d.name) =~ KEEP).nil?
    end

    # đi sâu vào mọi group/component; mỗi definition chỉ xử lý một lần
    def self.collect(list, opt, out)
      list.to_a.each do |e|
        if e.is_a?(Sketchup::Face)
          out[:faces][e] = true
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          if e.locked?
            out[:locked] += 1
            next
          end
          if opt[:keep] && tree?(e.definition)
            out[:trees] += 1
            next
          end
          out[:objects][e] = true
          d = e.definition
          next if out[:seen][d]
          out[:seen][d] = true
          collect(d.entities, opt, out)
        end
      end
      out
    end

    def self.empty_result
      { faces: {}, objects: {}, seen: {}, locked: 0, trees: 0 }
    end

    def self.apply(p)
      return report('Đang chạy, đợi xong đã.') if @busy
      model = Sketchup.active_model
      mat = nil
      unless p['material'].to_s.empty?
        mat = model.materials[p['material']]
        return report('Không tìm thấy vật liệu, bấm "Làm mới danh sách".') unless mat
      end
      whole = p['scope'] == 'all'
      list = whole ? model.entities.to_a : model.selection.to_a
      return report('Chưa chọn vật nào.') if list.empty?
      name = mat ? mat.display_name : 'mặc định'
      where = whole ? 'CẢ MÔ HÌNH' : 'các vật đang chọn'
      return report('Đã huỷ.') unless UI.messagebox("Đổ vật liệu \"#{name}\" cho #{where}? Vật liệu cũ trên các mặt sẽ bị thay (Ctrl+Z để hoàn tác).", MB_YESNO) == IDYES
      opt = { keep: p['keep'] }
      unique = p['unique'] && !whole
      @busy = true
      js('progStart()')
      model.start_operation('Đổ một vật liệu', true)
      later do
        split = unique ? PhucBoTool::TachRieng.run(list) : 0
        found = collect(list, opt, empty_result)
        found[:split] = split
        faces = found[:faces].keys
        found[:objects].keys.each { |o| o.material = mat }
        paint(model, faces, mat, p['back'], 0, found, name)
      end
    end

    # chia thành từng đợt để hộp thoại còn cập nhật tiến độ
    def self.paint(model, faces, mat, back, from, found, name)
      faces[from, 3000].to_a.each do |f|
        next if f.deleted?
        f.material = mat
        f.back_material = mat if back
      end
      done = [from + 3000, faces.size].min
      if done < faces.size
        js("progStep(#{done}, #{faces.size})")
        later { paint(model, faces, mat, back, done, found, name) }
      else
        model.commit_operation
        @busy = false
        remember(mat)
        show_recent
        t = "Đã đổ \"#{name}\" cho #{faces.size} mặt trong #{found[:objects].size} group/component."
        t << " Đã tách riêng #{found[:split]} group/component để bản copy khác không đổi." if found[:split].to_i > 0
        t << " Bỏ qua #{found[:trees]} cây, người." if found[:trees] > 0
        t << " Bỏ qua #{found[:locked]} vật đang khoá." if found[:locked] > 0
        js("progDone(#{t.to_json})")
      end
    end

    def self.later
      UI.start_timer(0.05, false) do
        begin
          yield
        rescue StandardError => e
          Sketchup.active_model.abort_operation
          @busy = false
          js("progFail(#{"Lỗi: #{e.message}".to_json})")
        end
      end
    end

    # ---------- thư viện vật liệu mẫu ----------
    def self.preset_find(name)
      PRESETS.each { |_g, items| items.each { |n, hex| return [n, hex] if n == name } }
      nil
    end

    # tạo vật liệu mẫu trong mô hình; đã có thì giữ nguyên (không ghi đè màu bạn đã chỉnh)
    def self.make_preset(model, name, hex)
      mat = model.materials[name]
      return [mat, false] if mat
      mat = model.materials.add(name)
      mat.color = Sketchup::Color.new(hex)
      mat.alpha = 1.0
      [mat, true]
    end

    def self.add_preset(p)
      model = Sketchup.active_model
      found = preset_find(p['name'].to_s)
      return report('Không có mẫu này.') unless found
      model.start_operation('Thêm vật liệu mẫu', true)
      mat, fresh = make_preset(model, found[0], found[1])
      model.commit_operation
      model.materials.current = mat
      remember(mat)
      refresh
      report(fresh ? "Đã thêm \"#{mat.display_name}\" vào mô hình và chọn sẵn." : "\"#{mat.display_name}\" đã có trong mô hình, đã chọn sẵn.")
    end

    def self.add_group(p)
      model = Sketchup.active_model
      group = PRESETS.find { |g, _| g == p['group'].to_s }
      return report('Không có nhóm này.') unless group
      n = 0
      model.start_operation('Thêm nhóm vật liệu mẫu', true)
      group[1].each { |nm, hex| n += 1 if make_preset(model, nm, hex)[1] }
      model.commit_operation
      refresh
      report("Nhóm \"#{group[0]}\": thêm #{n} vật liệu mới, #{group[1].size - n} đã có sẵn.")
    end

    def self.send_presets
      js("presets(#{PRESETS.to_json})")
    end

    # ---------- hút vật liệu ----------
    # vật liệu đang nhìn thấy dưới con trỏ: [có trúng mặt?, vật liệu hoặc nil]
    def self.material_at(view, x, y)
      ph = view.pick_helper
      ph.do_pick(x, y)
      face = ph.picked_face
      return [false, nil] unless face
      i = (0...ph.count).find { |k| ph.leaf_at(k) == face }
      return [false, nil] unless i
      tr = ph.transformation_at(i)
      front = face.normal.transform(tr).dot(view.camera.direction) <= 0
      mat = front ? face.material : face.back_material
      mat ||= ph.path_at(i)[0...-1].reverse.map(&:material).compact.first
      [true, mat]
    end

    def self.picked(mat)
      return report('Mặt này đang dùng vật liệu mặc định, bấm vào mặt khác.') unless mat
      Sketchup.active_model.materials.current = mat
      remember(mat)
      refresh
      report("Đã hút \"#{mat.display_name}\". Giờ chọn vật cần đổ rồi bấm \"Đổ vật liệu\".")
      true
    end

    class Dropper
      def activate
        Sketchup.status_text = 'Hút vật liệu: bấm vào mặt có vật liệu bạn muốn. Esc để thôi.'
      end

      def onMouseMove(_flags, x, y, view)
        hit, mat = DoVatLieu.material_at(view, x, y)
        view.tooltip = hit ? (mat ? mat.display_name : 'Vật liệu mặc định') : ''
      end

      def onLButtonDown(_flags, x, y, view)
        hit, mat = DoVatLieu.material_at(view, x, y)
        return unless hit
        # hút xong trả về công cụ chọn, vùng chọn cũ giữ nguyên
        Sketchup.active_model.select_tool(nil) if DoVatLieu.picked(mat) == true
      end

      def onCancel(_reason, _view)
        Sketchup.active_model.select_tool(nil)
      end
    end

    # ---------- vật liệu dùng gần đây (nhớ qua các lần mở SketchUp) ----------
    def self.recent
      raw = Sketchup.read_default('PhucDoVatLieu', 'recent', '').to_s
      raw.empty? ? [] : JSON.parse(raw.unpack1('m').force_encoding('UTF-8'))
    rescue JSON::ParserError, ArgumentError
      []
    end

    def self.remember(mat)
      return unless mat
      list = ([mat.name] + (recent - [mat.name])).first(30)
      # mã hoá để tên có dấu hoặc dấu nháy không làm hỏng chỗ lưu
      Sketchup.write_default('PhucDoVatLieu', 'recent', [list.to_json].pack('m0'))
    end

    # tối đa 8 vật liệu gần đây còn có trong mô hình này: [tên, tên hiện, màu]
    def self.recent_items(mats)
      recent.map { |n| mats[n] }.compact.first(8).map do |m|
        c = m.color
        [m.name, m.display_name, format('#%02x%02x%02x', c.red, c.green, c.blue)]
      end
    end

    def self.show_recent
      js("recents(#{recent_items(Sketchup.active_model.materials).to_json})")
    end

    def self.refresh
      mats = Sketchup.active_model.materials
      names = mats.map do |m|
        c = m.color
        [m.name, m.display_name, format('#%02x%02x%02x', c.red, c.green, c.blue), m.texture ? 1 : 0]
      end.sort_by { |_, d| plain(d) }
      cur = mats.current ? mats.current.name : ''
      js("fill(#{names.to_json}, #{cur.to_json})")
      show_recent
    end

    def self.report(text)
      js("show(#{text.to_json})")
      Sketchup.status_text = text
      text
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.guard
      yield
    rescue StandardError => e
      Sketchup.active_model.abort_operation
      report("Lỗi: #{e.message}")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @busy = false
      @dlg = UI::HtmlDialog.new(dialog_title: 'Đổ một vật liệu', preferences_key: 'PhucDoVatLieu',
                                resizable: true, width: 380, height: 700)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |_c, _a| send_presets; refresh }
      @dlg.add_action_callback('preset') { |_c, a| guard { add_preset(JSON.parse(a)) } }
      @dlg.add_action_callback('presetgroup') { |_c, a| guard { add_group(JSON.parse(a)) } }
      @dlg.add_action_callback('drop') do |_c, _a|
        Sketchup.active_model.select_tool(Dropper.new)
        report('Đưa chuột vào mô hình và bấm vào mặt có vật liệu bạn muốn.')
      end
      @dlg.add_action_callback('apply') do |_c, json|
        begin
          apply(JSON.parse(json))
        rescue StandardError => e
          report("Lỗi: #{e.message}")
        end
      end
      @dlg.show
    end
  end
end
