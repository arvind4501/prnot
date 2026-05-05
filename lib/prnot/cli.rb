# frozen_string_literal: true

require "thor"

module Prnot
  class CLI < Thor
    default_command :list

    class_option :config, type: :string, desc: "Path to config file"

    desc "list", "Show notifications (default)"
    option :format, type: :string, default: "human", enum: %w[human json oneline], desc: "Output format"
    option :all, type: :boolean, default: false, desc: "Include noise bucket"
    def list
      cache = Cache.new
      presenter = Presenter.new(cache)
      notifications = cache.notifications

      output = presenter.format(notifications, style: options[:format], include_noise: options[:all])
      $stdout.write(output)
    end

    desc "open [N]", "Open Nth notification in browser (1-indexed)"
    def open(n = "1")
      cache = Cache.new
      notifications = cache.notifications
      idx = n.to_i - 1

      if idx < 0 || idx >= notifications.size
        $stderr.puts "No notification at position #{n}. You have #{notifications.size}."
        exit 1
      end

      notification = notifications[idx]
      url = notification.browser_url

      unless url
        $stderr.puts "No browser URL for this notification."
        exit 1
      end

      system("xdg-open", url)
    end

    desc "read [ID]", "Mark notification(s) as read"
    option :all, type: :boolean, default: false, desc: "Mark all as read"
    def read(id = nil)
      config = load_config!
      client = Client.new(config)
      cache = Cache.new

      if options[:all]
        client.mark_all_read!
        cache.clear!
        puts "All marked as read."
      elsif id
        client.mark_read!(id)
        cache.mark_seen!([id])
        puts "Marked #{id} as read."
      else
        $stderr.puts "Provide a notification ID or use --all"
        exit 1
      end
    end

    desc "count", "Print unread count (for scripts)"
    def count
      puts active_count
    end

    desc "badge", "Print [N] badge if >0, empty if 0 (for PS1/tmux)"
    option :tmux, type: :boolean, default: false, desc: "tmux-compatible output"
    def badge
      active = active_count

      if active > 0
        if options[:tmux]
          print "#[fg=red][#{active}]#[default]"
        else
          print "\e[31m[#{active}]\e[0m"
        end
      end
    end

    desc "daemon", "Run in foreground (used by systemd)"
    def daemon
      config = load_config!
      Daemon.new(config).run
    end

    desc "init", "Create config at ~/.config/prnot/config.yml"
    def init
      path = Config.init!
      puts "Config created at #{path}"
      puts "Add your GitHub token or set GITHUB_TOKEN env var."
    end

    desc "setup", "Install and start systemd user service"
    def setup
      load_config!
      service = Service.new
      service.install!
      service.enable!
      service.start!

      puts "prnot service started."
      puts "  Status:  systemctl --user status prnot"
      puts "  Logs:    journalctl --user -u prnot -f"
      puts "  Stop:    prnot teardown"
    end

    desc "teardown", "Stop and remove systemd service"
    def teardown
      Service.new.uninstall!
      puts "prnot service removed."
    end

    desc "status", "Show daemon status"
    def status
      running, output = Service.new.status
      puts output
      exit(running ? 0 : 1)
    end

    desc "version", "Print version"
    def version
      puts "prnot #{VERSION}"
    end

    map %w[-v --version] => :version

    private

    def active_count
      cache = Cache.new
      cache.notifications.count { |n| cache.bucket_for(n.id) != :noise }
    end

    def load_config!
      path = options[:config] || Prnot::CONFIG_FILE
      config = Config.new(path)
      unless config.valid?
        $stderr.puts "No valid token. Run: prnot init (or set GITHUB_TOKEN)"
        exit 1
      end
      config
    end
  end
end
