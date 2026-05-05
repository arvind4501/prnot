# frozen_string_literal: true

require "json"

module Prnot
  class Presenter
    BUCKET_ICONS = { action: "\e[31m●\e[0m", watch: "\e[33m○\e[0m", noise: "\e[90m◌\e[0m" }.freeze
    BUCKET_HEADERS = { action: "\e[1;31mAction needed\e[0m", watch: "\e[1;33mWatching\e[0m", noise: "\e[1;90mNoise\e[0m" }.freeze

    REASON_LABELS = {
      "review_requested" => "review-requested",
      "changes_requested" => "changes-requested",
      "comment" => "comment",
      "mention" => "mention",
      "assign" => "assigned",
      "approval" => "approved",
      "author" => "author",
      "state_change" => "state-change",
      "team_mention" => "team-mention",
      "ci_activity" => "ci",
      "subscribed" => "subscribed"
    }.freeze

    def initialize(cache)
      @cache = cache
    end

    def format(notifications, style:, include_noise: false)
      case style.to_sym
      when :human then format_human(notifications, include_noise)
      when :json then format_json(notifications)
      when :oneline then format_oneline(notifications)
      else format_human(notifications, include_noise)
      end
    end

    private

    def format_human(notifications, include_noise)
      return "No notifications.\n" if notifications.empty?

      groups = group_by_bucket(notifications, include_noise)
      return "No notifications.\n" if groups.empty?

      lines = []
      groups.each_with_index do |(bucket, items), idx|
        lines << "" if idx > 0
        lines << "  #{BUCKET_HEADERS[bucket]} (#{items.size})"
        items.each_with_index do |n, i|
          icon = BUCKET_ICONS[bucket]
          reason = REASON_LABELS.fetch(n.reason, n.reason)
          age = time_ago(n.updated_at)
          lines << "  #{icon} #{i + 1}. %-18s %-18s %s  %s" % [reason, n.repo_short, truncate(n.title, 45), age]
        end
      end

      lines.join("\n") + "\n"
    end

    def format_json(notifications)
      data = notifications.map do |n|
        {
          id: n.id,
          reason: n.reason,
          repo: n.repo,
          title: n.title,
          browser_url: n.browser_url,
          updated_at: n.updated_at.iso8601,
          type: n.type,
          bucket: @cache.bucket_for(n.id)&.to_s
        }
      end
      JSON.pretty_generate(data) + "\n"
    end

    def format_oneline(notifications)
      return "" if notifications.empty?

      notifications.map do |n|
        bucket = @cache.bucket_for(n.id) || :noise
        icon = BUCKET_ICONS[bucket]
        "#{icon} #{n.repo_short}: #{truncate(n.title, 60)}"
      end.join(" | ")
    end

    def group_by_bucket(notifications, include_noise)
      grouped = {}
      notifications.each do |n|
        bucket = @cache.bucket_for(n.id) || :noise
        next if bucket == :noise && !include_noise

        grouped[bucket] ||= []
        grouped[bucket] << n
      end
      order = %i[action watch noise]
      grouped.sort_by { |k, _| order.index(k) || 99 }
    end

    def time_ago(time)
      seconds = (Time.now - time).to_i
      case seconds
      when 0..59 then "#{seconds}s"
      when 60..3599 then "#{seconds / 60}m"
      when 3600..86_399 then "#{seconds / 3600}h"
      else "#{seconds / 86_400}d"
      end
    end

    def truncate(str, max)
      str.length > max ? "#{str[0..max - 2]}…" : str
    end
  end
end
