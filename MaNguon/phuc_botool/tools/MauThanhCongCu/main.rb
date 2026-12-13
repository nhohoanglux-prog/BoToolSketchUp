# encoding: UTF-8
# @name: Template thanh công cụ
# @group: Tiện ích
# @desc: Tick thanh công cụ plugin muốn hiện, lưu thành template, sang máy khác bấm là ra như cũ.
# @version: 1.1.0
# @date: 2026-12-13
# @icon: layout-grid
# @module: PhucBoTool::MauThanhCongCu
require 'json'
require 'fileutils'
load File.expand_path('../../kho_ngoai.rb', __dir__) unless defined?(PhucBoTool::KhoNgoai)

module PhucBoTool
  module MauThanhCongCu
    PREF = 'PhucBoTool' unless defined?(PREF)
    DIR = File.dirname(__FILE__) unless defined?(DIR)

    # shortcut: chỉ thấy thanh do plugin tạo (Ruby), so khớp giữa 2 máy bằng tên thanh.
    def self.bars
      PhucBoTool::KhoNgoai.toolbars
    end

    # trong kho PluginSketchUp (mang theo bằng GitHub Desktop); chưa có kho thì để trong AppData
    def self.folder
      repo = PhucBoTool::KhoNgoai.repo_dir.to_s
      base = repo.empty? ? File.join((ENV['APPDATA'] || Dir.home).to_s.tr('\\', '/').dup.force_encoding('UTF-8'), 'BoToolSketchUp') : repo
      File.join(base, 'mau_thanh_cong_cu')
    end

    def self.clean(name)
      name.to_s.gsub(/[\\\/:*?"<>|\x00-\x1f]/, ' ').strip[0, 60].to_s.strip
    end

    def self.path(name)
      File.join(folder, "#{name}.json")
    end

    def self.read(file)
      data = JSON.parse(File.open(file, 'r:bom|utf-8') { |f| f.read })
      data.is_a?(Hash) && data['hien'].is_a?(Array) ? data : nil
    rescue StandardError
      nil
    end

    def self.templates
      return [] unless File.directory?(folder)
      Dir.children(folder).select { |f| f.downcase.end_with?('.json') }.map do |f|
        f = f.dup.force_encoding('UTF-8')
        data = read(File.join(folder, f))
        data && { name: f[0...-5], n: data['hien'].size }
      end.compact.sort_by { |t| t[:name].downcase }
    end

    def self.shown
      bars.select { |_, t| t.visible? }.keys
    end

    # bản cũ cùng tên được cất vào _to_delete, không xoá
    def self.write(name, hien)
      FileUtils.mkdir_p(folder)
      file = path(name)
      if File.exist?(file)
        old = File.join(folder, '_to_delete')
        FileUtils.mkdir_p(old)
        FileUtils.mv(file, File.join(old, "#{name}_#{Time.now.strftime('%Y%m%d_%H%M%S_%L')}.json"))
      end
      File.open(file, 'w:utf-8') { |f| f.write(JSON.pretty_generate('hien' => hien.sort)) }
    end

    # nhớ thanh đang ẩn để lần mở SketchUp sau tắt lại; chọn tay thì thôi "tắt hết"
    def self.remember
      hidden = bars.reject { |_, t| t.visible? }.keys
      Sketchup.write_default(PREF, 'thanh_an', [hidden.join("\n")].pack('m0'))
      Sketchup.write_default(PREF, 'thanh_giu_tat', false)
    end

    def self.keep
      return if Sketchup.read_default(PREF, 'thanh_giu_tat', false) == true
      names = Sketchup.read_default(PREF, 'thanh_an', '').to_s.unpack1('m').to_s.force_encoding('UTF-8').split("\n")
      bars.each { |n, t| t.hide if names.include?(n) }
    end

    def self.tick(name, on)
      tb = bars[name]
      return unless tb
      on ? tb.show : tb.hide
      remember
    end

    # hiện đúng các thanh trong template, tắt hết thanh còn lại
    def self.use(name)
      data = read(path(name))
      return say("Không đọc được template \"#{name}\".") unless data
      all = bars
      all.each { |n, t| data['hien'].include?(n) ? t.show : t.hide }
      remember
      miss = data['hien'] - all.keys
      say("Đã dùng \"#{name}\"." + (miss.empty? ? '' : " Máy này chưa có: #{miss.join(', ')}."))
    end

    def self.save(name, update = false)
      name = clean(name)
      return say('Gõ tên template trước.') if name.empty?
      return say("Đã có template \"#{name}\". Bấm \"Cập nhật\" ở dòng đó.") if !update && File.exist?(path(name))
      hien = shown
      # template làm ở máy khác: thanh máy này chưa cài thì vẫn giữ trong template
      old = update && read(path(name))
      hien |= (old['hien'] - bars.keys) if old
      write(name, hien)
      say("Đã #{update ? 'cập nhật' : 'lưu'} \"#{name}\" (#{hien.size} thanh).")
    end

    def self.export(name)
      data = read(path(name))
      return unless data
      to = UI.savepanel('Lưu template ra file', '', "#{name}.json")
      return unless to
      to += '.json' unless to.downcase.end_with?('.json')
      File.open(to, 'w:utf-8') { |f| f.write(JSON.pretty_generate(data)) }
      say('Đã xuất file.')
    end

    def self.import
      from = UI.openpanel('Chọn file template', '', 'Template|*.json||')
      return unless from
      from = from.tr('\\', '/').dup.force_encoding('UTF-8')
      data = read(from)
      return say('File này không phải template.') unless data
      name = clean(File.basename(from, '.*'))
      write(name, data['hien'])
      say("Đã nạp \"#{name}\". Bấm \"Dùng\" để áp dụng.")
    end

    def self.sync
      load File.join(DIR, 'dong_bo.rb')
      return say('Đang đồng bộ, chờ chút.') if PhucBoTool::DongBo.busy?
      app = (ENV['APPDATA'] || Dir.home).to_s.tr('\\', '/').dup.force_encoding('UTF-8')
      home = (ENV['USERPROFILE'] || Dir.home).to_s.tr('\\', '/').dup.force_encoding('UTF-8')
      say('Đang đồng bộ GitHub…')
      PhucBoTool::DongBo.sync(PhucBoTool::KhoNgoai.repo_dir.to_s, home, File.join(app, 'BoToolSketchUp', 'mau_thanh_cong_cu')) do |text|
        say(text)
        PhucBoTool::KhoNgoai.send_state
      end
    end

    def self.say(text)
      @note = text
    end

    def self.state
      { bars: bars.map { |n, t| { name: n, on: t.visible? ? true : false } }.sort_by { |b| b[:name].downcase },
        list: templates, folder: folder, note: @note.to_s }
    end

    def self.push
      @dlg.execute_script("render(#{state.to_json})") if @dlg
      @note = ''
    end

    def self.act(what, arg = '', on = false)
      case what
      when 'tick' then tick(arg, on)
      when 'use' then use(arg)
      when 'new' then save(arg)
      when 'update' then save(arg, true)
      when 'export' then export(arg)
      when 'import' then import
      when 'sync' then sync
      end
    rescue StandardError => e
      say("Lỗi: #{e.message}")
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return push
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Template thanh công cụ', preferences_key: 'PhucMauThanh',
                                width: 420, height: 600, resizable: true)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('act') { |_, what, arg, on| act(what, arg.to_s.dup.force_encoding('UTF-8'), on == true); push }
      @dlg.add_action_callback('ready') { push }
      @dlg.show
    end
  end
end
