# encoding: UTF-8
# Nút "Đồng bộ GitHub": đẩy/kéo template qua kho RIÊNG TƯ PluginSketchUp bằng git chính thức.
# Đăng nhập do Git Credential Manager mở trình duyệt; tool không thấy, không lưu mật khẩu hay token.
# Không force push, không xoá. shortcut: chỉ đồng bộ thư mục mau_thanh_cong_cu, không đồng bộ plugin.
require 'fileutils'
require 'tmpdir'

module PhucBoTool
  module DongBo
    URL = 'https://github.com/nhohoanglux-prog/PluginSketchUp.git' unless defined?(URL)
    SUB = 'mau_thanh_cong_cu' unless defined?(SUB)

    def self.busy?
      @busy ? true : false
    end

    def self.git_exe
      env = lambda { |k| ENV[k].to_s.tr('\\', '/').dup.force_encoding('UTF-8') }
      list = ["#{env['ProgramFiles']}/Git/cmd/git.exe", "#{env['LOCALAPPDATA']}/Programs/Git/cmd/git.exe"]
      list += Dir.glob("#{env['LOCALAPPDATA']}/GitHubDesktop/app-*/resources/app/git/cmd/git.exe").sort.reverse
      list.find { |f| File.file?(f) } || (system('git', '--version', out: File::NULL, err: File::NULL) ? 'git' : nil)
    end

    def self.log_file
      File.join(Dir.tmpdir, 'PhucDongBo.log')
    end

    # chạy git ở nền, hỏi lại mỗi 0,5 giây để SketchUp không đứng
    def self.run(args, &after)
      pid = Process.spawn({ 'GIT_TERMINAL_PROMPT' => '0' }, @git, *@opts, *args, %i[out err] => [log_file, 'w'])
      poll = lambda do
        done = Process.waitpid2(pid, Process::WNOHANG)
        next PhucBoTool.once(0.5) { poll.call } unless done
        begin
          after.call(done[1].success?, File.read(log_file, mode: 'rb').force_encoding('UTF-8').scrub)
        rescue StandardError => e
          finish("Lỗi đồng bộ: #{e.message}", true)
        end
      end
      PhucBoTool.once(0.5) { poll.call }
    end

    def self.finish(text, error = false)
      @busy = false
      Sketchup.status_text = text
      @done.call(text) if @done
      UI.messagebox(text) if error
    end

    def self.fail_at(step, log)
      finish("Không #{step} được.\n#{log.lines.last(5).join.strip[0, 600]}", true)
    end

    # dir = bản clone đang có ('' nếu chưa); spare = thư mục template cũ trong AppData
    def self.sync(dir, home, spare, &done)
      return if busy?
      @done = done
      @git = git_exe
      return finish('Máy này chưa có git. Cài GitHub Desktop (desktop.github.com) rồi bấm lại.', true) unless @git
      @opts = []
      @opts = ['-c', 'credential.helper=manager'] if `"#{@git}" config --get credential.helper`.to_s.strip.empty?
      @busy = true
      Sketchup.status_text = 'Đang đồng bộ GitHub… lần đầu trình duyệt có thể mở để đăng nhập.'
      return after_clone(dir, spare) unless dir.empty?
      dir = File.join(home, 'Documents', 'GitHub', 'PluginSketchUp')
      FileUtils.mkdir_p(File.dirname(dir))
      run(['clone', URL, dir]) do |ok, log|
        next fail_at('tải kho về', log) unless ok
        Sketchup.write_default('PhucBoTool', 'khodir64', [dir].pack('m0'))
        after_clone(dir, spare)
      end
    end

    def self.after_clone(dir, spare)
      run(['-C', dir, 'remote', 'get-url', 'origin']) do |ok, url|
        next finish("Thư mục kho này không phải kho riêng PluginSketchUp nên không đẩy lên:\n#{dir}", true) unless ok && url =~ /PluginSketchUp/i
        to = File.join(dir, SUB)
        FileUtils.mkdir_p(to)
        if File.directory?(spare) # template lưu lúc máy chưa có kho: chép thêm, không đè
          Dir.children(spare).grep(/\.json\z/i).each do |f|
            f = f.dup.force_encoding('UTF-8')
            FileUtils.cp(File.join(spare, f), File.join(to, f)) unless File.exist?(File.join(to, f))
          end
        end
        send_up(dir, Dir.glob('*.json', base: to).any?)
      end
    end

    def self.send_up(dir, any)
      return pull_push(dir) unless any
      run(['-C', dir, 'add', '--', SUB]) do |ok, log|
        next fail_at('ghi template vào kho', log) unless ok
        run(['-C', dir, 'diff', '--cached', '--quiet', '--', SUB]) do |same, _|
          next pull_push(dir) if same
          who = `"#{@git}" -C "#{dir}" config user.email`.to_s.strip.empty?
          id = who ? ['-c', 'user.name=Bo Tool SketchUp', '-c', 'user.email=botool@localhost'] : []
          run(id + ['-C', dir, 'commit', '-m', 'Template thanh cong cu', '--', SUB]) do |good, out|
            good ? pull_push(dir) : fail_at('lưu thay đổi', out)
          end
        end
      end
    end

    def self.pull_push(dir)
      run(['-C', dir, 'pull', '--rebase', '--autostash']) do |ok, log|
        if ok
          run(['-C', dir, 'push', 'origin', 'HEAD']) do |sent, out|
            sent ? finish('Đã đồng bộ template với GitHub.') : fail_at('đẩy lên GitHub', out)
          end
        else
          run(['-C', dir, 'rebase', '--abort']) { fail_at('lấy bản mới từ GitHub (không mất gì trên máy)', log) }
        end
      end
    end
  end
end
