# frozen_string_literal: true

require_relative "lib/prnot/version"

Gem::Specification.new do |spec|
  spec.name = "prnot"
  spec.version = Prnot::VERSION
  spec.authors = ["Arvind Jangir"]
  spec.summary = "GitHub desktop notifications for Linux"
  spec.homepage = "https://github.com/ajangir/prnot"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4.0"

  spec.files = Dir["lib/**/*.rb", "bin/*", "LICENSE"]
  spec.bindir = "bin"
  spec.executables = ["prnot"]

  spec.add_dependency "octokit", "~> 9.0"
  spec.add_dependency "thor", "~> 1.3"

  spec.metadata["rubygems_mfa_required"] = "true"
end
