# Agent instructions

This repository is developed and maintained with Codex. Use the Codex skills and tools available in the current environment; do not assume Claude Code commands, hooks, or configuration are present.

## Agent skills

### Issue tracker

Issues and PRDs are tracked as local Markdown files under `.scratch/`. GitHub is the code remote, not the issue tracker. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the default local triage vocabulary: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, and `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

This is a single-context repository with a root `CONTEXT.md` and root `docs/adr/`. See `docs/agents/domain.md`.

### Acceptance handoff

Whenever a change requires manual acceptance, tell the user both:

- what the passing result looks like;
- the exact steps and values needed to verify it.
