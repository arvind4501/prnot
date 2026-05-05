# frozen_string_literal: true

module Prnot
  module URL
    def self.browser(api_url)
      return nil unless api_url

      api_url
        .sub("api.github.com/repos", "github.com")
        .sub("/pulls/", "/pull/")
    end
  end
end
