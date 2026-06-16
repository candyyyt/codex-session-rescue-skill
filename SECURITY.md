# Security Policy

## Sensitive Data

This project is designed for local session recovery. Codex session transcripts can contain private project details, prompts, command output, file paths, and accidental secrets.

Never publish:

- `~/.codex/auth.json`
- API keys, access tokens, cookies, or private keys
- Raw `~/.codex/sessions/**/*.jsonl` files
- Exported handoff files that have not been reviewed
- Customer data, private source code, proprietary documents, or credentials

## Intended Behavior

The skill should:

- Read local Codex session transcripts only when the user is trying to recover a session.
- Avoid reading credential stores.
- Redact obvious credential-bearing events in exported handoffs.
- Use handoffs to restore task continuity, not to bypass authorization.

## Reporting Issues

If you find a case where the exporter includes sensitive credential material, treat it as a security bug. Open an issue with a minimal synthetic reproduction, not a real private transcript.
