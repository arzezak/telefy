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

    def resolve_chat
      updates = parse(Net::HTTP.get_response(api_uri("getUpdates"))).fetch("result")
      chat = updates.filter_map { |update| update.dig("message", "chat") }.first
      raise Error, "No messages found. Message your bot first, then retry." unless chat

      chat
    end

    def resolve_chat_id
      resolve_chat.fetch("id")
    end

    private

    def parse(response)
      body = parse_json(response.body)
      return body if body && response.is_a?(Net::HTTPSuccess)

      raise Error, "Telegram API: #{response.code} #{body&.dig("description") || response.message}"
    end

    def parse_json(text)
      Hash.try_convert(JSON.parse(text))
    rescue JSON::ParserError, TypeError
      nil
    end

    def post(method, params)
      Net::HTTP.post_form(api_uri(method), params)
    end

    def api_uri(method)
      URI("https://api.telegram.org/bot#{@bot_token}/#{method}")
    end
  end
end
