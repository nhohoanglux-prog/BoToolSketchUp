# encoding: UTF-8
# @name: Chạy lệnh mới của Claude
# @group: Tiện ích
# @desc: Danh sách lệnh Claude vừa viết và đã làm (tối đa 6), bấm Chạy là xong, khỏi tải file.
# @version: 1.1.0
# @date: 2026-12-14
# @icon: zap
# @module: PhucBoTool::LenhMoi
require 'fileutils'
require 'json'

module PhucBoTool
  module LenhMoi
    DIR = 'LenhMoi/' unless defined?(DIR)
    MAX = 6 unless defined?(MAX)

    def self.show
      @dlg.close if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Lệnh của Claude', preferences_key: 'PhucLenhMoi',
                                width: 420, height: 480, resizable: true)
      @dlg.set_file(File.join(File.dirname(__FILE__.dup.force_encoding('UTF-8')), 'dialog.html'))
      @dlg.add_action_callback('ready') { |*| load_list }
      @dlg.add_action_callback('run') { |_c, file| fetch(file.to_s) }
      @dlg.show
    end

    def self.load_list
      PhucBoTool.latest_base do |base|
        @base = base
        PhucBoTool.http_get(base + DIR + 'danh_sach.json') { |body| send_list(body) }
      end
    end

    # mới nhất đứng đầu; chỉ hiện MAX lệnh
    def self.parse(body)
      list = JSON.parse(body.to_s.dup.force_encoding('UTF-8').sub("﻿", ''))
      list.select { |i| i['file'].to_s =~ /\A[\w\-]+\.rb\z/ }.first(MAX)
    rescue StandardError
      nil
    end

    def self.send_list(body)
      @list = parse(body)
      rows = (@list || []).map { |i| i.merge('chay' => Sketchup.read_default('PhucLenhMoi', File.basename(i['file'], '.rb'), '')) }
      @dlg.execute_script("render(#{@list ? rows.to_json : 'null'})") if @dlg
    end

    def self.fetch(file)
      item = (@list || []).find { |i| i['file'] == file }
      return unless item && @base
      Sketchup.status_text = "Đang lấy lệnh: #{item['ten']}…"
      PhucBoTool.http_get(@base + DIR + file) { |body| run(file, body) }
    end

    def self.run(file, body)
      Sketchup.status_text = ''
      return UI.messagebox('Không lấy được lệnh. Kiểm tra mạng rồi bấm lại.') unless body
      dir = File.join((ENV['APPDATA'] || Dir.home).to_s.tr('\\', '/').dup.force_encoding('UTF-8'), 'BoToolSketchUp', 'file_da_chay')
      FileUtils.mkdir_p(dir)
      path = File.join(dir, "lenh_#{file}")
      File.binwrite(path, body)
      load path
      Sketchup.write_default('PhucLenhMoi', File.basename(file, '.rb'), Time.now.strftime('%H:%M %d.%m'))
      send_list(JSON.generate(@list))
    rescue StandardError, ScriptError => e
      UI.messagebox("Lệnh bị lỗi: #{e.message}")
    end
  end
end
