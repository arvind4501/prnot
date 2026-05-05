# frozen_string_literal: true

require "shellwords"

module Prnot
  class Notifier
    URGENCY = { action: "critical", watch: "normal" }.freeze

    REASON_LABELS = {
      "review_requested" => "Review requested",
      "changes_requested" => "Changes requested",
      "comment" => "Comment",
      "mention" => "Mentioned",
      "assign" => "Assigned",
      "approval" => "Approved",
      "author" => "Author update",
      "state_change" => "State changed",
      "team_mention" => "Team mentioned"
    }.freeze

    def initialize
      @available = system("command -v notify-send >/dev/null 2>&1")
    end

    def available?
      @available
    end

    def send_notification(notification, bucket:)
      return unless @available

      urgency = URGENCY.fetch(bucket, "normal")
      browser_url = notification.browser_url

      args = [
        "notify-send",
        "--app-name=prnot",
        "--urgency=#{urgency}",
        "--icon=mail-unread"
      ]

      if browser_url
        args << "--action=open=Open in browser"
        args << "--wait"
      end

      args << notification.repo_short
      args << "#{reason_label(notification.reason)}: #{notification.title}"

      if browser_url
        pid = Process.fork do
          $stdout.reopen("/dev/null")
          $stderr.reopen("/dev/null")
          result = `#{args.shelljoin}`
          system("xdg-open", browser_url) if result.strip == "open"
        end
        Process.detach(pid)
      else
        system(*args)
      end
    end

    private

    def reason_label(reason)
      REASON_LABELS.fetch(reason) { reason.tr("_", " ").capitalize }
    end
  end
end
