# encoding: UTF-8
# @name: Hoán đổi tầng 2 khối
# @group: Mô hình
# @desc: Chọn 2 khối chung cư rồi bấm: đổi số tầng cho nhau, giữ chỗ, góc, hướng. Không chọn gì rồi bấm: xoá các khối đã ẩn.
# @version: 1.2.1
# @date: 2026-12-10
# @icon: refresh-cw
# @keepopen: true
# @module: PhucBoTool::HoanDoiTang
module PhucBoTool
  module HoanDoiTang
    DIR = File.dirname(__FILE__) unless defined?(DIR)

    # nạp khoi.rb: file tự chạy hoan_doi khi chọn đúng 2 khối (khối do Binh_khoi_Nhi_mat_bang_moi.rb dựng)
    def self.show
      old = $VERBOSE; $VERBOSE = nil   # nạp lại nhiều lần thì bỏ cảnh báo hằng số
      load File.join(DIR, 'khoi.rb')
    ensure
      $VERBOSE = old
    end
  end
end
