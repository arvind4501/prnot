# frozen_string_literal: true

require_relative "prnot/version"
require_relative "prnot/config"
require_relative "prnot/url"
require_relative "prnot/client"
require_relative "prnot/cache"
require_relative "prnot/classifier"
require_relative "prnot/notifier"
require_relative "prnot/presenter"
require_relative "prnot/daemon"
require_relative "prnot/service"
require_relative "prnot/cli"

module Prnot
  class Error < StandardError; end

  CONFIG_DIR = File.join(Dir.home, ".config", "prnot").freeze
  CONFIG_FILE = File.join(CONFIG_DIR, "config.yml").freeze
  CACHE_FILE = File.join(CONFIG_DIR, "cache.json").freeze
end
