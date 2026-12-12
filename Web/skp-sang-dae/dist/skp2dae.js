// Giao diện: gắn vào <div id="skp2dae">. Chạy hoàn toàn trong trình duyệt.
(function () {
  var box = document.getElementById('skp2dae');
  if (!box) return;
  box.innerHTML =
    '<label class="cd" id="s2d-drop" style="display:block;border:2px dashed var(--line);text-align:center;padding:32px 16px;cursor:pointer">' +
    '<b>Kéo một hoặc nhiều file .skp, .skb vào đây</b><span style="display:block">hoặc bấm để chọn file</span>' +
    '<input type="file" id="s2d-file" accept=".skp,.skb" multiple hidden></label>' +
    '<p><label><input type="checkbox" id="s2d-merge"> Gộp các file vào một file .dae (mỗi mô hình một khối riêng, xếp cách nhau 1 m)</label></p>' +
    '<p id="s2d-msg" role="status" aria-live="polite"></p><ul id="s2d-list"></ul>' +
    '<p><button type="button" id="s2d-text" class="chip" hidden>Tải bản cho Claude đọc (.txt, gọn)</button> ' +
    '<button type="button" id="s2d-dae" class="chip" hidden>Tải DAE, không nén (.dae.txt)</button> ' +
    '<button type="button" id="s2d-save" class="chip" hidden>Tải .zip (.dae + ảnh vật liệu)</button></p>';
  var $ = function (i) { return document.getElementById(i); };
  var drop = $('s2d-drop'), msg = $('s2d-msg'), save = $('s2d-save'), textBtn = $('s2d-text'), daeBtn = $('s2d-dae'), worker, timer, out;
  var downloads = window.claude && window.claude.use ? window.claude.use('downloads') : Promise.resolve(null);
  function say(t) { msg.textContent = t; }
  function stop() { clearInterval(timer); if (worker) worker.terminate(); worker = null; }
  function fail(t) { stop(); say('Không đổi được: ' + t); }
  var last = [];
  function item(t) { var li = document.createElement('li'); li.textContent = t; $('s2d-list').appendChild(li); }
  function dims(s) { return s ? s.map(function (v) { return v.toFixed(2).replace('.', ','); }).join(' × ') + ' m (rộng × sâu × cao)' : 'không rõ kích thước'; }
  function run(files) {
    if (!files.length) return;
    stop(); out = null; save.hidden = textBtn.hidden = daeBtn.hidden = true; $('s2d-list').textContent = ''; last = files;
    var picked = [];
    files.forEach(function (f) {
      var m = f.name.match(/^(.*)\.(skp|skb)$/i);
      if (m) picked.push({ file: f, name: m[1].replace(/[^\p{L}\p{N} ._-]/gu, '_') || 'mo-hinh' });
      else item('Bỏ qua ' + f.name + ': chỉ nhận .skp, .skb (file .zip thì giải nén trước).');
    });
    if (!picked.length) return say('Chưa có file .skp hoặc .skb nào.');
    var merge = $('s2d-merge').checked, t0 = Date.now(), k = 0;
    var tick = function () { say('Đang đổi file ' + (k + 1) + '/' + picked.length + ': ' + picked[k].file.name + '… ' + Math.round((Date.now() - t0) / 1000) + ' giây'); };
    tick(); timer = setInterval(tick, 1000);
    try { worker = new Worker('tool/skp-worker.js'); } catch (e) { return fail('trình duyệt không chạy được bộ chuyển đổi.'); }
    var w = worker;
    w.onerror = function () { fail('bộ chuyển đổi bị dừng (có thể file quá nặng so với máy; thử ít file hơn).'); };
    w.onmessage = function (e) {
      var r = e.data;
      if (r.progress != null) { k = r.progress; return tick(); }
      if (r.error) return fail(r.error);
      stop();
      var base = r.filename.replace(/-dae\.zip$/, '');
      out = {
        zip: { filename: r.filename, data: new Blob([r.zip], { type: 'application/zip' }) },
        text: { filename: base + '-cho-claude.txt', data: new Blob([r.text], { type: 'text/plain' }) },
        dae: r.dae && { filename: base + '.dae.txt', data: new Blob([r.dae], { type: 'text/plain' }) }
      };
      r.models.forEach(function (m) { item(m.name + ': ' + dims(m.size) + ', ' + m.materials + ' vật liệu, ' + m.textures + ' ảnh.'); });
      r.failed.forEach(function (f) { item('LỖI ' + f.name + ': ' + f.error); });
      say('Xong ' + r.models.length + '/' + picked.length + ' file' + (r.merged ? ', đã gộp một file' : '') + '. Đối chiếu kích thước với mô hình gốc.');
      textBtn.hidden = false;
      daeBtn.hidden = !out.dae;
      // một .dae không có ảnh vật liệu thì không cần .zip
      save.hidden = !!out.dae && !r.models.some(function (m) { return m.textures; });
      if (out.dae) item('File .dae nặng ' + (r.dae.length / 1048576).toFixed(1).replace('.', ',') + ' MB. Muốn mở trong SketchUp thì xoá đuôi .txt. Gửi Claude đọc thì dùng bản .txt gọn.');
    };
    Promise.all(picked.map(function (p) { return p.file.arrayBuffer().then(function (b) { return { name: p.name, buffer: b }; }); }))
      .then(function (list) { if (w === worker) w.postMessage({ files: list, merge: merge }, list.map(function (x) { return x.buffer; })); },
        function () { fail('không đọc được file.'); });
  }
  $('s2d-file').onchange = function () { run(Array.from(this.files)); this.value = ''; };
  drop.ondragover = function (e) { e.preventDefault(); };
  drop.ondrop = function (e) { e.preventDefault(); run(Array.from(e.dataTransfer.files)); };
  $('s2d-merge').onchange = function () { run(last); };
  function give(kind) {
    downloads.then(function (d) {
      if (!d) return say('Trang này chưa cho tải file. Mở bằng link claude.ai khi đã đăng nhập tài khoản chủ trang.');
      var file = out[kind];
      return d.save(file).then(function () { say('Đã lưu ' + file.filename + '.'); });
    }).catch(function (e) { say(e && e.code === 'declined' ? 'Bạn đã huỷ tải.' : 'Chưa tải được (' + (e && e.code || e) + ').'); });
  }
  save.onclick = function () { give('zip'); };
  textBtn.onclick = function () { give('text'); };
  daeBtn.onclick = function () { give('dae'); };
})();
