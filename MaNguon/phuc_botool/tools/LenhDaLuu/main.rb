# encoding: UTF-8
# @name: Lệnh đã lưu
# @group: Kết nối
# @desc: Việc Claude đã làm đúng thành nút bấm, chạy lại không tốn token.
# @version: 1.0.0
# @date: 2027-01-01
# @icon: zap
# @module: PhucBoTool::LenhDaLuu
# @keywords: mcp, claude, lenh, nut, ai
require 'sketchup.rb'
require 'json'

module PhucBoTool
  module LenhDaLuu
    def self.esc(s)
      s.to_s.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;').gsub('"', '&quot;')
    end

    def self.page
      rows = CauNoiMCP.commands.map do |n, f|
        "<button onclick=\"sketchup.run('#{n}')\"><b>#{esc(n)}</b><span>#{esc(CauNoiMCP.describe(f))}</span></button>"
      end
      '<!DOCTYPE html><meta charset="utf-8"><style>body{font:13px "Segoe UI",sans-serif;margin:12px;color:#111}' \
      'button{display:block;width:100%;text-align:left;background:#fff;border:1px solid #ddd;border-radius:8px;padding:8px 10px;margin-bottom:6px;cursor:pointer}' \
      'button:hover{border-color:#111}span{display:block;color:#777;font-size:12px}pre{white-space:pre-wrap;background:#f5f5f5;padding:8px;border-radius:8px}</style>' \
      "#{rows.join}<pre id=\"out\">Bấm một lệnh để chạy. Ctrl+Z để lùi.</pre>"
    end

    def self.show
      load File.expand_path('../CauNoiMCP/main.rb', __dir__)
      @dlg.close if @dlg
      @dlg = UI::HtmlDialog.new(dialog_title: 'Lệnh đã lưu', preferences_key: 'PhucLenhDaLuu', width: 360, height: 460)
      @dlg.add_action_callback('run') do |_, name|
        res = CauNoiMCP.saved(name.to_s, {})
        @dlg.execute_script("document.getElementById('out').textContent=#{JSON.generate(res['text'])}")
      end
      @dlg.set_html(page)
      @dlg.show
    end
  end
end
