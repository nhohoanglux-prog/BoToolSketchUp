# encoding: UTF-8
# @name: Chạy file .rb (kéo thả)
# @group: Tiện ích
# @desc: Kéo file .rb thả vào bảng là chạy, kết quả và lỗi hiện ngay, không cần Ruby Console.
# @version: 1.2.1
# @date: 2026-12-10
# @icon: upload
# @module: PhucBoTool::ChayFileRb
require 'json'
require 'fileutils'
require 'stringio'

load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module ChayFileRb
    DIR = File.dirname(__FILE__) unless defined?(DIR)
    PREF_RB = 'PhucChayFileRb' unless defined?(PREF_RB)

    def self.downloads
      File.join((ENV['USERPROFILE'] || Dir.home).tr('\\', '/'), 'Downloads')
    end

    # nơi cất file được kéo thả (để lần sau chạy lại); mỗi lần một tên có giờ, không đè, không xoá
    def self.store
      File.join((ENV['APPDATA'] || Dir.home).tr('\\', '/'), 'BoToolSketchUp', 'file_da_chay')
    end

    # nơi trình duyệt/Zalo/máy hay lưu file tải về (HIỂU, suy luận: Downloads, Desktop, Documents, cả bản OneDrive)
    def self.search_dirs
      home = (ENV['USERPROFILE'] || Dir.home).tr('\\', '/')
      one = ENV['OneDrive'] ? ENV['OneDrive'].tr('\\', '/') : File.join(home, 'OneDrive')
      base = %w[Downloads Desktop Documents].flat_map { |n| [File.join(home, n), File.join(one, n)] }
      # thư mục tải về Phúc đã chọn + D:/Tải Về (thấy trong ảnh hộp Save As của Phúc, 10/12)
      (extra_dirs + ['D:/Tải Về'] + base).uniq.select { |d| File.directory?(d) }
    end

    def self.extra_dirs
      JSON.parse(Sketchup.read_default(PREF_RB, 'dirs', '').to_s.unpack1('m').to_s.force_encoding('UTF-8'))
    rescue StandardError
      []
    end

    def self.add_dir
      d = UI.select_directory(title: 'Chọn thư mục hay lưu file .rb tải về', directory: 'D:/')
      return unless d
      list = ([d.tr('\\', '/')] + extra_dirs).uniq.first(5)
      Sketchup.write_default(PREF_RB, 'dirs', [list.to_json].pack('m0'))
      push_recent
      say(true, "Đã thêm thư mục tìm file: #{d}")
    end

    # file .rb mới nhất (theo giờ sửa) trong các thư mục trên; chỉ xét tệp ngay trong thư mục, không đào thư mục con
    def self.latest(dirs = search_dirs)
      list = dirs.flat_map do |dir|
        Dir.entries(dir).select { |f| f.downcase.end_with?('.rb') }.map { |f| File.join(dir, f) }
      end
      list.select { |f| File.file?(f) }.max_by { |f| File.mtime(f) }
    end

    # xoá DANH SÁCH "Chạy lại" (không xoá file nào trên máy, file đã chạy vẫn nằm trong file_da_chay)
    def self.clear_history
      Sketchup.write_default(PREF_RB, 'recent', '')
      @shown = []
      push_recent
      say(true, 'Đã xoá danh sách Chạy lại. Không xoá file nào trên máy.')
    end

    def self.recent
      list = JSON.parse(Sketchup.read_default(PREF_RB, 'recent', '').to_s.unpack1('m').to_s.force_encoding('UTF-8'))
      list.select { |f| File.file?(f) }
    rescue StandardError
      []
    end

    def self.remember(path)
      list = ([path] + recent).uniq.first(6)
      Sketchup.write_default(PREF_RB, 'recent', [list.to_json].pack('m0'))
    end

    def self.save_dropped(name, code, time = Time.now)
      base = File.basename(name.to_s.tr('\\', '/')).gsub(/[<>:"|?*]/, '_')
      raise 'Chỉ nhận file đuôi .rb' unless base.downcase.end_with?('.rb')
      FileUtils.mkdir_p(store)
      path = File.join(store, "#{time.strftime('%Y-%m-%d_%Hh%Mm%S')}_#{base}")
      File.open(path, 'wb') { |f| f.write(code.to_s.sub(/\A﻿/, '')) }
      path
    end

    # chạy file, gom mọi dòng puts/p lại để hiện trong bảng; trả [thành công?, chữ]
    def self.execute(path)
      out = StringIO.new
      old = $stdout
      ok = true
      began = Time.now
      begin
        $stdout = out
        load path
      rescue StandardError, ScriptError => e
        ok = false
        where = Array(e.backtrace).first(6).join("\n")
        out.write("\nLỖI: #{e.class}: #{e.message}\n#{where}\n")
      ensure
        $stdout = old
      end
      text = out.string.dup.force_encoding('UTF-8').scrub('?')
      puts text unless text.empty?
      head = ok ? "✔ Chạy xong (#{(Time.now - began).round(1)} giây)." : '✖ File chạy bị lỗi.'
      [ok, "#{head}\n#{text}"]
    end

    def self.run_path(path)
      return say(false, 'Không thấy file.') unless path && File.file?(path)
      return if @running
      @running = true
      say(true, "Đang chạy #{File.basename(path)}… SketchUp có thể đứng một lúc, đừng tắt.")
      PhucBoTool.once(0.2) do
        begin
          ok, text = execute(path)
          remember(path)
          say(ok, text)
          push_recent
        ensure
          @running = false
        end
      end
    end

    def self.dropped(json)
      p = JSON.parse(json)
      run_path(save_dropped(p['name'], p['code']))
    rescue StandardError => e
      say(false, "Không nhận được file: #{e.message}")
    end

    def self.pick
      path = UI.openpanel('Chọn file .rb để chạy', downloads, 'File Ruby|*.rb||')
      run_path(path.tr('\\', '/')) if path
    end

    def self.run_latest
      path = latest
      return say(false, "Không thấy file .rb nào trong: #{search_dirs.join(', ')}. Bấm Chọn thêm thư mục tìm file.") unless path
      q = "Chạy file .rb mới nhất?\n\n#{File.basename(path)}\nThư mục: #{File.dirname(path)}\n(sửa lúc #{File.mtime(path).strftime('%d/%m %H:%M')})\n\nChỉ chạy file bạn biết rõ nguồn."
      run_path(path) if UI.messagebox(q, MB_YESNO) == IDYES
    end

    def self.say(ok, text)
      @dlg.execute_script("say(#{ok}, #{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text.lines.first.to_s.strip
      nil
    end

    def self.push_recent
      return unless @dlg && @dlg.visible?
      @shown = recent
      @dlg.execute_script("recent(#{@shown.map { |f| File.basename(f) }.to_json})")
      @dlg.execute_script("dirs(#{search_dirs.to_json})")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Chạy file .rb', preferences_key: 'PhucChayFileRbDlg',
                                resizable: true, width: 400, height: 520)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |_c, _a| push_recent }
      @dlg.add_action_callback('drop') { |_c, json| dropped(json) }
      @dlg.add_action_callback('pick') { |_c, _a| pick }
      @dlg.add_action_callback('latest') { |_c, _a| run_latest }
      @dlg.add_action_callback('adddir') { |_c, _a| add_dir }
      @dlg.add_action_callback('clear') { |_c, _a| clear_history }
      @dlg.add_action_callback('again') { |_c, i| run_path((@shown || [])[i.to_i]) }
      @dlg.show
    end
  end
end
