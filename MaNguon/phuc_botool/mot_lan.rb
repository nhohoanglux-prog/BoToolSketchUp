# encoding: UTF-8
# Hẹn giờ chạy ĐÚNG MỘT LẦN. UI.start_timer(giây, false) của SketchUp có thể bị gọi lại liên tục khi bên trong
# đang mở UI.messagebox, làm việc chạy lặp và thông báo hiện hàng loạt.
module PhucBoTool
  def self.once(sec, &work)
    done = false
    id = nil
    id = UI.start_timer(sec, false) do
      next if done
      done = true
      UI.stop_timer(id) if id
      work.call
    end
  end
end
