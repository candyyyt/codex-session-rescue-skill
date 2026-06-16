---
name: codex-session-rescue
description: Use when a user wants to recover, migrate, export, reload, or continue Codex local sessions after account changes, API key login changes, auth expiry, missing thread history, failed resume, or confusing thread/worktree state.
metadata:
  short-description: Recover and migrate Codex sessions
---

# Codex Session Rescue

Use this skill when the user needs to keep working despite Codex thread recovery, account, API key, workspace, or local session confusion.

## Goal

Preserve task continuity. Prefer continuing the original thread when available. If that fails, extract enough local context to create a fresh thread with a clear handoff.

## Safety

- Do not read, print, summarize, copy, or modify `auth.json`, credential stores, access tokens, API keys, cookies, or private key material.
- Treat `~/.codex/auth.json` as a password if it appears in diagnostics.
- Use read-only session scans unless the user explicitly asks to archive, rename, pin, create, or continue a thread.
- Never promise that a different account can take over the exact same original thread. Aim to restore the work, not bypass product authorization.

## Recovery Workflow

1. Identify the target thread.
   - Use Codex app thread tools first when available: list/search threads, then read the likely thread.
   - If app tools are unavailable or incomplete, scan local session files with `scripts/Find-CodexSessions.ps1`.
   - Search by title, thread/session UUID, workspace path, branch name, date, or a phrase from the conversation.

2. Decide whether direct continuation is possible.
   - If the thread is visible and usable, continue it directly.
   - If the user switched account or login method and the old thread cannot continue, export a handoff.
   - If WSL and Windows disagree, check whether `CODEX_HOME` points to different `.codex` directories.

3. Export a handoff.
   - Prefer app thread summaries when available.
   - Otherwise use `scripts/Export-CodexSessionHandoff.ps1` against the local JSONL session file.
   - Include objective, current state, important files, commands run, failures, decisions, next steps, and unresolved questions.

4. Rehydrate the task.
   - Start a new local thread in the relevant workspace, or ask the user before creating a separate project/worktree thread.
   - Paste or send the handoff as the first prompt.
   - Tell the new thread to inspect current files before editing, because the old transcript may be stale.

5. Preserve future continuity.
   - For important tasks, create or update a handoff file under the project or current thread outputs.
   - Recommend meaningful thread titles and pinned threads for active work.

## Useful Scripts

- `scripts/Find-CodexSessions.ps1`: read-only local session index and JSONL scanner.
- `scripts/Export-CodexSessionHandoff.ps1`: read-only Markdown handoff exporter for one session file.

For local storage locations and Windows/WSL differences, read `references/session-locations.md`.

## Typical Prompts

- "Use $codex-session-rescue to find the thread where we were fixing login redirect and continue it."
- "Use $codex-session-rescue to export this broken session into a handoff I can reload under API key login."
- "Use $codex-session-rescue to compare Windows and WSL Codex homes because my session history disappeared."
