# encoding: UTF-8
# @name: Chạy lệnh mới của Claude
# @group: Tiện ích
# @desc: Bấm là tự lấy script mới nhất Claude vừa viết trên GitHub về chạy, khỏi tải file.
# @version: 1.0.0
# @date: 2026-12-14
# @icon: zap
# @module: PhucBoTool::LenhMoi
require 'fileutils'

module PhucBoTool
  module LenhMoi
    FILE = 'LenhMoi/lenh.rb' unless defined?(FILE)

    def self.show
      Sketchup.status_text = 'Đang lấy lệnh mới…'
      PhucBoTool.latest_base do |base|
        PhucBoTool.http_get(base + FILE) { |body| run(body) }
      end
    end

    # dòng "# LENH: ..." đầu file là tên hiện ra để hỏi trước khi chạy
    def self.run(body)
      Sketchup.status_text = ''
      return UI.messagebox('Không lấy được lệnh. Kiểm tra mạng rồi bấm lại.') unless body
      code = body.dup.force_encoding('UTF-8')
      name = code[/^# LENH: *(.+)$/, 1].to_s.strip
      return UI.messagebox('Chưa có lệnh nào.') if name.empty?
      return unless UI.messagebox("Chạy lệnh này?\n\n#{name}", MB_YESNO) == IDYES
      dir = File.join((ENV['APPDATA'] || Dir.home).to_s.tr('\\', '/').dup.force_encoding('UTF-8'), 'BoToolSketchUp', 'file_da_chay')
      FileUtils.mkdir_p(dir)
      file = File.join(dir, "lenh_#{Time.now.strftime('%Y%m%d_%H%M%S')}.rb")
      File.binwrite(file, code)
      load file
    rescue StandardError, ScriptError => e
      UI.messagebox("Lệnh bị lỗi: #{e.message}")
    end
  end
end
