# Changelog

## [1.1.0] - 2026-02-23

### Added
- Support for all 17 Claude Code Hook events (added 13 new events)
- New Hook events: SessionStart, UserPromptSubmit, PostToolUseFailure, PermissionRequest, Notification, Stop, TeammateIdle, TaskCompleted, ConfigChange, WorktreeCreate, WorktreeRemove, PreCompact, SessionEnd
- Test fixtures for all 13 new Hook events (9 new test modules)
- Complete Hook configuration guide (docs/HOOKS-CONFIGURATION.md)
- Complete settings.json template with all 17 events (docs/settings-all-events.json)

### Test Coverage
- Extended test suite from 5 modules to 14 modules
- 30+ test cases covering all Hook event types
- All tests passing (100% success rate)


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

