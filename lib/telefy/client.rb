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
      return JSON.parse(response.body) if response.is_a?(Net::HTTPSuccess)

      raise Error, "Telegram API: #{response.code} #{error_description(response)}"
    end

    def error_description(response)
      parsed_body = JSON.parse(response.body)
      (parsed_body["description"] if parsed_body.is_a?(Hash)) || response.message
    rescue JSON::ParserError, TypeError
      response.message
    end

    def post(method, params)
      Net::HTTP.post_form(api_uri(method), params)
    end

    def api_uri(method)
      URI("https://api.telegram.org/bot#{@bot_token}/#{method}")
    end
  end
end
