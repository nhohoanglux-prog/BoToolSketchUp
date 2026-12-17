# encoding: UTF-8
# @name: Chạy file .rb (kéo thả)
# @group: Tiện ích
# @desc: Thả file .rb là chạy, có phần trăm tiến độ; dọn file .rb/.dae trong thư mục tải về.
# @keywords: dọn, xoá file, dae, tải về, tiến độ, phần trăm
# @version: 1.3.0
# @date: 2026-12-18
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

    # File .rb chia việc thành bước để hiện %: PhucBoTool::ChayFileRb.buoc('Tên', [['bước 1', -> { }], ...]) { 'chữ báo xong' }
    # Mỗi bước chạy trong một nhịp hẹn giờ riêng nên bảng kịp vẽ lại giữa hai bước.
    def self.buoc(title, steps, &done)
      @steps = true
      @running = true
      n = steps.size
      began = Time.now
      run = lambda do |i|
        name = i < n ? steps[i][0] : 'Xong'
        progress(i * 100 / n, "#{title}: #{name}", began)
        PhucBoTool.once(0.2) do
          begin
            if i < n
              steps[i][1].call
              run.call(i + 1)
            else
              @running = false
              say(true, "✔ #{title}: chạy xong (#{(Time.now - began).round(1)} giây).\n#{done ? done.call : ''}")
            end
          rescue StandardError, ScriptError => e
            @running = false
            say(false, "✖ Lỗi ở bước #{i + 1}/#{n} (#{name}): #{e.class}: #{e.message}\n#{Array(e.backtrace).first(6).join("\n")}")
          end
        end
      end
      run.call(0)
    end

    def self.progress(pct, text, began)
      Sketchup.status_text = "#{pct}% - #{text}"
      @dlg.execute_script("prog(#{pct}, #{text.to_json}, #{(Time.now - began).round})") if @dlg && @dlg.visible?
    end

    # ---- dọn file .rb / .dae: chỉ thư mục tải về, chỉ file nằm ngay trong đó, CHUYỂN vào _to_delete ----
    def self.download_dirs
      home = (ENV['USERPROFILE'] || Dir.home).tr('\\', '/')
      one = ENV['OneDrive'] ? ENV['OneDrive'].tr('\\', '/') : File.join(home, 'OneDrive')
      ['D:/Tải Về', File.join(home, 'Downloads'), File.join(one, 'Downloads')]
        .uniq.select { |d| File.directory?(d) && !d.downcase.include?('/plugins') }
    end

    def self.temp_files(dirs = download_dirs)
      dirs.flat_map do |dir|
        Dir.entries(dir).select { |f| f =~ /\.(rb|dae)\z/i }.map { |f| File.join(dir, f) }
      end.select { |f| File.file?(f) }.sort_by { |f| -File.mtime(f).to_f }
    end

    def self.scan
      @temp = temp_files
      rows = @temp.map { |f| [File.basename(f), File.dirname(f), (File.size(f) / 1048576.0).round(1)] }
      @dlg.execute_script("found(#{rows.to_json}, #{download_dirs.to_json})") if @dlg && @dlg.visible?
    end

    def self.move_one(path)
      bin = File.join(File.dirname(path), '_to_delete')
      FileUtils.mkdir_p(bin)
      to = File.join(bin, File.basename(path))
      k = 1
      while File.exist?(to)
        k += 1
        to = File.join(bin, "#{File.basename(path, '.*')}_#{k}#{File.extname(path)}")
      end
      FileUtils.mv(path, to)
    end

    def self.move_temp(json)
      picked = JSON.parse(json).map { |i| (@temp || [])[i.to_i] }.compact.uniq
      bad = []
      moved = 0
      picked.each do |f|
        begin
          move_one(f)
          moved += 1
        rescue StandardError => e
          bad << "#{File.basename(f)}: #{e.message}"
        end
      end
      say(bad.empty?, "Đã chuyển #{moved} file vào thư mục _to_delete (nằm ngay trong thư mục tải về). Không xoá gì.\n#{bad.join("\n")}")
      scan
      push_recent
    end

    def self.run_path(path)
      return say(false, 'Không thấy file.') unless path && File.file?(path)
      return if @running
      @running = true
      say(true, "Đang chạy #{File.basename(path)}… SketchUp có thể đứng một lúc, đừng tắt.")
      PhucBoTool.once(0.2) do
        begin
          @steps = false
          ok, text = execute(path)
          remember(path)
          say(ok, text) unless @steps && ok
          push_recent
        ensure
          @running = false unless @steps && ok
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
      @dlg.add_action_callback('scan') { |_c, _a| scan }
      @dlg.add_action_callback('move') { |_c, json| move_temp(json) }
      @dlg.add_action_callback('clear') { |_c, _a| clear_history }
      @dlg.add_action_callback('again') { |_c, i| run_path((@shown || [])[i.to_i]) }
      @dlg.show
    end
  end
end
