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
      save_chat unless @config.chat_id
      Telefy.send_message(text, config: @config)
    end

    def save_chat
      chat = Client.new(@config.bot_token).resolve_chat
      @config.chat_id = chat.fetch("id")
      puts "Chat ID resolved and saved: #{describe(chat)}"
    end

    def describe(chat)
      name = chat["title"] || chat.values_at("first_name", "last_name").compact.join(" ")
      username = "@#{chat["username"]}" if chat["username"]
      owner = [name, username].compact.reject(&:empty?).join(", ").gsub(/[[:cntrl:]]/, "")

      owner.empty? ? chat.fetch("id").to_s : "#{chat.fetch("id")} (#{owner})"
    end
  end
end
