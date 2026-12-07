# encoding: UTF-8
# @name: Xuất khối chọn ra DAE
# @group: Xuất file
# @desc: Chọn khối rồi bấm: xuất riêng phần đang chọn ra file .dae. Có thêm lựa chọn xuất file chữ thiết lập để gửi Claude đọc.
# @version: 1.2.0
# @date: 2026-12-07
# @icon: file-output
# @module: PhucBoTool::XuatDAE
require 'tmpdir'
require 'fileutils'

module PhucBoTool
  module XuatDAE
    def self.default_name(model)
      base = model.path.to_s.empty? ? 'Khoi' : File.basename(model.path, '.*')
      "#{base}_chon_#{Time.now.strftime('%Y-%m-%d_%Hh%M')}.dae"
    end

    # dùng lại các hàm đọc đăng ký/thiết lập của tool Lưu giao diện (nạp file nếu chưa có)
    def self.lg
      unless defined?(PhucBoTool::LuuGiaoDien) && PhucBoTool::LuuGiaoDien.respond_to?(:reg_key)
        f = File.join(File.dirname(__dir__), 'LuuGiaoDien', 'main.rb')
        load f if File.file?(f)
      end
      PhucBoTool::LuuGiaoDien
    end

    # rút gọn giá trị hex dài trong .reg để file đọc được
    def self.shorten_hex(text)
      out = []
      keep = 0
      text.split("\n", -1).each do |l|
        if l =~ /\Ahex|\A"[^"]*"=hex/
          keep = 1
          out << l
        elsif keep > 0 && keep < 4 && l =~ /\A\s+[0-9a-f,\\]+\z/i
          keep += 1
          out << l
        elsif keep >= 4 && l =~ /\A\s+[0-9a-f,\\]+\z/i
          out << '  ...(cắt bớt)' if keep == 4
          keep += 1
        else
          keep = 0
          out << l
        end
      end
      out.join("\n")
    end

    def self.clean_text(t)
      up = ENV['USERPROFILE'].to_s
      t = t.to_s.gsub(up, '%USERPROFILE%').gsub(up.tr('\\', '/'), '%USERPROFILE%') unless up.empty?
      t.gsub(/[A-Za-z]:[\\\/]Users[\\\/][^\\\/\s"]+/, '%USERPROFILE%')
    end

    # xuất MỘT file chữ (UTF-8) gom mọi thiết lập để gửi cho Claude đọc
    def self.export_for_claude
      FileUtils.mkdir_p(lg.root_dir)
      stamp = Time.now.strftime('%Y-%m-%d_%Hh%M')
      file = File.join(lg.root_dir, "DocBoiClaude_#{stamp}.txt")
      out = []
      out << "=== THIẾT LẬP SKETCHUP ĐỂ CLAUDE ĐỌC (#{stamp}) ==="
      out << "SketchUp: #{Sketchup.version} (#{lg.year}), Ruby #{RUBY_VERSION}, #{RUBY_PLATFORM}"
      out << "Bộ Tool SketchUp: v#{PhucBoTool.version} (#{PhucBoTool.date})"
      out << ''
      out << '--- CÁC TOOL TRONG BỘ (id | tên | nhóm | phiên bản) ---'
      PhucBoTool.tools.each { |t| out << [t['id'], t['name'], t['group'], t['version']].join(' | ') }
      out << ''
      out << '--- TOOL ĐÃ XOÁ (nằm trong Thùng rác của bảng, còn Lấy lại được) ---'
      out << "Trong thùng rác: #{PhucBoTool.hidden_ids.join(', ')}"
      out << "Đã loại hẳn (chuyển vào phuc_botool/_to_delete): #{PhucBoTool.gone_ids.join(', ')}"
      out << ''
      out << '--- EXTENSION ĐÃ CÀI (tên | phiên bản | bật hay không | tác giả) ---'
      begin
        Sketchup.extensions.each { |e| out << [e.name, e.version, e.loaded? ? 'đã nạp' : 'chưa nạp', e.creator].join(' | ') }
      rescue StandardError => e
        out << "(không đọc được: #{e.message})"
      end
      out << ''
      out << "--- ĐĂNG KÝ WINDOWS: #{lg.reg_key} (đã bỏ phần giấy phép/đăng nhập, rút gọn hex) ---"
      raw = File.join(Dir.tmpdir, 'PhucGiaoDien_doc.reg')
      if system('reg', 'export', lg.reg_key, raw, '/y', out: File::NULL, err: File::NULL) && File.exist?(raw)
        text, secs, vals = lg.filter_reg(lg.read_reg(raw), ENV['USERPROFILE'])
        out << "(bỏ #{secs} phần nhạy cảm, #{vals} giá trị chứa đường dẫn riêng)"
        out << shorten_hex(text)
      else
        out << '(không xuất được đăng ký Windows)'
      end
      lg.json_files.each do |src, nm|
        out << ''
        out << "--- #{nm} (#{src.gsub(ENV['USERPROFILE'].to_s, '%USERPROFILE%')}) ---"
        if File.file?(src)
          out << File.read(src, encoding: 'UTF-8')[0, 200_000]
        else
          out << '(không có file này)'
        end
      end
      File.write(file, "\uFEFF" + clean_text(out.join("\n")).gsub("\n", "\r\n"), encoding: 'UTF-8')
      UI.messagebox("Đã xuất file để Claude đọc:\n#{file}\n\nGửi file này vào khung chat. Trong file đã thay đường dẫn tên người dùng bằng %USERPROFILE% và bỏ phần giấy phép/đăng nhập.")
      UI.openURL('file:///' + lg.root_dir.tr('\\', '/'))
    rescue StandardError => e
      UI.messagebox("Lỗi khi xuất file đọc: #{e.message}")
    end

    def self.show
      model = Sketchup.active_model
      pick = UI.messagebox("Bạn muốn xuất gì?\nCó: khối đang chọn ra file .dae.\nKhông: file chữ thiết lập SketchUp để gửi Claude đọc.\nHủy: thôi.", MB_YESNOCANCEL)
      return if pick == IDCANCEL
      return export_for_claude if pick == IDNO
      if model.selection.empty?
        UI.messagebox('Chưa chọn gì. Chọn khối (group, component hoặc các mặt) rồi bấm lại tool.')
        return
      end
      dir = model.path.to_s.empty? ? File.join(ENV['USERPROFILE'] || Dir.home, 'Desktop') : File.dirname(model.path)
      path = UI.savepanel('Lưu file DAE', dir, default_name(model))
      return unless path
      path += '.dae' unless path.downcase.end_with?('.dae')
      textures = UI.messagebox("Kèm ảnh vật liệu?\nCó: tạo thêm thư mục ảnh cạnh file .dae.\nKhông: chỉ một file .dae, dễ gửi.", MB_YESNO) == IDYES
      Sketchup.status_text = 'Đang xuất DAE, khối nặng có thể mất vài chục giây…'
      return if @busy
      @busy = true
      tid = nil
      # SketchUp có thể gọi lại hàm hẹn giờ khi bên trong có hộp thoại: dừng hẹn giờ ngay + khoá chạy lại
      tid = UI.start_timer(0.1, false) do
        UI.stop_timer(tid)
        begin
          export(model, path, textures)
        ensure
          @busy = false
        end
      end
    end

    # thử lần lượt: đủ tuỳ chọn -> chỉ giữ vùng chọn -> xuất ra thư mục tạm tên không dấu rồi chép về
    # (SUY LUẬN: đường dẫn tiếng Việt có dấu/dài, hoặc tuỳ chọn không hợp phiên bản, làm model.export trả false)
    def self.export(model, path, textures)
      path = path.tr('\\', '/')
      full = { selectionset_only: true, triangulated_faces: true, doublesided_faces: false, edges: true,
               hidden_geometry: false, preserve_instancing: true, texture_maps: textures, author_attribution: false }
      tries = [['đủ tuỳ chọn', full], ['chỉ vùng chọn', { selectionset_only: true, texture_maps: textures }],
               ['chỉ vùng chọn, không ảnh', { selectionset_only: true }]]
      ok = false
      used = nil
      tries.each do |name, opt|
        begin
          ok = model.export(path, opt) && File.exist?(path)
        rescue StandardError
          ok = false
        end
        if ok
          used = name
          break
        end
      end
      unless ok
        tmpdir = File.join(Dir.tmpdir, 'PhucXuatDAE')
        Dir.mkdir(tmpdir) unless File.directory?(tmpdir)
        tmp = File.join(tmpdir, 'khoi.dae').tr('\\', '/')
        begin
          if model.export(tmp, { selectionset_only: true, texture_maps: textures }) && File.exist?(tmp)
            require 'fileutils'
            FileUtils.cp(tmp, path)
            src = File.join(tmpdir, 'khoi')
            FileUtils.cp_r(src, File.join(File.dirname(path), File.basename(path, '.dae'))) if textures && File.directory?(src)
            ok = File.exist?(path)
            used = 'qua thư mục tạm' if ok
          end
        rescue StandardError
          ok = false
        end
      end
      Sketchup.status_text = ''
      unless ok
        return UI.messagebox("SketchUp không xuất được file DAE (đã thử 4 cách).\nĐường dẫn: #{path}\n" \
                             "Thử: chọn lưu ở Desktop với tên không dấu; hoặc chọn ít vật hơn rồi xuất lại.\n" \
                             "Nếu vẫn lỗi, gửi mình ảnh hộp thoại này.")
      end
      size = (File.size(path) / 1024.0).ceil
      r = UI.messagebox("Đã xuất: #{File.basename(path)} (#{size} KB, cách: #{used}).\nMở thư mục chứa file?", MB_YESNO)
      UI.openURL('file:///' + File.dirname(path).tr('\\', '/')) if r == IDYES
    rescue StandardError => e
      Sketchup.status_text = ''
      UI.messagebox("Lỗi khi xuất DAE: #{e.message}")
    end
  end
end
