# Tóm tắt mô hình (số lượng, kích thước mm, tag) thay cho chụp màn hình
f = lambda { |v| v.to_mm.round }
bb = model.bounds
list = model.entities.grep(Sketchup::Group) + model.entities.grep(Sketchup::ComponentInstance)
names = list.group_by { |e| e.respond_to?(:definition) && !e.definition.group? ? e.definition.name : (e.name.empty? ? '(nhóm)' : e.name) }
puts "Khung: #{f[bb.width]} x #{f[bb.height]} x #{f[bb.depth]} mm"
puts "Mặt rời: #{model.entities.grep(Sketchup::Face).size}; nhóm/component: #{list.size}"
names.sort_by { |_, a| -a.size }.first(30).each { |n, a| b = a[0].bounds; puts "#{n} x#{a.size} (#{f[b.width]}x#{f[b.height]}x#{f[b.depth]})" }
puts "Tag: #{model.layers.map(&:name).first(30).join(', ')}"
nil
