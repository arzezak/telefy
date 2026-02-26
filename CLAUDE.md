# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

- `bundle exec rake` — run tests + lint (default task)
- `bundle exec rake test` — tests only (minitest)
- `bundle exec rake standard` — lint only (StandardRB)
- `bin/console` — IRB REPL with gem loaded

## Architecture

Ruby gem (no runtime deps, stdlib only) for sending Telegram messages via Bot API.

**Entry point**: `exe/telefy` → `Telefy::CLI.new(ARGV).run`

**Core classes** (all under `lib/telefy/`):
- `Config` — YAML persistence at `~/.config/telefy/config.yml` (XDG-aware). Lazy load/save of `bot_token` and `chat_id`.
- `Client` — Telegram Bot API HTTP wrapper using `net/http`. `send_message` and `resolve_chat_id`.
- `CLI` — Arg parsing. `--setup` for config, otherwise joins args as message text and sends.

**Public API**: `Telefy.send_message(text, config:)` in `lib/telefy.rb` for library use.

## Testing

Minitest in `test/`. Uses `Dir.mktmpdir` for filesystem isolation and inline `.stub` for HTTP mocking. No fixtures or factories.

## Style

StandardRB (`.standard.yml`, targets Ruby 3.2). No custom RuboCop overrides.
