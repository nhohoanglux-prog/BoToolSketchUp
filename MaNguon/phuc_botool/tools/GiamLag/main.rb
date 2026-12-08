# encoding: UTF-8
# @name: Giảm lag
# @group: Mô hình
# @desc: Bật chế độ dựng nhẹ, ẩn cây người, soi component và ảnh vật liệu nặng. Không xoá gì.
# @version: 1.0.1
# @date: 2026-12-08
# @icon: gauge
# @module: PhucBoTool::GiamLag
require 'json'

load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module GiamLag
    DIR = File.dirname(__FILE__) unless defined?(DIR)
    DICT = 'PhucGiamLag' unless defined?(DICT)
    LIGHT = { 'RenderMode' => 2, 'Texture' => false, 'DrawSilhouettes' => false, 'DrawDepthQue' => false,
              'ExtendLines' => false, 'JitterEdges' => false, 'DrawLineEnds' => false, 'DisplayFog' => false,
              'MaterialTransparency' => false } unless defined?(LIGHT)
    TREE = /(\A|[^a-z])(cay|tree|trees|bush|plant|shrub|nguoi|people|person|human|man|woman|girl|boy)([^a-z]|\z)/ unless defined?(TREE)

    def self.plain(name)
      name.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, '').tr('đĐ', 'dd').downcase
    end

    def self.tree_name?(name)
      !(plain(name) =~ TREE).nil?
    end

    def self.saved(model)
      JSON.parse(model.get_attribute(DICT, 'cu', '{}'))
    rescue JSON::ParserError
      {}
    end

    def self.store(model, data)
      model.set_attribute(DICT, 'cu', data.to_json)
    end

    # ---------- chế độ nhẹ ----------
    def self.light
      model = Sketchup.active_model
      ro = model.rendering_options
      si = model.shadow_info
      page = model.options['PageOptions']
      data = saved(model)
      keys = LIGHT.keys & ro.keys
      data['view'] ||= { 'ro' => keys.map { |k| [k, ro[k]] }.to_h, 'shadow' => si['DisplayShadows'],
                         'transition' => page['ShowTransition'] }
      model.start_operation('Chế độ dựng nhẹ', true)
      keys.each { |k| ro[k] = LIGHT[k] }
      si['DisplayShadows'] = false
      page['ShowTransition'] = false
      store(model, data)
      model.commit_operation
      report('Đã bật chế độ nhẹ: tắt bóng đổ, texture, nét viền dày, sương, trong suốt, hiệu ứng chuyển scene. Bấm sang scene khác mà nặng lại thì bấm nút này lần nữa.')
    end

    def self.tree_defs(model)
      model.definitions.select { |d| !d.image? && !d.group? && (d.behavior.always_face_camera? || tree_name?(d.name)) }
    end

    def self.hide_trees
      model = Sketchup.active_model
      data = saved(model)
      ids = data['hidden'] || []
      model.start_operation('Ẩn cây và người', true)
      names = []
      count = 0
      tree_defs(model).each do |d|
        d.instances.each do |i|
          next if i.hidden? || i.locked?
          i.hidden = true
          ids << i.persistent_id
          count += 1
          names << d.name
        end
      end
      data['hidden'] = ids.uniq
      store(model, data)
      model.commit_operation
      return report('Không thấy cây hay người nào (tool nhận theo tên component hoặc loại luôn quay mặt vào camera). Dùng bảng "Soi thứ nặng" để ẩn tay.') if count == 0
      list = names.uniq
      report("Đã ẩn #{count} bản cây/người (#{list.first(6).join(', ')}#{list.size > 6 ? '…' : ''}).")
    end

    def self.restore
      model = Sketchup.active_model
      data = saved(model)
      return report('Chưa có gì để trả lại.') if data.empty?
      model.start_operation('Trả như cũ', true)
      if (v = data['view'])
        ro = model.rendering_options
        v['ro'].each { |k, val| ro[k] = val }
        model.shadow_info['DisplayShadows'] = v['shadow']
        model.options['PageOptions']['ShowTransition'] = v['transition']
      end
      Array(data['hidden']).each do |id|
        e = model.find_entity_by_persistent_id(id)
        e.hidden = false if e && !e.deleted?
      end
      model.delete_attribute(DICT, 'cu')
      model.commit_operation
      report('Đã trả hiển thị và những thứ tool đã ẩn về như cũ.')
    end

    # ---------- soi thứ nặng ----------
    # số mặt của một definition, tính cả component con (memo để không đếm lại)
    def self.faces_of(d, memo)
      return memo[d] if memo.key?(d)
      memo[d] = 0
      total = 0
      d.entities.each do |e|
        if e.is_a?(Sketchup::Face)
          total += 1
        elsif e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
          total += faces_of(e.definition, memo)
        end
      end
      memo[d] = total
    end

    def self.scan
      return if @busy
      @busy = true
      report('Đang soi mô hình, mô hình lớn có thể mất vài chục giây…')
      PhucBoTool.once(0.1) do
        begin
          model = Sketchup.active_model
          memo = {}
          rows = model.definitions.reject { |d| d.group? || d.image? }.map do |d|
            n = d.count_used_instances
            f = faces_of(d, memo)
            { name: d.name, n: n, f: f, total: n * f }
          end
          rows = rows.select { |r| r[:total] > 0 }.sort_by { |r| -r[:total] }.first(12)
          tex = model.materials.select(&:texture).map { |m| [m.display_name, m.texture.image_width, m.texture.image_height] }
          big = tex.select { |_, w, h| [w, h].max > 2048 }.sort_by { |_, w, h| -w * h }.first(8)
          @dlg.execute_script("table(#{rows.to_json}, #{big.to_json})") if @dlg && @dlg.visible?
          report('Xong. Bấm "Chọn" để biết vật nào, "Ẩn" để tạm ẩn (nút Trả như cũ sẽ hiện lại).')
        rescue StandardError => e
          report("Lỗi khi soi: #{e.message}")
        ensure
          @busy = false
        end
      end
    end

    def self.pick(name)
      model = Sketchup.active_model
      d = model.definitions[name]
      return report('Không tìm thấy component.') unless d
      here = d.instances.select { |i| i.parent == model.active_entities.parent }
      return report("\"#{name}\" nằm bên trong group hoặc component khác; xem trong bảng Outliner.") if here.empty?
      model.selection.clear
      model.selection.add(here)
      model.active_view.zoom(here)
      report("Đã chọn #{here.size} bản của \"#{name}\".")
    end

    def self.hide_def(name)
      model = Sketchup.active_model
      d = model.definitions[name]
      return report('Không tìm thấy component.') unless d
      data = saved(model)
      ids = data['hidden'] || []
      model.start_operation('Ẩn component nặng', true)
      count = 0
      d.instances.each do |i|
        next if i.hidden? || i.locked?
        i.hidden = true
        ids << i.persistent_id
        count += 1
      end
      data['hidden'] = ids.uniq
      store(model, data)
      model.commit_operation
      report("Đã ẩn #{count} bản của \"#{name}\".")
    end

    def self.report(text)
      @dlg.execute_script("show(#{text.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = text
      text
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @busy = false
      @dlg = UI::HtmlDialog.new(dialog_title: 'Giảm lag', preferences_key: 'PhucGiamLag',
                                resizable: true, width: 420, height: 600)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      { 'light' => :light, 'trees' => :hide_trees, 'restore' => :restore, 'scan' => :scan,
        'pick' => :pick, 'hide' => :hide_def }.each do |name, m|
        @dlg.add_action_callback(name) do |_c, *args|
          begin
            m == :pick || m == :hide_def ? send(m, args[0].to_s) : send(m)
          rescue StandardError => e
            report("Lỗi: #{e.message}")
          end
        end
      end
      @dlg.show
    end
  end
end
