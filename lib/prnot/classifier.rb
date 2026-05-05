# frozen_string_literal: true

module Prnot
  class Classifier
    ACTION_REASONS = %w[review_requested assign changes_requested].freeze
    WATCH_REASONS = %w[comment mention author approval state_change team_mention].freeze
    NOISE_REASONS = %w[ci_activity subscribed manual security_alert].freeze

    def initialize(config)
      @mute = config.mute
      @repos = config.repos
    end

    def classify(notifications)
      filtered = apply_mute(notifications)
      filtered = apply_repos(filtered)

      bucket_map = {}
      filtered.each { |n| bucket_map[n.id.to_s] = bucket_for(n) }

      sorted = filtered.sort_by { |n| [bucket_order(bucket_map[n.id.to_s]), -n.updated_at.to_i] }
      [sorted, bucket_map]
    end

    def bucket_for(notification)
      reason = notification.reason
      return :action if ACTION_REASONS.include?(reason)
      return :watch if WATCH_REASONS.include?(reason)

      :noise
    end

    private

    def apply_mute(notifications)
      return notifications if @mute.empty?

      notifications.reject { |n| @mute.include?(n.reason) }
    end

    def apply_repos(notifications)
      return notifications if @repos.empty?

      notifications.select { |n| @repos.any? { |r| n.repo == r || n.repo.end_with?("/#{r}") } }
    end

    def bucket_order(bucket)
      case bucket
      when :action then 0
      when :watch then 1
      else 2
      end
    end
  end
end
