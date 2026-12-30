# encoding: UTF-8
# @name: Cây, người trắng đen (thay ngẫu nhiên)
# @group: Diễn họa
# @keywords: người, con người, nhân vật, silhouette, cây, công viên, trắng đen, thay cây, random, ngẫu nhiên, bụi, cỏ, diễn họa
# @desc: Thay cây và người đang có bằng cây, người lấy ngẫu nhiên từ file hoặc thư mục ảnh của bạn.
# @version: 1.2.0
# @date: 2026-12-30
# @icon: layers
# @module: PhucBoTool::CayNguoi
require 'sketchup.rb'
require 'json'
require 'fileutils'

module PhucBoTool
  module CayNguoi
    DICT = 'PhucCayNguoi'.freeze unless defined?(DICT)

    PERSON = /person|people|man\b|men\b|woman|women|girl|boy|child|ng[uư][oờ]i|susan|sophia|^ske|2d[ _]/i unless defined?(PERSON)

    # Mỗi cây/người trong file thư viện: quay theo camera, hoặc chứa thẳng mặt, hoặc khối không trải rộng.
    # Khối trải rộng (nhóm gom nhiều cây) thì mở ra xem bên trong.
    def self.plants(definition, found = [], seen = {})
      definition.entities.each do |e|
        next unless e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
        d = e.definition
        next if seen[d]
        seen[d] = true
        b = e.bounds
        single = d.behavior.always_face_camera? || d.entities.grep(Sketchup::Face).size > 0 ||
                 [b.width, b.height].max <= 2.5 * b.depth
        single ? (found << e if b.depth > 0) : plants(d, found, seen)
      end
      found
    end

    # Bề ngang lớn nhất so với chiều cao.
    def self.wide(b)
      [b.width, b.height].max / b.depth.to_f
    end

    # Dáng cao (cây) hay dáng bè (bụi).
    def self.tall?(b)
      wide(b) <= 1.25
    end

    def self.library_path(kind)
      Sketchup.read_default(DICT, "lib_#{kind}", '').to_s.unpack1('m').to_s.force_encoding('UTF-8')
    end

    def self.pick_library(kind)
      title = kind == 'nguoi' ? 'Chọn file người (.skp)' : 'Chọn file cây (.skp)'
      path = UI.openpanel(title, '', 'SketchUp|*.skp||')
      return unless path
      Sketchup.write_default(DICT, "lib_#{kind}", [path.encode('UTF-8')].pack('m0'))
      send_state(kind)
    end

    def self.load_library(model, path)
      model.definitions.load(path, allow_newer: true) # file cây lưu bằng bản mới hơn SU 2021
    rescue ArgumentError
      model.definitions.load(path)
    end

    def self.mine?(e)
      e.get_attribute(DICT, 'moi') ? true : false
    end

    # Đoán một thành phần có phải cây / người không (bạn vẫn tick lại được).
    def self.guess?(kind, d, tall, b, count)
      person = !d.name.match(PERSON).nil? ||
               (d.behavior.always_face_camera? && tall >= 0.9 && tall <= 2.2 && wide(b) < 0.7)
      return person if kind == 'nguoi'
      return false if person
      d.behavior.always_face_camera? || !d.name.match(/tree|c[âa]y|plant|deciduous|palm|bush|shrub|veg/i).nil? ||
        (count >= 5 && tall > 2.2 && tall?(b))
    end

    # Các thành phần đang dùng trong mô hình để bạn tick chọn.
    def self.candidates(model, kind)
      model.definitions.map do |d|
        next if d.group? || d.image?
        list = d.instances.reject { |i| mine?(i) || (i.hidden? && i.get_attribute(DICT, 'an') != kind) }
        next if list.empty?
        b = list.first.bounds
        tall = b.depth * 0.0254
        next if tall < 0.3 || tall > (kind == 'nguoi' ? 3 : 40)
        { 'def' => d, 'count' => list.size, 'tall' => tall.round(1), 'guess' => guess?(kind, d, tall, b, list.size) }
      end.compact.sort_by { |c| [c['guess'] ? 0 : 1, -c['count']] }.first(60)
    end

    def self.thumbnail(d, index)
      path = File.join(Sketchup.temp_dir, "PhucCayNguoi_#{index}.png")
      return '' unless d.save_thumbnail(path)
      'data:image/png;base64,' + [File.binread(path)].pack('m0')
    rescue StandardError
      ''
    end

    def self.send_state(kind)
      model = Sketchup.active_model
      @lists ||= {}
      @lists[kind] = candidates(model, kind)
      rows = @lists[kind].each_with_index.map do |c, i|
        { 'name' => c['def'].name, 'count' => c['count'], 'tall' => c['tall'], 'guess' => c['guess'],
          'img' => thumbnail(c['def'], "#{kind}_#{i}") }
      end
      lib = library_path(kind)
      name = lib.empty? ? '' : File.basename(lib)
      name = "Thư mục #{name}: #{images(lib).size} ảnh" if !lib.empty? && File.directory?(lib)
      data = { 'kind' => kind, 'lib' => name, 'rows' => rows }
      @dlg.execute_script("state(#{JSON.generate(data)})")
    end

    # Xoá cây/người do tool đặt, hiện lại vật cũ (chỉ đúng loại đang làm). Trả về số vật cũ được hiện.
    def self.undo_own(model, kind)
      shown = 0
      model.definitions.to_a.each do |d|
        next unless d.valid?
        d.instances.to_a.each do |i|
          next unless i.valid?
          if i.get_attribute(DICT, 'moi') == kind
            i.erase!
          elsif i.get_attribute(DICT, 'an') == kind
            i.hidden = false
            i.set_attribute(DICT, 'an', '') # không dùng delete_attribute: SU 2021 không xoá được
            shown += 1
          end
        end
      end
      shown
    end

    # Công thức xám đã được duyệt: nhiều sắc, không đen hẳn, không trắng một màu.
    def self.tone(r, g, b)
      v = (82 + 0.63 * (0.299 * r + 0.587 * g + 0.114 * b)).round
      v > 255 ? 255 : v
    end

    # Đổi điểm ảnh sang xám, giữ nguyên độ trong. data theo thứ tự BGR(A) của Windows.
    def self.gray_pixels(data, width, height, bpp, pad)
      step = bpp / 8
      return data if step < 3
      out = data.b
      line = width * step + pad
      height.times do |y|
        at = y * line
        width.times do
          v = tone(out.getbyte(at + 2), out.getbyte(at + 1), out.getbyte(at))
          out.setbyte(at, v)
          out.setbyte(at + 1, v)
          out.setbyte(at + 2, v)
          at += step
        end
      end
      out
    end

    def self.materials_of(definition, found = {}, seen = {})
      return found.keys if seen[definition]
      seen[definition] = true
      definition.entities.each do |e|
        if e.is_a?(Sketchup::Face)
          found[e.material] = true if e.material
          found[e.back_material] = true if e.back_material
        elsif e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
          found[e.material] = true if e.material
          materials_of(e.definition, found, seen)
        end
      end
      found.keys
    end

    # Sửa ngay trên vật liệu (giữ cách đặt ảnh trên mặt). Ảnh giữ nguyên cỡ.
    def self.recolor(material)
      texture = material.texture
      if texture
        size = [texture.width, texture.height]
        rep = texture.image_rep
        data = gray_pixels(rep.data, rep.width, rep.height, rep.bits_per_pixel, rep.row_padding)
        rep.set_data(rep.width, rep.height, rep.bits_per_pixel, rep.row_padding, data)
        material.texture = rep
        material.texture.size = size
      else
        c = material.color
        v = tone(c.red, c.green, c.blue)
        material.color = Sketchup::Color.new(v, v, v)
      end
      material.set_attribute(DICT, 'bw', true)
    end

    # Người: chỉ đổi vật liệu do file thư viện vừa mang vào (before = đã có từ trước), không đụng của công trình.
    # Trả về số vật liệu bỏ qua vì đã có sẵn và chưa đổi.
    def self.gray_people(found, before)
      mats = found.flat_map { |i| materials_of(i.definition) + [i.material] }.compact.uniq
      old, new = mats.reject { |m| m.get_attribute(DICT, 'bw') }.partition { |m| before[m] }
      new.each { |m| recolor(m) }
      old.size
    end

    # Cây nét: bỏ màu rêu (vật liệu màu trơn). Vật liệu có ảnh giữ lại, nếu không cây ảnh mất hình.
    def self.strip_color(definition, seen = {})
      return if seen[definition]
      seen[definition] = true
      definition.entities.each do |e|
        next unless e.is_a?(Sketchup::Face) || e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
        e.material = nil if e.material && !e.material.texture
        if e.is_a?(Sketchup::Face)
          e.back_material = nil if e.back_material && !e.back_material.texture
        else
          strip_color(e.definition, seen)
        end
      end
    end

    Source = Struct.new(:definition, :bush, :material) do
      def bounds
        definition.bounds
      end

      def transformation
        Geom::Transformation.new
      end
    end unless defined?(Source)

    # Ảnh cây (BGR/BGRA) -> BGRA xám nhạt, nền trắng thành trong suốt, cắt sát hình.
    # Trả về [điểm ảnh, rộng, cao], nil nếu ảnh trống.
    def self.cut_out(data, width, height, bpp, pad)
      step = bpp / 8
      return nil if step < 3
      line = width * step + pad
      has_alpha = step == 4 && (0...height).any? { |y| (0...width).any? { |x| data.getbyte(y * line + x * 4 + 3) < 16 } }
      out = "\x00".b * (width * height * 4)
      x0 = width
      x1 = y0 = y1 = -1
      height.times do |y|
        width.times do |x|
          at = y * line + x * step
          lum = (29 * data.getbyte(at) + 150 * data.getbyte(at + 1) + 77 * data.getbyte(at + 2)) >> 8
          next unless has_alpha ? data.getbyte(at + 3) >= 128 : lum < 235
          to = (y * width + x) * 4
          v = 110 + lum * 45 / 100
          out.setbyte(to, v)
          out.setbyte(to + 1, v)
          out.setbyte(to + 2, v)
          out.setbyte(to + 3, 255)
          x0 = x if x < x0
          x1 = x if x > x1
          y0 = y if y0 < 0
          y1 = y
        end
      end
      return nil if x1 < 0
      w = x1 - x0 + 1
      rows = (y0..y1).map { |y| out.byteslice((y * width + x0) * 4, w * 4) }
      [rows.join, w, y1 - y0 + 1]
    end

    def self.images(dir)
      Dir.children(dir).select { |f| f =~ /\.(png|jpe?g)\z/i }.sort.map { |f| File.join(dir, f) }
    end

    def self.prepare_image(file)
      out_dir = File.join(ENV['APPDATA'] || Sketchup.temp_dir, 'BoToolSketchUp', 'cay-anh')
      FileUtils.mkdir_p(out_dir)
      out = File.join(out_dir, "#{File.basename(file, '.*')}_#{File.size(file)}.png")
      return out if File.exist?(out)
      rep = Sketchup::ImageRep.new(file)
      data, w, h = cut_out(rep.data, rep.width, rep.height, rep.bits_per_pixel, rep.row_padding)
      return nil unless data
      rep.set_data(w, h, 32, 0, data)
      rep.save_file(out)
      out
    end

    # Cây từ ảnh bạn tải về: mỗi ảnh một component luôn quay về camera (đáy hình là mặt đất).
    def self.image_trees(model, dir)
      images(dir).map do |file|
        bush = File.basename(file) =~ /bui|bụi|bush|shrub|grass|cỏ/i ? true : false
        name = "PhucCN_anh_#{File.basename(file, '.*')}_#{File.size(file)}"
        d = model.definitions[name]
        unless d && d.entities.grep(Sketchup::Face).any?
          png = prepare_image(file)
          next unless png
          d = model.definitions.add(name)
          mat = model.materials[name] || model.materials.add(name)
          mat.texture = png
          h = (bush ? 1.0 : 7.5) / 0.0254
          w = h * mat.texture.image_width / mat.texture.image_height.to_f
          pts = [[-w / 2, 0, 0], [w / 2, 0, 0], [w / 2, 0, h], [-w / 2, 0, h]].map { |p| Geom::Point3d.new(*p) }
          face = d.entities.add_face(pts)
          uv = [[0, 0], [1, 0], [1, 1], [0, 1]]
          map = pts.zip(uv).flat_map { |p, q| [p, Geom::Point3d.new(q[0], q[1], 0)] }
          face.position_material(mat, map, true)
          face.back_material = mat
          face.position_material(mat, map, false)
          face.edges.each { |e| e.hidden = true }
          d.behavior.always_face_camera = true
          d.behavior.shadows_face_sun = true
        end
        Source.new(d, bush, nil)
      end.compact
    end

    # Đặt 1 bản từ thư viện: chân tại base, phóng theo scale, quay angle quanh trục đứng.
    def self.place(entities, source, base, scale, angle, kind)
      b = source.bounds
      foot = Geom::Vector3d.new(-b.center.x, -b.center.y, -b.min.z)
      t = Geom::Transformation.translation(base) *
          Geom::Transformation.rotation(ORIGIN, Z_AXIS, angle) *
          Geom::Transformation.scaling(scale) *
          Geom::Transformation.translation(foot) *
          source.transformation
      inst = entities.add_instance(source.definition, t)
      inst.material = source.material if source.material
      inst.set_attribute(DICT, 'moi', kind)
      inst
    end

    def self.median(list)
      list.sort[list.size / 2]
    end

    # Thay cây: chiều cao theo cây cũ (±15%), thêm bụi quanh gốc theo phần trăm.
    def self.put_tree(entities, old_b, base, found, bush_percent, rnd)
      bushes, trees = found.partition { |p| p.respond_to?(:bush) ? p.bush : !tall?(p.bounds) }
      trees = found if trees.empty?
      pool = tall?(old_b) || bushes.empty? ? trees : bushes
      source = pool[rnd.rand(pool.size)]
      height = old_b.depth * (0.85 + rnd.rand * 0.3)
      place(entities, source, base, height / source.bounds.depth, rnd.rand * 2 * Math::PI, 'cay')
      return 0 unless pool.equal?(trees) && !bushes.empty? && rnd.rand * 100 < bush_percent.to_f
      angle = rnd.rand * 2 * Math::PI
      radius = height * (0.12 + rnd.rand * 0.2)
      near = Geom::Point3d.new(base.x + radius * Math.cos(angle), base.y + radius * Math.sin(angle), base.z)
      bush = bushes[rnd.rand(bushes.size)]
      place(entities, bush, near, height * (0.1 + rnd.rand * 0.1) / bush.bounds.depth, rnd.rand * 6.28, 'cay')
      1
    end

    # Thay người: người đứng đổi người đứng, giữ tỷ lệ giữa người lớn và trẻ em trong file (không kéo người ngồi
    # cao bằng người đứng); bỏ chó và hình trải ngang khi vật cũ là người đứng.
    def self.put_person(entities, old_b, base, found, rnd)
      people = found.reject { |p| p.definition.name =~ /dog|animal/i }
      people = found if people.empty?
      standing = people.select { |p| wide(p.bounds) < 0.6 }
      standing = people if standing.empty?
      pool = wide(old_b) < 0.7 ? standing : people
      source = pool[rnd.rand(pool.size)]
      scale = old_b.depth / median(standing.map { |p| p.bounds.depth }).to_f
      place(entities, source, base, scale * (0.97 + rnd.rand * 0.06), 0, 'nguoi')
    end

    def self.replace(kind, picked, bush_percent, bw = true, rnd = Random.new)
      path = library_path(kind)
      return message(kind == 'cay' ? 'Hãy chọn thư mục ảnh cây hoặc file cây trước.' : 'Hãy bấm "Chọn file" trước.') if path.empty? || !File.exist?(path)
      folder = File.directory?(path)
      list = (@lists || {})[kind].to_a
      chosen = picked.map { |i| list[i.to_i] }.compact.map { |c| c['def'] }.select(&:valid?)
      return message('Chưa tick cái nào cần thay.') if chosen.empty?
      model = Sketchup.active_model
      model.start_operation(kind == 'nguoi' ? 'Thay người' : 'Thay cây', true)
      undo_own(model, kind)
      before = {}
      model.materials.each { |m| before[m] = true }
      found = folder ? image_trees(model, path) : plants(load_library(model, path))
      if found.empty?
        model.abort_operation
        return message('File này không có hình nào dùng được.')
      end
      skipped = 0
      if bw && kind == 'nguoi'
        skipped = gray_people(found, before)
      elsif bw && !folder
        seen = {}
        found.each do |p|
          p.material = nil if p.material && !p.material.texture
          strip_color(p.definition, seen)
        end
      end
      olds = chosen.flat_map(&:instances).reject { |i| i.hidden? || mine?(i) || chosen.include?(i.parent) }
      count = 0
      extra = 0
      olds.each do |old|
        b = old.bounds
        next if b.depth <= 0
        entities = old.parent.entities
        base = Geom::Point3d.new(b.center.x, b.center.y, b.min.z)
        if kind == 'nguoi'
          put_person(entities, b, base, found, rnd)
        else
          extra += put_tree(entities, b, base, found, bush_percent, rnd)
        end
        old.hidden = true
        old.set_attribute(DICT, 'an', kind)
        count += 1
      end
      model.commit_operation
      what = kind == 'nguoi' ? 'người' : 'cây'
      message("Đã thay #{count} #{what}#{extra > 0 ? ", thêm #{extra} bụi" : ''}. Bản cũ chỉ bị ẩn." +
              (skipped > 0 ? " #{skipped} vật liệu đã có sẵn trong mô hình nên giữ màu cũ." : ''))
    rescue StandardError => e
      model.abort_operation if model
      message("Lỗi, chưa đổi gì: #{e.message}")
    end

    def self.restore(kind)
      model = Sketchup.active_model
      model.start_operation('Trả lại bản cũ', true)
      shown = undo_own(model, kind)
      model.commit_operation
      message("Đã hiện lại #{shown} bản cũ.")
    end

    def self.message(text)
      @dlg.execute_script("say(#{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text
      nil
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Cây, người trắng đen', preferences_key: 'PhucCayNguoi',
                                width: 380, height: 620, resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('load') { |_, kind| send_state(kind.to_s) }
      @dlg.add_action_callback('lib') { |_, kind| pick_library(kind.to_s) }
      @dlg.add_action_callback('folder') do |_, kind|
        dir = UI.select_directory(title: 'Chọn thư mục ảnh cây (PNG, JPG)')
        next unless dir
        Sketchup.write_default(DICT, "lib_#{kind}", [dir.encode('UTF-8')].pack('m0'))
        send_state(kind.to_s)
      end
      @dlg.add_action_callback('replace') { |_, kind, json, bush, bw| replace(kind.to_s, JSON.parse(json.to_s), bush, bw != false) }
      @dlg.add_action_callback('restore') { |_, kind| restore(kind.to_s) }
      @dlg.show
    end
  end
end
