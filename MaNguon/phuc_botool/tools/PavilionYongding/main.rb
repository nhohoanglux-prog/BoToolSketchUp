# encoding: UTF-8
# @name: Pavilion Yongding
# @group: Mô hình
# @desc: Bộ 16 công cụ làm pavilion Yongding: mái gập, cột, dây cáp, rọ đá, mặt dựng, chiếu nét.
# @version: 1.0.0
# @date: 2026-12-17
# @icon: layers
# @module: PhucBoTool::PavilionYongding
require 'sketchup.rb'
require 'json'

module PhucBoTool
  module PavilionYongding
    DIR = File.dirname(__FILE__.dup.force_encoding('UTF-8')) unless defined?(DIR)
    load File.join(DIR, 'mai.rb')
    load File.join(DIR, 'chieu_net.rb')

    # [nhóm, lệnh, tên nút, gợi ý, icon]
    TOOLS = [
      ['Mái gập', 'rebuild_panels', '1. Dựng lại mái (tấm + dầm)', 'Chọn các tấm mái cũ, tách dầm 80x150, kéo đuôi, chừa khe, vật liệu', 'mai'],
      ['Mái gập', 'update_panels', '1b. Cập nhật mái hàng loạt', 'Đổi thông số, toàn bộ mái do tool tạo cập nhật theo', 'capnhat'],
      ['Mái gập', 'make_gap', '4. Chỉnh khe giữa các tấm', 'Chọn hàng tấm, nới hoặc thu đều hai bên (0 = đóng kín)', 'khe'],
      ['Mái gập', 'wave', '2. Sóng lên/xuống', 'Chọn đối tượng, dời theo đường sóng', 'song'],
      ['Mái gập', 'wave_reset', '2b. Trả sóng về gốc', 'Đưa đối tượng đã chạy Sóng về vị trí cũ', 'songgoc'],
      ['Thanh, cột, dây', 'cut_tool', '3. Cắt thanh nhô', 'Chọn thanh hoặc mở vào component, click mặt phẳng để cắt hay kéo dài', 'cat'],
      ['Thanh, cột, dây', 'foot_tool', '6. Kéo chân cột xuống', 'Chọn cột, click mặt sàn, dầm hoặc đất', 'cot'],
      ['Thanh, cột, dây', 'cable_tool', '7. Dây cáp + chi tiết', 'Chọn nét dây: cáp, mắt nối, tăng đơ, bản mã', 'cap'],
      ['Thanh, cột, dây', 'ring_tool', '8. Vòng nối dây', 'Chọn các dây gặp nhau, click thanh ngang để tạo nhẫn thép', 'vong'],
      ['Vật liệu và vỏ', 'match_tool', '5. Hút vật liệu từ mẫu', 'Chọn đối tượng, click mặt mẫu', 'vatlieu'],
      ['Vật liệu và vỏ', 'gabion', '9. Rọ đá (gabion)', 'Chọn mảng tường: rọ thép và khối 3D (gạch, cuội, sỏi, bánh răng)', 'roda'],
      ['Vật liệu và vỏ', 'wrap_mesh', '11. Bọc lưới thép', 'Chọn khối: lưới thép 6 mặt và khung cạnh', 'boc'],
      ['Vật liệu và vỏ', 'facade', '13. Dán mặt dựng công trình', 'Chọn khối trắng: dán mặt đứng và mái theo cao/thấp tầng', 'matdung'],
      ['Hình và bối cảnh', 'shuffle_comps', '10. Xáo hướng component', 'Chọn bản sao component: xoay, lật ngẫu nhiên', 'xao'],
      ['Hình và bối cảnh', 'sphere_tool', '12. Khối cầu', 'Click tâm, nhập bán kính: cầu hoặc nửa cầu', 'cau'],
      ['Hình và bối cảnh', 'chieu_net', '14. Chiếu nét lên địa hình', 'Chọn nét vẽ phẳng: vẽ lại bám theo địa hình', nil]
    ].freeze unless defined?(TOOLS)

    def self.rows
      TOOLS.map { |g, k, n, d, i| { g: g, k: k, n: n, d: d, i: i ? "icons/#{i}_24.png" : nil } }
    end

    def self.run(key)
      return unless TOOLS.any? { |t| t[1] == key }
      Sketchup.focus if Sketchup.respond_to?(:focus) # để click được ngay trên mô hình
      key == 'chieu_net' ? ChieuNet.run : Mai.send(key)
    rescue StandardError, ScriptError => e
      UI.messagebox("Pavilion Yongding, lệnh #{key} bị lỗi: #{e.message}")
      puts e.backtrace.first(8).join("\n")
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Pavilion Yongding', preferences_key: 'PhucPavilionYongding',
                                width: 340, height: 640, resizable: true, scrollable: true,
                                style: UI::HtmlDialog::STYLE_UTILITY)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') { |*| @dlg.execute_script("render(#{rows.to_json})") }
      @dlg.add_action_callback('run') { |_c, k| run(k.to_s) }
      @dlg.show
    end
  end
end
