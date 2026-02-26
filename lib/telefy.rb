# frozen_string_literal: true

require_relative "telefy/version"
require_relative "telefy/config"
require_relative "telefy/client"
require_relative "telefy/cli"

module Telefy
  class Error < StandardError; end

  def self.send_message(text, config: Config.new)
    client = Client.new(config.bot_token)

    unless config.chat_id
      chat_id = client.resolve_chat_id
      config.chat_id = chat_id
    end

    client.send_message(chat_id: config.chat_id, text: text)
  end
end
