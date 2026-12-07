# encoding: UTF-8
# @name: Báo cáo vật liệu (chỉ đọc)
# @group: Kiểm tra
# @desc: Xuất bảng ghi mỗi vật liệu đang dùng cho bao nhiêu mặt, từng tấm; chỉ đọc, không sửa mô hình. Để so bản gốc với bản lỗi.
# @version: 1.0.0
# @date: 2026-12-07
# @icon: clipboard-list
# @module: PhucBoTool::BaoCaoVatLieu
require 'json'

module PhucBoTool
  module BaoCaoVatLieu
    def self.mat_name(m)
      m ? m.name.to_s : '(mặc định)'
    end

    def self.def_name(d)
      d.name.to_s.empty? ? "(group #{d.persistent_id})" : d.name.to_s
    end

    def self.show
      model = Sketchup.active_model
      if model.path.to_s.empty?
        UI.messagebox('File chưa lưu lần nào. Hãy Save As trước rồi chạy lại (báo cáo nằm cạnh file).')
        return
      end
      r = UI.inputbox(['Nhãn cho bản này (ví dụ: goc hoặc loi)'], ['goc'], 'Báo cáo vật liệu')
      return unless r
      label = r[0].to_s.strip.gsub(/[^0-9A-Za-z_-]/, '_')
      label = 'ban' if label.empty?
      faces = []   # [id mặt, tên definition, vật liệu mặt trước, mặt sau, diện tích in²]
      insts = []   # [id, tên definition, vật liệu của group/component, tên đặt]
      stat = {}
      walk = lambda do |ents, dname|
        s = (stat[dname] ||= { inst: 0, faces: 0, front: Hash.new(0) })
        ents.each do |e|
          next unless e.is_a?(Sketchup::Face)
          f = mat_name(e.material)
          faces << [e.persistent_id, dname, f, mat_name(e.back_material), e.area.round(2)]
          s[:faces] += 1
          s[:front][f] += 1
        end
      end
      walk.call(model.entities, '(MÔ HÌNH GỐC)')
      model.definitions.each do |d|
        next if d.image?
        n = def_name(d)
        walk.call(d.entities, n)
        stat[n][:inst] = d.instances.size
        d.entities.each do |e|
          next unless e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          insts << [e.persistent_id, e.definition.name.to_s, mat_name(e.material), e.name.to_s]
        end
      end
      model.entities.each do |e|
        next unless e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
        insts << [e.persistent_id, e.definition.name.to_s, mat_name(e.material), e.name.to_s]
      end
      base = model.path.sub(/\.skp\z/i, '') + "_BaoCao_#{label}"
      total = Hash.new(0)
      faces.each { |f| total[f[2]] += 1 }
      lines = ["BÁO CÁO VẬT LIỆU - nhãn: #{label} - file: #{File.basename(model.path)}",
               "Tổng số mặt: #{faces.size}; số definition: #{stat.size}; số group/component: #{insts.size}", '',
               '=== TỔNG THEO VẬT LIỆU (mặt trước) ===']
      total.sort_by { |_, v| -v }.each { |k, v| lines << format('%8d  %s', v, k) }
      lines << '' << '=== TỪNG DEFINITION (tên | số bản sao | số mặt | vật liệu mặt trước: số mặt) ==='
      stat.sort_by { |_, v| -v[:faces] }.each do |k, v|
        next unless v[:faces] > 0
        mats = v[:front].sort_by { |_, c| -c }.map { |m, c| "#{m}:#{c}" }.join(', ')
        lines << "#{k} | x#{v[:inst]} | #{v[:faces]} mặt | #{mats}"
      end
      lines << '' << '=== VẬT LIỆU GÁN Ở CẤP GROUP/COMPONENT (tên definition | vật liệu | tên đặt) ==='
      insts.reject { |i| i[2] == '(mặc định)' }.first(400).each { |i| lines << i[1..3].join(' | ') }
      File.write(base + '.txt', lines.join("\r\n"), encoding: 'UTF-8')
      File.write(base + '.json', JSON.generate(file: File.basename(model.path), label: label, faces: faces, insts: insts), encoding: 'UTF-8')
      UI.messagebox("Xong (không sửa gì trong mô hình).\nĐã ghi cạnh file:\n#{File.basename(base)}.txt\n#{File.basename(base)}.json")
    end
  end
end
