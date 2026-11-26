## [Unreleased]

## [0.3.0] - 2026-11-26

- Add `--version` and `-v`
- Show whose chat was saved when the chat ID is resolved, so a wrong recipient is visible at once
- Reject unknown options, which were sent as messages; `telefy -- "-text"` sends a message that starts with a dash

## [0.2.0] - 2026-11-26

- Require Ruby 3.4 or later
- Save the config file readable by its owner only (`0600`)
- Show API failures as `Telegram API: <code> <description>`, with the description Telegram returns and never the raw response body
- Print CLI errors without a stack trace
- Report API failures when resolving the chat ID; before, any failure said "No messages found"
- Resolve the chat ID from the first update that has a message
- Package only the library, the executable, the signatures and the documents

## [0.1.0] - 2026-02-26

- Initial release
