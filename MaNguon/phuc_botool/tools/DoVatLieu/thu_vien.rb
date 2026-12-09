# encoding: UTF-8
# "Vật liệu của tôi": người dùng tự thêm ảnh trong tool. Mỗi vật liệu = 1 file ảnh + 1 file .json cùng tên
# trong thư mục thư viện (không dùng một file mục lục chung, để Drive/OneDrive đồng bộ 2 máy không đè nhau).
# Máy khác xem được khi chọn cùng thư mục Drive/OneDrive. Không dùng token, không đưa ảnh lên GitHub.
# Không xoá gì: bản bị thay thế được chuyển vào <thư viện>/_to_delete.
require 'json'
require 'fileutils'
require 'tmpdir'

module PhucBoTool
  module DoVatLieu
    def self.utf8(s)
      s.to_s.encode('UTF-8').tr('\\', '/')
    rescue EncodingError
      s.to_s.dup.force_encoding('UTF-8').tr('\\', '/')
    end

    # nằm ngoài Plugins để cập nhật/gỡ tool không đụng tới
    def self.default_lib
      File.join(utf8(ENV['APPDATA'] || Dir.home), 'BoToolSketchUp', 'thu_vien_vat_lieu')
    end

    # đường dẫn lưu dạng base64 để dấu tiếng Việt không làm hỏng chỗ lưu
    def self.chosen_lib
      raw = Sketchup.read_default('PhucDoVatLieu', 'libdir', '').to_s
      raw.empty? ? nil : raw.unpack1('m').force_encoding('UTF-8')
    end

    def self.lib_dir
      chosen_lib || default_lib
    end

    # chỉ tự tạo thư mục mặc định; thư mục Drive đã chọn mà không thấy thì báo, không tạo thư mục giả
    def self.lib_ready
      d = lib_dir
      FileUtils.mkdir_p(d) unless chosen_lib
      File.directory?(d) ? d : nil
    end

    def self.lib_items(dir = lib_ready)
      return [] unless dir
      list = Dir.children(dir, encoding: 'UTF-8').select { |f| f.downcase.end_with?('.json') }.map do |f|
        begin
          h = JSON.parse(File.read(File.join(dir, f), encoding: 'UTF-8'))
          next unless h['name'].is_a?(String) && h['file'].is_a?(String)
          next unless File.file?(File.join(dir, File.basename(h['file'])))
          h.merge('json' => f, 'file' => File.basename(h['file']))
        rescue StandardError
          nil # file đang đồng bộ dở hoặc không phải của thư viện
        end
      end
      list.compact.sort_by { |h| plain(h['name']) }
    end

    def self.send_library
      d = lib_ready
      items = lib_items(d).map { |h| [h['name'], h['thumb'], h['width_cm']] }
      js("library(#{items.to_json}, #{lib_dir.to_json}, #{chosen_lib ? 'true' : 'false'}, #{d ? 'true' : 'false'})")
    end

    def self.lib_slug(name)
      s = plain(name).gsub(/[^a-z0-9]+/, '_').gsub(/\A_+|_+\z/, '')[0, 40]
      s.empty? ? 'vat_lieu' : s
    end

    def self.valid_width(v)
      w = v.to_s.tr(',', '.').to_f
      w >= 0.1 && w <= 100_000 ? w : nil
    end

    # gán ảnh + bề rộng một ô (cm); SketchUp tự giữ tỷ lệ cao/rộng của ảnh
    def self.set_texture(mat, path, width_cm)
      mat.texture = path
      unless mat.texture # phòng khi đường dẫn có dấu làm SketchUp không đọc được (suy luận)
        tmp = File.join(Dir.tmpdir, 'PhucDoVatLieu_map' + File.extname(path))
        FileUtils.cp(path, tmp)
        mat.texture = tmp
      end
      raise 'SketchUp không đọc được ảnh này' unless mat.texture
      mat.texture.size = width_cm.to_f / 2.54
    end

    def self.lib_material(model, item, path, replace)
      mat = model.materials[item['name']]
      return mat if mat && !replace
      model.start_operation('Thêm vật liệu từ thư viện', true)
      @op_open = true
      mat ||= model.materials.add(item['name'])
      set_texture(mat, path, item['width_cm'])
      model.commit_operation
      @op_open = false
      mat
    end

    def self.choose(mat)
      Sketchup.active_model.materials.current = mat
      remember(mat)
      @thumb_cache.delete(mat.name) if @thumb_cache
      refresh
    end

    def self.lib_save(p)
      dir = lib_ready
      return report('Không thấy thư mục thư viện. Mở Google Drive/OneDrive hoặc chọn lại thư mục.') unless dir
      name = p['name'].to_s.strip
      return report('Chưa đặt tên vật liệu.') if name.empty?
      width = valid_width(p['width'])
      return report('Nhập bề rộng một ô ảnh (cm), ví dụ 80.') unless width
      m = p['data'].to_s.match(%r{\Adata:image/(png|jpeg);base64,(.+)\z}m)
      return report('Chưa chọn ảnh.') unless m
      old = lib_items(dir).select { |h| plain(h['name']) == plain(name) }
      unless old.empty?
        ask = "Thư viện đã có \"#{old[0]['name']}\". Thay bằng ảnh mới? (Bản cũ chuyển vào _to_delete, không xoá.)"
        return report('Đã huỷ, thư viện giữ nguyên.') unless UI.messagebox(ask, MB_YESNO) == IDYES
        name = old[0]['name']
      end
      base = "#{lib_slug(name)}_#{Time.now.strftime('%Y%m%d%H%M%S')}"
      base += 'b' while File.exist?(File.join(dir, base + '.json'))
      file = base + (m[1] == 'png' ? '.png' : '.jpg')
      File.binwrite(File.join(dir, file), m[2].unpack1('m'))
      item = { 'name' => name, 'file' => file, 'width_cm' => width, 'thumb' => p['thumb'].to_s }
      File.write(File.join(dir, base + '.json'), JSON.generate(item), encoding: 'UTF-8')
      unless old.empty?
        bin = File.join(dir, '_to_delete')
        FileUtils.mkdir_p(bin)
        old.flat_map { |h| [h['json'], h['file']] }.each { |f| FileUtils.mv(File.join(dir, f), File.join(bin, f)) }
      end
      send_library
      choose(lib_material(Sketchup.active_model, item, File.join(dir, file), true))
      js('addDone()')
      report("Đã lưu \"#{name}\" vào thư viện (ô rộng #{width} cm) và chọn sẵn để đổ.")
    end

    def self.lib_use(p)
      dir = lib_ready
      item = lib_items(dir).find { |h| h['name'] == p['name'] }
      return report('Không thấy vật liệu này trong thư viện, bấm "Tải lại thư viện".') unless item
      choose(lib_material(Sketchup.active_model, item, File.join(dir, item['file']), false))
      report("Đã chọn \"#{item['name']}\". Chọn vật rồi bấm \"Đổ vật liệu\".")
    end

    # đổi thư mục thư viện; chép (không chuyển) các vật liệu thư mục cũ sang nếu bên mới chưa có
    def self.lib_choose
      old_dir = lib_ready
      picked = UI.select_directory(title: 'Chọn thư mục thư viện vật liệu (trong Google Drive hoặc OneDrive)')
      return unless picked
      dir = utf8(picked.is_a?(Array) ? picked.first : picked)
      return report('Không mở được thư mục này.') unless File.directory?(dir)
      have = lib_items(dir).map { |h| plain(h['name']) }
      n = 0
      lib_items(old_dir).each do |h|
        next if have.include?(plain(h['name']))
        next if [h['file'], h['json']].any? { |f| File.exist?(File.join(dir, f)) }
        [h['file'], h['json']].each { |f| FileUtils.cp(File.join(old_dir, f), File.join(dir, f)) }
        n += 1
      end
      Sketchup.write_default('PhucDoVatLieu', 'libdir', [dir].pack('m0'))
      send_library
      report("Thư viện giờ ở: #{dir}." + (n > 0 ? " Đã chép #{n} vật liệu cũ sang." : ''))
    end

    def self.lib_open
      dir = lib_ready
      return report('Không thấy thư mục thư viện.') unless dir
      UI.openURL('file:///' + dir.sub(%r{\A/}, ''))
    end

    # đổi cỡ ảnh của vật liệu đang chọn: áp cho MỌI mặt đang dùng vật liệu đó
    def self.rescale(p)
      model = Sketchup.active_model
      mat = model.materials[p['material'].to_s]
      return report('Vật liệu này không có ảnh để scale.') unless mat && mat.texture
      width = valid_width(p['width'])
      return report('Nhập bề rộng một ô ảnh (cm), ví dụ 80.') unless width
      model.start_operation('Scale ảnh vật liệu', true)
      @op_open = true
      mat.texture.size = width / 2.54
      model.commit_operation
      @op_open = false
      @thumb_cache.delete(mat.name) if @thumb_cache
      model.materials.current = mat
      refresh
      note = ''
      dir = lib_ready
      item = lib_items(dir).find { |h| h['name'] == mat.name }
      if item
        data = item.reject { |k, _| k == 'json' }.merge('width_cm' => width)
        File.write(File.join(dir, item['json']), JSON.generate(data), encoding: 'UTF-8')
        send_library
        note = ' Đã lưu cỡ này vào thư viện.'
      end
      report("\"#{mat.display_name}\": một ô ảnh rộng #{width} cm.#{note}")
    end
  end
end
