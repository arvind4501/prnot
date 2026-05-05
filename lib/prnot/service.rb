# frozen_string_literal: true

require "fileutils"

module Prnot
  class Service
    SERVICE_NAME = "prnot.service"
    SERVICE_DIR = File.join(Dir.home, ".config", "systemd", "user").freeze

    def service_path
      File.join(SERVICE_DIR, SERVICE_NAME)
    end

    def install!
      FileUtils.mkdir_p(SERVICE_DIR)

      prnot_bin = find_executable
      raise Error, "prnot executable not found in PATH" unless prnot_bin

      File.write(service_path, unit_file(prnot_bin))
      systemctl("daemon-reload")
    end

    def enable!
      systemctl("enable", SERVICE_NAME)
    end

    def start!
      systemctl("start", SERVICE_NAME)
    end

    def stop!
      systemctl("stop", SERVICE_NAME)
    end

    def disable!
      systemctl("disable", SERVICE_NAME)
    end

    def uninstall!
      stop! if active?
      disable! if enabled?
      File.delete(service_path) if File.exist?(service_path)
      systemctl("daemon-reload")
    end

    def status
      output = `systemctl --user status #{SERVICE_NAME} 2>&1`
      [$?.success?, output]
    end

    def active?
      system("systemctl", "--user", "is-active", "--quiet", SERVICE_NAME)
    end

    def enabled?
      system("systemctl", "--user", "is-enabled", "--quiet", SERVICE_NAME)
    end

    private

    def find_executable
      path = `which prnot 2>/dev/null`.strip
      return path unless path.empty?

      gem_bin = File.join(Dir.home, ".local", "share", "gem", "ruby", "*", "bin", "prnot")
      Dir.glob(gem_bin).first
    end

    def systemctl(*args)
      system("systemctl", "--user", *args)
    end

    def unit_file(exec_path)
      <<~UNIT
        [Unit]
        Description=prnot — GitHub notification daemon
        After=graphical-session.target
        PartOf=graphical-session.target

        [Service]
        Type=simple
        ExecStart=#{exec_path} daemon
        Restart=on-failure
        RestartSec=30
        Environment=DISPLAY=:0
        Environment=DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/%U/bus

        [Install]
        WantedBy=graphical-session.target
      UNIT
    end
  end
end
