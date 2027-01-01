# encoding: UTF-8
# @name: Cầu nối Claude (MCP)
# @group: Kết nối
# @desc: Cho Claude Desktop chạy lệnh trên mô hình đang mở. Bấm để bật hoặc tắt.
# @version: 1.2.0
# @date: 2027-01-01
# @icon: link
# @module: PhucBoTool::CauNoiMCP
# @keywords: mcp, claude, ket noi, cau noi, ai
require 'sketchup.rb'
require 'socket'
require 'json'
require 'fileutils'
require 'securerandom'
require 'stringio'

module PhucBoTool
  module CauNoiMCP
    def self.port; 9877; end
    def self.pref; 'PhucCauNoiMCP'; end

    def self.dir
      base = (ENV['APPDATA'] || Dir.home).dup.force_encoding('UTF-8')
      File.join(base.tr('\\', '/'), 'BoToolSketchUp', 'mcp')
    end

    def self.cmd_dir; File.join(dir, 'lenh'); end
    def self.builtin_dir; File.join(__dir__, 'lenh_san'); end

    # lệnh có sẵn trong Bộ Tool + lệnh đã lưu (lệnh đã lưu trùng tên thì được ưu tiên)
    def self.commands
      h = {}
      [builtin_dir, cmd_dir].each do |d|
        Dir.glob('*.rb', base: d).sort.each { |f| h[f.sub(/\.rb\z/, '')] = File.join(d, f) } if Dir.exist?(d)
      end
      h
    end

    def self.describe(path)
      File.open(path, 'r:UTF-8', &:gets).to_s.sub(/\A#\s*/, '').strip
    end
    def self.running?; !@server.nil?; end

    def self.start
      return true if running?
      FileUtils.mkdir_p(cmd_dir)
      @server = TCPServer.new('127.0.0.1', port)
      @token = SecureRandom.hex(16)
      File.write(File.join(dir, 'token.txt'), @token)
      @timer = UI.start_timer(0.2, true) { poll }
      true
    rescue StandardError => e
      stop
      puts "Cầu nối Claude: không bật được: #{e.message}"
      false
    end

    def self.stop
      UI.stop_timer(@timer) if @timer
      @server.close if @server
      @timer = @server = @token = nil
    end

    # đồng hồ có thể chạy lại khi lệnh đang mở hộp thoại: @busy chặn chạy chồng
    def self.poll
      return if @busy || !@server
      sock = begin
        @server.accept_nonblock
      rescue IO::WaitReadable, Errno::EINTR
        return
      end
      @busy = true
      begin
        line = read_line(sock)
        sock.write(JSON.generate(handle(line)) + "\n") if line
      rescue StandardError => e
        puts "Cầu nối Claude: #{e.message}"
      ensure
        sock.close
        @busy = false
      end
    end

    def self.read_line(sock)
      data = ''.b
      limit = Time.now + 2
      until data.include?("\n")
        return nil if Time.now > limit || data.bytesize > 500_000
        next unless IO.select([sock], nil, nil, 0.2)
        data << sock.readpartial(65_536)
      end
      data.force_encoding('UTF-8')
    rescue EOFError
      nil
    end

    def self.handle(line)
      req = JSON.parse(line)
      return { 'ok' => false, 'text' => 'Sai token: tắt rồi bật lại cầu nối trong SketchUp.' } unless @token && req['token'] == @token
      return { 'ok' => false, 'text' => 'Lệnh quá hạn, không chạy.' } if req['expires'] && Time.now.to_f * 1000 > req['expires']
      case req['cmd']
      when 'viec' then viec(req['v'].to_s, req['save_as'])
      when 'lenh' then saved(req['name'], req['args'])
      else ruby(req['code'].to_s, req['save_as'], req['desc'])
      end
    rescue JSON::ParserError
      { 'ok' => false, 'text' => 'Yêu cầu không đọc được.' }
    end

    def self.cmd_path(name)
      File.join(cmd_dir, "#{name}.rb") if name.to_s =~ /\A[A-Za-z0-9_-]{1,60}\z/
    end

    def self.ruby(code, save_as, desc)
      return { 'ok' => false, 'text' => 'Tên lệnh chỉ gồm chữ không dấu, số, _ và -.' } if save_as && !cmd_path(save_as)
      res = run(code, {}, save_as || 'ruby')
      if res['ok'] && save_as
        save(save_as, desc, code)
        res['text'] += "\nĐã lưu lệnh: #{save_as}"
      end
      res
    end

    # lệnh tắt được gói thành mã Ruby để nút "Lệnh đã lưu" chạy lại được y như lệnh thường
    def self.viec(text, save_as)
      load File.join(__dir__, 'viec.rb')
      ruby("PhucBoTool::CauNoiMCP::Viec.lines(model, <<'VIEC', args)\n#{text}\nVIEC\n", save_as, text.lines.first.to_s.strip)
    end

    def self.save(name, desc, code)
      path = cmd_path(name)
      FileUtils.mkdir_p(cmd_dir)
      if File.exist?(path) # không xoá: cất bản cũ
        old = File.join(dir, '_to_delete')
        FileUtils.mkdir_p(old)
        FileUtils.mv(path, File.join(old, "#{name}_#{Time.now.strftime('%Y%m%d_%H%M%S_%L')}.rb"))
      end
      File.open(path, 'w:UTF-8') { |f| f.write("# #{desc.to_s.gsub(/\s+/, ' ')}\n#{code}") }
    end

    def self.saved(name, args)
      if name.to_s.empty?
        list = commands.map { |n, f| "#{n}: #{describe(f)}" }
        return { 'ok' => true, 'text' => list.empty? ? 'Chưa có lệnh nào.' : list.join("\n") }
      end
      path = commands[name.to_s]
      return { 'ok' => false, 'text' => "Không có lệnh #{name}." } unless path
      run(File.read(path, encoding: 'UTF-8'), args.is_a?(Hash) ? args : {}, name)
    end

    # binding sạch: code của Claude đặt tên biến trùng (old, out, res...) không làm hỏng $stdout
    def self.clean_binding
      Object.new.instance_eval { binding }
    end

    def self.run(code, args, label)
      model = Sketchup.active_model
      load File.join(__dir__, 'viec.rb') if code.include?('CauNoiMCP::Viec')
      b = clean_binding
      b.local_variable_set(:args, args)
      b.local_variable_set(:model, model)
      old = $stdout
      out = StringIO.new
      open = false
      begin
        $stdout = out
        open = model.start_operation("MCP: #{label}", true)
        value = eval(code, b, 'mcp', 1) # rubocop:disable Security/Eval
        model.commit_operation if open
        shown = value.is_a?(String) ? value : ("=> #{value.inspect}" unless value.nil?)
        text = "#{out.string}#{shown}"
        res = { 'ok' => true, 'text' => clip(text.empty? ? 'ok' : text) }
      rescue Exception => e # rubocop:disable Lint/RescueException (lỗi cú pháp, exit... đều phải trả về Claude)
        model.abort_operation if open
        at = Array(e.backtrace).grep(/\Amcp:/).first.to_s[/\Amcp:\d+/]
        res = { 'ok' => false, 'text' => clip("#{e.class}: #{e.message} #{at}") }
      ensure
        $stdout = old
      end
      log(label, code, res)
      res
    end

    def self.clip(s)
      s = s.dup.force_encoding('UTF-8').scrub
      s.length > 2000 ? "#{s[0, 2000]}…(cắt bớt)" : s
    end

    def self.log(label, code, res)
      FileUtils.mkdir_p(dir)
      File.open(File.join(dir, 'nhat_ky.txt'), 'a:UTF-8') do |f|
        f.puts "--- #{Time.now} #{label} #{res['ok'] ? 'OK' : 'LỖI'}", code, res['text'][0, 300]
      end
    rescue StandardError
      nil
    end

    def self.auto?
      Sketchup.read_default(pref, 'auto', false) == true
    end

    def self.show
      if running?
        return unless UI.messagebox("Cầu nối Claude đang BẬT.\nTắt cầu nối?", MB_YESNO) == IDYES
        stop
        Sketchup.write_default(pref, 'auto', false)
        UI.messagebox('Đã tắt cầu nối.')
      elsif start
        Sketchup.write_default(pref, 'auto', UI.messagebox("Đã BẬT cầu nối Claude.\nTự bật mỗi khi mở SketchUp?", MB_YESNO) == IDYES)
      else
        UI.messagebox("Không bật được cầu nối (cổng #{port} có thể đang bận do một SketchUp khác).")
      end
    end
  end
end
