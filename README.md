# Codex Session Rescue

A local Codex skill for finding saved Codex session JSONL files and exporting a Markdown handoff when an old thread cannot be resumed directly.

This is a continuity tool. It helps recover task context after account changes, API key login changes, failed thread resume, missing thread history, or confusing Windows/WSL Codex home directories.

It does not bypass account permissions, model access, workspace policy, or product authorization.

## What It Does

- Finds local Codex sessions by session ID, title text, workspace path, date, branch name, or conversation phrase.
- Scans `session_index.jsonl` and `sessions/**/*.jsonl` under a Codex home directory.
- Exports a Markdown handoff from a local session JSONL file.
- Helps a new Codex thread continue work by reading the handoff and then inspecting the current files.
- Avoids reading or exporting credential files such as `auth.json`.

## Repository Layout

```text
codex-session-rescue/
  SKILL.md
  agents/openai.yaml
  scripts/Find-CodexSessions.ps1
  scripts/Export-CodexSessionHandoff.ps1
  references/session-locations.md
```

The `codex-session-rescue/` folder is the installable skill folder.

## Install

Copy the skill folder into your Codex skills directory:

```powershell
$dest = Join-Path $HOME ".codex\skills\codex-session-rescue"
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
Copy-Item -Recurse -Force -LiteralPath ".\codex-session-rescue" -Destination $dest
```

Restart Codex after installing or updating the skill.

## Use From Codex

Ask Codex naturally:

```text
Use $codex-session-rescue to find the session 00000000-0000-4000-8000-000000000000 and export a handoff.
```

Or:

```text
Use $codex-session-rescue to find the thread where we were fixing the login redirect and continue it.
```

## Manual Script Usage

Find sessions:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\codex-session-rescue\scripts\Find-CodexSessions.ps1" -Query "login" -Limit 10
```

Export a handoff:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\codex-session-rescue\scripts\Export-CodexSessionHandoff.ps1" -SessionPath "C:\path\to\session.jsonl" -OutputPath ".\handoff.md"
```

For another Codex home:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\codex-session-rescue\scripts\Find-CodexSessions.ps1" -CodexHome "D:\path\to\.codex" -Query "project name"
```

## How To Use A Handoff

Start a new Codex thread in the relevant project and say:

```text
Please continue from this recovered Codex handoff:

C:\path\to\handoff.md

First inspect the current workspace files and git status. Do not assume the handoff is newer than the filesystem.
```

The handoff is not the original thread. It is a compact recovery document that lets a new thread rebuild context.

## Safety Notes

- Do not publish exported handoff files unless you have reviewed them.
- Do not publish `~/.codex/sessions`.
- Do not publish `~/.codex/auth.json`.
- Do not publish API keys, access tokens, cookies, private keys, or customer data.
- This skill scans local transcript files. Treat exported handoffs as potentially private.

## Limitations

- It cannot fix `403 Forbidden`, missing model access, expired subscriptions, or unsupported provider routes.
- It cannot guarantee that a different account can resume the exact same original thread object.
- It is currently PowerShell-oriented and best tested on Windows Codex local storage.
- It exports recent useful transcript items; it is not a full forensic archive tool.

## License

MIT
