# Telefy

Minimal CLI and Ruby library for sending Telegram messages via the Bot API. Config stored in `~/.config/telefy/config.yml` (XDG). Chat ID auto-resolved on first send.

## Installation

```bash
gem install telefy
```

## Setup

1. Create a bot with [@BotFather](https://t.me/BotFather) and copy the token.
2. Run setup:

```bash
telefy --setup
```

3. Open your bot in Telegram and press **Start** (or send `/start`).
4. Send your first message:

```bash
telefy "Hello from the terminal"
```

The chat ID is resolved automatically and saved for future use.

## Usage

```bash
telefy "Deploy finished"     # send a message
telefy -- "-5 degrees"       # send a message that starts with a dash
telefy --setup               # configure bot token
telefy --help                # show usage
telefy --version             # show the version
```

### As a library

```ruby
require "telefy"

Telefy.send_message("deploy finished")
```

## Config

Stored at `~/.config/telefy/config.yml` (respects `XDG_CONFIG_HOME`):

```yaml
bot_token: "123456:ABC-DEF..."
chat_id: 789012345
```

## Development

```bash
bin/setup           # install deps
bundle exec rake    # tests + linter
```

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Telefy project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/arzezak/telefy/blob/main/CODE_OF_CONDUCT.md).
