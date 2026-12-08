# encoding: UTF-8
# @name: Khôi phục vật liệu từ báo cáo
# @group: Kiểm tra
# @desc: Lấy file báo cáo của bản gốc (tool Báo cáo vật liệu), trả lại vật liệu cũ cho các mặt đang bị đổ nhầm một vật liệu. Tự lưu bản dự phòng trước, hỏi xác nhận trước khi chạy.
# @version: 1.1.1
# @date: 2026-12-08
# @icon: refresh-cw
# @module: PhucBoTool::KhoiPhucVatLieu
require 'json'

load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module KhoiPhucVatLieu
    def self.def_name(d)
      d.name.to_s.empty? ? "(group #{d.persistent_id})" : d.name.to_s
    end

    def self.mname(m)
      m ? m.name.to_s : '(mặc định)'
    end

    # chữ ký hình dạng của một nhóm: dãy diện tích các mặt theo thứ tự (làm tròn 2 số lẻ)
    def self.sig(areas)
      areas.map { |a| format('%.2f', a) }.join(',')
    end

    # từ báo cáo bản gốc: chữ ký => [[mặt trước, mặt sau], ...]; chữ ký mơ hồ (cùng hình, khác vật liệu) bị bỏ
    def self.index(data)
      by = {}
      data['faces'].each { |f| (by[f[1]] ||= []) << f }
      idx = {}
      amb = {}
      by.each do |_n, fs|
        s = sig(fs.map { |f| f[4] })
        mats = fs.map { |f| [f[2], f[3]] }
        if idx.key?(s) && idx[s] != mats
          amb[s] = true
        else
          idx[s] = mats
        end
      end
      amb.each_key { |s| idx.delete(s) }
      idx
    end

    # kế hoạch khôi phục: [[face, tên mặt trước hoặc nil, tên mặt sau hoặc nil]], thống kê
    def self.plan(model, idx, wrong)
      jobs = []
      stat = { groups: 0, nomatch: 0, missing_mat: Hash.new(0) }
      each_group(model) do |_name, faces|
        bad = faces.select { |f| mname(f.material) == wrong || mname(f.back_material) == wrong }
        next if bad.empty?
        src = idx[sig(faces.map { |f| f.area })]
        if src.nil?
          stat[:nomatch] += bad.size
          next
        end
        stat[:groups] += 1
        faces.each_with_index do |f, i|
          fr = mname(f.material) == wrong ? src[i][0] : nil
          bk = mname(f.back_material) == wrong ? src[i][1] : nil
          fr = nil if fr == wrong
          bk = nil if bk == wrong
          next unless fr || bk
          [fr, bk].compact.each do |n|
            stat[:missing_mat][n] += 1 if n != '(mặc định)' && model.materials[n].nil?
          end
          jobs << [f, fr, bk]
        end
      end
      [jobs, stat]
    end

    def self.each_group(model)
      yield '(MÔ HÌNH GỐC)', model.entities.grep(Sketchup::Face)
      model.definitions.each do |d|
        next if d.image?
        faces = d.entities.grep(Sketchup::Face)
        yield def_name(d), faces unless faces.empty?
      end
    end

    def self.backup(model)
      dir = model.path.sub(/\.skp\z/i, '') + '_TruocKhiKhoiPhuc'
      Dir.mkdir(dir) unless File.directory?(dir)
      file = File.join(dir, 'TruocKhiKhoiPhuc.skp')
      Sketchup.status_text = 'Đang lưu bản dự phòng trước khi khôi phục…'
      model.save_copy(file) ? file : nil
    rescue StandardError
      nil
    end

    def self.show
      model = Sketchup.active_model
      return UI.messagebox('File chưa lưu lần nào. Hãy Save As trước rồi chạy lại (cần để lưu bản dự phòng).') if model.path.to_s.empty?
      return UI.messagebox('Đang chạy, đợi xong đã.') if @busy
      dir = File.dirname(model.path)
      file = UI.openpanel('Chọn file báo cáo của bản gốc (…_BaoCao_goc.json)', dir, 'JSON|*.json||')
      return unless file
      data = JSON.parse(File.read(file, encoding: 'UTF-8'))
      return UI.messagebox('File này không phải báo cáo vật liệu.') unless data['faces'].is_a?(Array)
      r = UI.inputbox(['Chỉ sửa các mặt đang dùng vật liệu (tên chính xác):'], ["Color_0002 '1"], 'Khôi phục vật liệu')
      return unless r
      wrong = r[0].to_s
      rep_total = data['faces'].size
      rep_wrong = data['faces'].count { |f| f[2] == wrong }
      if rep_total > 0 && rep_wrong * 5 > rep_total
        return UI.messagebox("Báo cáo bạn chọn (#{File.basename(file)}) có #{rep_wrong}/#{rep_total} mặt dùng \"#{wrong}\".\n" \
                             "Đây có vẻ là báo cáo của BẢN LỖI, không phải bản gốc.\n" \
                             "Hãy chọn file báo cáo của bản gốc (ngày 2026.12.01, tên có chữ \"g_c\").")
      end
      idx = index(data)
      jobs, st = plan(model, idx, wrong)
      cur_wrong = 0
      cur_groups = 0
      each_group(model) do |_n, fs|
        w = fs.count { |f| mname(f.material) == wrong || mname(f.back_material) == wrong }
        cur_wrong += w
        cur_groups += 1 if w > 0
      end
      info = "Báo cáo gốc: #{File.basename(file)}, #{rep_total} mặt, #{idx.size} kiểu nhóm dùng được.\n" \
             "Mô hình đang mở: #{cur_wrong} mặt dùng \"#{wrong}\" trong #{cur_groups} nhóm.\n"
      miss = st[:missing_mat].keys
      txt = info + "Sẽ khôi phục #{jobs.size} mặt trong #{st[:groups]} nhóm về vật liệu trong bản gốc.\n" \
            "#{st[:nomatch]} mặt đang dùng \"#{wrong}\" nhưng nhóm đã đổi hình so với bản gốc nên GIỮ NGUYÊN.\n"
      txt += "Thiếu #{miss.size} vật liệu trong mô hình (các mặt đó sẽ để mặc định): #{miss.first(6).join(', ')}\n" unless miss.empty?
      txt += "\nTool tự lưu bản dự phòng rồi mới làm. Tiếp tục?"
      if jobs.empty?
        UI.messagebox(info + "Không có mặt nào để khôi phục.\n" \
                      "#{st[:nomatch]} mặt đang dùng \"#{wrong}\" không có nhóm cùng hình dạng trong báo cáo gốc.\n" \
                      "Nếu số mặt trên là 0: tên vật liệu nhầm không đúng, hoặc mô hình này đã được sửa vật liệu.\n" \
                      "Hãy gửi mình ảnh hộp thoại này.")
        return
      end
      return unless UI.messagebox(txt, MB_YESNO) == IDYES
      bk = backup(model)
      return unless bk || UI.messagebox('Không lưu được bản dự phòng. Vẫn làm tiếp? (khuyên KHÔNG)', MB_YESNO) == IDYES
      @busy = true
      model.start_operation('Khôi phục vật liệu', true)
      @op_open = true
      step(model, jobs, 0, st, bk)
    end

    def self.step(model, jobs, from, st, bk)
      jobs[from, 3000].to_a.each do |f, fr, bkn|
        next if f.deleted?
        f.material = (fr == '(mặc định)' ? nil : model.materials[fr]) if fr
        f.back_material = (bkn == '(mặc định)' ? nil : model.materials[bkn]) if bkn
      end
      done = [from + 3000, jobs.size].min
      Sketchup.status_text = "Đang khôi phục vật liệu #{done}/#{jobs.size} mặt…"
      if done < jobs.size
        PhucBoTool.once(0.05) { safe(model) { step(model, jobs, done, st, bk) } }
      else
        model.commit_operation
        @op_open = false
        @busy = false
        UI.messagebox("Đã khôi phục #{jobs.size} mặt.\n#{st[:nomatch]} mặt giữ nguyên (nhóm đã đổi hình).\n" \
                      "#{bk ? "Bản dự phòng: #{bk}" : 'Không có bản dự phòng.'}\nKiểm tra mô hình rồi mới Lưu.")
      end
    end

    def self.safe(model)
      yield
    rescue StandardError => e
      model.abort_operation if @op_open
      @op_open = false
      @busy = false
      UI.messagebox("Lỗi: #{e.message}\nĐã hủy, mô hình trở về như trước khi khôi phục.")
    end
  end
end
