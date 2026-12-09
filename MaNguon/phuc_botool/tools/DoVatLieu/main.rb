# encoding: UTF-8
# @name: Đổ một vật liệu
# @group: Diễn họa
# @desc: Hút hoặc chọn rồi áp một vật liệu cho mọi mặt trong vật đang chọn hoặc cả mô hình, kể cả group, component lồng nhau. Tự thêm ảnh vật liệu, chỉnh scale. Có thư viện mẫu (thép, phun sơn, phun hạt, kính/mica, màu) và nhận diện hình người để đổ màu riêng.
# @version: 1.11.0
# @date: 2026-12-09
# @icon: paintbrush
# @module: PhucBoTool::DoVatLieu
require 'json'
require 'tmpdir'
load File.join(File.dirname(__FILE__), '..', '..', 'tach_rieng.rb')

load File.expand_path('../../mot_lan.rb', __dir__)
load File.join(File.dirname(__FILE__), 'thu_vien.rb')

module PhucBoTool
  module DoVatLieu
    DIR = File.dirname(__FILE__) unless defined?(DIR)
    KEEP = /(\A|[^a-z])(cay|tree|trees|bush|plant|shrub|nguoi|people|person|human|man|woman|girl|boy)([^a-z]|\z)/ unless defined?(KEEP)
    PERSON = /(\A|[^a-z])(nguoi|people|person|human|man|men|woman|women|girl|boy|child|kid|pedestrian)([^a-z]|\z)/ unless defined?(PERSON)

    # Thư viện vật liệu mẫu [nhóm, [[tên, màu hex], ...]]. Màu ước lượng bằng mắt (không có ảnh vân), sửa được trong Materials của SketchUp.
    PRESETS = [
      ['Thép', [['Thép đen', '#2b2d30'], ['Thép xám', '#8a8f94'], ['Thép inox xước', '#c3c7ca'],
                ['Thép gỉ corten', '#8a4b2a'], ['Thép sơn xanh ngọc', '#7fb3ad'], ['Thép sơn trắng', '#e9eaea']]],
      ['Phun sơn', [['Phun sơn trắng', '#f2f2ef'], ['Phun sơn xám nhạt', '#b9bbbc'], ['Phun sơn xám bê tông', '#9a9a97'],
                    ['Phun sơn đen mờ', '#1f1f20'], ['Phun sơn xanh ngọc', '#86b8b0'], ['Phun sơn đỏ gạch', '#a8392b'],
                    ['Phun sơn cam đất nung', '#d9703a'], ['Phun sơn vàng kem', '#e6d3a3']]],
      ['Phun hạt màu', [['Phun hạt xám đá', '#a7a9aa'], ['Phun hạt cát vàng', '#cdb88f'], ['Phun hạt đất nung', '#c4683c'],
                        ['Phun hạt trắng ngà', '#e8e2d3'], ['Phun hạt đen', '#3a3a3c'], ['Phun hạt xanh rêu', '#7c8a6b']]],
      ['Ảnh map', [['Đất nung đỏ (ảnh map)', '#b0311b', 'dat_nung_do']]],
      # phần tử thứ 4 = độ đục alpha (1 = đặc, nhỏ hơn = trong suốt); màu và alpha là ước lượng thông dụng, chỉnh lại bằng Paint Bucket nếu cần
      ['Kính / Mica', [['Kính trong', '#cfe3ea', nil, 0.25], ['Kính xanh nhạt', '#a9d0d4', nil, 0.3], ['Kính xanh lục', '#7fb5a5', nil, 0.35],
                       ['Kính khói xám', '#6d7479', nil, 0.4], ['Kính mờ (sữa)', '#e8eef0', nil, 0.6],
                       ['Mica trong', '#e3f0f5', nil, 0.2], ['Mica sữa', '#f1f3f2', nil, 0.7], ['Mica đen mờ', '#25282a', nil, 0.55],
                       ['Mica màu cam', '#e8772e', nil, 0.6], ['Mica màu xanh dương', '#3f8fd0', nil, 0.6]]],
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

    # Nhận diện hình người. 1) tên group/component có chữ nguoi, people, person, man, woman...
    # 2) (SUY LUẬN) component luôn quay về camera (kiểu người, cây dựng sẵn) cao 1,0–2,2 m, rộng ≤ 1,2 m.
    def self.person?(e)
      d = e.definition
      return true if !(plain(d.name) =~ PERSON).nil? || !(plain(e.name.to_s) =~ PERSON).nil?
      return false if d.group? || !d.behavior.always_face_camera?
      b = e.bounds
      h = b.depth * 0.0254
      w = [b.width, b.height].max * 0.0254
      h >= 1.0 && h <= 2.2 && w <= 1.2
    end

    # đi sâu vào mọi group/component; mỗi definition chỉ xử lý một lần
    # tag :faces = vật liệu chính, :pfaces = phần của hình người (nếu bật đổ màu riêng)
    def self.collect(list, opt, out, tag = :faces)
      list.to_a.each do |e|
        if e.is_a?(Sketchup::Face)
          out[tag][e] = true
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          if e.locked?
            out[:locked] += 1
            next
          end
          d = e.definition
          if tag == :faces && opt[:pmat] && person?(e)
            out[:pobjects][e] = true
            next if out[:seen][d]
            out[:seen][d] = true
            collect(d.entities, opt, out, :pfaces)
            next
          end
          if tag == :faces && opt[:keep] && tree?(d)
            out[:trees] += 1
            next
          end
          out[tag == :faces ? :objects : :pobjects][e] = true
          next if out[:seen][d]
          out[:seen][d] = true
          collect(d.entities, opt, out, tag)
        end
      end
      out
    end

    def self.empty_result
      { faces: {}, pfaces: {}, objects: {}, pobjects: {}, seen: {}, locked: 0, trees: 0 }
    end

    # bản dự phòng TRƯỚC khi đổ: <tên file>_TruocKhiDo/TruocKhiDo.skp (ghi đè bản của lần đổ trước, không xoá gì)
    def self.backup(model)
      return nil if model.path.to_s.empty?
      dir = model.path.sub(/\.skp\z/i, '') + '_TruocKhiDo'
      Dir.mkdir(dir) unless File.directory?(dir)
      file = File.join(dir, 'TruocKhiDo.skp')
      Sketchup.status_text = 'Đang lưu bản dự phòng trước khi đổ…'
      model.save_copy(file)
      file
    rescue StandardError
      nil
    end

    def self.apply(p)
      return report('Đang chạy, đợi xong đã.') if @busy
      model = Sketchup.active_model
      mat = nil
      unless p['material'].to_s.empty?
        mat = model.materials[p['material']]
        return report('Không tìm thấy vật liệu, bấm "Làm mới danh sách".') unless mat
      end
      pm = nil
      if p['people'] && !p['pmaterial'].to_s.empty?
        pm = model.materials[p['pmaterial']]
        return report('Không tìm thấy vật liệu cho người, bấm "Làm mới danh sách".') unless pm
      end
      only = p['people'] && p['only_people']
      return report('Chưa chọn màu cho người.') if only && !pm
      whole = p['scope'] == 'all'
      list = whole ? model.entities.to_a : model.selection.to_a
      return report('Chưa chọn vật nào.') if list.empty?
      name = only ? pm.display_name : (mat ? mat.display_name : 'mặc định')
      where = whole ? 'CẢ MÔ HÌNH' : 'các vật đang chọn'
      if only
        ask = "CHỈ đổ màu \"#{name}\" cho hình người trong #{where} (nhận diện tự động). Mọi thứ khác giữ nguyên. Ctrl+Z để hoàn tác."
      else
        extra = pm ? " Hình người (nhận diện tự động) sẽ đổ riêng \"#{pm.display_name}\"." : ''
        ask = "Đổ vật liệu \"#{name}\" cho #{where}?#{extra} Vật liệu cũ trên các mặt sẽ bị thay (Ctrl+Z để hoàn tác)."
      end
      return report('Đã huỷ.') unless UI.messagebox(ask, MB_YESNO) == IDYES
      bk = backup(model)
      opt = { keep: p['keep'], pmat: pm }
      unique = p['unique'] && !whole
      @busy = true
      js('progStart()')
      model.start_operation('Đổ một vật liệu', true)
      @op_open = true
      later do
        split = unique ? PhucBoTool::TachRieng.run(list) : 0
        found = collect(list, opt, empty_result)
        found[:split] = split
        found[:mat] = mat
        found[:pm] = pm
        found[:only] = only
        found[:backup] = bk
        if only # chỉ giữ phần người, bỏ hết phần còn lại
          found[:faces] = {}
          found[:objects] = {}
          found[:mat] = nil
        end
        pairs = found[:faces].keys.map { |f| [f, mat] } + found[:pfaces].keys.map { |f| [f, pm] }
        found[:objects].keys.each { |o| o.material = mat }
        found[:pobjects].keys.each { |o| o.material = pm }
        paint(model, pairs, p['back'], 0, found, name)
      end
    end

    # chia thành từng đợt để hộp thoại còn cập nhật tiến độ
    def self.paint(model, faces, back, from, found, name)
      faces[from, 3000].to_a.each do |f, m|
        next if f.deleted?
        f.material = m
        f.back_material = m if back
      end
      done = [from + 3000, faces.size].min
      if done < faces.size
        js("progStep(#{done}, #{faces.size})")
        later { paint(model, faces, back, done, found, name) }
      else
        model.commit_operation
        @op_open = false
        @busy = false
        remember(found[:mat])
        remember(found[:pm])
        show_recent
        if found[:only]
          t = "Chỉ đổ \"#{name}\" cho #{found[:pobjects].size} hình người (#{faces.size} mặt). Mọi thứ khác giữ nguyên."
        else
          t = "Đã đổ \"#{name}\" cho #{faces.size} mặt trong #{found[:objects].size + found[:pobjects].size} group/component."
          t << " Nhận diện #{found[:pobjects].size} hình người, đổ riêng \"#{found[:pm].display_name}\"." if found[:pm]
        end
        t << " Đã tách riêng #{found[:split]} group/component để bản copy khác không đổi." if found[:split].to_i > 0
        t << " Bỏ qua #{found[:trees]} cây, người." if found[:trees] > 0
        t << " Bỏ qua #{found[:locked]} vật đang khoá." if found[:locked] > 0
        t << (found[:backup] ? " Bản dự phòng trước khi đổ: #{found[:backup]}" : " Chưa có bản dự phòng (file chưa lưu hoặc lưu lỗi), hãy lưu file trước khi đổ lần sau.")
        js("progDone(#{t.to_json})")
      end
    end

    def self.later
      PhucBoTool.once(0.05) do
        begin
          yield
        rescue StandardError => e
          abort_if_open
          @busy = false
          js("progFail(#{"Lỗi: #{e.message}".to_json})")
        end
      end
    end

    # ---------- thư viện vật liệu mẫu ----------
    def self.preset_find(name)
      PRESETS.each { |_g, items| items.each { |n, hex, mp, al| return [n, hex, mp, al] if n == name } }
      nil
    end

    # tạo vật liệu mẫu trong mô hình; đã có thì giữ nguyên (không ghi đè màu bạn đã chỉnh)
    # có tên file map (thư mục map/) thì dùng ảnh làm vân, rộng khoảng 0,8 m một ô; lỗi thì dùng màu
    def self.make_preset(model, name, hex, map = nil, alpha = nil)
      mat = model.materials[name]
      return [mat, false] if mat
      mat = model.materials.add(name)
      mat.color = Sketchup::Color.new(hex)
      mat.alpha = alpha || 1.0
      path = map ? File.join(DIR, 'map', "#{map}.jpg") : nil
      if path && File.exist?(path)
        begin
          mat.texture = path
          mat.texture.size = 0.8 / 0.0254 if mat.texture.respond_to?(:size=)
        rescue StandardError
          mat.color = Sketchup::Color.new(hex)
        end
      end
      [mat, true]
    end

    def self.add_preset(p)
      model = Sketchup.active_model
      found = preset_find(p['name'].to_s)
      return report('Không có mẫu này.') unless found
      model.start_operation('Thêm vật liệu mẫu', true)
      @op_open = true
      mat, fresh = make_preset(model, found[0], found[1], found[2], found[3])
      model.commit_operation
      @op_open = false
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
      @op_open = true
      group[1].each { |nm, hex, mp, al| n += 1 if make_preset(model, nm, hex, mp, al)[1] }
      model.commit_operation
      @op_open = false
      refresh
      report("Nhóm \"#{group[0]}\": thêm #{n} vật liệu mới, #{group[1].size - n} đã có sẵn.")
    end

    def self.thumb_uri(map)
      f = File.join(DIR, 'map', "#{map}_s.jpg")
      File.exist?(f) ? 'data:image/jpeg;base64,' + [File.binread(f)].pack('m0') : nil
    end

    def self.send_presets
      list = PRESETS.map do |g, items|
        [g, items.map { |n, hex, mp| [n, hex, mp ? thumb_uri(mp) : nil] }]
      end
      js("presets(#{list.to_json})")
    end

    # đếm hình người nhận diện được để kiểm tra trước khi đổ
    def self.count_people(p)
      model = Sketchup.active_model
      list = p['scope'] == 'all' ? model.entities.to_a : model.selection.to_a
      return report('Chưa chọn vật nào.') if list.empty?
      found = collect(list, { pmat: true }, empty_result)
      objs = found[:pobjects].keys
      return report('Không nhận ra hình người nào. Cách chắc ăn: đặt tên component có chữ "nguoi" hoặc "people".') if objs.empty?
      names = objs.map { |o| o.definition.name.to_s }.reject(&:empty?).uniq.first(6).join(', ')
      report("Nhận ra #{objs.size} hình người (tên mẫu: #{names}). Nhận theo tên có chữ nguoi/people/person/man/woman… hoặc component quay về camera cao 1,0–2,2 m (suy luận theo kích thước, có thể nhầm).")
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

    # ---------- ảnh xem trước thật của vật liệu có map ----------
    # SketchUp tự vẽ ảnh nhỏ của vật liệu (Material#write_thumbnail) vào MỘT file tạm, ghi đè mỗi lần
    # (không xoá gì), đọc ra rồi gửi dần vào bảng từng đợt 10 cái để bảng không bị đơ.
    THUMB_SIZE = 96 unless defined?(THUMB_SIZE)

    def self.start_thumbs
      @thumb_cache ||= {}
      @thumb_token = (@thumb_token || 0) + 1
      names = Sketchup.active_model.materials.select(&:texture).map(&:name)
      cached = names.select { |n| @thumb_cache[n] }.map { |n| [n, @thumb_cache[n]] }
      js("thumbs(#{cached.to_json})") unless cached.empty?
      step_thumbs(names.reject { |n| @thumb_cache[n] }, 0, @thumb_token)
    end

    def self.step_thumbs(names, from, token)
      return if token != @thumb_token || from >= names.size
      mats = Sketchup.active_model.materials
      file = File.join(Dir.tmpdir, 'PhucDoVatLieu_thumb.png')
      out = []
      names[from, 10].each do |n|
        m = mats[n]
        next unless m
        begin
          m.write_thumbnail(file, THUMB_SIZE)
          next unless File.exist?(file)
          uri = 'data:image/png;base64,' + [File.binread(file)].pack('m0')
          @thumb_cache[n] = uri
          out << [n, uri]
        rescue StandardError, NotImplementedError
          @thumb_failed = true
        end
      end
      js("thumbs(#{out.to_json})") unless out.empty?
      PhucBoTool.once(0.05) { step_thumbs(names, from + 10, token) }
    end

    def self.refresh
      mats = Sketchup.active_model.materials
      names = mats.map do |m|
        c = m.color
        [m.name, m.display_name, format('#%02x%02x%02x', c.red, c.green, c.blue), m.texture ? 1 : 0,
         m.texture ? (m.texture.width * 2.54).round(1) : 0]
      end.sort_by { |_, d| plain(d) }
      cur = mats.current ? mats.current.name : ''
      js("fill(#{names.to_json}, #{cur.to_json})")
      show_recent
      start_thumbs
    end

    def self.report(text)
      js("show(#{text.to_json})")
      Sketchup.status_text = text
      text
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    # chỉ hủy thao tác khi CHÍNH tool đang mở một thao tác; gọi abort_operation lúc không có thao tác nào
    # có thể làm SketchUp hoàn tác nhầm bước trước đó của người dùng
    def self.abort_if_open
      return unless @op_open
      @op_open = false
      Sketchup.active_model.abort_operation
    end

    def self.guard
      yield
    rescue StandardError => e
      abort_if_open
      report("Lỗi: #{e.message}")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @busy = false
      @dlg = UI::HtmlDialog.new(dialog_title: 'Đổ một vật liệu', preferences_key: 'PhucDoVatLieu',
                                resizable: true, width: 380, height: 700)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |_c, _a| @thumb_cache = {}; send_presets; send_library; refresh }
      @dlg.add_action_callback('libsave') { |_c, a| guard { lib_save(JSON.parse(a)) } }
      @dlg.add_action_callback('libuse') { |_c, a| guard { lib_use(JSON.parse(a)) } }
      @dlg.add_action_callback('libchoose') { |_c, _a| guard { lib_choose } }
      @dlg.add_action_callback('libreload') { |_c, _a| guard { send_library; report('Đã tải lại thư viện.') } }
      @dlg.add_action_callback('libopen') { |_c, _a| guard { lib_open } }
      @dlg.add_action_callback('rescale') { |_c, a| guard { rescale(JSON.parse(a)) } }
      @dlg.add_action_callback('preset') { |_c, a| guard { add_preset(JSON.parse(a)) } }
      @dlg.add_action_callback('presetgroup') { |_c, a| guard { add_group(JSON.parse(a)) } }
      @dlg.add_action_callback('count') { |_c, a| guard { count_people(JSON.parse(a)) } }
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
