# encoding: UTF-8
# Lệnh tắt: mỗi dòng một việc, đơn vị mm. Đỡ token hơn viết Ruby.
require 'json'

module PhucBoTool
  module CauNoiMCP
    module Viec
      def self.dict; 'PhucViec'; end

      # "tuong 0,0 6000,0 day=200" -> ['tuong', {'day'=>'200'}, ['0,0','6000,0']]
      def self.parse(line)
        verb, *rest = line.split
        kv = {}
        pos = rest.reject { |t| t.include?('=') && (kv.store(*t.split('=', 2)) || true) }
        [verb, kv, pos]
      end

      # {cao} hoặc {cao:3000} trong lệnh đã lưu lấy giá trị từ args
      def self.fill(text, args)
        text.gsub(/\{(\w+)(?::([^}]*))?\}/) { args[$1] || $2 || raise("thiếu tham số #{$1}") }
      end

      def self.num(s); Float(s); end

      def self.pt(s, z = 0.0)
        a = s.split(',').map { |v| num(v) }
        raise "điểm sai: #{s}" if a.size < 2
        [a[0], a[1], a[2] || z]
      end

      def self.size(s); s.to_s.split('x').map { |v| num(v) }; end

      # các khối của tường có lỗ, tính theo chiều dài: [từ, đến, đáy, đỉnh]
      def self.pieces(len, high, holes)
        out = []
        x = 0.0
        holes.sort_by(&:first).each do |pos, w, h, sill|
          raise "lỗ vượt tường (dài #{len.round})" if pos < x - 0.1 || pos + w > len + 0.1 || sill + h > high + 0.1
          out << [x, pos, 0.0, high]
          out << [pos, pos + w, 0.0, sill]
          out << [pos, pos + w, sill + h, high]
          x = pos + w
        end
        out << [x, len, 0.0, high]
        out.reject { |a, b, c, d| b - a < 0.5 || d - c < 0.5 }
      end

      def self.p3(x, y, z); Geom::Point3d.new(x.mm, y.mm, z.mm); end

      def self.prism(ents, base, high)
        g = ents.add_group
        f = g.entities.add_face(base.map { |x, y, z| p3(x, y, z) })
        f.reverse! if f.normal.z < 0
        f.pushpull(high.mm)
        g
      end

      # dựng (lại) hình của vật từ thông số lưu trong nhóm
      def self.build(g, d)
        g.entities.clear!
        case d['loai']
        when 'tuong'
          (x1, y1, z), (x2, y2) = d['p']
          len = Math.hypot(x2 - x1, y2 - y1)
          ux, uy = (x2 - x1) / len, (y2 - y1) / len
          nx, ny = -uy * d['day'] / 2, ux * d['day'] / 2
          e1, e2 = d['noi']
          total = len + e1 + e2
          holes = d['lo'].map { |pos, w, h, s| [pos + e1, w, h, s] }
          pieces(total, d['cao'], holes).each do |a, b, lo, hi|
            ax, ay = x1 + ux * (a - e1), y1 + uy * (a - e1)
            bx, by = x1 + ux * (b - e1), y1 + uy * (b - e1)
            prism(g.entities, [[ax + nx, ay + ny, z + lo], [bx + nx, by + ny, z + lo], [bx - nx, by - ny, z + lo], [ax - nx, ay - ny, z + lo]], hi - lo)
          end
        when 'cot'
          x, y, z = d['p']
          w, h = d['c'][0] / 2.0, (d['c'][1] || d['c'][0]) / 2.0
          prism(g.entities, [[x - w, y - h, z], [x + w, y - h, z], [x + w, y + h, z], [x - w, y + h, z]], d['cao'])
        when 'san'
          prism(g.entities, d['p'], d['day'])
        when 'dam'
          (x1, y1, z), (x2, y2) = d['p']
          len = Math.hypot(x2 - x1, y2 - y1)
          nx, ny = -(y2 - y1) / len * d['c'][0] / 2, (x2 - x1) / len * d['c'][0] / 2
          prism(g.entities, [[x1 + nx, y1 + ny, z], [x2 + nx, y2 + ny, z], [x2 - nx, y2 - ny, z], [x1 - nx, y1 - ny, z]], d['c'][1])
        end
        g.set_attribute(dict, 'd', JSON.generate(d))
        g
      end

      def self.make(model, data)
        g = model.active_entities.add_group
        g.name = data['loai']
        build(g, data)
      end

      def self.targets(model, token)
        return model.selection.to_a.tap { |a| raise 'chưa chọn vật nào' if a.empty? } if token == 'sel'
        token.to_s.split(',').map do |t|
          model.find_entity_by_persistent_id(t.delete('#').to_i) || raise("không có vật #{t}")
        end
      end

      def self.data(e)
        s = e.get_attribute(dict, 'd')
        s && JSON.parse(s)
      end

      def self.vec(s)
        x, y, z = pt(s)
        Geom::Vector3d.new(x.mm, y.mm, z.mm)
      end

      # dời/chép vật của mình thì thông số lưu trong nhóm cũng phải dời theo
      def self.shift(e, s)
        d = data(e) or return
        dx, dy, dz = pt(s)
        move = ->(p) { [p[0] + dx, p[1] + dy, p[2] + dz] }
        d['p'] = d['p'][0].is_a?(Array) ? d['p'].map(&move) : move.(d['p'])
        e.set_attribute(dict, 'd', JSON.generate(d))
      end

      def self.resize(e, kv)
        d = data(e)
        if d
          d['c'] = size(kv['c']) if kv['c']
          %w[day cao].each { |k| d[k] = num(kv[k]) if kv[k] }
          return build(e, d)
        end
        # vật vẽ tay: co giãn quanh tâm đáy theo hộp bao
        b = e.bounds
        now = [b.width.to_mm, b.height.to_mm, b.depth.to_mm]
        want = size(kv['size'] || kv['c'])
        want[2] ||= num(kv['cao']) if kv['cao']
        s = now.each_with_index.map { |v, i| want[i] && v > 0 ? want[i] / v : 1.0 }
        base = Geom::Point3d.new(b.center.x, b.center.y, b.min.z)
        e.parent.entities.transform_entities(Geom::Transformation.scaling(base, *s), e)
      end

      def self.step(model, line, out, made)
        verb, kv, pos = parse(line)
        z = num(kv['z'] || 0)
        case verb
        when 'tuong'
          pts = pos.map { |s| pt(s, z) }
          raise 'tuong cần ít nhất 2 điểm' if pts.size < 2
          t = num(kv['day'] || 200)
          closed = pts.size > 2 && pts.first == pts.last
          pts.each_cons(2).with_index do |(a, b), i|
            join = [closed || i > 0, closed || i < pts.size - 2].map { |j| j ? t / 2 : 0.0 }
            made << make(model, 'loai' => 'tuong', 'p' => [a, b], 'day' => t, 'cao' => num(kv['cao'] || 3000), 'noi' => join, 'lo' => [])
          end
        when 'cot'
          pos.each { |s| made << make(model, 'loai' => 'cot', 'p' => pt(s, z), 'c' => size(kv['c'] || '200x200'), 'cao' => num(kv['cao'] || 3000)) }
        when 'san'
          made << make(model, 'loai' => 'san', 'p' => pos.map { |s| pt(s, z) }, 'day' => num(kv['day'] || 150))
        when 'dam'
          pos.map { |s| pt(s, z) }.each_cons(2) { |a, b| made << make(model, 'loai' => 'dam', 'p' => [a, b], 'c' => size(kv['c'] || '200x400')) }
        when 'lo' # lo #id vị_trí rộng cao [be=900]
          targets(model, pos[0]).each do |e|
            d = data(e)
            raise 'lo chỉ khoét tường dựng bằng lệnh tuong' unless d && d['loai'] == 'tuong'
            d['lo'] << [num(pos[1]), num(pos[2]), num(pos[3]), num(kv['be'] || 0)]
            build(e, d)
          end
        when 'doi'
          targets(model, pos[0]).each do |e|
            e.parent.entities.transform_entities(Geom::Transformation.translation(vec(pos[1])), e)
            shift(e, pos[1])
          end
        when 'chep'
          targets(model, pos[0]).each do |e|
            dx, dy, dz = pt(pos[1])
            (1..num(kv['n'] || 1).to_i).each do |i|
              off = "#{dx * i},#{dy * i},#{dz * i}"
              c = e.copy
              c.parent.entities.transform_entities(Geom::Transformation.translation(vec(off)), c)
              shift(c, off)
              made << c
            end
          end
        when 'xoay'
          targets(model, pos[0]).each do |e|
            e.parent.entities.transform_entities(Geom::Transformation.rotation(e.bounds.center, Geom::Vector3d.new(0, 0, 1), num(pos[1]).degrees), e)
            e.delete_attribute(dict) # hết khớp thông số: từ đây coi như vật vẽ tay
          end
        when 'co'
          targets(model, pos[0]).each { |e| resize(e, kv) }
        when 'xoa'
          targets(model, pos[0]).each(&:erase!)
        when 'tom', 'chon'
          out << capture(model, CauNoiMCP.commands[verb == 'tom' ? 'tom_tat' : 'dang_chon'], {})
        when 'ds'
          out << CauNoiMCP.commands.map { |n, f| "@#{n}: #{CauNoiMCP.describe(f)}" }.join("\n")
        when /\A@(.+)/
          path = CauNoiMCP.commands[$1] or raise("không có lệnh #{$1}")
          out << capture(model, path, kv)
        else
          raise "không hiểu lệnh #{verb}"
        end
      end

      def self.capture(model, path, args)
        old = $stdout
        $stdout = StringIO.new
        b = CauNoiMCP.clean_binding
        b.local_variable_set(:model, model)
        b.local_variable_set(:args, args)
        value = eval(File.read(path, encoding: 'UTF-8'), b, 'mcp', 1) # rubocop:disable Security/Eval
        text = $stdout.string
        text += value.to_s unless value.nil?
        text.strip
      ensure
        $stdout = old
      end

      def self.lines(model, text, args = {})
        out = []
        made = []
        fill(text, args).each_line.map(&:strip).reject { |l| l.empty? || l.start_with?('#') }.each_with_index do |l, i|
          step(model, l, out, made)
        rescue StandardError => e
          raise "dòng #{i + 1} (#{l}): #{e.message}"
        end
        out << 'ok ' + made.map { |g| "##{g.persistent_id}" }.join(' ') unless made.empty?
        out.reject(&:empty?).empty? ? 'ok' : out.reject(&:empty?).join("\n")
      end
    end
  end
end
