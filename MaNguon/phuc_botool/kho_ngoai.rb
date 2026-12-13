# encoding: UTF-8
# Tab "Extensions": plugin tải ngoài (không phải tool của Bộ Tool).
# 1) Bật/tắt thanh công cụ gốc của plugin, ghim nút bật/tắt lên Thanh Tool nhỏ.
# 2) Gom plugin đang cài vào một "thư mục kho" (vd. thư mục kho GitHub riêng tư) để mang sang máy khác.
# 3) Cài từ thư mục kho vào máy này.
# Không xoá gì: bản cũ trong kho được chuyển vào <kho>/_to_delete; plugin đã cài thì bỏ qua, không ghi đè.
# Không gửi gì lên mạng, không cần token. Không chép file khoá bản quyền.
require 'json'
require 'fileutils'

module PhucBoTool
  module KhoNgoai
    LIC = /\.(lic|license|activation)\z/i unless defined?(LIC)
    LIBRARY = /(lib|library|tt_core|amorph)/i unless defined?(LIBRARY)
    # bỏ qua: đồ có sẵn của SketchUp, D5 (cần bộ cài riêng, lõi nằm ngoài Plugins), Bộ Tool, thùng _to_delete
    SKIP = /\A(\.|_to_delete|phuc_(botool|mat_bang_xien)|su_(advancedcameratools|dynamiccomponents|sandbox|trimble_?connect)(\.|\z)|su_to_d5render|d5_)/i unless defined?(SKIP)
    @busy = false unless defined?(@busy)

    def self.slash(p)
      p.to_s.tr('\\', '/')
    end

    def self.pref(key, default = '')
      Sketchup.read_default(PhucBoTool::PREF, key, default).to_s
    end

    def self.set_pref(key, value)
      Sketchup.write_default(PhucBoTool::PREF, key, value)
    end

    # ---------- thanh công cụ ----------
    def self.toolbars
      seen = {}
      ObjectSpace.each_object(UI::Toolbar) do |tb|
        name = tb.name.to_s
        seen[name] = tb unless name.empty? || name == 'Bộ Tool SketchUp'
      end
      seen
    end

    def self.pins
      JSON.parse(Sketchup.read_default(PhucBoTool::PREF, 'tbpins', '[]').to_s.unpack1('m').to_s.force_encoding('UTF-8'))
    rescue StandardError
      []
    end

    def self.set_pin(name, on)
      list = pins - [name]
      list << name if on
      set_pref('tbpins', [list.to_json].pack('m0')) # base64: write_default làm hỏng dấu nháy
    end

    def self.toggle(name)
      tb = toolbars[name]
      return UI.messagebox("Không thấy thanh công cụ \"#{name}\" trên máy này (chưa cài hoặc đang tắt plugin).") unless tb
      tb.visible? ? tb.hide : tb.show
      mau.remember
    end

    # ảnh của nút đầu tiên trên thanh, dạng data URI
    def self.icon_of(tb)
      tb.each do |cmd|
        next unless cmd.respond_to?(:small_icon)
        f = cmd.small_icon.to_s
        type = { '.png' => 'image/png', '.svg' => 'image/svg+xml', '.jpg' => 'image/jpeg' }[File.extname(f).downcase]
        return "data:#{type};base64,#{[File.binread(f)].pack('m0')}" if type && File.file?(f)
      end
      ''
    rescue StandardError
      ''
    end

    def self.bar_items
      all = toolbars
      pins.map do |n|
        { id: "tb:#{n}", name: n, icon: 'layers', svg: '', img: all[n] ? icon_of(all[n]) : '' }
      end
    end

    # ---------- danh sách plugin ----------
    def self.plugin_dirs
      [File.dirname(PhucBoTool::ROOT), Sketchup.find_support_file('Plugins')]
        .compact.map { |d| slash(d) }.uniq.select { |d| File.directory?(d) }
    end

    # một "gói" = file .rb/.rbe/.rbs ở ngoài cùng + thư mục cùng tên (nếu có); thư mục lẻ cũng là một gói
    def self.packages(dir)
      found = {}
      return found unless File.directory?(dir)
      Dir.children(dir).each do |n|
        next if n =~ SKIP
        path = File.join(dir, n)
        if File.directory?(path)
          (found[n] ||= []) << n
        elsif n =~ /\A(.+)\.(rb|rbe|rbs)\z/i
          (found[Regexp.last_match(1)] ||= []) << n
        end
      end
      found
    end

    def self.installed
      all = {}
      plugin_dirs.each { |d| packages(d).each { |k, v| all[k] ||= [d, v] } }
      all
    end

    # tên đẹp lấy từ Extension Manager
    def self.titles
      h = {}
      Sketchup.extensions.each do |e|
        path = slash(e.extension_path)
        plugin_dirs.each do |d|
          next unless path.downcase.start_with?(d.downcase + '/')
          key = path[(d.length + 1)..-1].split('/').first.to_s.sub(/\.(rb|rbe|rbs)\z/i, '')
          h[key] ||= e.name
        end
      end
      h
    rescue StandardError
      {}
    end

    # thư mục kho đã nhớ; chưa có (hoặc đã dời đi) thì tự tìm bản clone PluginSketchUp và nhớ luôn
    def self.repo_dir
      saved = slash(pref('khodir64').unpack1('m').to_s.force_encoding('UTF-8'))
      return saved if !saved.empty? && File.directory?(saved)
      found = find_repo
      return '' unless found
      set_pref('khodir64', [found].pack('m0'))
      found
    end

    # chỗ GitHub Desktop hay để kho: Documents/GitHub, OneDrive, ổ D, E
    def self.search_roots
      home = slash(ENV['USERPROFILE'] || Dir.home).dup.force_encoding('UTF-8')
      bases = [home] + Dir.children(home).grep(/\AOneDrive/i).map { |n| File.join(home, n) }
      bases.flat_map { |b| ["#{b}/Documents/GitHub", "#{b}/GitHub", "#{b}/Desktop"] } +
        %w[D E].flat_map { |d| ["#{d}:/GitHub", "#{d}:/Documents/GitHub", "#{d}:"] }
    rescue StandardError
      []
    end

    def self.find_repo(roots = search_roots)
      roots.map { |r| "#{r}/PluginSketchUp" }.find do |d|
        cfg = File.join(d, '.git', 'config')
        File.file?(cfg) && File.read(cfg, encoding: 'UTF-8').scrub =~ /PluginSketchUp/i
      end
    end

    def self.pick_dir
      d = UI.select_directory(title: 'Chọn thư mục kho plugin (vd. thư mục kho GitHub riêng tư)')
      return unless d
      d = slash(d)
      cfg = File.join(d, '.git', 'config')
      if File.file?(cfg) && File.read(cfg, encoding: 'UTF-8').scrub =~ %r{BoToolSketchUp(\.git)?\s*$}i
        return UI.messagebox('Đây là kho Bộ Tool CÔNG KHAI. Không để plugin của người khác vào đó. Chọn thư mục kho riêng tư.')
      end
      set_pref('khodir64', [d].pack('m0'))
    end

    def self.state
      names = titles
      dir = repo_dir
      here = installed
      tbs = toolbars
      pinned = pins
      stored = dir.empty? ? {} : packages(dir)
      label = lambda { |k| { key: k, name: names[k] || k, lib: !(k !~ LIBRARY) } }
      {
        dir: dir,
        toolbars: (tbs.keys | pinned).sort_by(&:downcase).map do |n|
          { name: n, on: tbs[n] ? tbs[n].visible? : false, pinned: pinned.include?(n), missing: !tbs[n],
            img: tbs[n] ? icon_of(tbs[n]) : '' }
        end,
        here: here.keys.sort_by(&:downcase).map { |k| label.call(k).merge(stored: stored.key?(k)) },
        repo: stored.keys.sort_by(&:downcase).map { |k| label.call(k).merge(have: here.key?(k)) }
      }
    end

    # phần template thanh công cụ (dùng lại mã của MauThanhCongCu)
    def self.mau
      load File.join(PhucBoTool::ROOT, 'tools', 'MauThanhCongCu', 'main.rb') unless defined?(PhucBoTool::MauThanhCongCu)
      PhucBoTool::MauThanhCongCu
    end

    def self.send_state
      extra = mau.state
      PhucBoTool.js("khoState(#{state.merge(mau: extra[:list], mauNote: extra[:note]).to_json})")
      mau.say('')
    end

    # ---------- chép ----------
    def self.copy_tree(src, dst, big)
      if File.directory?(src)
        FileUtils.mkdir_p(dst)
        Dir.children(src).each { |n| copy_tree(File.join(src, n), File.join(dst, n), big) }
      elsif src !~ LIC
        big << File.basename(src) if File.size(src) > 95 * 1024 * 1024
        FileUtils.cp(src, dst)
      end
    end

    # chép từng gói một để bảng kịp hiện tiến độ
    def self.run_copy(keys, done, &one)
      PhucBoTool.js("progStart(#{keys.size})")
      total = keys.size
      errors = []
      step = lambda do |i|
        if i == total
          @busy = false
          PhucBoTool.js("progDone(#{errors.size})")
          done.call(errors)
          send_state
        else
          PhucBoTool.js("progStep(#{i}, #{total}, #{keys[i].to_json})")
          Sketchup.status_text = "Bộ Tool: đang chép #{i + 1}/#{total}: #{keys[i]}"
          PhucBoTool.once(0.15) do
            good = true
            begin
              one.call(keys[i])
            rescue StandardError => e
              good = false
              errors << "#{keys[i]}: #{e.message}"
            end
            PhucBoTool.js("progItem(#{keys[i].to_json}, #{good}, #{i + 1}, #{total})")
            step.call(i + 1)
          end
        end
      end
      @busy = true
      step.call(0)
    end

    def self.report(text, errors)
      text += "\n\nLỗi:\n" + errors.first(8).join("\n") unless errors.empty?
      PhucBoTool.js("showMsg(#{text.lines.first.to_s.strip.to_json}, #{!errors.empty?})")
      UI.messagebox(text)
    end

    def self.pack(keys)
      dir = repo_dir
      return UI.messagebox('Chưa chọn thư mục kho.') if dir.empty? || !File.directory?(dir)
      here = installed
      keys &= here.keys
      return UI.messagebox('Chưa tick plugin nào.') if keys.empty?
      attr = File.join(dir, '.gitattributes')
      File.write(attr, "* -text\n") unless File.exist?(attr) # giữ nguyên file khi qua GitHub
      ignore = File.join(dir, '.gitignore')
      File.write(ignore, "_to_delete/\n") unless File.exist?(ignore) # bản cũ không đẩy lên GitHub
      stamp = Time.now.strftime('%Y%m%d_%H%M%S')
      big = []
      stored = packages(dir)
      done = lambda do |errors|
        t = "Đã gom #{keys.size - errors.size}/#{keys.size} plugin vào #{dir}"
        t += "\nFile quá 95 MB, GitHub sẽ từ chối: #{big.join(', ')}" unless big.empty?
        t += "\nViệc tiếp: mở GitHub Desktop, bấm Commit rồi Push."
        report(t, errors)
      end
      run_copy(keys, done) do |k|
        src, entries = here[k]
        if stored[k]
          old = File.join(dir, '_to_delete', stamp)
          FileUtils.mkdir_p(old)
          stored[k].each { |n| File.rename(File.join(dir, n), File.join(old, n)) }
        end
        entries.each { |n| copy_tree(File.join(src, n), File.join(dir, n), big) }
      end
    end

    def self.install(keys)
      dir = repo_dir
      return UI.messagebox('Chưa chọn thư mục kho.') if dir.empty? || !File.directory?(dir)
      stored = packages(dir)
      keys = (keys & stored.keys) - installed.keys
      return UI.messagebox('Không có plugin mới nào được tick.') if keys.empty?
      list = keys.first(15).join(', ')
      ok = UI.messagebox("Cài #{keys.size} plugin vào máy này?\n#{list}\n\nChỉ cài file do chính bạn gom từ máy mình.", MB_YESNO)
      return unless ok == IDYES
      target = slash(File.dirname(PhucBoTool::ROOT))
      done = lambda do |errors|
        report("Đã cài #{keys.size - errors.size}/#{keys.size} plugin. Tắt rồi mở lại SketchUp để dùng.\n" \
               'Plugin trả phí có thể đòi nhập lại key.', errors)
      end
      run_copy(keys, done) do |k|
        stored[k].each { |n| copy_tree(File.join(dir, n), File.join(target, n), []) }
      end
    end

    # một cửa nhận lệnh từ bảng
    def self.handle(json)
      a = JSON.parse(json.to_s)
      return UI.messagebox('Đang chép, chờ xong đã.') if @busy && a['do'] != 'list'
      case a['do']
      when 'toggle' then toggle(a['name'])
      when 'tpl' then mau.act(a['w'], a['name'].to_s)
      when 'pin'
        set_pin(a['name'], a['on'])
        PhucBoTool.show_bar if a['on']
        PhucBoTool.send_bar
      when 'dir' then pick_dir
      when 'open' then UI.openURL('file:///' + repo_dir) unless repo_dir.empty?
      when 'pack' then return pack(a['keys'].to_a)
      when 'install' then return install(a['keys'].to_a)
      end
      send_state
    rescue StandardError => e
      @busy = false
      UI.messagebox("Lỗi tab Extensions: #{e.message}")
    end
  end
end
