# encoding: UTF-8
# @name: Lưu giao diện SketchUp
# @group: Tiện ích
# @desc: Lưu bộ thanh công cụ, khay bên phải, phím tắt thành thư mục kèm file nạp lại (chép sang máy khác); hoặc xuất một file chữ để gửi Claude đọc toàn bộ thiết lập.
# @version: 1.2.1
# @date: 2026-12-07
# @icon: panels-top-left
# @module: PhucBoTool::LuuGiaoDien
require 'fileutils'
require 'json'

module PhucBoTool
  module LuuGiaoDien
    # Phần đăng ký chứa giấy phép/đăng nhập/mã máy thì KHÔNG đưa vào bộ lưu (tránh ảnh hưởng tài khoản khi chép sang máy khác)
    DIR = __dir__ unless defined?(DIR)
    @dlg = nil unless defined?(@dlg)
    EXCLUDE = /licen|author|login|signin|token|account|trimble|serial|activat|identity|telemetry|analytic|crash|machine|uuid|guid/i unless defined?(EXCLUDE)

    def self.year
      2000 + Sketchup.version.to_s.split('.').first.to_i
    end

    def self.reg_key
      "HKEY_CURRENT_USER\\Software\\SketchUp\\SketchUp #{year}"
    end

    def self.root_dir
      File.join(ENV['USERPROFILE'] || Dir.home, 'Documents', 'BoToolSketchUp_GiaoDien')
    end

    # hai file cài đặt kiểu mới (SUY LUẬN theo diễn đàn SketchUp: SharedPreferences.json = phím tắt, PrivatePreferences.json = vị trí bảng)
    def self.json_files
      sub = File.join('SketchUp', "SketchUp #{year}", 'SketchUp')
      [[File.join(ENV['APPDATA'].to_s, sub, 'SharedPreferences.json'), 'SharedPreferences.json'],
       [File.join(ENV['LOCALAPPDATA'].to_s, sub, 'PrivatePreferences.json'), 'PrivatePreferences.json']]
    end

    # đọc file .reg do `reg export` tạo (UTF-16LE có BOM) ra chuỗi UTF-8
    def self.read_reg(path)
      raw = File.binread(path)
      raw = raw.byteslice(2, raw.bytesize) if raw.getbyte(0) == 0xFF && raw.getbyte(1) == 0xFE
      raw.force_encoding('UTF-16LE').encode('UTF-8').delete("\r")
    end

    def self.write_reg(path, text)
      File.binwrite(path, "﻿".encode('UTF-16LE').b + text.gsub("\n", "\r\n").encode('UTF-16LE').b)
    end

    # bỏ các phần đăng ký nhạy cảm và các giá trị chứa đường dẫn riêng của máy này
    # trả về [văn bản mới, số phần bị bỏ, số giá trị bị bỏ]
    def self.filter_reg(text, profile)
      pf = profile.to_s.gsub('/', '\\').gsub('\\', '\\\\\\\\')
      skip_sec = false
      sections = 0
      values = 0
      out = []
      block = []
      flush = lambda do
        next if block.empty?
        joined = block.join("\n")
        if !pf.empty? && joined.downcase.include?(pf.downcase)
          values += 1
        else
          out.concat(block)
        end
        block = []
      end
      text.split("\n", -1).each do |line|
        if line.start_with?('[')
          flush.call
          skip_sec = !(line =~ EXCLUDE).nil?
          sections += 1 if skip_sec
          out << line unless skip_sec
        elsif skip_sec
          next
        elsif line.start_with?('"') || line.start_with?('@=')
          flush.call
          block = [line]
        elsif !block.empty? && block.last.end_with?('\\')
          block << line
        else
          flush.call
          out << line
        end
      end
      flush.call
      [out.join("\n"), sections, values]
    end

    def self.bat_text(year)
      <<~BAT
        @echo off
        chcp 65001 >nul
        setlocal enabledelayedexpansion
        cd /d "%~dp0"
        echo === NAP GIAO DIEN SKETCHUP #{year} ===
        :cho
        tasklist /fi "imagename eq SketchUp.exe" 2>nul | find /i "SketchUp.exe" >nul
        if not errorlevel 1 (
          echo Hay DONG SketchUp bang dau X hoac Ctrl+Q. File nay se tu chay tiep. Dang cho...
          timeout /t 3 >nul
          goto cho
        )
        for /f %%i in ('powershell -nop -c "Get-Date -Format yyyyMMdd_HHmmss"') do set TS=%%i
        if not exist "_ban_cu_truoc_khi_nap" mkdir "_ban_cu_truoc_khi_nap"
        reg export "HKCU\\Software\\SketchUp\\SketchUp #{year}" "_ban_cu_truoc_khi_nap\\dangky_%TS%.reg" /y >nul 2>&1
        if exist "giaodien.reg" (
          reg import "giaodien.reg"
          echo Da nap thanh cong cu, khay, phim tat vao dang ky Windows.
        )
        if exist "SharedPreferences.json" (
          set "D=%APPDATA%\\SketchUp\\SketchUp #{year}\\SketchUp"
          if not exist "!D!" mkdir "!D!"
          if exist "!D!\\SharedPreferences.json" copy /y "!D!\\SharedPreferences.json" "_ban_cu_truoc_khi_nap\\SharedPreferences_%TS%.json" >nul
          copy /y "SharedPreferences.json" "!D!\\SharedPreferences.json" >nul
          echo Da nap SharedPreferences.json
        )
        if exist "PrivatePreferences.json" (
          set "D=%LOCALAPPDATA%\\SketchUp\\SketchUp #{year}\\SketchUp"
          if not exist "!D!" mkdir "!D!"
          if exist "!D!\\PrivatePreferences.json" copy /y "!D!\\PrivatePreferences.json" "_ban_cu_truoc_khi_nap\\PrivatePreferences_%TS%.json" >nul
          copy /y "PrivatePreferences.json" "!D!\\PrivatePreferences.json" >nul
          echo Da nap PrivatePreferences.json
        )
        echo.
        echo XONG. Mo SketchUp lai de thay giao dien. Ban cu da cat vao thu muc _ban_cu_truoc_khi_nap.
        pause
      BAT
    end

    def self.read_me(name, year, notes)
      <<~TXT
        Bộ giao diện SketchUp "#{name}" (SketchUp #{year}), lưu #{Time.now.strftime('%Y-%m-%d %H:%M')}
        Gồm: #{notes.join('; ')}

        CÁCH DÙNG TRÊN MÁY KHÁC (cùng bản SketchUp #{year}, không chép giữa bản khác nhau):
        1. Cài SketchUp và Bộ Tool SketchUp trên máy đó, mở SketchUp một lần rồi đóng.
        2. Chép nguyên thư mục này sang máy đó.
        3. Bấm đúp NapGiaoDien.bat. Nếu SketchUp đang mở, file tự đợi bạn đóng.
        4. Mở SketchUp lại.
        Bản cũ của máy đó không bị xóa: được cất trong thư mục _ban_cu_truoc_khi_nap.
      TXT
    end

    def self.save_set(raw_name)
      name = raw_name.to_s.strip.gsub(/[^0-9A-Za-z_\- ]/, '_')
      name = 'GiaoDien' if name.empty?
      dir = File.join(root_dir, name)
      if File.directory?(dir)
        return unless UI.messagebox("Đã có bộ \"#{name}\". Lưu đè?\n(Bản cũ không bị xoá: đổi tên thành #{name}_cu_#{Time.now.strftime('%H%M%S')})", MB_YESNO) == IDYES
        FileUtils.mv(dir, "#{dir}_cu_#{Time.now.strftime('%H%M%S')}")
      end
      FileUtils.mkdir_p(dir)
      notes = []
      raw = File.join(dir, '_raw.reg')
      ok = system('reg', 'export', reg_key, raw, '/y', out: File::NULL, err: File::NULL)
      if ok && File.exist?(raw)
        text, secs, vals = filter_reg(read_reg(raw), ENV['USERPROFILE'])
        write_reg(File.join(dir, 'giaodien.reg'), text)
        FileUtils.mv(raw, File.join(dir, '_raw_goc_chua_loc.reg.txt'))
        notes << "đăng ký Windows (thanh công cụ, khay, phím tắt; bỏ #{secs} phần nhạy cảm, #{vals} giá trị chứa đường dẫn máy này)"
      else
        notes << 'KHÔNG xuất được đăng ký Windows'
      end
      json_files.each do |src, nm|
        next unless File.file?(src)
        FileUtils.cp(src, File.join(dir, nm))
        notes << nm
      end
      File.write(File.join(dir, 'NapGiaoDien.bat'), bat_text(year).gsub("\n", "\r\n"), encoding: 'UTF-8')
      File.write(File.join(dir, 'DocToi.txt'), "﻿" + read_me(name, year, notes).gsub("\n", "\r\n"), encoding: 'UTF-8')
      UI.messagebox("Đã lưu bộ \"#{name}\":\n#{dir}\n\nGồm: #{notes.join("\n- ")}\n\n" \
                    "LƯU Ý: Windows chỉ ghi vị trí thanh công cụ khi SketchUp đóng. Nếu vừa kéo thanh công cụ, " \
                    "hãy đóng SketchUp, mở lại, rồi bấm Lưu một lần nữa cho chắc.")
      UI.openURL('file:///' + dir.tr('\\', '/'))
    rescue StandardError => e
      UI.messagebox("Lỗi khi lưu giao diện: #{e.message}")
    end

    def self.sets
      return [] unless Dir.exist?(root_dir)
      Dir.children(root_dir).select { |d| File.exist?(File.join(root_dir, d, 'NapGiaoDien.bat')) }.sort.reverse
    end

    def self.send_sets
      list = sets.map { |d| { name: d, time: File.mtime(File.join(root_dir, d, 'NapGiaoDien.bat')).strftime('%Y-%m-%d %H:%M') } }
      @dlg.execute_script("setSets(#{list.to_json}, #{root_dir.to_json})") if @dlg && @dlg.visible?
    end

    def self.load_set(pick)
      return unless sets.include?(pick)
      dir = File.join(root_dir, pick)
      return unless UI.messagebox("Nạp bộ \"#{pick}\"?\n1. Bấm Có, rồi ĐÓNG SketchUp.\n2. Cửa sổ đen hiện ra, tự nạp xong thì báo XONG.\n3. Mở SketchUp lại.\nBản đang dùng được cất vào _ban_cu_truoc_khi_nap, không bị xoá.", MB_YESNO) == IDYES
      bat = File.join(dir, 'NapGiaoDien.bat').tr('/', '\\')
      system("start \"\" cmd /c \"#{bat}\"")
    rescue StandardError => e
      UI.messagebox("Lỗi khi nạp giao diện: #{e.message}")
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
      FileUtils.mkdir_p(root_dir)
      stamp = Time.now.strftime('%Y-%m-%d_%Hh%M')
      file = File.join(root_dir, "DocBoiClaude_#{stamp}.txt")
      out = []
      out << "=== THIẾT LẬP SKETCHUP ĐỂ CLAUDE ĐỌC (#{stamp}) ==="
      out << "SketchUp: #{Sketchup.version} (#{year}), Ruby #{RUBY_VERSION}, #{RUBY_PLATFORM}"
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
      out << "--- ĐĂNG KÝ WINDOWS: #{reg_key} (đã bỏ phần giấy phép/đăng nhập, rút gọn hex) ---"
      raw = File.join(Dir.tmpdir, 'PhucGiaoDien_doc.reg')
      if system('reg', 'export', reg_key, raw, '/y', out: File::NULL, err: File::NULL) && File.exist?(raw)
        text, secs, vals = filter_reg(read_reg(raw), ENV['USERPROFILE'])
        out << "(bỏ #{secs} phần nhạy cảm, #{vals} giá trị chứa đường dẫn riêng)"
        out << shorten_hex(text)
      else
        out << '(không xuất được đăng ký Windows)'
      end
      json_files.each do |src, nm|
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
      UI.openURL('file:///' + root_dir.tr('\\', '/'))
    rescue StandardError => e
      UI.messagebox("Lỗi khi xuất file đọc: #{e.message}")
    end

    def self.open_root
      FileUtils.mkdir_p(root_dir)
      UI.openURL('file:///' + root_dir.tr('\\', '/'))
    end

    # bảng riêng bằng HtmlDialog (UI.inputbox làm mất dấu tiếng Việt trong danh sách chọn)
    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Lưu giao diện SketchUp', preferences_key: 'PhucLuuGiaoDien',
                                resizable: true, width: 400, height: 520)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |_c, _a| send_sets }
      @dlg.add_action_callback('save') { |_c, n| save_set(n); send_sets }
      @dlg.add_action_callback('load') { |_c, n| load_set(n.to_s) }
      @dlg.add_action_callback('claude') { |_c, _a| export_for_claude }
      @dlg.add_action_callback('open') { |_c, _a| open_root }
      @dlg.show
    end
  end
end
