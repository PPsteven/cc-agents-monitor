# Changelog

All notable changes to this project will be documented in this file.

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

