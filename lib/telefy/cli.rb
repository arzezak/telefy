# frozen_string_literal: true

module Telefy
  class CLI
    USAGE = <<~TEXT
      Usage: telefy [options] [message]

        telefy --setup    Configure bot token
        telefy "message"  Send a message (auto-resolves chat ID on first use)
        telefy -- "-text" Send a message that starts with a dash
        telefy --help     Show this help
        telefy --version  Show the version
    TEXT

    def initialize(argv, config: Config.new)
      @argv = argv
      @config = config
    end

    def run
      case @argv.first
      when "--setup" then setup
      when "--help", nil then puts USAGE
      when "--version", "-v" then puts VERSION
      when "--" then send_message(@argv.drop(1).join(" "))
      when /\A-/ then abort "Unknown option: #{@argv.first}\n\n#{USAGE}"
      else send_message(@argv.join(" "))
      end
    rescue Error => error
      abort error.message
    end

    private

    def setup
      print "Bot token: "
      token = $stdin.gets&.strip
      abort "Aborted." if token.nil? || token.empty?

      @config.bot_token = token
      puts "Saved to #{@config.path}"
    end

    def send_message(text)
      chat_id_was_saved = @config.chat_id

      Telefy.send_message(text, config: @config)
      puts "Chat ID resolved and saved: #{@config.chat_id}" unless chat_id_was_saved
    end
  end
end
