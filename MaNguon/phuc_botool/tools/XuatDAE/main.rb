# encoding: UTF-8
# @name: Xuất khối chọn ra DAE
# @group: Xuất file
# @desc: Chọn khối rồi bấm: xuất riêng phần đang chọn ra file .dae, không cần chép sang file mới.
# @version: 1.0.0
# @date: 2026-12-05
# @icon: file-output
# @module: PhucBoTool::XuatDAE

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
      UI.start_timer(0.1, false) { export(model, path, textures) }
    end

    def self.export(model, path, textures)
      ok = model.export(path, { selectionset_only: true, triangulated_faces: true, doublesided_faces: false,
                                edges: true, hidden_geometry: false, preserve_instancing: true,
                                texture_maps: textures, author_attribution: false })
      Sketchup.status_text = ''
      return UI.messagebox('SketchUp không xuất được file DAE.') unless ok && File.exist?(path)
      size = (File.size(path) / 1024.0).ceil
      r = UI.messagebox("Đã xuất: #{File.basename(path)} (#{size} KB).\nMở thư mục chứa file?", MB_YESNO)
      UI.openURL('file:///' + File.dirname(path).tr('\\', '/')) if r == IDYES
    rescue StandardError => e
      Sketchup.status_text = ''
      UI.messagebox("Lỗi khi xuất DAE: #{e.message}")
    end
  end
end
