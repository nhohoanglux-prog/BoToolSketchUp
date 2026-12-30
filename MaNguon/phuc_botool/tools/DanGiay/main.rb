# encoding: UTF-8
# @name: Dàn mặt ra giấy cắt
# @group: In ấn
# @desc: Chọn chữ đặt tên, bấm 3 điểm chọn mặt đứng/xiên, bấm lên mặt phẳng muốn đặt, cả miếng được dời xuống nằm phẳng, đúng kích thước thật, có tên (hoặc trải lên tờ giấy để in PDF).
# @keywords: trải phẳng, dàn mặt, bóc mặt, giấy cắt, in cắt, mô hình giấy, pdf, unfold, flatten, cut
# @version: 1.2.0
# @date: 2026-12-30
# @icon: scissors
# @module: PhucBoTool::DanGiay
#
# Kiểu giấy chỉ thêm nhóm mới; kiểu kích thước thật DỜI cả miếng (Ctrl+Z trả lại, hoặc tick giữ gốc). File này chạy độc lập được (thả/`load` là chạy).
require 'json'

module PhucBoTool
  module DanGiay
    DICT = 'PhucDanGiay' unless defined?(DICT)
    MM = 1.0 / 25.4 unless defined?(MM) # mm -> inch (đơn vị trong SketchUp)

    # Hàm (không phải hằng số) để cập nhật nóng không giữ bản cũ.
    def self.papers
      { 'A4' => [297.0, 210.0], 'A3' => [420.0, 297.0], 'A2' => [594.0, 420.0], 'A1' => [841.0, 594.0], 'A0' => [1189.0, 841.0] }
    end

    def self.margin; 8.0; end   # lề giấy (mm), máy in thường không in sát mép
    def self.gap; 4.0; end      # khoảng hở giữa hai mảnh để cắt
    def self.band; 12.0; end    # dải dưới cùng cho thước kiểm 100 mm

    # ---------- phần tính thuần Ruby (mảng [x,y,z]), thử được ngoài SketchUp ----------
    def self.sub(a, b); [a[0] - b[0], a[1] - b[1], a[2] - b[2]]; end
    def self.add(a, b); [a[0] + b[0], a[1] + b[1], a[2] + b[2]]; end
    def self.mul(a, k); [a[0] * k, a[1] * k, a[2] * k]; end
    def self.dot(a, b); a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; end
    def self.cross(a, b); [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; end
    def self.len(a); Math.sqrt(dot(a, a)); end
    def self.unit(a); l = len(a); l < 1e-12 ? nil : mul(a, 1.0 / l); end

    # Pháp tuyến mặt phẳng qua 3 điểm; nil nếu 3 điểm thẳng hàng.
    def self.plane_normal(a, b, c)
      u = sub(b, a)
      v = sub(c, a)
      n = cross(u, v)
      return nil if len(n) <= 1e-4 * len(u) * len(v) || len(n) < 1e-9
      unit(n)
    end

    # Trục giấy [x, y] cho mặt có pháp tuyến n (n hướng về người xem): "lên" là Z chiếu vào mặt,
    # mặt nằm ngang thì "lên" là trục Y. x = y × n nên nhìn từ phía n không bị lật gương.
    def self.basis(n)
      up = n[2].abs > 0.999 ? [0.0, 1.0, 0.0] : [0.0, 0.0, 1.0]
      y = unit(sub(up, mul(n, dot(up, n))))
      [cross(y, n), y]
    end

    def self.bbox(segs)
      xs = segs.flat_map { |s| [s[0][0], s[1][0]] }
      ys = segs.flat_map { |s| [s[0][1], s[1][1]] }
      [xs.min, ys.min, xs.max, ys.max]
    end

    # Dời đoạn thẳng về góc (0,0), xoay k lần 90°.
    def self.normalize(segs, k = 0)
      (k % 4).times { segs = segs.map { |s| s.map { |x, y| [-y, x] } } }
      x0, y0, = bbox(segs)
      segs.map { |s| s.map { |x, y| [x - x0, y - y0] } }
    end

    def self.overlap?(a, b, g)
      a[0] < b[2] + g - 1e-6 && b[0] < a[2] + g - 1e-6 && a[1] < b[3] + g - 1e-6 && b[1] < a[3] + g - 1e-6
    end

    # Chỗ trống (góc dưới-trái, mm giấy) cho mảnh w×h: quét từ trên xuống, trái sang phải. nil = hết chỗ.
    def self.free_spot(boxes, w, h, pw, ph, step = 2.0)
      y = ph - margin - h
      while y >= margin + band - 1e-6
        x = margin
        while x + w <= pw - margin + 1e-6
          r = [x, y, x + w, y + h]
          hit = boxes.find { |b| overlap?(r, b, gap) }
          return [x, y] unless hit
          x = [hit[2] + gap, x + step].max
        end
        y -= step
      end
      nil
    end

    def self.fits?(w, h, pw, ph)
      w <= pw - 2 * margin + 1e-6 && h <= ph - 2 * margin - band + 1e-6
    end

    # PDF tối giản: pages = [{w:, h: (mm), segs: [[[x,y],[x,y]]], texts: [[x,y,cỡ mm,chữ ASCII]]}]
    def self.pdf(pages)
      pt = 72.0 / 25.4
      f = ->(v) { format('%.3f', v * pt) }
      objs = ['<< /Type /Catalog /Pages 2 0 R >>', nil,
              '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>']
      kids = []
      pages.each do |pg|
        c = "#{f.call(0.1)} w 1 J 1 j 0 G 0 g\n".dup
        pg[:segs].each { |a, b| c << "#{f.call(a[0])} #{f.call(a[1])} m #{f.call(b[0])} #{f.call(b[1])} l S\n" }
        pg[:texts].each { |x, y, s, t| c << "BT /F1 #{f.call(s)} Tf #{f.call(x)} #{f.call(y)} Td (#{t.gsub(/[()\\]/) { |m| '\\' + m }}) Tj ET\n" }
        kids << "#{objs.size + 1} 0 R"
        objs << "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 #{f.call(pg[:w])} #{f.call(pg[:h])}] /Resources << /Font << /F1 3 0 R >> >> /Contents #{objs.size + 2} 0 R >>"
        objs << "<< /Length #{c.bytesize} >>\nstream\n#{c}endstream"
      end
      objs[1] = "<< /Type /Pages /Kids [#{kids.join(' ')}] /Count #{kids.size} >>"
      out = "%PDF-1.4\n".dup.force_encoding('BINARY')
      offs = objs.each_with_index.map do |o, i|
        at = out.bytesize
        out << "#{i + 1} 0 obj\n#{o}\nendobj\n".b
        at
      end
      xref = out.bytesize
      out << "xref\n0 #{objs.size + 1}\n0000000000 65535 f \n".b
      offs.each { |o| out << format("%010d 00000 n \n", o).b }
      out << "trailer\n<< /Size #{objs.size + 1} /Root 1 0 R >>\nstartxref\n#{xref}\n%%EOF\n".b
    end

    # ---------- phần SketchUp ----------
    def self.settings
      s = Sketchup.read_default('PhucBoTool', 'DanGiay', '50|A4').to_s.split('|')
      n = s[0].to_f
      [n > 0 ? n : 50.0, papers[s[1]] ? s[1] : 'A4']
    end

    def self.save_settings(n, paper)
      n = n.to_s.tr(',', '.').to_f
      return unless n > 0 && papers[paper]
      Sketchup.write_default('PhucBoTool', 'DanGiay', "#{n}|#{paper}")
      @tool.refresh if @tool
    end

    # 'that' = kích thước thật, đặt lên mặt bấm vào; 'giay' = tờ giấy theo tỷ lệ, xuất PDF.
    def self.mode
      Sketchup.read_default('PhucBoTool', 'DanGiayKieu', 'that').to_s == 'giay' ? 'giay' : 'that'
    end

    def self.real?; mode == 'that'; end
    def self.ratio; real? ? 1.0 : settings[0]; end

    def self.save_mode(m)
      Sketchup.write_default('PhucBoTool', 'DanGiayKieu', m == 'giay' ? 'giay' : 'that')
      @tool.refresh if @tool
    end

    def self.num(v); v == v.round ? v.round.to_s : v.round(2).to_s; end

    def self.show
      model = Sketchup.active_model
      nil while model.close_active
      @tool = Picker.new
      model.select_tool(@tool)
      open_dialog
    end

    def self.open_dialog
      @dlg.close if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Dàn mặt ra giấy cắt', width: 340, height: 520,
                                preferences_key: 'PhucDanGiay2', resizable: true, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_html(html)
      @dlg.add_action_callback('ready') { |_| push }
      @dlg.add_action_callback('save') { |_, n, p| save_settings(n, p) }
      @dlg.add_action_callback('mode') { |_, m| save_mode(m) }
      @dlg.add_action_callback('name') { |_, v| save_prefix(v) }
      @dlg.add_action_callback('keep') { |_, v| save_keep(v) }
      @dlg.add_action_callback('pdf') { |_| export_pdf }
      @dlg.show
    end

    def self.push
      return unless @dlg && @dlg.visible?
      n, paper = settings
      @dlg.execute_script("init(#{num(n).to_json},#{paper.to_json},#{mode.to_json},#{keep?},#{prefix.to_json});")
      say(@tool.message) if @tool
    end

    def self.say(text)
      Sketchup.status_text = text
      @dlg.execute_script("say(#{text.to_json});") if @dlg && @dlg.visible?
    end

    def self.html
      opts = papers.map { |k, (w, h)| "<option value=\"#{k}\">#{k} ngang (#{w.round}×#{h.round} mm)</option>" }.join
      <<~HTML
        <!doctype html><meta charset="utf-8">
        <style>
        body{font:13px/1.45 -apple-system,"Segoe UI",sans-serif;margin:14px;color:#1d1d1f;background:#fff}
        label{display:flex;align-items:center;justify-content:space-between;margin-bottom:8px}
        input,select{font:inherit;border:1px solid #d2d2d7;border-radius:8px;padding:5px 8px;width:170px;box-sizing:border-box}
        button{font:inherit;width:100%;padding:9px;border:0;border-radius:9px;background:#1d1d1f;color:#fff;cursor:pointer}
        #s{background:#f5f5f7;border-radius:9px;padding:9px;margin:10px 0;min-height:56px}
        #abc{margin:0 0 10px}#abc i{display:inline-block;width:28px;line-height:26px;margin:0 3px 3px 0;text-align:center;font-style:normal;border:1px solid #d2d2d7;border-radius:7px;cursor:pointer}
        #abc i.on{background:#1d1d1f;border-color:#1d1d1f;color:#fff}
        small{color:#6e6e73;display:block;margin-top:8px}
        </style>
        <label>Đặt kiểu<select id="m" onchange="kieu()"><option value="that">Kích thước thật</option><option value="giay">Tờ giấy để in</option></select></label>
        <div class="r"><label>Tên miếng<input id="pre" maxlength="16" onchange="ten(this.value)"></label><div id="abc"></div></div>
        <label class="t">Giữ lại miếng gốc (chép)<input id="k" type="checkbox" style="width:auto" onchange="sketchup.keep(this.checked?'co':'khong')"></label>
        <div class="g">
        <label>Tỷ lệ in 1 /<input id="n" type="number" min="0.1" step="any" onchange="save()"></label>
        <label>Khổ giấy<select id="p" onchange="save()">#{opts}</select></label>
        </div>
        <div id="s"></div>
        <button class="g" onclick="sketchup.pdf()">Xuất PDF để in</button>
        <small>← → xoay mảnh · Esc lùi một bước.</small>
        <small class="g">Enter tự xếp vào chỗ trống. Khi in PDF chọn <b>Actual size / 100%</b>, rồi đo thước 100 mm ở góc tờ.</small>
        <script>
        function show(){var g=document.getElementById('m').value=='giay';[].forEach.call(document.querySelectorAll('.g'),function(e){e.style.display=g?'':'none'});document.querySelector('.r').style.display=g?'none':'';document.querySelector('.t').style.display=g?'none':''}
        var abc=document.getElementById('abc');'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').forEach(function(c){var i=document.createElement('i');i.textContent=c;i.onclick=function(){ten(c)};abc.appendChild(i)});
        function mark(v){[].forEach.call(abc.children,function(i){i.className=i.textContent==v?'on':''})}
        function ten(v){document.getElementById('pre').value=v;mark(v);sketchup.name(v)}
        function init(n,p,m,k,t){document.getElementById('pre').value=t;mark(t);document.getElementById('k').checked=k;document.getElementById('n').value=n;document.getElementById('p').value=p;document.getElementById('m').value=m;show()}
        function kieu(){show();sketchup.mode(document.getElementById('m').value)}
        function say(t){document.getElementById('s').textContent=t}
        function save(){sketchup.save(document.getElementById('n').value,document.getElementById('p').value)}
        window.onload=function(){sketchup.ready()}
        </script>
      HTML
    end

    def self.visible?(e)
      !e.hidden? && e.layer.visible?
    end

    # Mọi mặt đang hiện nằm trên mặt phẳng (p0, n) và chứa ít nhất một điểm bấm.
    # Duyệt đệ quy, bỏ qua sớm nhóm có hộp bao không chạm điểm nào.
    def self.find_faces(ents, tr, pts, n, out, path = [])
      tol = 1.0 * MM
      p0 = pts[0]
      ents.each do |e|
        next unless visible?(e)
        if e.is_a?(Sketchup::Face)
          w = e.outer_loop.vertices.map { |v| v.position.transform(tr).to_a }
          next unless w.all? { |q| dot(sub(q, p0), n).abs < tol }
          inv = tr.inverse
          mask = Sketchup::Face::PointInside | Sketchup::Face::PointOnEdge | Sketchup::Face::PointOnVertex
          hits = pts.count { |q| (e.classify_point(Geom::Point3d.new(*q).transform(inv)) & mask) != 0 }
          out << [hits, e, tr, path] if hits > 0
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          next if e.get_attribute(DICT, 'type')
          t = tr * e.transformation
          bb = Geom::BoundingBox.new
          8.times { |i| bb.add(e.definition.bounds.corner(i).transform(t)) }
          near = pts.any? { |q| (0..2).all? { |k| q[k] >= bb.min.to_a[k] - tol && q[k] <= bb.max.to_a[k] + tol } }
          find_faces(e.definition.entities, t, pts, n, out, path + [e]) if near
        end
      end
      out
    end

    # Mảnh = mặt trúng nhiều điểm nhất + các mặt liền kề cùng phẳng. Trả viền (đoạn 3D thế giới) gồm cả lỗ.
    def self.outline(face, tr, p0, n)
      tol = 1.0 * MM
      on = ->(f) { f.vertices.all? { |v| dot(sub(v.position.transform(tr).to_a, p0), n).abs < tol } }
      set = { face => true }
      todo = [face]
      until todo.empty?
        todo.pop.edges.each do |ed|
          ed.faces.each do |g|
            next if set[g] || !visible?(g) || !on.call(g)
            set[g] = true
            todo << g
          end
        end
      end
      edges = set.keys.flat_map(&:edges).uniq.select { |ed| ed.faces.count { |f| set[f] } == 1 }
      edges.map { |ed| [ed.start.position.transform(tr).to_a, ed.end.position.transform(tr).to_a] }
    end

    # Khung tờ giấy trong toạ độ thế giới: [gốc, trục x, trục y, rộng mm, cao mm, tỷ lệ]
    def self.frame(g)
      t = g.transformation
      o, a, b = %w[o a b].map { |k| Geom::Point3d.new(*g.get_attribute(DICT, k)).transform(t).to_a }
      [o, unit(sub(a, o)), unit(sub(b, o)), g.get_attribute(DICT, 'w'), g.get_attribute(DICT, 'h'), g.get_attribute(DICT, 'n')]
    end

    def self.groups(type)
      Sketchup.active_model.entities.grep(Sketchup::Group).select { |g| g.get_attribute(DICT, 'type') == type }
    end

    # Đoạn thẳng (mm giấy) của một mảnh so với một tờ.
    def self.piece_segs(piece, fr)
      o, x, y, _w, _h, n = fr
      t = piece.transformation
      piece.entities.grep(Sketchup::Edge).map do |e|
        [e.start, e.end].map do |v|
          d = sub(v.position.transform(t).to_a, o)
          [dot(d, x) / (n * MM), dot(d, y) / (n * MM)]
        end
      end
    end

    # Mảnh đang nằm trên tờ (theo hình thật, nên di chuyển bằng Move vẫn đúng).
    def self.on_sheet(sheet, pieces = groups('piece'))
      fr = frame(sheet)
      o, x, y, w, h, = fr
      z = cross(x, y)
      pieces.map do |pc|
        next if pc.hidden?
        segs = piece_segs(pc, fr)
        next if segs.empty?
        b = bbox(segs)
        d = sub(pc.bounds.center.to_a, o)
        cx = (b[0] + b[2]) / 2
        cy = (b[1] + b[3]) / 2
        next unless cx >= 0 && cx <= w && cy >= 0 && cy <= h && dot(d, z).abs < 20.0 * MM * fr[5]
        [pc, segs, b]
      end.compact
    end

    def self.world(fr, a, b, lift = 0.0)
      o, x, y, _w, _h, n = fr
      q = add(add(o, mul(x, a * n * MM)), mul(y, b * n * MM))
      Geom::Point3d.new(*add(q, mul(cross(x, y), lift * n * MM)))
    end

    def self.label(ents, text, fr, a, b, size, lift = 0.2)
      g = ents.add_group
      g.entities.add_3d_text(text, TextAlignLeft, 'Arial', false, false, size * fr[5] * MM, 0.0, 0.0, false, 0.0)
      _o, x, y, = fr
      g.transform!(Geom::Transformation.axes(world(fr, a, b, lift), Geom::Vector3d.new(*x), Geom::Vector3d.new(*y), Geom::Vector3d.new(*cross(x, y))))
    end

    # Tạo tờ giấy mới, góc dưới-trái tại o (thế giới), trục x/y. Gọi trong một thao tác đang mở.
    def self.new_sheet(o, x, y)
      n, paper = settings
      w, h = papers[paper]
      g = Sketchup.active_model.entities.add_group
      z = cross(x, y)
      o = add(o, mul(z, 1.0 * MM))
      fr = [o, x, y, w, h, n]
      pts = [world(fr, 0, 0), world(fr, w, 0), world(fr, w, h), world(fr, 0, h)]
      face = g.entities.add_face(pts)
      face.reverse! if dot(face.normal.to_a, z) < 0
      face.material = face.back_material = 'White'
      sc = [[margin, margin], [margin + 100, margin]].map { |a, b| world(fr, a, b, 0.2) }
      g.entities.add_line(*sc)
      no = groups('sheet').size + 1
      label(g.entities, "Tờ #{no} · #{paper} · 1:#{num(n)} · thước 100 mm", fr, margin + 104, margin - 2, 4.0)
      g.name = "Tờ giấy #{no} (#{paper}, 1:#{num(n)})"
      inv = g.transformation.inverse # lưu trong toạ độ riêng của nhóm, để Move tờ giấy vẫn đúng
      local = ->(q) { Geom::Point3d.new(*q).transform(inv).to_a }
      { 'type' => 'sheet', 'no' => no, 'paper' => paper, 'w' => w, 'h' => h, 'n' => n,
        'o' => local.call(o), 'a' => local.call(add(o, x)), 'b' => local.call(add(o, y)) }.each { |k, v| g.set_attribute(DICT, k, v) }
      g
    end

    def self.add_piece(sheet, segs, at)
      fr = frame(sheet)
      model = Sketchup.active_model
      g = model.entities.add_group
      segs.each { |a, b| g.entities.add_line(world(fr, at[0] + a[0], at[1] + a[1], 0.2), world(fr, at[0] + b[0], at[1] + b[1], 0.2)) }
      no = (groups('piece').map { |p| p.get_attribute(DICT, 'no').to_i }.max || 0) + 1
      g.name = format('Mảnh P%02d', no)
      g.set_attribute(DICT, 'type', 'piece')
      g.set_attribute(DICT, 'no', no)
      b = bbox(segs)
      label(g.entities, format('P%02d', no), fr, at[0] + b[2] / 2 - 4, at[1] + b[3] / 2 - 2, 4.0)
      no
    end

    def self.keep?; Sketchup.read_default('PhucBoTool', 'DanGiayGiu', 'khong').to_s == 'co'; end
    def self.save_keep(v); Sketchup.write_default('PhucBoTool', 'DanGiayGiu', v.to_s == 'co' ? 'co' : 'khong'); end

    def self.instance?(e)
      e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
    end

    # Mọi đỉnh (toạ độ thế giới) của một tập hình, kể cả nhóm lồng bên trong.
    def self.points(ents, tr, out = [])
      ents.each do |e|
        if e.is_a?(Sketchup::Edge)
          out << e.start.position.transform(tr).to_a << e.end.position.transform(tr).to_a
        elsif instance?(e)
          points(e.definition.entities, tr * e.transformation, out)
        end
      end
      out
    end

    # Có ra dáng một miếng ván của mặt đã bấm không (mỏng, không lan rộng quá mặt)?
    # axes = [x, y, n]; size = [rộng, cao] của mặt (inch).
    def self.board?(pts, axes, size)
      ext = axes.map { |a| v = pts.map { |q| dot(q, a) }; v.max - v.min }
      ext[0] <= size[0] * 1.5 + 1.0 && ext[1] <= size[1] * 1.5 + 1.0 && ext[2] <= size.max * 0.25 + 0.5
    end

    # Tách riêng các nhóm cha đang dùng chung, để dời/xoá không ảnh hưởng bản sao khác.
    # Trả [nhóm cuối đã tách, entities của nó].
    def self.unique_path(path)
      ents = Sketchup.active_model.entities
      # lấy chỉ số TRƯỚC khi tách: tách xong thì các đối tượng con là bản mới
      idx = path.each_with_index.map { |e, k| (k.zero? ? ents : path[k - 1].definition.entities).to_a.index(e) }
      at = nil
      idx.each do |i|
        at = ents.to_a[i]
        at.make_unique if at.definition.instances.size > 1
        ents = at.definition.entities
      end
      [at, ents]
    end

    # Chữ đầu của tên miếng do người dùng chọn; mỗi chữ đếm số riêng.
    def self.prefix
      t = Sketchup.read_default('PhucBoTool', 'DanGiayTen', 'A').to_s
      t.empty? ? 'A' : t
    end

    def self.save_prefix(v)
      t = v.to_s.gsub(/[|"\\]/, '').strip[0, 16]
      return if t.empty?
      Sketchup.write_default('PhucBoTool', 'DanGiayTen', t)
      @tool.refresh if @tool
    end

    def self.next_no(pre = prefix)
      same = groups('real').select { |g| (g.get_attribute(DICT, 'pre') || 'P') == pre }
      (same.map { |g| g.get_attribute(DICT, 'no').to_i }.max || 0) + 1
    end

    def self.next_tag; format('%s%02d', prefix, next_no); end

    # Dời (hoặc chép) cả miếng chứa mặt `face` nằm xuống mặt đích. Gọi trong một thao tác đang mở.
    # path = các nhóm cha; axes = [x, y, n] của mặt gốc (n hướng về người xem); p0 = một điểm trên mặt;
    # flat = viền mm (đã xoay); fr/at = khung đích. Trả số mảnh.
    def self.move_board(face, path, p0, axes, flat_min, flat, fr, at)
      model = Sketchup.active_model
      x, y, n = axes
      b = bbox(flat)
      size = [b[2] * MM, b[3] * MM]
      keep = keep?
      raise 'miếng này (hoặc nhóm chứa nó) đang bị khoá' if path.any? { |e| e.respond_to?(:locked?) && e.locked? }
      mats = path.map { |e| e.material }.compact
      tr = path.inject(Geom::Transformation.new) { |t, e| t * e.transformation }
      inst = path.last
      piece = nil
      if inst && board?(points(inst.definition.entities, tr), axes, size)
        parent = model.entities
        src = inst
        if path.size > 1
          at_i = path[-2].definition.entities.to_a.index(inst)
          parent = unique_path(path[0...-1])[1]
          src = parent.to_a[at_i]
        end
        piece = model.entities.add_instance(src.definition, tr)
        piece.name = src.name
        piece.material = src.material || mats.last
        piece.layer = src.layer
        parent.erase_entities(src) unless keep
      else
        set = face.all_connected.select { |e| e.is_a?(Sketchup::Face) || e.is_a?(Sketchup::Edge) }
        unless board?(set.grep(Sketchup::Edge).flat_map { |e| [e.start, e.end].map { |v| v.position.transform(tr).to_a } }, axes, size)
          raise 'mặt này đang dính liền với khối lớn: group riêng miếng đó rồi bấm lại'
        end
        if inst
          list = inst.definition.entities.to_a
          ids = {}
          set.each { |e| ids[list.index(e)] = true }
          holder = unique_path(path)
          piece = model.entities.add_instance(holder[0].definition, tr)
          piece.make_unique
          piece.material = holder[0].material || mats.last
          other = piece.definition.entities.to_a.each_with_index.reject { |_, i| ids[i] }.map(&:first)
          piece.definition.entities.erase_entities(other) unless other.empty?
          holder[1].erase_entities(ids.keys.map { |i| holder[1].to_a[i] }) unless keep
        else
          piece = model.entities.add_group(set) # an toàn: đang ở ngoài cùng (đã close_active)
          if keep
            original = piece
            piece = original.copy
            original.explode
          end
        end
      end

      all = points(piece.definition.entities, piece.transformation)
      low = all.map { |q| dot(sub(q, p0), n) }.min
      thick = all.map { |q| dot(sub(q, p0), n) }.max - low
      src_o = add(add(add(p0, mul(x, flat_min[0])), mul(y, flat_min[1])), mul(n, low))
      dst_o = world(fr, at[0], at[1], 0.0).to_a
      axes3 = lambda do |o, a, c, d|
        Geom::Transformation.axes(Geom::Point3d.new(*o), Geom::Vector3d.new(*a), Geom::Vector3d.new(*c), Geom::Vector3d.new(*d))
      end
      move = axes3.call(dst_o, fr[1], fr[2], cross(fr[1], fr[2])) * axes3.call(src_o, x, y, n).inverse
      piece.transform!(move)

      pre = prefix
      no = next_no(pre)
      tag = format('%s%02d', pre, no)
      old = piece.get_attribute(DICT, 'tag').to_s
      rest = piece.name.to_s
      rest = rest[old.size..-1].strip if !old.empty? && rest.start_with?(old)
      piece.name = "#{tag} #{rest}".strip
      piece.set_attribute(DICT, 'tag', tag)
      g = model.entities.add_group
      g.name = "Tên #{tag}"
      g.set_attribute(DICT, 'type', 'real')
      g.set_attribute(DICT, 'no', no)
      g.set_attribute(DICT, 'pre', pre)
      h = [[b[2], b[3]].min * 0.08, 2.0].max
      label(g.entities, tag, fr, at[0] + b[2] / 2 - h * 0.35 * tag.size, at[1] + b[3] / 2 - h / 2, h, thick / MM + 0.5)
      tag
    end

    def self.export_pdf
      sheets = groups('sheet').reject(&:hidden?).sort_by { |s| s.get_attribute(DICT, 'no').to_i }
      return UI.messagebox('Chưa có tờ giấy nào. Hãy dàn ít nhất một mảnh trước.') if sheets.empty?
      pieces = groups('piece')
      used = {}
      pages = sheets.map do |s|
        _o, _x, _y, w, h, n = frame(s)
        segs = [[[margin, margin], [margin + 100, margin]],
                [[margin, margin - 2], [margin, margin + 2]], [[margin + 100, margin - 2], [margin + 100, margin + 2]]]
        texts = [[margin + 104, margin - 1, 3.5, "100 mm   1:#{num(n)}   #{s.get_attribute(DICT, 'paper')}   #{s.get_attribute(DICT, 'no')}"]]
        on_sheet(s, pieces).each do |pc, ps, b|
          used[pc] = true
          segs.concat(ps)
          texts << [(b[0] + b[2]) / 2 - 4, (b[1] + b[3]) / 2 - 1.5, 4.0, format('P%02d', pc.get_attribute(DICT, 'no'))]
        end
        { w: w, h: h, segs: segs, texts: texts }
      end
      name = File.basename(Sketchup.active_model.path, '.*')
      path = UI.savepanel('Lưu PDF để in', nil, "#{name.empty? ? 'mo_hinh' : name}_giay_cat.pdf")
      return unless path
      path += '.pdf' unless path.downcase.end_with?('.pdf')
      File.binwrite(path, pdf(pages))
      lost = pieces.count { |p| !p.hidden? && !used[p] }
      warn = lost > 0 ? "\n\nLƯU Ý: #{lost} mảnh đang nằm ngoài tờ giấy nên KHÔNG có trong PDF." : ''
      UI.messagebox("Đã xuất #{pages.size} trang, #{used.size} mảnh:\n#{path}\n\nKhi in chọn Actual size / 100%, đo thước 100 mm để kiểm.#{warn}")
      UI.openURL('file:///' + path.tr('\\', '/').gsub(' ', '%20'))
    rescue StandardError => e
      UI.messagebox("Không xuất được PDF: #{e.message}")
    end

    class Picker
      def activate
        @ip = Sketchup::InputPoint.new
        reset
      end

      def reset
        @pts = []
        @segs3d = @flat = @ghost = nil
        @rot = 0
        tell
      end

      def message
        return @note if @note
        return "Bấm điểm #{@pts.size + 1}/3 trên mặt cần dàn (nên bấm vào các góc)." + (DanGiay.real? ? " Tên miếng này: #{DanGiay.next_tag}." : '') unless @flat
        w, h = size
        if DanGiay.real?
          return "Miếng: #{format('%.0f', w)} × #{format('%.0f', h)} mm. Bấm lên mặt phẳng muốn đặt (miếng nằm giữa chỗ bấm)."
        end
        head = "Mảnh trên giấy: #{format('%.1f', w)} × #{format('%.1f', h)} mm. "
        return head + 'TO HƠN khổ giấy: đổi khổ lớn hơn, tăng số tỷ lệ, hoặc bấm ← → để xoay.' unless DanGiay.fits?(w, h, *paper_size)
        head + (DanGiay.groups('sheet').empty? ? 'Bấm vào mặt muốn đặt tờ giấy (góc dưới-trái tờ giấy ở chỗ bấm).' : 'Bấm lên tờ giấy để đặt, Enter để tự xếp. Bấm ngoài giấy là thêm tờ mới ở đó.')
      end

      def tell; DanGiay.say(message); end

      def refresh
        flatten if @segs3d
        @note = nil
        tell
        Sketchup.active_model.active_view.invalidate
      end

      def resume(view); view.invalidate; tell; end
      def deactivate(view); view.invalidate; end

      def onMouseMove(_f, x, y, view)
        @xy = [x, y]
        @ip.pick(view, x, y)
        @ghost = @flat ? target(view, x, y) : nil
        view.tooltip = @ip.tooltip
        view.invalidate
      end

      def onLButtonDown(_f, x, y, view)
        @note = nil
        @ip.pick(view, x, y)
        if @flat
          place(target(view, x, y))
        elsif @ip.valid?
          @pts << @ip.position.to_a
          (@faces_clicked ||= []) << @ip.face
          build(view) if @pts.size == 3
          tell
        end
        view.invalidate
      end

      def onKeyDown(key, _r, _f, view)
        return false unless @flat && (key == VK_LEFT || key == VK_RIGHT)
        @rot += key == VK_LEFT ? 1 : -1
        flatten
        @ghost = target(view, *@xy) if @xy
        tell
        view.invalidate
        true
      end

      def onReturn(view)
        return unless @flat && !DanGiay.real?
        place(auto_target)
        view.invalidate
      end

      def onCancel(_reason, view)
        if @flat || @pts.empty?
          @note = nil
          @faces_clicked = []
          reset
        else
          @pts.pop
          @faces_clicked.pop
          tell
        end
        view.invalidate
      end

      def build(view)
        n = DanGiay.plane_normal(*@pts)
        unless n
          fail_pick('3 điểm thẳng hàng, không xác định được mặt. Bấm lại 3 điểm.')
          return
        end
        found = DanGiay.find_faces(Sketchup.active_model.entities, Geom::Transformation.new, @pts, n, [])
        if found.empty?
          fail_pick('Không thấy mặt nào nằm trên mặt phẳng 3 điểm đó (mặt cong thì tool chưa dàn được). Bấm lại.')
          return
        end
        clicked = @faces_clicked.compact
        best = found.max_by { |hits, face, _| [hits, clicked.include?(face) ? 1 : 0, face.area] }
        @segs3d = DanGiay.outline(best[1], best[2], @pts[0], n)
        eye = view.camera.perspective? ? DanGiay.sub(view.camera.eye.to_a, @pts[0]) : view.camera.direction.reverse.to_a
        @n = DanGiay.dot(n, eye) < 0 ? DanGiay.mul(n, -1.0) : n
        @best = best
        flatten
      end

      def fail_pick(text)
        @pts = []
        @faces_clicked = []
        @note = text
      end

      def flatten
        x, y = DanGiay.basis(@n)
        (@rot % 4).times { x, y = DanGiay.mul(y, -1.0), x }
        @axes = [x, y, @n]
        k = DanGiay.ratio * MM
        segs = @segs3d.map { |s| s.map { |p| d = DanGiay.sub(p, @pts[0]); [DanGiay.dot(d, x) / k, DanGiay.dot(d, y) / k] } }
        b = DanGiay.bbox(segs)
        @flat_min = [b[0] * k, b[1] * k] # góc dưới-trái của viền, tính từ điểm bấm đầu
        @flat = DanGiay.normalize(segs)
      end

      def size
        b = DanGiay.bbox(@flat)
        [b[2] - b[0], b[3] - b[1]]
      end

      def paper_size; DanGiay.papers[DanGiay.settings[1]]; end

      # Nơi sẽ đặt nếu bấm tại (x, y): trên tờ có sẵn, hoặc tờ mới trên mặt dưới chuột (không có mặt thì mặt đất).
      def target(view, x, y)
        ray = view.pickray(x, y)
        o = ray[0].to_a
        d = ray[1].to_a
        w, h = size
        return new_target(view, x, y) if DanGiay.real?
        DanGiay.groups('sheet').reject(&:hidden?).each do |s|
          fr = DanGiay.frame(s)
          so, sx, sy, pw, ph, n = fr
          z = DanGiay.cross(sx, sy)
          den = DanGiay.dot(d, z)
          next if den.abs < 1e-9
          t = DanGiay.dot(DanGiay.sub(so, o), z) / den
          next if t < 0
          q = DanGiay.sub(DanGiay.add(o, DanGiay.mul(d, t)), so)
          a = DanGiay.dot(q, sx) / (n * MM)
          b = DanGiay.dot(q, sy) / (n * MM)
          next unless a.between?(0, pw) && b.between?(0, ph)
          m = DanGiay.margin
          at = [[a - w / 2, pw - m - w].min, [b - h / 2, ph - m - h].min]
          at = [[at[0], m].max, [at[1], m + DanGiay.band].max]
          box = [at[0], at[1], at[0] + w, at[1] + h]
          bad = !DanGiay.fits?(w, h, pw, ph) || DanGiay.on_sheet(s).any? { |_, _, bx| DanGiay.overlap?(box, bx, 0.5) }
          return { sheet: s, fr: fr, at: at, bad: bad }
        end
        new_target(view, x, y)
      end

      def new_target(view, x, y)
        ip = Sketchup::InputPoint.new
        ip.pick(view, x, y)
        ray = view.pickray(x, y)
        if ip.valid? && ip.face
          p = ip.position.to_a
          t = ip.transformation
          vs = ip.face.outer_loop.vertices.map { |v| v.position.transform(t).to_a }
          z = (2...vs.size).map { |i| DanGiay.plane_normal(vs[0], vs[1], vs[i]) }.compact.first
        end
        unless z
          z = [0.0, 0.0, 1.0]
          o = ray[0].to_a
          d = ray[1].to_a
          return nil if d[2].abs < 1e-9 || -o[2] / d[2] < 0
          p = DanGiay.add(o, DanGiay.mul(d, -o[2] / d[2]))
        end
        z = DanGiay.mul(z, -1.0) if DanGiay.dot(z, ray[1].to_a) > 0
        sx, sy = DanGiay.basis(z)
        if DanGiay.real?
          return { sheet: nil, fr: [p, sx, sy, *size, 1.0], at: size.map { |v| -v / 2 }, bad: false }
        end
        n, = DanGiay.settings
        pw, ph = paper_size
        fr = [p, sx, sy, pw, ph, n]
        { sheet: nil, fr: fr, at: [DanGiay.margin, DanGiay.margin + DanGiay.band], origin: p, bad: !DanGiay.fits?(*size, pw, ph) }
      end

      # Enter: chỗ trống đầu tiên trên các tờ cùng tỷ lệ; hết chỗ thì tờ mới bên phải tờ cuối.
      def auto_target
        sheets = DanGiay.groups('sheet').reject(&:hidden?).sort_by { |s| s.get_attribute(DICT, 'no').to_i }
        if sheets.empty?
          @note = 'Lần đầu cần bấm chuột vào mặt muốn đặt tờ giấy.'
          DanGiay.say(@note)
          return nil
        end
        w, h = size
        n, = DanGiay.settings
        sheets.each do |s|
          fr = DanGiay.frame(s)
          next unless (fr[5] - n).abs < 1e-6
          spot = DanGiay.free_spot(DanGiay.on_sheet(s).map { |e| e[2] }, w, h, fr[3], fr[4])
          return { sheet: s, fr: fr, at: spot, bad: false } if spot
        end
        o, x, y, pw, _ph, ln = DanGiay.frame(sheets.last)
        p = DanGiay.add(o, DanGiay.mul(x, (pw + 15) * ln * MM))
        p = DanGiay.sub(p, DanGiay.mul(DanGiay.cross(x, y), 1.0 * MM))
        size_new = paper_size
        { sheet: nil, fr: [p, x, y, *size_new, n], at: [DanGiay.margin, DanGiay.margin + DanGiay.band], origin: p, bad: !DanGiay.fits?(w, h, *size_new) }
      end

      def place(tg)
        return unless tg
        return place_real(tg) if DanGiay.real?
        unless DanGiay.fits?(*size, tg[:fr][3], tg[:fr][4])
          tell
          return
        end
        model = Sketchup.active_model
        model.start_operation('Dàn mặt ra giấy', true)
        begin
          sheet = tg[:sheet] || DanGiay.new_sheet(tg[:origin], tg[:fr][1], tg[:fr][2])
          # tờ cũ có thể khác tỷ lệ đang chọn: co mảnh theo tỷ lệ của tờ
          k = DanGiay.settings[0] / DanGiay.frame(sheet)[5]
          segs = @flat.map { |s| s.map { |a, b| [a * k, b * k] } }
          no = DanGiay.add_piece(sheet, segs, tg[:at])
          model.commit_operation
          over = tg[:bad] ? ' (đang CHỒNG lên mảnh khác: Ctrl+Z hoặc kéo bằng Move)' : ''
          @faces_clicked = []
          reset
          @note = format('Đã dàn mảnh P%02d', no) + over + '. Bấm điểm 1/3 cho mảnh tiếp theo.'
          tell
        rescue StandardError => e
          model.abort_operation
          DanGiay.say("Lỗi khi dàn: #{e.message}")
        end
      end

      def place_real(tg)
        model = Sketchup.active_model
        model.start_operation('Dàn mặt kích thước thật', true)
        begin
          _h, face, _t, path = @best
          raise 'mặt đã chọn không còn, bấm lại 3 điểm' unless face.valid? && path.all?(&:valid?)
          tag = DanGiay.move_board(face, path, @pts[0], @axes, @flat_min, @flat, tg[:fr], tg[:at])
          model.commit_operation
          @faces_clicked = []
          reset
          @note = "Đã dời miếng #{tag} xuống mặt phẳng. Bấm điểm 1/3 cho miếng #{DanGiay.next_tag}."
          tell
        rescue StandardError => e
          model.abort_operation
          @faces_clicked = []
          reset
          @note = "Không dời được: #{e.message}."
          tell
        end
      end

      def getExtents
        bb = Sketchup.active_model.bounds
        box = Geom::BoundingBox.new
        box.add(bb.min, bb.max) unless bb.empty?
        if @ghost
          w, h = size
          at = @ghost[:at]
          box.add(DanGiay.world(@ghost[:fr], [at[0], 0].min, [at[1], 0].min), DanGiay.world(@ghost[:fr], [@ghost[:fr][3], w].max, [@ghost[:fr][4], h].max))
        end
        box
      end

      def draw(view)
        @ip.draw(view) if @ip.valid? && !@flat
        @pts.each { |p| view.draw_points([Geom::Point3d.new(*p)], 10, 2, 'red') }
        if @segs3d
          view.line_width = 4
          view.drawing_color = Sketchup::Color.new(255, 120, 0)
          view.draw(GL_LINES, @segs3d.flatten(1).map { |p| Geom::Point3d.new(*p) })
        end
        return unless @ghost
        fr = @ghost[:fr]
        at = @ghost[:at]
        view.line_width = 2
        view.drawing_color = Sketchup::Color.new(@ghost[:bad] ? 230 : 30, 60, @ghost[:bad] ? 60 : 230)
        view.draw(GL_LINES, @flat.flatten(1).map { |a, b| DanGiay.world(fr, at[0] + a, at[1] + b, 0.4) })
        return if @ghost[:sheet] || DanGiay.real?
        view.line_width = 1
        view.drawing_color = Sketchup::Color.new(90, 90, 90)
        view.draw(GL_LINE_LOOP, [[0, 0], [fr[3], 0], [fr[3], fr[4]], [0, fr[4]]].map { |a, b| DanGiay.world(fr, a, b, 0.4) })
      end
    end
  end
end
