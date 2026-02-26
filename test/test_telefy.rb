# frozen_string_literal: true

require "test_helper"
require "tmpdir"

class TestConfig < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
    @path = File.join(@dir, "config.yml")
    @config = Telefy::Config.new(path: @path)
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def test_load_returns_empty_hash_when_missing
    assert_equal({}, @config.load)
  end

  def test_save_and_load_round_trips
    @config.save(bot_token: "tok123", chat_id: "456")
    data = @config.load

    assert_equal "tok123", data[:bot_token]
    assert_equal "456", data[:chat_id]
  end

  def test_creates_directory
    nested = File.join(@dir, "a", "b", "config.yml")
    config = Telefy::Config.new(path: nested)
    config.bot_token = "tok"

    assert File.directory?(File.join(@dir, "a", "b"))
  end

  def test_accessors
    @config.bot_token = "tok"
    assert_equal "tok", @config.bot_token
    assert_nil @config.chat_id

    @config.chat_id = "789"
    assert_equal "789", @config.chat_id
    assert_equal "tok", @config.bot_token
  end
end

class TestClient < Minitest::Test
  def test_raises_without_token
    assert_raises(Telefy::Error) { Telefy::Client.new(nil) }
  end

  def test_resolve_chat_id_parses_response
    client = Telefy::Client.new("fake-token")
    json = '{"ok":true,"result":[{"message":{"chat":{"id":123}}}]}'

    stub_get = ->(_uri) { json }
    Net::HTTP.stub(:get, stub_get) do
      assert_equal 123, client.resolve_chat_id
    end
  end

  def test_resolve_chat_id_raises_on_empty
    client = Telefy::Client.new("fake-token")
    json = '{"ok":true,"result":[]}'

    stub_get = ->(_uri) { json }
    Net::HTTP.stub(:get, stub_get) do
      assert_raises(Telefy::Error) { client.resolve_chat_id }
    end
  end

  def test_send_message_error_excludes_response_body
    client = Telefy::Client.new("fake-token")

    response = Net::HTTPForbidden.allocate
    response.define_singleton_method(:body) { '{"description":"secret-stuff"}' }
    response.define_singleton_method(:code) { "403" }
    response.define_singleton_method(:message) { "Forbidden" }

    stub_post = ->(*_args) { response }
    Net::HTTP.stub(:post_form, stub_post) do
      error = assert_raises(Telefy::Error) do
        client.send_message(chat_id: "42", text: "hi")
      end

      assert_includes error.message, "403"
      refute_includes error.message, "secret-stuff"
      refute_includes error.message, "description"
    end
  end
end

class TestSendMessage < Minitest::Test
  def test_send_message_convenience
    dir = Dir.mktmpdir
    config = Telefy::Config.new(path: File.join(dir, "config.yml"))
    config.save(bot_token: "tok", chat_id: "42")

    response = Net::HTTPSuccess.allocate
    response.define_singleton_method(:body) { '{"ok":true,"result":{}}' }
    response.define_singleton_method(:is_a?) { |klass| klass == Net::HTTPSuccess || super(klass) }

    stub_post = ->(*_args) { response }
    Net::HTTP.stub(:post_form, stub_post) do
      result = Telefy.send_message("hello", config: config)
      assert result["ok"]
    end
  ensure
    FileUtils.rm_rf(dir)
  end
end
