// Giao diện: gắn vào <div id="skp2dae">. Chạy hoàn toàn trong trình duyệt.
(function () {
  var box = document.getElementById('skp2dae');
  if (!box) return;
  box.innerHTML =
    '<label class="cd" id="s2d-drop" style="display:block;border:2px dashed var(--line);text-align:center;padding:32px 16px;cursor:pointer">' +
    '<b>Kéo file .skp hoặc .skb vào đây</b><span style="display:block">hoặc bấm để chọn file</span>' +
    '<input type="file" id="s2d-file" accept=".skp,.skb" hidden></label>' +
    '<p id="s2d-msg" role="status" aria-live="polite"></p>' +
    '<button type="button" id="s2d-save" class="chip" hidden>Tải file .zip (.dae + ảnh vật liệu)</button>';
  var $ = function (i) { return document.getElementById(i); };
  var drop = $('s2d-drop'), msg = $('s2d-msg'), save = $('s2d-save'), worker, timer, out;
  var downloads = window.claude && window.claude.use ? window.claude.use('downloads') : Promise.resolve(null);
  function say(t) { msg.textContent = t; }
  function stop() { clearInterval(timer); if (worker) worker.terminate(); worker = null; }
  function fail(t) { stop(); say('Không đổi được: ' + t); }
  function run(file) {
    if (!file) return;
    stop(); out = null; save.hidden = true;
    var m = file.name.match(/^(.*)\.(skp|skb)$/i);
    if (!m) return say('Chỉ nhận file .skp hoặc .skb. File .zip thì giải nén trước.');
    var name = m[1].replace(/[^\p{L}\p{N} ._-]/gu, '_') || 'mo-hinh', t0 = Date.now();
    var tick = function () { say('Đang đổi ' + file.name + '… ' + Math.round((Date.now() - t0) / 1000) + ' giây (file nặng có thể lâu)'); };
    tick(); timer = setInterval(tick, 1000);
    try { worker = new Worker('tool/skp-worker.js'); } catch (e) { return fail('trình duyệt không chạy được bộ chuyển đổi.'); }
    var w = worker;
    w.onerror = function () { fail('bộ chuyển đổi bị dừng (có thể file quá nặng so với máy).'); };
    w.onmessage = function (e) {
      var r = e.data;
      if (r.error) return fail(r.error);
      stop();
      out = { filename: name + '-dae.zip', data: new Blob([r.zip], { type: 'application/zip' }) };
      var size = r.size ? ' Kích thước: ' + r.size.map(function (v) { return v.toFixed(2).replace('.', ','); }).join(' × ') + ' m (rộng × sâu × cao).' : '';
      say('Xong: ' + r.materials + ' vật liệu, ' + r.textures + ' ảnh vật liệu.' + size + ' Đối chiếu kích thước này với mô hình gốc.');
      save.hidden = false;
    };
    file.arrayBuffer().then(function (buf) { if (w === worker) w.postMessage({ buffer: buf, name: name }, [buf]); },
      function () { fail('không đọc được file.'); });
  }
  $('s2d-file').onchange = function () { run(this.files[0]); this.value = ''; };
  drop.ondragover = function (e) { e.preventDefault(); };
  drop.ondrop = function (e) { e.preventDefault(); run(e.dataTransfer.files[0]); };
  save.onclick = function () {
    downloads.then(function (d) {
      if (!d) return say('Trang này chưa cho tải file. Mở bằng link claude.ai khi đã đăng nhập tài khoản chủ trang.');
      return d.save(out).then(function () { say('Đã lưu ' + out.filename + '. Giải nén rồi mở file .dae.'); });
    }).catch(function (e) { say(e && e.code === 'declined' ? 'Bạn đã huỷ tải.' : 'Chưa tải được (' + (e && e.code || e) + ').'); });
  };
})();
