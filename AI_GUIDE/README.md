# Shared AI project guide

This folder is the durable project context shared by Codex, Claude Code, and other AI collaborators. Read these before changing any project file:

1. PROJECT_RULES.md — hard constraints and working rules.
2. PRODUCT_TERMS.md — canonical names for screens and data.
3. CHANGELOG.md — timestamped record of AI-assisted changes.

The root `AGENTS.md` (Codex) and `CLAUDE.md` (Claude Code) point here. An AI tool that ignores repository instructions cannot be forced by these files; give it this folder explicitly.

## Where each kind of content lives

Write each fact in one place only and link to it from elsewhere.

| Content | The one place |
|---|---|
| Product requirements, user feature decisions, open questions | [`diary_and_picture_book_prd.md`](../diary_and_picture_book_prd.md) |
| Hard constraints and AI working rules | `PROJECT_RULES.md` |
| Screen and data names | `PRODUCT_TERMS.md` |
| What the current code does (status, exact messages, storage keys, files) | [`docs/FEATURE_CATALOG.md`](../docs/FEATURE_CATALOG.md) |
| Colours, fonts, spacing, components, accessibility | [`docs/DESIGN_SYSTEM.md`](../docs/DESIGN_SYSTEM.md) |
| How to run, build and deploy | [`README.md`](../README.md) (app, deploy) and [`backend/README.md`](../backend/README.md) (server, env vars) |
| Current state and work in progress for the next AI | [`docs/HANDOFF_FOR_NEXT_AI.md`](../docs/HANDOFF_FOR_NEXT_AI.md) |
| Research feedback and whether it was applied | [`docs/QUALITATIVE_RESEARCH_FEEDBACK.md`](../docs/QUALITATIVE_RESEARCH_FEEDBACK.md) |
| User-flow study (Maze) plan and records | [`docs/USER_FLOW_INTERVIEW.md`](../docs/USER_FLOW_INTERVIEW.md) |
| History of changes | `CHANGELOG.md` and git history |

When sources disagree: the current user request first, then the PRD for requirements, PRODUCT_TERMS for names, and the code for what is actually built.

## Change-log format

Append one entry after each set of repository edits. Use Asia/Seoul local time as `YYYY-MM-DD HH:mm KST`. Include the agent when known, changed paths, a short description, the reason, and the checks run. Say explicitly when tests were not run.
