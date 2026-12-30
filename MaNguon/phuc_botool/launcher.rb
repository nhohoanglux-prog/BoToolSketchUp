# encoding: UTF-8
# @name: Bộ Tool SketchUp
# @version: 1.55.0
# @date: 2026-12-30 17:37
#
# Bảng tool giống panel Tool Launcher của Photoshop: quét tools/*/main.rb, đọc các dòng @name/@group/@desc/
# @version/@date/@icon/@module ở đầu file, hiện danh sách có tìm kiếm (không dấu) và chia nhóm, bấm là chạy
# (nạp file tool rồi gọi <@module>.show). Nút Cập nhật đọc capnhat.json trên kho GitHub, tải hết rồi mới ghi đè,
# sau đó nạp lại ngay (không cần tắt SketchUp).
require 'json'
require 'fileutils'

module PhucBoTool
  ROOT = __dir__ unless defined?(ROOT)
  load File.join(__dir__, 'mot_lan.rb') # hẹn giờ chạy đúng một lần
  load File.join(__dir__, 'nut_hoan_tac.rb') # nút ↩ Hoàn tác dùng chung cho mọi bảng
  load File.join(__dir__, 'kho_ngoai.rb') # tab Extensions (plugin tải ngoài)
  REPO = 'nhohoanglux-prog/BoToolSketchUp'.freeze unless defined?(REPO)
  PREF = 'PhucBoTool'.freeze unless defined?(PREF)
  @dlg = nil unless defined?(@dlg)
  @bar = nil unless defined?(@bar)
  @auto_done = false unless defined?(@auto_done)
  @reqs = [] unless defined?(@reqs)
  @loaded = {} unless defined?(@loaded)
  @pending = nil unless defined?(@pending)

  # ---------- đọc đầu file ----------
  def self.header(path)
    t = File.read(path, encoding: 'UTF-8')[0, 3000].to_s
    h = {}
    t.scan(/@(\w+):[ \t]*([^\r\n]+)/) { |k, v| h[k] ||= v.strip }
    h
  rescue StandardError
    {}
  end

  def self.version
    header(File.join(ROOT, 'launcher.rb'))['version'].to_s
  end

  def self.date
    header(File.join(ROOT, 'launcher.rb'))['date'].to_s
  end

  # tool hiện trong bảng và menu (template nằm trong tab Extensions nên không liệt kê)
  def self.tools
    all_tools.reject { |h| h['id'] == 'MauThanhCongCu' }
  end

  # mọi tool đang cài, dùng để so phiên bản khi cập nhật
  def self.all_tools
    Dir.glob(File.join(ROOT, 'tools', '*', 'main.rb')).sort.map do |f|
      h = header(f)
      h['id'] = File.basename(File.dirname(f))
      h['file'] = f
      h
    end.select { |h| h['name'] && h['module'] }
  end

  def self.new_ids
    JSON.parse(Sketchup.read_default(PREF, 'new', '[]').to_s)
  rescue StandardError
    []
  end

  def self.set_new_ids(list)
    Sketchup.write_default(PREF, 'new', list.uniq.to_json)
  end

  # ---------- thùng rác tool ----------
  # Xoá = đưa vào thùng rác (chỉ ẩn). Thùng giữ tối đa TRASH_MAX; quá thì tool cũ nhất bị loại hẳn khỏi bộ:
  # thư mục được CHUYỂN vào phuc_botool/_to_delete (người dùng tự xoá), cập nhật không tải lại nữa.
  TRASH_MAX = 30 unless defined?(TRASH_MAX)

  def self.id_list(key)
    Sketchup.read_default(PREF, key, '').to_s.split(',')
  end

  # thứ tự: xoá trước đứng trước
  def self.hidden_ids
    id_list('hidden')
  end

  def self.gone_ids
    id_list('gone')
  end

  def self.set_hidden(id, on)
    list = hidden_ids - [id]
    if on
      list << id
      extra = list.size - TRASH_MAX
      if extra > 0
        old = list.first(extra)
        q = "Thùng rác đã đủ #{TRASH_MAX} tool.\nTool cũ nhất (#{old.join(', ')}) sẽ bị loại hẳn, không còn nút Lấy lại. Tiếp tục?"
        return send_list unless UI.messagebox(q, MB_YESNO) == IDYES
        old.each { |o| list.delete(o) if purge(o) }
      end
    end
    Sketchup.write_default(PREF, 'hidden', list.join(','))
    if on && id == 'TuLuu' && Sketchup.read_default('PhucTuLuu', 'on', false) == true
      UI.messagebox("Đã bỏ vào thùng rác, nhưng Tự lưu VẪN ĐANG BẬT.\nMuốn tắt: lấy tool lại, mở nó và bấm Tắt tự lưu.")
    end
    send_list
  end

  def self.purge(id, time = Time.now)
    dir = File.join(ROOT, 'tools', id)
    if File.directory?(dir)
      bin = File.join(ROOT, '_to_delete')
      FileUtils.mkdir_p(bin)
      File.rename(dir, File.join(bin, "#{id}_#{time.strftime('%Y%m%d_%H%M%S')}"))
    end
    Sketchup.write_default(PREF, 'gone', (gone_ids | [id]).join(','))
    true
  rescue StandardError => e
    UI.messagebox("Chưa chuyển được tool #{id}: #{e.message}")
    false
  end

  # file thuộc tool đã loại hẳn thì không tải lại
  def self.wanted_files(files)
    gone = gone_ids
    files.reject { |f| gone.any? { |id| f.start_with?("phuc_botool/tools/#{id}/") } }
  end

  # ---------- chạy tool ----------
  def self.run(id, from_panel = false)
    t = tools.find { |x| x['id'] == id }
    return UI.messagebox("Không tìm thấy tool #{id}.") unless t
    mt = File.mtime(t['file']).to_f
    if @loaded[id] != mt
      load t['file']
      @loaded[id] = mt
    end
    mod = t['module'].split('::').inject(Object) { |o, n| o.const_get(n) }
    set_new_ids(new_ids - [id])
    send_list
    mod.show
    close_panel_after_run if from_panel && t['keepopen'] != 'true'   # tool có dòng "# @keepopen: true" thì bảng KHÔNG tự đóng (Phúc 10/12)
  rescue StandardError, ScriptError => e
    UI.messagebox("Lỗi khi chạy tool #{id}: #{e.message}")
    puts e.backtrace.first(8).join("\n")
  end

  # ---------- ghim tool + thanh tool nhỏ + tự đóng bảng ----------
  def self.pin_ids
    Sketchup.read_default(PREF, 'pins', '').to_s.split(',').reject(&:empty?)
  end

  def self.set_pin(id, on)
    list = pin_ids - [id]
    list << id if on
    Sketchup.write_default(PREF, 'pins', list.join(','))
    send_list
    send_bar
    sync_pin_toolbar
  end

  # Thanh công cụ THẬT của SketchUp (nằm cùng hàng với thanh gốc): mỗi tool đã ghim là một nút icon.
  # SketchUp không cho bớt nút khi đang chạy: ghim thêm thì nút hiện ngay (thử), bỏ ghim thì nút xám, hết hẳn khi mở lại SketchUp.
  def self.sync_pin_toolbar
    first = @pin_tb.nil?
    @pin_tb ||= UI::Toolbar.new('Tool đã ghim (Bộ Tool)')
    @pin_cmds ||= {}
    added = false
    all = tools
    pin_ids.each do |id|
      next if @pin_cmds[id]
      t = all.find { |x| x['id'] == id }
      next unless t
      cmd = UI::Command.new(t['name']) { run(id, false) }
      svg = File.join(File.dirname(t['file']), 'icon.svg')
      icon = File.exist?(svg) ? svg : File.join(ROOT, 'icon.svg')
      cmd.small_icon = icon
      cmd.large_icon = icon
      cmd.tooltip = t['name']
      cmd.status_bar_text = t['desc'].to_s
      cmd.set_validation_proc { pin_ids.include?(id) && !hidden_ids.include?(id) ? MF_ENABLED : MF_GRAYED }
      @pin_tb.add_item(cmd)
      @pin_cmds[id] = cmd
      added = true
    end
    return unless first || added
    @pin_tb.restore if first
    @pin_tb.show if first ? @pin_tb.get_last_state != TB_HIDDEN : true
  rescue StandardError => e
    puts "Bộ Tool: không dựng được thanh tool đã ghim: #{e.message}"
  end

  def self.autohide?
    Sketchup.read_default(PREF, 'autohide', true) != false
  end

  def self.set_autohide(on)
    Sketchup.write_default(PREF, 'autohide', on ? true : false)
  end

  def self.autoupdate?
    Sketchup.read_default(PREF, 'autoupdate', true) != false
  end

  def self.set_autoupdate(on)
    Sketchup.write_default(PREF, 'autoupdate', on ? true : false)
  end

  # mở SketchUp là tự kiểm tra, có bản mới thì tải và nạp luôn (mỗi lần mở SketchUp chỉ thử 1 lần; lỗi mạng thì im lặng)
  def self.auto_update
    return if @auto_done || !autoupdate?
    @auto_done = true
    check_update(true) { do_update(true) }
  rescue StandardError => e
    puts "Bộ Tool: tự cập nhật lỗi: #{e.message}"
  end

  # chạy tool từ bảng xong thì đóng bảng cho đỡ chật (bật/tắt bằng ô trong bảng); thanh tool nhỏ không bị đóng
  def self.close_panel_after_run
    return unless autohide?
    PhucBoTool.once(0.3) { @dlg.close if @dlg && @dlg.visible? }
  end

  def self.send_bar
    return unless @bar && @bar.visible?
    pins = pin_ids
    list = tools.select { |t| pins.include?(t['id']) && !hidden_ids.include?(t['id']) }.sort_by { |t| pins.index(t['id']) }
    items = list.map { |t| { id: t['id'], name: t['name'], svg: tool_svg(t), icon: t['icon'].to_s } }
    @bar.execute_script("setBar(#{(items + KhoNgoai.bar_items).to_json})")
  end

  def self.show_bar
    if @bar && @bar.visible?
      @bar.bring_to_front
      return
    end
    @bar = UI::HtmlDialog.new(dialog_title: 'Thanh Tool', preferences_key: 'PhucBoToolBar', scrollable: false,
                              resizable: true, width: 64, height: 260, style: UI::HtmlDialog::STYLE_UTILITY)
    @bar.set_file(File.join(ROOT, 'bar.html'))
    @bar.add_action_callback('ready') { |_c, _a| send_bar }
    @bar.add_action_callback('run') do |_c, id|
      s = id.to_s.dup.force_encoding('UTF-8')
      s.start_with?('tb:') ? KhoNgoai.toggle(s[3..-1]) : run(s, false)
    end
    @bar.add_action_callback('panel') { |_c, _a| show }
    @bar.set_on_closed { Sketchup.write_default(PREF, 'baropen', false) }
    Sketchup.write_default(PREF, 'baropen', true)
    @bar.show
  end

  # ---------- tự cập nhật ----------
  def self.http_get(url, &blk)
    req = Sketchup::Http::Request.new(url, Sketchup::Http::GET)
    begin; req.headers = { 'User-Agent' => 'BoToolSketchUp', 'Cache-Control' => 'no-cache' }; rescue StandardError; end
    @reqs << req
    req.start do |r, res|
      @reqs.delete(r)
      code = res ? res.status_code.to_i : 0
      blk.call(code == 200 ? res.body.to_s : nil)
    end
  rescue StandardError
    blk.call(nil)
  end

  # "1.10.0" > "1.9.2"
  def self.newer?(a, b)
    (a.to_s.split('.').map(&:to_i) <=> b.to_s.split('.').map(&:to_i)) == 1
  end

  # Lấy mã commit mới nhất (bản mới hiện ngay); lỗi thì dùng main (có thể trễ ~5 phút)
  def self.latest_base(&blk)
    http_get("https://api.github.com/repos/#{REPO}/commits/main") do |body|
      sha = nil
      begin; sha = JSON.parse(body)['sha'] if body; rescue StandardError; end
      blk.call("https://raw.githubusercontent.com/#{REPO}/#{sha || 'main'}/")
    end
  end

  # so capnhat.json trên kho với máy: trả về danh sách mục có bản mới
  def self.diff(info)
    items = []
    if newer?(info['version'], version)
      items << { 'name' => 'Bảng Bộ Tool', 'version' => info['version'], 'notes' => info['notes'].to_s, 'id' => '' }
    end
    local = {}
    all_tools.each { |t| local[t['id']] = t['version'] }
    gone = gone_ids
    (info['tools'] || []).each do |t|
      next if gone.include?(t['id'])
      next unless local[t['id']].nil? || newer?(t['version'], local[t['id']])
      items << { 'name' => t['name'], 'version' => t['version'], 'notes' => t['notes'].to_s, 'id' => t['id'],
                 'isNew' => local[t['id']].nil? }
    end
    items
  end

  def self.check_update(quiet, &after)
    js('setChecking(true)')
    latest_base do |base|
      http_get(base + 'capnhat.json') do |body|
        js('setChecking(false)')
        info = nil
        begin; info = JSON.parse(body.dup.force_encoding('UTF-8').sub("﻿", '')) if body; rescue StandardError; end
        if !info
          js("showMsg(#{'Không đọc được thông tin cập nhật (mạng lỗi?). Thử lại sau.'.to_json}, true)") unless quiet
        else
          items = diff(info)
          if items.empty?
            @pending = nil
            js('showUpdate(null)')
            js("showMsg(#{"Đang dùng bản mới nhất (Bộ Tool v#{version}).".to_json}, false)") unless quiet
          else
            info['base'] = base
            info['items'] = items
            @pending = info
            js("showUpdate(#{items.to_json})")
            after.call if after
          end
        end
      end
    end
  end

  # tải hết rồi mới ghi đè, xong nạp lại ngay
  def self.do_update(auto = false)
    info = @pending
    return check_update(false) unless info
    files = wanted_files(info['files'] || [])
    return js("showMsg(#{'Danh sách file cập nhật trống.'.to_json}, true)") if files.empty?
    plugins = File.dirname(ROOT)
    got = {}
    js("showMsg(#{"Đang tải #{files.size} file…".to_json}, false)")
    files.each do |f|
      url = info['base'] + 'MaNguon/' + f.split('/').map { |x| x.gsub(' ', '%20') }.join('/')
      http_get(url) do |body|
        got[f] = body
        js("showMsg(#{"Đang tải #{got.size}/#{files.size} file…".to_json}, false)")
        Sketchup.status_text = "Bộ Tool SketchUp: đang tải bản mới #{got.size}/#{files.size} file"
        next unless got.size == files.size
        Sketchup.status_text = ''
        if got.values.any?(&:nil?)
          js("showMsg(#{'Tải không đủ file, chưa đổi gì. Thử lại sau.'.to_json}, true)")
          next
        end
        begin
          files.each do |ff|
            path = File.join(plugins, ff)
            FileUtils.mkdir_p(File.dirname(path))
            File.open(path, 'wb') { |io| io.write(got[ff]) }
          end
        rescue StandardError => e
          js("showMsg(#{"Không ghi được file vào #{plugins}: #{e.message}".to_json}, true)")
          next
        end
        ids = info['items'].map { |i| i['id'] }.reject(&:empty?)
        set_new_ids(new_ids + ids)
        @pending = nil
        @loaded = {} # lần bấm tool sau sẽ nạp code mới
        begin; load File.join(ROOT, 'launcher.rb'); rescue StandardError, ScriptError => e; puts e.message; end
        if @dlg && @dlg.visible? # mở lại bảng để nhận đủ lệnh mới
          @dlg.close
          @dlg = nil
          PhucBoTool.once(0.5) { show }
        end
        names = info['items'].map { |i| "#{i['name']} v#{i['version']}" }.join(', ')
        if auto
          # tự cập nhật: không bật hộp thoại chặn, chỉ ghi thanh trạng thái + dòng báo khi mở bảng
          Sketchup.status_text = "Bộ Tool SketchUp đã tự cập nhật: #{names}"
          Sketchup.write_default(PREF, 'autonote', "Đã tự cập nhật: #{names}")
        else
          Sketchup.status_text = "Đã cập nhật: #{names}" # [Phúc] không bật hộp thông báo
        end
      end
    end
  end

  # ---------- bản cũ cài riêng (Mặt bằng xiên v1.0–1.2) ----------
  def self.disable_old
    old = File.join(File.dirname(ROOT), 'phuc_mat_bang_xien.rb')
    return unless File.exist?(old)
    File.rename(old, old + '.cu')
    UI.messagebox("Đã tắt bản \"Mặt bằng xiên\" cài riêng trước đây, vì tool này giờ nằm trong Bộ Tool SketchUp.\n" \
                  'Tắt mở lại SketchUp một lần cho gọn menu.')
  rescue StandardError
    nil
  end

  # ---------- bảng ----------
  def self.js(code)
    @dlg.execute_script(code) if @dlg && @dlg.visible?
  end

  # icon riêng của tool: tools/<Id>/icon.svg
  def self.tool_svg(t)
    f = File.join(File.dirname(t['file']), 'icon.svg')
    File.file?(f) ? File.read(f, encoding: 'UTF-8') : ''
  end

  def self.send_list
    nid = new_ids
    hidden = hidden_ids
    list = tools.map do |t|
      { id: t['id'], name: t['name'], group: t['group'] || 'Khác', desc: t['desc'].to_s, keywords: t['keywords'].to_s, version: t['version'].to_s,
        date: t['date'].to_s, icon: t['icon'].to_s, svg: tool_svg(t), isNew: nid.include?(t['id']), hidden: hidden.include?(t['id']),
        pinned: pin_ids.include?(t['id']), pinAt: pin_ids.index(t['id']) }
    end
    js("setList(#{{ version: version, date: date, tools: list, autohide: autohide?, autoupdate: autoupdate? }.to_json})")
  end

  def self.show
    if @dlg && @dlg.visible?
      @dlg.bring_to_front
      return
    end
    @dlg = UI::HtmlDialog.new(dialog_title: 'Bộ Tool SketchUp', preferences_key: 'PhucBoToolPanel',
                              scrollable: true, resizable: true, width: 340, height: 600,
                              style: UI::HtmlDialog::STYLE_UTILITY)
    @dlg.set_file(File.join(ROOT, 'launcher.html'))
    @dlg.add_action_callback('ready') do |_c, _a|
      send_list
      note = Sketchup.read_default(PREF, 'autonote', '').to_s
      unless note.empty?
        js("showMsg(#{note.to_json}, false)")
        Sketchup.write_default(PREF, 'autonote', '')
      end
      check_update(true)
    end
    @dlg.add_action_callback('kho') { |_c, a| KhoNgoai.handle(a) }
    @dlg.add_action_callback('autoupd') { |_c, a| set_autoupdate(a.to_s == '1') }
    @dlg.add_action_callback('run') { |_c, id| run(id.to_s, true) }
    @dlg.add_action_callback('pin') { |_c, a| i, on = a.to_s.split('|'); set_pin(i, on == '1') }
    @dlg.add_action_callback('autohide') { |_c, a| set_autohide(a.to_s == '1') }
    @dlg.add_action_callback('bar') { |_c, _a| show_bar }
    @dlg.add_action_callback('hide') { |_c, id| set_hidden(id.to_s, true) }
    @dlg.add_action_callback('unhide') { |_c, id| set_hidden(id.to_s, false) }
    @dlg.add_action_callback('check') { |_c, _a| check_update(false) }
    @dlg.add_action_callback('doupdate') { |_c, _a| do_update }
    @dlg.add_action_callback('openfolder') { |_c, _a| UI.openURL('file:///' + File.join(ROOT, 'tools').tr('\\', '/')) }
    @dlg.show
  end

  # khoá cố định (không dùng __FILE__ vì nạp lại sau cập nhật có thể khác dạng đường dẫn)
  # tool Tự lưu đã bật thì chạy ngay khi mở SketchUp (hoặc sau khi cập nhật)
  def self.giu_tat_thanh
    path = File.join(ROOT, 'tools', 'TatThanhCongCu', 'main.rb')
    return unless Sketchup.read_default('PhucBoTool', 'thanh_giu_tat', false) == true && File.exist?(path)
    load path
    PhucBoTool::TatThanhCongCu.keep_off
  rescue StandardError, ScriptError => e
    puts "Bộ Tool: không tắt được thanh công cụ: #{e.message}"
  end

  def self.giu_mau_thanh
    path = File.join(ROOT, 'tools', 'MauThanhCongCu', 'main.rb')
    return if Sketchup.read_default('PhucBoTool', 'thanh_an', '').to_s.empty? || !File.exist?(path)
    load path
    PhucBoTool::MauThanhCongCu.keep
  rescue StandardError, ScriptError => e
    puts "Bộ Tool: không áp được template thanh công cụ: #{e.message}"
  end

  # plugin hay tự bật thanh lại (mở SketchUp, mở file khác) nên áp lại vài lần
  def self.giu_thanh
    [1, 4, 12, 30].each { |sec| PhucBoTool.once(sec) { giu_tat_thanh; giu_mau_thanh } }
  end

  if defined?(Sketchup::AppObserver) && !defined?(GiuThanh)
    class GiuThanh < Sketchup::AppObserver
      def onNewModel(_model); PhucBoTool.giu_thanh; end
      def onOpenModel(_model); PhucBoTool.giu_thanh; end
    end
    Sketchup.add_observer(GiuThanh.new)
  end

  def self.autostart_mcp
    path = File.join(ROOT, 'tools', 'CauNoiMCP', 'main.rb')
    return unless Sketchup.read_default('PhucCauNoiMCP', 'auto', false) == true && File.exist?(path)
    load path
    PhucBoTool::CauNoiMCP.start
  rescue StandardError, ScriptError => e
    puts "Bộ Tool: không bật được cầu nối Claude: #{e.message}"
  end

  def self.autostart
    path = File.join(ROOT, 'tools', 'TuLuu', 'main.rb')
    return unless Sketchup.read_default('PhucTuLuu', 'on', false) == true && File.exist?(path)
    load path
    PhucBoTool::TuLuu.start
  rescue StandardError, ScriptError => e
    puts "Bộ Tool: không bật được tự lưu: #{e.message}"
  end

  unless file_loaded?('phuc_botool/launcher')
    disable_old
    menu = UI.menu('Extensions').add_submenu('Bộ Tool SketchUp (Phúc)')
    menu.add_item('Mở bảng tool') { show }
    menu.add_item('Thanh Tool (tool đã ghim)') { show_bar }
    menu.add_separator
    tools.each { |t| id = t['id']; menu.add_item(t['name']) { run(id) } }
    cmd = UI::Command.new('Bộ Tool SketchUp') { show }
    icon = File.join(ROOT, 'icon.svg')
    cmd.small_icon = icon
    cmd.large_icon = icon
    cmd.tooltip = 'Bộ Tool SketchUp'
    cmd.status_bar_text = 'Mở bảng Bộ Tool SketchUp: tìm và chạy tool'
    tb = UI::Toolbar.new('Bộ Tool SketchUp')
    tb.add_item(cmd)
    tb.restore
    tb.show if tb.get_last_state != TB_HIDDEN
    file_loaded('phuc_botool/launcher')
  end
  sync_pin_toolbar
  PhucBoTool.once(2) { autostart }
  PhucBoTool.once(3) { autostart_mcp }
  giu_thanh
  PhucBoTool.once(5) { auto_update }
  PhucBoTool.once(2.5) { show_bar if Sketchup.read_default(PREF, 'baropen', false) == true }
end
