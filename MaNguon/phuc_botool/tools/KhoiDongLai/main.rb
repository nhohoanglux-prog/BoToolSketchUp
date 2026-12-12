# encoding: UTF-8
# @name: Khởi động lại và mở lại file
# @group: Tiện ích
# @desc: Lưu file, tắt SketchUp rồi tự mở lại đúng file đang làm.
# @version: 1.0.0
# @date: 2026-12-13
# @icon: refresh-cw
# @module: PhucBoTool::KhoiDongLai

load File.expand_path('../../mot_lan.rb', __dir__)
require 'tmpdir'

module PhucBoTool
  module KhoiDongLai
    # Lệnh PowerShell chạy ngoài SketchUp: nhớ đường dẫn SketchUp.exe, báo "sẵn sàng",
    # chờ bản đang chạy tắt hẳn rồi mở lại. shortcut: chờ tối đa 120 giây, quá thì thôi.
    def self.script(pid, skp, flag)
      q = lambda { |s| "'" + s.gsub(/['\u2018\u2019]/) { |c| c + c } + "'" }
      ["$exe = (Get-Process -Id #{pid}).Path",
       'if (-not $exe) { exit 1 }',
       "Set-Content -LiteralPath #{q.call(flag)} -Value ok",
       "Wait-Process -Id #{pid} -Timeout 120 -ErrorAction SilentlyContinue",
       "if (Get-Process -Id #{pid} -ErrorAction SilentlyContinue) { exit 1 }",
       "Start-Process -FilePath $exe -ArgumentList ('\"' + #{q.call(skp)} + '\"')"].join("\n")
    end

    def self.win(path)
      path.to_s.dup.force_encoding('UTF-8').tr('/', '\\')
    end

    def self.show
      return if @busy
      model = Sketchup.active_model
      if model.path.to_s.empty?
        return UI.messagebox('File này chưa lưu lần nào. Lưu (Ctrl+S) đặt tên trước, rồi bấm lại.')
      end
      if model.modified?
        return unless UI.messagebox('Lưu file rồi khởi động lại SketchUp?', MB_YESNO) == IDYES
        return UI.messagebox('Không lưu được file nên chưa tắt SketchUp.') unless model.save
      end
      flag = File.join(Dir.tmpdir, "phuc_mo_lai_#{Process.pid}_#{Time.now.to_i}.txt")
      code = script(Process.pid, win(model.path), win(flag))
      b64 = [code.encode('UTF-16LE').force_encoding('BINARY')].pack('m0')
      Process.detach(Process.spawn('powershell.exe', '-NoProfile', '-WindowStyle', 'Hidden', '-EncodedCommand', b64))
      @busy = true
      Sketchup.status_text = 'Bộ Tool: đang chuẩn bị khởi động lại...'
      wait(flag, 40)
    rescue StandardError => e
      @busy = false
      UI.messagebox("Không khởi động lại được: #{e.message}")
    end

    # chỉ tắt SketchUp khi chắc chắn lệnh mở lại đã chạy
    def self.wait(flag, left)
      PhucBoTool.once(0.3) do
        if File.exist?(flag)
          Sketchup.quit
          PhucBoTool.once(5) { @busy = false }
        elsif left > 0
          wait(flag, left - 1)
        else
          @busy = false
          UI.messagebox('Máy không chạy được lệnh mở lại nên SketchUp vẫn để nguyên. File đã lưu.')
        end
      end
    end
  end
end
