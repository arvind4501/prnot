# frozen_string_literal: true

require "yaml"
require "fileutils"

module Prnot
  class Config
    TEMPLATE = <<~YAML
      # GitHub token (or set GITHUB_TOKEN env var)
      # Needs 'notifications' scope
      token: GITHUB_TOKEN

      # Poll interval
      refresh: 60s

      # Repos to watch (empty = all you participate in)
      # repos:
      #   - org/repo

      # Mute notifications by reason
      # mute:
      #   - ci_activity
      #   - subscribed
    YAML

    attr_reader :path

    def initialize(path = Prnot::CONFIG_FILE)
      @path = path
      @data = load_config
    end

    def token
      @data["token"] || ENV["GITHUB_TOKEN"]
    end

    def refresh_seconds
      parse_duration(@data.fetch("refresh", "60s"))
    end

    def repos
      @data.fetch("repos", [])
    end

    def mute
      @data.fetch("mute", [])
    end

    def valid?
      t = token
      t && !t.empty? && t != "GITHUB_TOKEN"
    end

    def self.init!
      FileUtils.mkdir_p(File.dirname(Prnot::CONFIG_FILE))
      raise Error, "Config already exists at #{Prnot::CONFIG_FILE}" if File.exist?(Prnot::CONFIG_FILE)

      File.write(Prnot::CONFIG_FILE, TEMPLATE)
      File.chmod(0o600, Prnot::CONFIG_FILE)
      Prnot::CONFIG_FILE
    end

    private

    def load_config
      return {} unless File.exist?(@path)

      YAML.safe_load_file(@path) || {}
    end

    def parse_duration(str)
      case str.to_s
      when /\A(\d+)s\z/ then ::Regexp.last_match(1).to_i
      when /\A(\d+)m\z/ then ::Regexp.last_match(1).to_i * 60
      when /\A(\d+)h\z/ then ::Regexp.last_match(1).to_i * 3600
      else 60
      end
    end
  end
end
