# frozen_string_literal: true

require "octokit"
require "time"

module Prnot
  class Client
    Notification = Data.define(:id, :reason, :repo, :title, :url, :browser_url, :updated_at, :unread, :type) do
      def repo_short
        repo.split("/").last
      end
    end

    def initialize(config)
      @config = config
      @octokit = Octokit::Client.new(access_token: config.token, auto_paginate: true)
    end

    def notifications
      opts = { all: false, participating: true }

      raw = @octokit.notifications(**opts)
      raw.filter_map { |n| build_notification(n) }
    end

    def mark_read!(notification_id)
      @octokit.mark_thread_as_read(notification_id)
    end

    def mark_all_read!
      @octokit.mark_notifications_as_read
    end

    private

    def build_notification(raw)
      api_url = raw.subject.url.to_s

      Notification.new(
        id: raw.id,
        reason: raw.reason,
        repo: raw.repository.full_name,
        title: raw.subject.title,
        url: api_url,
        browser_url: URL.browser(api_url),
        updated_at: Time.parse(raw.updated_at.to_s),
        unread: raw.unread,
        type: raw.subject.type
      )
    end
  end
end
