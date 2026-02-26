# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Telefy
  class Client
    def initialize(bot_token)
      raise Error, "Bot token not configured. Run: telefy --setup" unless bot_token

      @bot_token = bot_token
    end

    def send_message(chat_id:, text:)
      response = post("sendMessage", chat_id: chat_id, text: text)
      raise Error, "Telegram API error: #{response.code} #{response.message}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end

    def resolve_chat_id
      uri = api_uri("getUpdates")
      body = JSON.parse(Net::HTTP.get(uri))
      chat = body.dig("result", 0, "message", "chat", "id")
      raise Error, "No messages found. Message your bot first, then retry." unless chat

      chat
    end

    private

    def post(method, params)
      Net::HTTP.post_form(api_uri(method), params)
    end

    def api_uri(method)
      URI("https://api.telegram.org/bot#{@bot_token}/#{method}")
    end
  end
end
