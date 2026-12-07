# encoding: UTF-8
# Nút "↩ Hoàn tác" dùng chung cho MỌI bảng của Bộ Tool (không cần sửa từng tool).
# Lý do: khi bảng HtmlDialog đang có focus, Ctrl+Z đi vào bảng chứ không tới SketchUp (suy luận), nên bấm Ctrl+Z
# không hoàn tác được. Nút này gọi thẳng Sketchup.undo. Chỉ gắn vào hộp thoại mở file nằm trong thư mục phuc_botool,
# không đụng hộp thoại của plugin khác.
module PhucBoTool
  module NutHoanTac
    SCRIPT = <<-'JS' unless defined?(SCRIPT)
(function(){
 if(document.getElementById('phucUndoBar')||!document.body||!window.sketchup||!sketchup.phucUndo)return;
 var b=document.createElement('div');b.id='phucUndoBar';
 b.style.cssText='position:fixed;top:3px;right:22px;z-index:99999;display:flex;gap:4px';
 function mk(t,a,tip){var x=document.createElement('button');x.textContent=t;x.title=tip;
  x.style.cssText='width:auto;margin:0;padding:3px 8px;border:1px solid #888;border-radius:4px;background:#fff8e1;color:#222;cursor:pointer;font:12px Segoe UI,sans-serif;display:inline-block';
  x.onclick=function(e){e.stopPropagation();sketchup.phucUndo(a)};return x}
 b.appendChild(mk('\u21A9 Ho\u00E0n t\u00E1c','undo','Ho\u00E0n t\u00E1c b\u01B0\u1EDBc v\u1EEBa l\u00E0m (gi\u1ED1ng Ctrl+Z)'));
 b.appendChild(mk('\u21AA','redo','L\u00E0m l\u1EA1i'));
 document.body.appendChild(b)})();
    JS

    def self.ours?(path)
      path.to_s.tr('\\', '/').downcase.start_with?(PhucBoTool::ROOT.to_s.tr('\\', '/').downcase)
    end

    def self.act(what)
      if what == 'redo'
        Sketchup.send_action('editRedo:')
        Sketchup.status_text = 'Đã làm lại 1 bước.'
      else
        Sketchup.undo
        Sketchup.status_text = 'Đã hoàn tác 1 bước.'
      end
    end

    def self.attach(dlg)
      [0.7, 1.5, 3.0, 6.0].each do |t|
        UI.start_timer(t, false) do
          begin
            dlg.execute_script(SCRIPT) if dlg.visible?
          rescue StandardError
            nil
          end
        end
      end
    end

    module Hook
      def set_file(path, *rest)
        r = super
        if NutHoanTac.ours?(path)
          @phuc_ours = true
          add_action_callback('phucUndo') { |_c, what| NutHoanTac.act(what) }
        end
        r
      end

      def show(*args)
        r = super
        NutHoanTac.attach(self) if @phuc_ours
        r
      end
    end
  end
end
UI::HtmlDialog.prepend(PhucBoTool::NutHoanTac::Hook) unless UI::HtmlDialog.ancestors.include?(PhucBoTool::NutHoanTac::Hook)
