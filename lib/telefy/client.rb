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
      parse(post("sendMessage", chat_id: chat_id, text: text))
    end

    def resolve_chat_id
      updates = parse(Net::HTTP.get_response(api_uri("getUpdates"))).fetch("result")
      chat_id = updates.filter_map { |update| update.dig("message", "chat", "id") }.first
      raise Error, "No messages found. Message your bot first, then retry." unless chat_id

      chat_id
    end

    private

    def parse(response)
      raise Error, "Telegram API: #{response.code} #{response.message}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    end

    def post(method, params)
      Net::HTTP.post_form(api_uri(method), params)
    end

    def api_uri(method)
      URI("https://api.telegram.org/bot#{@bot_token}/#{method}")
    end
  end
end
