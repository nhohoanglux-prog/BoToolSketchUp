# encoding: UTF-8
# @name: Dán vào Ruby Console
# @group: Tiện ích
# @desc: Chép đoạn code rồi bấm: tự mở Ruby Console, chạy luôn, chép kết quả lại để dán gửi đi.
# @version: 1.0.0
# @date: 2026-12-13
# @icon: clipboard-list
# @module: PhucBoTool::DanChay
require 'stringio'

module PhucBoTool
  module DanChay
    # code có chữ xoá/đụng file thì hỏi trước khi chạy
    RISK = /erase|delete|remove|clear|unlink|rmdir|rm_|File\.|FileUtils|Dir\.|system|exec|spawn|`|%x/i unless defined?(RISK)

    def self.read_clip
      cmd = ['powershell', '-NoProfile', '-Command',
             '[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-Clipboard -Raw']
      IO.popen(cmd, 'rb', &:read).to_s.force_encoding('UTF-8').scrub.delete("﻿\r")
    end

    def self.write_clip(text)
      IO.popen('clip', 'wb') { |io| io.write("﻿#{text}".encode('UTF-16LE', invalid: :replace, undef: :replace)) }
    end

    def self.run_code(code)
      out = StringIO.new
      old = $stdout
      begin
        $stdout = out
        value = eval(code, TOPLEVEL_BINDING.dup, 'da_chep')
        out.puts "=> #{value.inspect[0, 2000]}" unless value.nil?
      rescue StandardError, ScriptError => e
        out.puts "Lỗi: #{e.class}: #{e.message}"
      ensure
        $stdout = old
      end
      out.string
    end

    def self.show
      code = read_clip.strip.sub(/\A```\w*\n/, '').sub(/\n?```\z/, '').strip
      SKETCHUP_CONSOLE.show
      return Sketchup.status_text = 'Chưa chép đoạn code nào.' if code.empty?
      if code =~ RISK && UI.messagebox("Đoạn này có lệnh xoá hoặc đụng file. Chạy?\n\n#{code[0, 400]}", MB_YESNO) != IDYES
        return
      end
      puts "> #{code}"
      result = run_code(code)
      puts result
      return Sketchup.status_text = 'Đã chạy.' if result.strip.empty?
      write_clip(result)
      Sketchup.status_text = 'Đã chạy, kết quả đã chép sẵn: Ctrl+V để gửi.'
    end
  end
end
