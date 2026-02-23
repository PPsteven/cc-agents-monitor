# Changelog

All notable changes to this project will be documented in this file.

## [1.0.1] - 2026-02-23

### Improved
- **Auto-backup for settings.json**: `install.sh` now automatically backs up `settings.json` before modification
  - `~/.claude/settings.json` → `settings.json.backup.YYYYMMDD_HHMMSS`
  - Preserves user's custom hook configurations
- Added backup/restore instructions to INSTALLATION.md
- Enhanced safety for upgrades and reinstalls

### Changed
- `claude-notify.sh` is now directly overwritten (no backup) as it's managed by the repository
- Installation script preserves user's `settings.json` modifications through automatic backups
- Improved user experience for iterative development and testing

## [1.0.0] - 2026-02-22

### Added
- Initial implementation of server-side notifier script
- Support for 4 core Hook events: PreToolUse, PostToolUse, SubagentStart, SubagentStop
- Dynamic Channel ID configuration via claude-link shell function
- Comprehensive test suite (5 test modules, 15+ test cases)
- Installation automation via install.sh
- Full documentation (DESIGN.md, INSTALLATION.md, TESTING.md, README.md)

### Technical Details
- Non-blocking execution with 3-second curl timeout
- JSON parsing via jq for safety and reliability
- Graceful error handling—never blocks Claude Code
- Payload includes Hook data + metadata (hostname, timestamp, source_app)

