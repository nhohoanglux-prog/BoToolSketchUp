# encoding: UTF-8
# @name: Tự lưu 5 phút
# @group: Mô hình
# @desc: Cứ vài phút tự lưu một bản sao có ngày giờ, không đè lên file đang làm.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: save
# @module: PhucBoTool::TuLuu
require 'json'
require 'fileutils'

module PhucBoTool
  module TuLuu
    DIR = File.dirname(__FILE__) unless defined?(DIR)
    PREF_TL = 'PhucTuLuu' unless defined?(PREF_TL)

    def self.on?
      Sketchup.read_default(PREF_TL, 'on', false) == true
    end

    def self.minutes
      [Sketchup.read_default(PREF_TL, 'minutes', 5).to_i, 1].max
    end

    def self.overwrite?
      Sketchup.read_default(PREF_TL, 'overwrite', false) == true
    end

    # có thay đổi kể từ lần tự lưu trước không (để khỏi chép trùng)
    class Watcher < Sketchup::ModelObserver
      def onTransactionCommit(_m); TuLuu.mark; end
      def onTransactionUndo(_m); TuLuu.mark; end
      def onTransactionRedo(_m); TuLuu.mark; end
    end

    def self.mark
      @dirty = true
    end

    def self.watch(model)
      return if @watched == model
      @watched = model
      @watcher ||= Watcher.new
      model.add_observer(@watcher)
      @dirty = true
    end

    # khởi động lại đồng hồ (gọi nhiều lần vẫn chỉ có một đồng hồ)
    def self.start
      stop
      return unless on?
      watch(Sketchup.active_model)
      @timer = UI.start_timer(minutes * 60, true) { tick }
    end

    def self.stop
      UI.stop_timer(@timer) if @timer
      @timer = nil
    end

    def self.backup_dir(path)
      File.join(File.dirname(path), "#{File.basename(path, '.*')}_TuLuu")
    end

    def self.backup_path(path, time)
      File.join(backup_dir(path), "#{File.basename(path, '.*')}_#{time.strftime('%Y-%m-%d_%Hh%Mm%S')}.skp")
    end

    def self.tick(force = false)
      return if @busy
      @busy = true
      model = Sketchup.active_model
      watch(model)
      path = model.path.to_s
      return report('Chưa tự lưu được: file này chưa lưu lần nào. Bấm Ctrl+S đặt tên trước.') if path.empty?
      return report('Không có gì mới từ lần lưu trước.') unless force || (model.modified? && @dirty)
      began = Time.now
      if overwrite?
        ok = model.save
        where = File.basename(path)
      else
        FileUtils.mkdir_p(backup_dir(path))
        target = backup_path(path, began)
        ok = model.save_copy(target)
        where = File.basename(target)
      end
      return report('LƯU KHÔNG THÀNH CÔNG, hãy bấm Ctrl+S và kiểm tra ổ đĩa.') unless ok
      @dirty = false
      report("Đã lưu #{where} lúc #{began.strftime('%H:%M')} (mất #{(Time.now - began).round(1)} giây).")
    rescue StandardError => e
      report("Lỗi khi tự lưu: #{e.message}")
    ensure
      @busy = false
    end

    def self.copies
      path = Sketchup.active_model.path.to_s
      return [0, 0] if path.empty? || !File.directory?(backup_dir(path))
      files = Dir.entries(backup_dir(path)).select { |f| f.downcase.end_with?('.skp') }
      [files.size, (files.inject(0) { |s, f| s + File.size(File.join(backup_dir(path), f)) } / 1_048_576.0).round]
    end

    def self.report(text)
      @last = text
      Sketchup.status_text = "Tự lưu: #{text}"
      push
      text
    end

    def self.push
      return unless @dlg && @dlg.visible?
      n, mb = copies
      state = { on: on?, minutes: minutes, overwrite: overwrite?, n: n, mb: mb, last: @last.to_s }
      @dlg.execute_script("state(#{state.to_json})")
    end

    def self.set(p)
      Sketchup.write_default(PREF_TL, 'on', p['on'] == true)
      Sketchup.write_default(PREF_TL, 'minutes', [p['minutes'].to_i, 1].max)
      Sketchup.write_default(PREF_TL, 'overwrite', p['overwrite'] == true)
      start
      report(on? ? "Đã BẬT, cứ #{minutes} phút lưu một lần. Lần mở SketchUp sau vẫn tự chạy." : 'Đã TẮT tự lưu.')
    end

    def self.open_dir
      path = Sketchup.active_model.path.to_s
      return report('Chưa có bản sao nào.') if path.empty? || !File.directory?(backup_dir(path))
      UI.openURL("file:///#{backup_dir(path)}")
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @busy = false
      @dlg = UI::HtmlDialog.new(dialog_title: 'Tự lưu', preferences_key: 'PhucTuLuuDlg',
                                resizable: true, width: 380, height: 440)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |_c, _a| push }
      @dlg.add_action_callback('set') { |_c, json| set(JSON.parse(json)) }
      @dlg.add_action_callback('now') { |_c, _a| tick(true) }
      @dlg.add_action_callback('dir') { |_c, _a| open_dir }
      @dlg.show
    end
  end
end
