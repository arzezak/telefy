# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "stringio"

module FakeResponses
  def success_response(body = '{"ok":true,"result":{}}')
    response = Net::HTTPOK.allocate
    response.define_singleton_method(:body) { body }
    response
  end

  def failure_response(response_class, code:, message:, body:)
    response = response_class.allocate
    response.define_singleton_method(:code) { code }
    response.define_singleton_method(:message) { message }
    response.define_singleton_method(:body) { body }
    response
  end
end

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

  def test_save_makes_file_readable_by_owner_only
    @config.save(bot_token: "tok")

    assert_equal 0o600, File.stat(@path).mode & 0o777
  end

  def test_save_tightens_permissions_of_existing_file
    File.write(@path, "", perm: 0o644)

    @config.save(bot_token: "tok")

    assert_equal 0o600, File.stat(@path).mode & 0o777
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
  include FakeResponses

  def test_raises_without_token
    assert_raises(Telefy::Error) { Telefy::Client.new(nil) }
  end

  def test_resolve_chat_id_parses_response
    client = Telefy::Client.new("fake-token")
    response = success_response('{"ok":true,"result":[{"message":{"chat":{"id":123}}}]}')

    Net::HTTP.stub(:get_response, response) do
      assert_equal 123, client.resolve_chat_id
    end
  end

  def test_resolve_chat_id_skips_updates_without_a_message
    client = Telefy::Client.new("fake-token")
    response = success_response('{"ok":true,"result":[{"my_chat_member":{}},{"message":{"chat":{"id":123}}}]}')

    Net::HTTP.stub(:get_response, response) do
      assert_equal 123, client.resolve_chat_id
    end
  end

  def test_resolve_chat_id_raises_on_empty
    client = Telefy::Client.new("fake-token")
    response = success_response('{"ok":true,"result":[]}')

    Net::HTTP.stub(:get_response, response) do
      error = assert_raises(Telefy::Error) { client.resolve_chat_id }

      assert_includes error.message, "No messages found"
    end
  end

  def test_resolve_chat_id_reports_api_failure
    client = Telefy::Client.new("fake-token")

    response = failure_response(
      Net::HTTPUnauthorized,
      code: "401",
      message: "Unauthorized",
      body: '{"ok":false,"error_code":401,"description":"Unauthorized"}'
    )

    Net::HTTP.stub(:get_response, response) do
      error = assert_raises(Telefy::Error) { client.resolve_chat_id }

      assert_equal "Telegram API: 401 Unauthorized", error.message
    end
  end

  def test_send_message_error_shows_only_the_description
    client = Telefy::Client.new("fake-token")

    response = failure_response(
      Net::HTTPForbidden,
      code: "403",
      message: "Forbidden",
      body: '{"ok":false,"description":"Forbidden: bot was blocked by the user","parameters":{"detail":"secret-stuff"}}'
    )

    Net::HTTP.stub(:post_form, response) do
      error = assert_raises(Telefy::Error) do
        client.send_message(chat_id: "42", text: "hi")
      end

      assert_equal "Telegram API: 403 Forbidden: bot was blocked by the user", error.message
    end
  end

  def test_send_message_raises_when_successful_response_is_not_json
    client = Telefy::Client.new("fake-token")
    response = failure_response(Net::HTTPOK, code: "200", message: "OK", body: "<html></html>")

    Net::HTTP.stub(:post_form, response) do
      error = assert_raises(Telefy::Error) do
        client.send_message(chat_id: "42", text: "hi")
      end

      assert_equal "Telegram API: 200 OK", error.message
    end
  end

  def test_send_message_error_falls_back_to_status_when_body_is_json_null
    client = Telefy::Client.new("fake-token")
    response = failure_response(Net::HTTPBadGateway, code: "502", message: "Bad Gateway", body: "null")

    Net::HTTP.stub(:post_form, response) do
      error = assert_raises(Telefy::Error) do
        client.send_message(chat_id: "42", text: "hi")
      end

      assert_equal "Telegram API: 502 Bad Gateway", error.message
    end
  end

  def test_send_message_error_falls_back_to_status_when_body_is_not_json
    client = Telefy::Client.new("fake-token")

    response = failure_response(
      Net::HTTPBadGateway,
      code: "502",
      message: "Bad Gateway",
      body: "<html>secret-stuff</html>"
    )

    Net::HTTP.stub(:post_form, response) do
      error = assert_raises(Telefy::Error) do
        client.send_message(chat_id: "42", text: "hi")
      end

      assert_equal "Telegram API: 502 Bad Gateway", error.message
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

class TestSendMessageResolvesChatId < Minitest::Test
  include FakeResponses

  def test_resolves_and_saves_chat_id_when_missing
    dir = Dir.mktmpdir
    config = Telefy::Config.new(path: File.join(dir, "config.yml"))
    config.bot_token = "tok"

    response = Net::HTTPSuccess.allocate
    response.define_singleton_method(:body) { '{"ok":true,"result":{}}' }
    response.define_singleton_method(:is_a?) { |klass| klass == Net::HTTPSuccess || super(klass) }

    updates = success_response('{"ok":true,"result":[{"message":{"chat":{"id":99}}}]}')
    stub_post = ->(*_args) { response }
    Net::HTTP.stub(:get_response, updates) do
      Net::HTTP.stub(:post_form, stub_post) do
        assert Telefy.send_message("hello", config: config)["ok"]
      end
    end

    assert_equal 99, config.chat_id
  ensure
    FileUtils.rm_rf(dir)
  end
end

class TestCLI < Minitest::Test
  include FakeResponses

  def setup
    @dir = Dir.mktmpdir
    @config = Telefy::Config.new(path: File.join(@dir, "config.yml"))
  end

  def teardown
    FileUtils.rm_rf(@dir)
  end

  def run_cli(*argv)
    capture_io { Telefy::CLI.new(argv, config: @config).run }
  end

  def with_stdin(text)
    original = $stdin
    $stdin = StringIO.new(text)
    yield
  ensure
    $stdin = original
  end

  def test_help_prints_usage
    out, _ = run_cli("--help")
    assert_includes out, "Usage: telefy"
  end

  def test_no_args_prints_usage
    out, _ = run_cli
    assert_includes out, "Usage: telefy"
  end

  def test_version_prints_version
    out, _ = run_cli("--version")

    assert_equal "#{Telefy::VERSION}\n", out
  end

  def test_short_version_flag_prints_version
    out, _ = run_cli("-v")

    assert_equal "#{Telefy::VERSION}\n", out
  end

  def test_unknown_option_aborts_without_sending
    @config.save(bot_token: "tok", chat_id: "42")
    stub_post = ->(*_args) { flunk "an unknown option must not be sent as a message" }

    Net::HTTP.stub(:post_form, stub_post) do
      error = assert_raises(SystemExit) { run_cli("--foo", "bar") }

      assert_includes error.message, "Unknown option: --foo"
      assert_includes error.message, "Usage: telefy"
    end
  end

  def test_double_dash_sends_message_that_starts_with_a_dash
    @config.save(bot_token: "tok", chat_id: "42")
    sent = nil

    stub_post = lambda do |_uri, params|
      sent = params
      success_response
    end

    Net::HTTP.stub(:post_form, stub_post) { run_cli("--", "-5", "degrees") }

    assert_equal "-5 degrees", sent[:text]
  end

  def test_send_message_shows_whose_chat_was_saved
    @config.bot_token = "tok"
    chat = %({"id":7,"first_name":"Ada","last_name":"Lovelace","username":"ada"})
    updates = success_response(%({"ok":true,"result":[{"message":{"chat":#{chat}}}]}))

    Net::HTTP.stub(:get_response, updates) do
      Net::HTTP.stub(:post_form, success_response) do
        out, _ = run_cli("hi")

        assert_includes out, "Chat ID resolved and saved: 7 (Ada Lovelace, @ada)"
      end
    end
  end

  def test_send_message_strips_control_characters_from_chat_name
    @config.bot_token = "tok"
    updates = success_response('{"ok":true,"result":[{"message":{"chat":{"id":7,"title":"Team\u001b[2J"}}}]}')

    Net::HTTP.stub(:get_response, updates) do
      Net::HTTP.stub(:post_form, success_response) do
        out, _ = run_cli("hi")

        assert_includes out, "Chat ID resolved and saved: 7 (Team[2J)"
      end
    end
  end

  def test_setup_saves_token
    out, _ = with_stdin("abc123\n") { run_cli("--setup") }

    assert_equal "abc123", @config.bot_token
    assert_includes out, "Saved to #{@config.path}"
  end

  def test_setup_aborts_on_empty_token
    with_stdin("\n") do
      assert_raises(SystemExit) { run_cli("--setup") }
    end
    assert_nil @config.bot_token
  end

  def test_setup_aborts_on_eof
    with_stdin("") do
      assert_raises(SystemExit) { run_cli("--setup") }
    end
    assert_nil @config.bot_token
  end

  def test_send_message_without_token_aborts_with_error_message
    error = assert_raises(SystemExit) { run_cli("hi") }

    assert_equal 1, error.status
    assert_equal "Bot token not configured. Run: telefy --setup", error.message
  end

  def test_send_message_joins_args_and_uses_saved_chat_id
    @config.save(bot_token: "tok", chat_id: "42")
    sent = nil

    stub_post = lambda do |_uri, params|
      sent = params
      success_response
    end
    Net::HTTP.stub(:post_form, stub_post) do
      out, _ = run_cli("hello", "world")
      refute_includes out, "Chat ID resolved"
    end

    assert_equal "42", sent[:chat_id]
    assert_equal "hello world", sent[:text]
  end

  def test_send_message_resolves_chat_id_on_first_use
    @config.bot_token = "tok"

    updates = success_response('{"ok":true,"result":[{"message":{"chat":{"id":7}}}]}')
    stub_post = ->(*_args) { success_response }
    Net::HTTP.stub(:get_response, updates) do
      Net::HTTP.stub(:post_form, stub_post) do
        out, _ = run_cli("hi")
        assert_includes out, "Chat ID resolved and saved: 7"
      end
    end

    assert_equal 7, @config.chat_id
  end
end
