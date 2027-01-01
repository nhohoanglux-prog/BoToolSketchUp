# Vật đang chọn (id, tên, kích thước và tâm mm): dùng khi nói "cái này, cột kia"
f = lambda { |v| v.to_mm.round }
s = model.selection.to_a
puts "Đang chọn #{s.size} vật"
s.first(30).each do |e|
  b = e.bounds
  n = e.respond_to?(:definition) ? "#{e.name} #{e.definition.name}" : ''
  c = b.center
  puts "id=#{e.persistent_id} #{e.typename} #{n} size=#{f[b.width]}x#{f[b.height]}x#{f[b.depth]} tam=#{f[c.x]},#{f[c.y]},#{f[c.z]}"
end
nil
