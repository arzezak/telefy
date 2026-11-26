# frozen_string_literal: true

module Telefy
  class CLI
    USAGE = <<~TEXT
      Usage: telefy [options] [message]

        telefy --setup    Configure bot token
        telefy "message"  Send a message (auto-resolves chat ID on first use)
        telefy --help     Show this help
    TEXT

    def initialize(argv, config: Config.new)
      @argv = argv
      @config = config
    end

    def run
      case @argv.first
      when "--setup" then setup
      when "--help", nil then puts USAGE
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
      client = Client.new(@config.bot_token)

      unless @config.chat_id
        chat_id = client.resolve_chat_id
        @config.chat_id = chat_id
        puts "Chat ID resolved and saved: #{chat_id}"
      end

      client.send_message(chat_id: @config.chat_id, text: text)
    end
  end
end
