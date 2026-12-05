# encoding: UTF-8
# Tách riêng vùng chọn khỏi các bản copy khác (dùng chung cho các tool đổi vật liệu).
module PhucBoTool
  module TachRieng
    # definition chỉ được dùng bên trong vùng chọn?
    def self.private_def?(d, roots, memo)
      return memo[d] if memo.key?(d)
      memo[d] = true
      memo[d] = d.instances.all? do |i|
        roots[i] || (i.parent.is_a?(Sketchup::ComponentDefinition) && private_def?(i.parent, roots, memo))
      end
    end

    # đi từ trên xuống, chỉ nhân bản những definition còn dùng ở ngoài vùng chọn; trả về số lần tách
    # need (không bắt buộc): chỉ tách những definition mà need trả về true
    def self.run(selection, need = nil)
      roots = {}
      selection.to_a.each { |e| roots[e] = true }
      state = { memo: {}, copies: {}, seen: {}, count: 0, need: need }
      walk(selection.to_a, roots, state)
      state[:count]
    end

    def self.walk(list, roots, st)
      list.each do |e|
        next unless e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
        next if e.locked?
        old = e.definition
        next if st[:need] && !st[:need].call(old)
        unless private_def?(old, roots, st[:memo])
          if e.is_a?(Sketchup::ComponentInstance) && st[:copies][old]
            e.definition = st[:copies][old]
          else
            e.make_unique
            st[:copies][old] = e.definition
          end
          st[:count] += 1
          st[:memo] = {}
        end
        d = e.definition
        next if st[:seen][d]
        st[:seen][d] = true
        walk(d.entities.to_a, roots, st)
      end
    end
  end
end
