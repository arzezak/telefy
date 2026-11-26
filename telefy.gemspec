# frozen_string_literal: true

require_relative "lib/telefy/version"

Gem::Specification.new do |spec|
  spec.name = "telefy"
  spec.version = Telefy::VERSION
  spec.authors = ["Ariel Rzezak"]
  spec.email = ["arzezak@gmail.com"]

  spec.summary = "Send Telegram messages from the command line"
  spec.description = "Minimal CLI and library for sending Telegram messages via the Bot API"
  spec.homepage = "https://github.com/arzezak/telefy"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir["lib/**/*.rb", "exe/*", "sig/**/*.rbs", "README.md", "LICENSE.txt", "CHANGELOG.md"]
  spec.bindir = "exe"
  spec.executables = ["telefy"]
  spec.require_paths = ["lib"]
end
