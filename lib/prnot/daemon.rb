# frozen_string_literal: true

module Prnot
  class Daemon
    def initialize(config)
      @config = config
      @cache = Cache.new
      @client = Client.new(config)
      @classifier = Classifier.new(config)
      @notifier = Notifier.new
      @running = false
    end

    def run
      @running = true
      trap("TERM") { @running = false }
      trap("INT") { @running = false }

      log "WARNING: notify-send not found" unless @notifier.available?
      log "started (polling every #{@config.refresh_seconds}s)"

      poll
      while @running
        sleep_interruptible(@config.refresh_seconds)
        poll if @running
      end

      log "stopped"
    end

    private

    def poll
      notifications = @client.notifications
      sorted, bucket_map = @classifier.classify(notifications)

      unseen = sorted.reject { |n| @cache.seen?(n.id) }
      unseen_ids = unseen.map(&:id)

      unseen.each do |n|
        bucket = bucket_map[n.id.to_s]
        next if bucket == :noise

        @notifier.send_notification(n, bucket: bucket)
      end

      @cache.write!(sorted, bucket_map, new_seen_ids: unseen_ids)

      log "#{unseen.size} new" if unseen.any?
    rescue Octokit::Unauthorized
      log "ERROR: invalid GitHub token"
    rescue Octokit::TooManyRequests => e
      wait = e.response_headers&.dig("retry-after")&.to_i || 60
      log "rate limited, waiting #{wait}s"
      sleep_interruptible(wait)
    rescue StandardError => e
      log "error: #{e.message}"
    end

    def sleep_interruptible(seconds)
      seconds.to_i.times do
        break unless @running

        sleep 1
      end
    end

    def log(msg)
      $stdout.puts "prnot: #{msg}"
      $stdout.flush
    end
  end
end
