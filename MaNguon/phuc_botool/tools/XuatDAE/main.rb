# encoding: UTF-8
# @name: Xuất khối chọn ra DAE
# @group: Xuất file
# @desc: Chọn khối rồi bấm: xuất riêng phần đang chọn ra file .dae. Có thêm lựa chọn xuất file chữ thiết lập để gửi Claude đọc.
# @version: 1.3.0
# @date: 2026-12-08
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

    def self.log_file
      File.join(Dir.tmpdir, 'PhucXuatDAE', 'nhatky.txt')
    end

    # ghi từng bước ra file, để nếu SketchUp đứng thì biết đứng ở đâu (chỉ ghi thêm, không xoá)
    def self.log(text)
      FileUtils.mkdir_p(File.dirname(log_file))
      File.open(log_file, 'a:UTF-8') { |f| f.puts("#{Time.now.strftime('%Y-%m-%d %H:%M:%S')}  #{text}") }
    rescue StandardError
      nil
    end

    def self.stamp(path)
      File.file?(path) ? [File.mtime(path), File.size(path)] : nil
    end

    # file mới ghi (khác dấu thời gian/dung lượng cũ) và có thẻ đóng </COLLADA> ở cuối
    def self.complete?(path, before)
      now = stamp(path)
      return false if now.nil? || now == before
      File.open(path, 'rb') do |f|
        f.seek([f.size - 4096, 0].max)
        f.read.to_s.include?('</COLLADA>')
      end
    rescue StandardError
      false
    end

    # một lần xuất; file đã đầy đủ thì coi là xong, kể cả khi model.export trả false hoặc báo lỗi
    def self.attempt(model, path, opt, label)
      before = stamp(path)
      Sketchup.status_text = "Đang xuất DAE (#{label}), SketchUp sẽ đứng trong lúc xuất…"
      log("bắt đầu #{label}")
      ret = false
      begin
        ret = model.export(path, opt)
      rescue StandardError => e
        log("lỗi #{label}: #{e.message}")
      end
      full = complete?(path, before)
      log("xong #{label}: SketchUp trả #{ret.inspect}, file đầy đủ: #{full}")
      full || (ret == true && File.exist?(path))
    end

    def self.show
      if @busy
        UI.messagebox('Đang xuất DAE lần trước, đợi xong rồi bấm lại.')
        return
      end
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
      Sketchup.status_text = 'Đang xuất DAE, khối nặng có thể mất vài phút…'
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
      log("--- XuatDAE 1.3.0: #{path} (kèm ảnh: #{textures}, chọn #{model.selection.length} vật)")
      tries.each_with_index do |(name, opt), i|
        ok = attempt(model, path, opt, "lần #{i + 1}/4, #{name}")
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
          if attempt(model, tmp, { selectionset_only: true, texture_maps: textures }, 'lần 4/4, qua thư mục tạm')
            FileUtils.cp(tmp, path)
            src = File.join(tmpdir, 'khoi')
            FileUtils.cp_r(src, File.join(File.dirname(path), File.basename(path, '.dae'))) if textures && File.directory?(src)
            ok = File.exist?(path)
            used = 'qua thư mục tạm' if ok
          end
        rescue StandardError => e
          log("lỗi khi chép từ thư mục tạm: #{e.message}")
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
      # không hỏi lại sau khi xong (hộp thoại có thể bị khuất làm SketchUp như đứng): mở luôn thư mục
      log("THÀNH CÔNG: #{size} KB, cách: #{used}")
      Sketchup.status_text = "ĐÃ XUẤT XONG: #{File.basename(path)} (#{size} KB)"
      UI.openURL('file:///' + File.dirname(path).tr('\\', '/'))
    rescue StandardError => e
      Sketchup.status_text = ''
      UI.messagebox("Lỗi khi xuất DAE: #{e.message}")
    end
  end
end
