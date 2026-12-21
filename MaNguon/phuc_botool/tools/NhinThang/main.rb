# encoding: UTF-8
# @name: Nhìn thẳng góc mặt
# @group: Mô hình
# @desc: Bấm vào một mặt phẳng, màn hình quay về nhìn thẳng góc với mặt đó. Bấm tiếp mặt khác, Esc để thoát.
# @keywords: nhìn thẳng, vuông góc, mặt phẳng, camera, quay view, align view, look at face, normal
# @version: 1.0.0
# @date: 2026-12-21
# @icon: scan-line
# @module: PhucBoTool::NhinThang

module PhucBoTool
  module NhinThang
    # Tính camera nhìn thẳng góc vào mặt: giữ khoảng cách, kiểu chiếu (song song/phối cảnh) hiện tại.
    # Trả [eye, target, up]. normal: pháp tuyến trong toạ độ thế giới; point: điểm bấm; cam: camera hiện tại.
    def self.look_at(normal, point, cam)
      n = normal.normalize
      n = n.reverse if n.dot(cam.direction) > 0 # pháp tuyến hướng về phía người xem
      dist = cam.eye.distance(point)
      dist = 10.0 if dist < 1.0
      eye = point.offset(n, dist)
      z = Geom::Vector3d.new(0, 0, 1)
      up = z - Geom::Vector3d.new(n.x * z.dot(n), n.y * z.dot(n), n.z * z.dot(n))
      if up.length < 0.001 # mặt nằm ngang: lấy hướng "lên" của camera hiện tại chiếu vào mặt
        cu = cam.up
        up = cu - Geom::Vector3d.new(n.x * cu.dot(n), n.y * cu.dot(n), n.z * cu.dot(n))
        up = Geom::Vector3d.new(0, 1, 0) if up.length < 0.001
      end
      [eye, point, up.normalize]
    end

    class Picker
      def activate
        @ip = Sketchup::InputPoint.new
        @note = ''
        status
      end

      def status
        Sketchup.status_text = "#{@note} Bấm vào một MẶT PHẲNG để nhìn thẳng góc (Esc: thoát)".strip
      end

      def resume(view)
        status
      end

      def onCancel(_reason, _view)
        Sketchup.active_model.select_tool(nil)
      end

      def onMouseMove(_flags, x, y, view)
        @ip.pick(view, x, y)
        view.tooltip = @ip.tooltip
      end

      def onSetCursor
        false
      end

      def onLButtonDown(_flags, x, y, view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        face = ph.picked_face
        unless face
          @note = 'Chỗ đó không phải mặt phẳng.'
          status
          return
        end
        @ip.pick(view, x, y)
        tr = begin
          ph.transformation_at(0) || Geom::Transformation.new
        rescue StandardError
          Geom::Transformation.new
        end
        normal = face.normal.transform(tr)
        point = @ip.valid? ? @ip.position : face.bounds.center.transform(tr)
        eye, target, up = NhinThang.look_at(normal, point, view.camera)
        view.camera.set(eye, target, up)
        view.invalidate
        @note = 'Đã quay.'
        status
      rescue StandardError => e
        UI.messagebox("Không quay được: #{e.message}")
      end
    end

    def self.show
      Sketchup.active_model.select_tool(Picker.new)
    end
  end
end
