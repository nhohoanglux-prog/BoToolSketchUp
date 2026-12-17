# encoding: UTF-8
# Vá trên "He chong chu A" đã dựng, không dựng lại:
# 1) thay bao tự vẽ bằng bao trong file Sand bags set (.skp); 2) bấm vào khung nào thì ẩn chống chỗ đó.
# Chỉ ẩn, không xoá. shortcut: bao thuộc khung gần nhất theo mặt bằng.
module PhucBoChong
  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.frame?(e)
    group?(e) && e.name.to_s =~ /\AChong \d+\z/
  end

  def self.he_chong(ents, out = [])
    ents.each do |e|
      next unless group?(e) && !e.hidden?
      e.name.to_s == 'He chong chu A' ? out << e : he_chong(e.definition.entities, out)
    end
    out
  end

  # bao = bao mẫu, hoặc khối tự vẽ nhiều hơn 6 mặt (thanh gỗ chỉ có 6 mặt)
  def self.bag?(e)
    return false unless group?(e) && !e.hidden? && !frame?(e)
    e.definition.name.start_with?('Component_35') || e.definition.entities.grep(Sketchup::Face).size > 10
  end

  def self.fake_bag?(e)
    bag?(e) && !e.definition.name.start_with?('Component_35')
  end

  # tự tìm file bao cát mới nhất trong Downloads
  def self.sack_file(home = ENV['USERPROFILE'] || Dir.home)
    dir = File.join(home.tr('\\', '/'), 'Downloads')
    return unless File.directory?(dir)
    found = Dir.children(dir).select { |n| n =~ /sand.?bags?.*\.skp\z/i }.map { |n| File.join(dir, n) }
    found.max_by { |f| File.mtime(f) }
  end

  # bao nằm thấp nhất trong số bao thật (Component_35, vật liệu zparty40) đang có trong mô hình
  def self.flat_sack(model)
    model.definitions.to_a.select { |d| d.name.start_with?('Component_35') }.flat_map(&:instances)
         .select { |i| i.material && i.material.name.start_with?('zparty40') }.min_by { |i| i.bounds.depth }
  end

  def self.swap_bags(model)
    hosts = he_chong(model.entities).map(&:definition).uniq
    old_bags = hosts.flat_map { |d| d.entities.to_a.select { |e| fake_bag?(e) } }
    return if old_bags.empty?
    model.start_operation('Thay bao cát', true)
    src = flat_sack(model)
    unless src
      path = sack_file || UI.openpanel('Chọn file bao cát Sand bags set (.skp)', '', 'SketchUp|*.skp||')
      unless path
        model.abort_operation
        return UI.messagebox('Chưa chọn file bao cát nên còn bao tự vẽ. Chạy lại file này rồi chọn file .skp.')
      end
      begin
        model.definitions.load(path.tr('\\', '/'), allow_newer: true)
      rescue StandardError => err
        model.abort_operation
        return UI.messagebox("Không nạp được file bao cát:\n#{err.message}")
      end
      src = flat_sack(model)
      unless src
        model.abort_operation
        return UI.messagebox("File #{File.basename(path)} không có bao Component_35 (vật liệu zparty40).\nChụp thông báo này gửi Claude.")
      end
    end
    up = Geom::Vector3d.new(0, 0, 1)
    rnd = Random.new(7)
    bb0 = src.bounds
    c = bb0.center
    count = 0
    hosts.each do |d|
      d.entities.to_a.each do |old|
        next unless fake_bag?(old)
        bb = old.bounds
        k = [bb.width, bb.height].max / 0.6 / [bb0.width, bb0.height].max.to_f
        t = Geom::Transformation.translation([bb.center.x, bb.center.y, bb.min.z]) *
            Geom::Transformation.rotation([0, 0, 0], up, rnd.rand(0.0..Math::PI * 2)) *
            Geom::Transformation.scaling(k) *
            Geom::Transformation.translation([-c.x, -c.y, -bb0.min.z]) *
            src.transformation
        one = d.entities.add_instance(src.definition, t)
        one.material = src.material
        old.hidden = true
        count += 1
      end
    end
    model.commit_operation
    UI.messagebox("Đã thay #{count} bao bằng bao cát của bạn.")
  end

  def self.plan_dist(a, b)
    Math.hypot(a.x - b.x, a.y - b.y)
  end

  # ẩn khung, bao của khung đó và thanh nối gác vào nó
  def self.hide_frame(ents, frame)
    frames = ents.to_a.select { |e| frame?(e) && !e.hidden? }
    fb = frame.bounds
    grow = [fb.width, fb.height].min
    ents.to_a.each do |e|
      next if !group?(e) || e.hidden? || frame?(e)
      if bag?(e)
        near = frames.min_by { |f| plan_dist(f.bounds.center, e.bounds.center) }
        e.hidden = true if near == frame
      else
        pts = e.definition.entities.grep(Sketchup::Face).flat_map(&:vertices).map { |v| v.position.transform(e.transformation) }
        ends = pts.combination(2).max_by { |a, b| a.distance(b) }
        touch = ends && ends.any? do |p|
          p.x >= fb.min.x - grow && p.x <= fb.max.x + grow && p.y >= fb.min.y - grow && p.y <= fb.max.y + grow
        end
        e.hidden = true if touch
      end
    end
    frame.hidden = true
  end

  class Picker
    def activate
      Sketchup.status_text = 'Bấm vào khung chống cần bỏ. Phím cách hoặc Esc để xong. Ctrl+Z để lấy lại.'
    end

    def resume(_view)
      activate
    end

    def onCancel(_reason, _view)
      Sketchup.active_model.select_tool(nil)
    end

    def onLButtonDown(_flags, x, y, view)
      ph = view.pick_helper
      ph.do_pick(x, y)
      (0...ph.count).each do |i|
        path = ph.path_at(i)
        k = path.index { |e| PhucBoChong.frame?(e) }
        next unless k && k > 0
        model = view.model
        model.start_operation('Bỏ chống', true)
        PhucBoChong.hide_frame(path[k - 1].definition.entities, path[k])
        model.commit_operation
        view.invalidate
        return
      end
      Sketchup.status_text = 'Chỗ đó không phải khung chống. Bấm vào thanh gỗ của khung.'
    end
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    return UI.messagebox('Không thấy "He chong chu A". Chạy file khung chống chữ A trước.') if he_chong(model.entities).empty?
    swap_bags(model)
    UI.messagebox('Giờ bấm vào từng khung ở chỗ không cần chống. Xong thì bấm phím cách.')
    model.select_tool(Picker.new)
  end
end

PhucBoChong.start
