# encoding: UTF-8
# @name: Xuất khối chọn ra DAE
# @group: Xuất file
# @desc: Chọn khối rồi bấm: xuất riêng phần đang chọn ra file .dae, không cần chép sang file mới.
# @version: 1.1.1
# @date: 2026-12-07
# @icon: file-output
# @module: PhucBoTool::XuatDAE
require 'tmpdir'

module PhucBoTool
  module XuatDAE
    def self.default_name(model)
      base = model.path.to_s.empty? ? 'Khoi' : File.basename(model.path, '.*')
      "#{base}_chon_#{Time.now.strftime('%Y-%m-%d_%Hh%M')}.dae"
    end

    def self.show
      model = Sketchup.active_model
      if model.selection.empty?
        UI.messagebox('Chưa chọn gì. Chọn khối (group, component hoặc các mặt) rồi bấm lại tool.')
        return
      end
      dir = model.path.to_s.empty? ? File.join(ENV['USERPROFILE'] || Dir.home, 'Desktop') : File.dirname(model.path)
      path = UI.savepanel('Lưu file DAE', dir, default_name(model))
      return unless path
      path += '.dae' unless path.downcase.end_with?('.dae')
      textures = UI.messagebox("Kèm ảnh vật liệu?\nCó: tạo thêm thư mục ảnh cạnh file .dae.\nKhông: chỉ một file .dae, dễ gửi.", MB_YESNO) == IDYES
      Sketchup.status_text = 'Đang xuất DAE, khối nặng có thể mất vài chục giây…'
      return if @busy
      @busy = true
      tid = nil
      # SketchUp có thể gọi lại hàm hẹn giờ khi bên trong có hộp thoại: dừng hẹn giờ ngay + khoá chạy lại
      tid = UI.start_timer(0.1, false) do
        UI.stop_timer(tid)
        begin
          export(model, path, textures)
        ensure
          @busy = false
        end
      end
    end

    # thử lần lượt: đủ tuỳ chọn -> chỉ giữ vùng chọn -> xuất ra thư mục tạm tên không dấu rồi chép về
    # (SUY LUẬN: đường dẫn tiếng Việt có dấu/dài, hoặc tuỳ chọn không hợp phiên bản, làm model.export trả false)
    def self.export(model, path, textures)
      path = path.tr('\\', '/')
      full = { selectionset_only: true, triangulated_faces: true, doublesided_faces: false, edges: true,
               hidden_geometry: false, preserve_instancing: true, texture_maps: textures, author_attribution: false }
      tries = [['đủ tuỳ chọn', full], ['chỉ vùng chọn', { selectionset_only: true, texture_maps: textures }],
               ['chỉ vùng chọn, không ảnh', { selectionset_only: true }]]
      ok = false
      used = nil
      tries.each do |name, opt|
        begin
          ok = model.export(path, opt) && File.exist?(path)
        rescue StandardError
          ok = false
        end
        if ok
          used = name
          break
        end
      end
      unless ok
        tmpdir = File.join(Dir.tmpdir, 'PhucXuatDAE')
        Dir.mkdir(tmpdir) unless File.directory?(tmpdir)
        tmp = File.join(tmpdir, 'khoi.dae').tr('\\', '/')
        begin
          if model.export(tmp, { selectionset_only: true, texture_maps: textures }) && File.exist?(tmp)
            require 'fileutils'
            FileUtils.cp(tmp, path)
            src = File.join(tmpdir, 'khoi')
            FileUtils.cp_r(src, File.join(File.dirname(path), File.basename(path, '.dae'))) if textures && File.directory?(src)
            ok = File.exist?(path)
            used = 'qua thư mục tạm' if ok
          end
        rescue StandardError
          ok = false
        end
      end
      Sketchup.status_text = ''
      unless ok
        return UI.messagebox("SketchUp không xuất được file DAE (đã thử 4 cách).\nĐường dẫn: #{path}\n" \
                             "Thử: chọn lưu ở Desktop với tên không dấu; hoặc chọn ít vật hơn rồi xuất lại.\n" \
                             "Nếu vẫn lỗi, gửi mình ảnh hộp thoại này.")
      end
      size = (File.size(path) / 1024.0).ceil
      r = UI.messagebox("Đã xuất: #{File.basename(path)} (#{size} KB, cách: #{used}).\nMở thư mục chứa file?", MB_YESNO)
      UI.openURL('file:///' + File.dirname(path).tr('\\', '/')) if r == IDYES
    rescue StandardError => e
      Sketchup.status_text = ''
      UI.messagebox("Lỗi khi xuất DAE: #{e.message}")
    end
  end
end
