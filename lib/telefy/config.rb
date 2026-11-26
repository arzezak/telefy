# frozen_string_literal: true

require "yaml"
require "fileutils"

module Telefy
  class Config
    DEFAULT_DIR = File.join(ENV.fetch("XDG_CONFIG_HOME", File.expand_path("~/.config")), "telefy")
    DEFAULT_PATH = File.join(DEFAULT_DIR, "config.yml")

    attr_reader :path

    def initialize(path: DEFAULT_PATH)
      @path = path
    end

    def load
      return {} unless File.exist?(path)

      YAML.safe_load_file(path, symbolize_names: true) || {}
    end

    def save(data)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, YAML.dump(data.transform_keys(&:to_s)), perm: 0o600)
      File.chmod(0o600, path)
    end

    def bot_token
      load[:bot_token]
    end

    def chat_id
      load[:chat_id]
    end

    def bot_token=(value)
      save(load.merge(bot_token: value))
    end

    def chat_id=(value)
      save(load.merge(chat_id: value))
    end
  end
end
