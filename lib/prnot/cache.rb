# frozen_string_literal: true

require "json"
require "fileutils"

module Prnot
  class Cache
    def initialize(path = Prnot::CACHE_FILE)
      @path = path
      @data = load_cache
    end

    def notifications
      @data["notifications"].map do |n|
        Client::Notification.new(
          id: n["id"],
          reason: n["reason"],
          repo: n["repo"],
          title: n["title"],
          url: n["url"],
          browser_url: n["browser_url"],
          updated_at: Time.parse(n["updated_at"]),
          unread: n["unread"],
          type: n["type"]
        )
      end
    end

    def buckets
      @data["buckets"] || {}
    end

    def bucket_for(notification_id)
      buckets[notification_id.to_s]&.to_sym
    end

    def seen?(notification_id)
      @data["seen"].include?(notification_id.to_s)
    end

    def write!(notifications, buckets, new_seen_ids: [])
      @data["last_polled"] = Time.now.iso8601
      @data["notifications"] = notifications.map { |n| serialize(n) }
      @data["buckets"] = buckets.transform_keys(&:to_s)
      merge_seen!(new_seen_ids)
      save!
    end

    def mark_seen!(ids)
      merge_seen!(ids)
      save!
    end

    def clear!
      @data = empty_cache
      save!
    end

    def last_polled
      ts = @data["last_polled"]
      ts ? Time.parse(ts) : nil
    end

    private

    def merge_seen!(ids)
      @data["seen"] = (@data["seen"] + Array(ids).map(&:to_s)).uniq.last(500)
    end

    def serialize(n)
      {
        "id" => n.id.to_s,
        "reason" => n.reason,
        "repo" => n.repo,
        "title" => n.title,
        "url" => n.url,
        "browser_url" => n.browser_url,
        "updated_at" => n.updated_at.iso8601,
        "unread" => n.unread,
        "type" => n.type
      }
    end

    def load_cache
      return empty_cache unless File.exist?(@path)

      JSON.parse(File.read(@path))
    rescue JSON::ParserError
      empty_cache
    end

    def empty_cache
      { "last_polled" => nil, "seen" => [], "notifications" => [], "buckets" => {} }
    end

    def save!
      FileUtils.mkdir_p(File.dirname(@path))
      File.write(@path, JSON.pretty_generate(@data))
    end
  end
end
