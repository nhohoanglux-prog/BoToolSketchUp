# encoding: UTF-8
# @name: Dựng bối cảnh địa hình
# @group: Mô hình
# @desc: Dán link Google Maps để dựng địa hình, đường, nước, khối nhà; hoặc dựng địa hình từ điểm cao độ CAD.
# @version: 1.0.0
# @date: 2026-12-14
# @icon: layers
# @module: PhucBoTool::DungBoiCanh
require 'json'
require 'fileutils'
require 'uri'

module PhucBoTool
  module DungBoiCanh
    load File.join(File.dirname(__FILE__), 'core.rb')
    OSM_URL = 'https://overpass-api.de/api/interpreter' unless defined?(OSM_URL)
    DEM_URL = 'https://api.opentopodata.org/v1/srtm30m' unless defined?(DEM_URL)
    UA = 'PhucBoTool-DungBoiCanh/1.0 (github.com/nhohoanglux-prog/BoToolSketchUp)' unless defined?(UA)

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Dựng bối cảnh địa hình', preferences_key: 'PhucDungBoiCanh',
                                width: 430, height: 620)
      @dlg.set_file(File.join(File.dirname(__FILE__), 'dialog.html'))
      @dlg.add_action_callback('online') { |_, s| guard { online(JSON.parse(s)) } }
      @dlg.add_action_callback('from_file') { |_| guard { from_file } }
      @dlg.add_action_callback('from_selection') { |_, s| guard { from_selection(JSON.parse(s)) } }
      @dlg.add_action_callback('from_csv') { |_, s| guard { from_csv(JSON.parse(s)) } }
      @busy = false
      @dlg.show
    end

    def self.say(text, pct = nil, done = false)
      Sketchup.status_text = text
      @dlg.execute_script("say(#{text.to_json},#{pct.to_json},#{done})") if @dlg
    end

    def self.fail_with(msg)
      @busy = false
      say("Dừng: #{msg}", 0, true)
    end

    def self.guard
      yield
    rescue StandardError => e
      puts e.backtrace.join("\n")
      fail_with(e.message)
    end

    # ---------- tải dữ liệu ----------
    def self.http(url, method, body = nil, &done)
      req = Sketchup::Http::Request.new(url, method)
      headers = { 'User-Agent' => UA }
      headers['Content-Type'] = 'application/x-www-form-urlencoded' if body
      req.headers = headers
      req.body = body if body
      @req = req # giữ tham chiếu để không bị dọn giữa chừng
      req.start do |_, res|
        guard do
          raise "máy chủ trả mã #{res.status_code} (#{url[%r{//([^/]+)}, 1]}). Đợi 1 phút rồi thử lại." unless res.status_code == 200
          done.call(JSON.parse(res.body.dup.force_encoding('UTF-8')))
        end
      end
    end

    def self.query(f)
      box = [f[:s], f[:w], f[:n], f[:e]].map { |v| format('%.6f', v) }.join(',')
      '[out:json][timeout:90][bbox:' + box + '];(way[building];relation[building];way[highway];way[railway=rail];' \
        'way[waterway];way[natural=water];relation[natural=water];way[landuse~"^(grass|forest|meadow)$"];' \
        'way[leisure~"^(park|pitch|garden)$"];way[natural=wood];);out geom;'
    end

    def self.online(p)
      return say('Đang chạy, đợi xong đã.') if @busy
      loc = Core.parse_location(p['link'])
      raise 'không đọc được toạ độ. Dán link dài trên thanh địa chỉ Google Maps (có @vĩ,kinh) hoặc gõ "vĩ, kinh".' unless loc
      w, h = p['w'].to_f, p['h'].to_f
      raise 'cạnh khu vực phải từ 100 đến 2000 m.' unless [w, h].all? { |v| v.between?(100, 2000) }
      @busy = true
      f = Core.frame(loc[0], loc[1], w, h)
      g = Core.grid_spec(f)
      say('Tải đường, nước, nhà từ OpenStreetMap…', 5)
      http(OSM_URL, Sketchup::Http::POST, 'data=' + URI.encode_www_form_component(query(f))) do |osm|
        fetch_dem(g[:latlon].each_slice(100).to_a, []) do |z|
          data = { 'flat' => p['flat'] ? true : false, 'lat' => loc[0], 'lon' => loc[1], 'w' => w, 'h' => h, 'z' => z, 'elements' => osm['elements'] }
          save_data(data)
          build(data)
        end
      end
    end

    def self.fetch_dem(batches, z, total = batches.size, &done)
      return done.call(z) if batches.empty?
      say("Tải cao độ #{total - batches.size + 1}/#{total}…", 10 + 60 * (total - batches.size) / total)
      locs = batches.first.map { |la, lo| format('%.6f,%.6f', la, lo) }.join('|')
      http("#{DEM_URL}?locations=#{URI.encode_www_form_component(locs)}", Sketchup::Http::GET) do |res|
        z.concat(res['results'].map { |r| r['elevation'].to_f })
        id = nil # dịch vụ cho tối đa 1 lượt mỗi giây
        id = UI.start_timer(1.1, false) { UI.stop_timer(id); guard { fetch_dem(batches[1..-1], z, total, &done) } }
      end
    end

    def self.save_data(data)
      dir = File.join(ENV['USERPROFILE'] || Dir.home, 'Documents', 'BoiCanh')
      FileUtils.mkdir_p(dir)
      @saved = File.join(dir, format('%.5f_%.5f_%s.json', data['lat'], data['lon'], Time.now.strftime('%Y%m%d-%H%M%S')))
      File.write(@saved, JSON.generate(data), mode: 'w:UTF-8')
    end

    # dựng lại từ file đã lưu (không cần mạng); Claude có thể thêm nhà còn thiếu vào "elements"
    def self.from_file
      path = UI.openpanel('Chọn file bối cảnh đã lưu', nil, 'Bối cảnh|*.json||')
      return unless path
      @saved = path
      @busy = true
      build(JSON.parse(File.read(path, encoding: 'UTF-8')))
    end

    # ---------- dựng ----------
    def self.material(name, rgb)
      m = Sketchup.active_model.materials
      m[name] || begin
        x = m.add(name)
        x.color = Sketchup::Color.new(*rgb)
        x
      end
    end

    def self.pt(x, y, z)
      Geom::Point3d.new(x.m, y.m, z.m)
    end

    def self.tagged(ents, tag)
      g = ents.add_group
      g.name = tag
      g.layer = Sketchup.active_model.layers.add(tag)
      g
    end

    def self.add_tris(ents, tris, mat, soft)
      return if tris.empty?
      mesh = Geom::PolygonMesh.new
      tris.each { |t| mesh.add_polygon(t.map { |p| pt(*p) }) }
      ents.add_faces_from_mesh(mesh, soft ? 12 : 0, mat, mat)
    end

    def self.build(data)
      f = Core.frame(data['lat'], data['lon'], data['w'], data['h'])
      g = Core.grid_spec(f)
      raise 'file cao độ không khớp kích thước khu vực.' unless data['z'].size == g[:latlon].size
      z = Core.smooth(g, data['z'], data['flat'])
      d = Core.classify(f, data['elements'])
      model = Sketchup.active_model
      say('Dựng địa hình…', 75)
      model.start_operation('Dựng bối cảnh địa hình', true)
      root = model.active_entities.add_group
      root.name = format('BOI_CANH %.5f, %.5f', data['lat'], data['lon'])
      build_terrain(root.entities, f, g, z, d)
      say('Dựng đường và mặt nước…', 82)
      build_water(root.entities, f, g, z, d)
      build_lines(root.entities, f, g, z, d)
      say('Dựng khối nhà…', 90)
      stat = build_houses(root.entities, f, g, z, d)
      model.commit_operation
      model.active_view.zoom(root)
      @busy = false
      note = "Xong: #{stat[:n]} khối nhà (#{stat[:guess]} khối cao ước 7 m, #{stat[:bad]} khối lỗi hình bỏ qua). " \
             "Cao độ SRTM 30 m, chỉ đúng tương đối. Ctrl+Z một lần là gỡ. Dữ liệu lưu ở #{@saved}. " \
             'Nguồn: © OpenStreetMap contributors; SRTM qua opentopodata.org.'
      say(note, 100, true)
    rescue StandardError
      Sketchup.active_model.abort_operation
      raise
    end

    def self.build_terrain(ents, f, g, z, d)
      sets = { ground: [], green: [], bed: [] }
      node = lambda do |i, j|
        x, y = -f[:hw] + i * g[:dx], -f[:hh] + j * g[:dy]
        h = z[j * g[:nx] + i]
        h -= 1.5 if d[:water].any? { |p| Core.inside?(p, x, y) }
        [x, y, h]
      end
      nodes = Array.new(g[:ny]) { |j| Array.new(g[:nx]) { |i| node.call(i, j) } }
      (g[:ny] - 1).times do |j|
        (g[:nx] - 1).times do |i|
          a, b, c, e = nodes[j][i], nodes[j][i + 1], nodes[j + 1][i + 1], nodes[j + 1][i]
          [[a, b, c], [a, c, e]].each do |t|
            x, y = t.map { |p| p[0] }.sum / 3, t.map { |p| p[1] }.sum / 3
            k = if d[:water].any? { |p| Core.inside?(p, x, y) } then :bed
                elsif d[:green].any? { |p| Core.inside?(p, x, y) } then :green
                else :ground
                end
            sets[k] << t
          end
        end
      end
      grp = tagged(ents, '00 Địa hình')
      { ground: ['BC đất', [200, 193, 178]], green: ['BC cỏ cây', [143, 170, 112]], bed: ['BC đáy nước', [110, 120, 105]] }.each do |k, (n, c)|
        add_tris(grp.entities, sets[k], material(n, c), true)
      end
    end

    def self.build_water(ents, f, g, z, d)
      return if d[:water].empty?
      grp = tagged(ents, '03 Mặt nước')
      mat = material('BC nước', [106, 154, 184])
      d[:water].each do |p|
        c = Core.clip_poly(p, f[:hw], f[:hh])
        next if c.size < 3
        hs = c.map { |x, y| Core.height_at(f, g, z, x, y) }.sort
        level = hs[hs.size / 4] - 0.2
        begin
          face = grp.entities.add_group.entities.add_face(c.map { |x, y| pt(x, y, level) })
          face.material = face.back_material = mat if face
        rescue ArgumentError
          next # đa giác tự cắt trong dữ liệu gốc
        end
      end
    end

    def self.build_lines(ents, f, g, z, d)
      spec = { road: ['06 Đường xe', 'BC đường', [90, 92, 96], 0.25], foot: ['07 Đi bộ', 'BC đi bộ', [214, 204, 186], 0.3],
               rail: ['08 Đường sắt', 'BC đường sắt', [70, 60, 55], 0.35], stream: ['03 Mặt nước', 'BC nước', [106, 154, 184], 0.15] }
      step = [g[:dx], g[:dy]].min / 2
      spec.each do |kind, (tag, name, rgb, lift)|
        tris = []
        d[:lines].select { |l| l[:kind] == kind }.each do |l|
          Core.segments(l[:pts], f[:hw], f[:hh], step).each do |a, b|
            len = Math.hypot(b[0] - a[0], b[1] - a[1])
            next if len < 0.05
            ox, oy = -(b[1] - a[1]) / len * l[:w] / 2.0, (b[0] - a[0]) / len * l[:w] / 2.0
            q = [[a[0] + ox, a[1] + oy], [a[0] - ox, a[1] - oy], [b[0] - ox, b[1] - oy], [b[0] + ox, b[1] + oy]]
            q = q.map { |x, y| [x, y, Core.height_at(f, g, z, x, y) + lift] }
            tris << [q[0], q[1], q[2]] << [q[0], q[2], q[3]]
          end
        end
        add_tris(tagged(ents, tag).entities, tris, material(name, rgb), true) unless tris.empty?
      end
    end

    def self.build_houses(ents, f, g, z, d)
      stat = { n: 0, guess: 0, bad: 0 }
      all = tagged(ents, '10 Nhà')
      mat = material('BC nhà', [232, 228, 220])
      d[:buildings].each do |b|
        next unless b[:pts].any? { |x, y| x.abs <= f[:hw] && y.abs <= f[:hh] }
        hs = b[:pts].map { |x, y| Core.height_at(f, g, z, x, y) }
        base = hs.min
        house = all.entities.add_group
        begin
          face = house.entities.add_face(b[:pts].map { |x, y| pt(x, y, base) })
          raise ArgumentError unless face
          up = b[:h] + (hs.max - base)
          face.pushpull((face.normal.z < 0 ? -up : up).m)
        rescue ArgumentError
          house.erase!
          stat[:bad] += 1
          next
        end
        house.material = mat
        house.name = "#{b[:name] || 'Nhà'} [OSM #{b[:id]}]#{b[:guess] ? ' (cao ước)' : ''}"
        stat[:n] += 1
        stat[:guess] += 1 if b[:guess]
      end
      stat
    end

    # ---------- địa hình từ số liệu đo ----------
    def self.collect(ents, tr, out)
      ents.each do |e|
        case e
        when Sketchup::Edge then e.vertices.each { |v| out << v.position.transform(tr) }
        when Sketchup::ConstructionPoint then out << e.position.transform(tr)
        when Sketchup::Group then collect(e.entities, tr * e.transformation, out)
        when Sketchup::ComponentInstance then collect(e.definition.entities, tr * e.transformation, out)
        end
      end
      out
    end

    def self.from_selection(p)
      model = Sketchup.active_model
      raw = collect(model.selection, Geom::Transformation.new, [])
      raise 'hãy chọn đường đồng mức hoặc điểm cao độ (guide point) trước.' if raw.empty?
      terrain_from(raw.map { |q| [q.x.to_m, q.y.to_m, q.z.to_m] }, p)
    end

    def self.from_csv(p)
      path = UI.openpanel('File điểm cao độ: x,y,z theo mét', nil, 'CSV|*.csv;*.txt||')
      return unless path
      pts = File.readlines(path, encoding: 'bom|utf-8').map do |l|
        v = l.strip.split(/[,;\t ]+/)
        v.size >= 3 && v[0, 3].all? { |s| s =~ /\A-?\d+(\.\d+)?\z/ } ? v[0, 3].map(&:to_f) : nil
      end.compact
      terrain_from(pts, p)
    end

    def self.terrain_from(pts, p)
      pts = pts.uniq { |x, y, _| [(x * 20).round, (y * 20).round] }
      raise "cần ít nhất 3 điểm (đang có #{pts.size})." if pts.size < 3
      raise "#{pts.size} điểm là quá nhiều (tối đa 5000), hãy chọn từng vùng." if pts.size > 5000
      zs = pts.map { |q| q[2] }
      raise 'mọi điểm cùng một cao độ, đường CAD đang phẳng: chưa có cao độ thật.' if zs.max - zs.min < 0.01
      off = p['offset'].to_s.tr(',', '.').to_f
      say("Nối lưới tam giác từ #{pts.size} điểm…", 40)
      tris = Core.delaunay(pts, [p['edge'].to_f, 1.0].max).map { |t| t.map { |i| [pts[i][0], pts[i][1], pts[i][2] + off] } }
      raise 'không nối được tam giác nào: tăng "cạnh tam giác dài nhất".' if tris.empty?
      model = Sketchup.active_model
      model.start_operation('Địa hình từ số liệu đo', true)
      grp = tagged(model.active_entities, '00 Địa hình đo')
      add_tris(grp.entities, tris, material('BC đất', [200, 193, 178]), true)
      model.commit_operation
      model.active_view.zoom(grp)
      say(format('Xong: %d tam giác, cao độ %.2f đến %.2f m. Kiểm lại 2-3 điểm với bản vẽ.', tris.size, zs.min + off, zs.max + off), 100, true)
    end
  end
end
