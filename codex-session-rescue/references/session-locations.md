# Codex Session Locations

Use this reference only when diagnosing missing, mismatched, or unrecoverable Codex local sessions.

## Main Locations

- Windows Codex app and native CLI: `%USERPROFILE%\.codex`
- Default Windows path for this profile: `C:\Users\<user>\.codex`
- WSL CLI default: Linux `~/.codex`
- Shared WSL/Windows setup: set `CODEX_HOME=/mnt/c/Users/<user>/.codex`

## Files and Directories

- `sessions/`: local JSONL session transcripts, usually grouped by date.
- `session_index.jsonl`: local index of known sessions when present.
- `archived_sessions/`: archived session data when present.
- `state_*.sqlite`, `logs_*.sqlite`: app/runtime state databases.
- `config.toml`: user-level Codex config.
- `auth.json`: credential cache. Do not read, copy, print, or summarize during session rescue.

## Common Failure Modes

- Different app/CLI surfaces use different `CODEX_HOME` directories.
- Windows native Codex and WSL Codex do not share session history unless configured.
- ChatGPT login and API key login provide different capabilities and may not expose the same workspace-backed features.
- Local transcripts may still exist even when the app cannot directly resume the original thread.
- A new account can often continue the work from a handoff, but may not be allowed to resume the original thread object.
