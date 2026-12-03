# Shared AI project guide

This folder contains the durable project context shared by Codex, Claude Code, and other AI collaborators. Read these documents before changing any project file:

1. PROJECT_RULES.md — confirmed product direction, constraints, and unresolved decisions.
2. PRODUCT_TERMS.md — canonical screen and data vocabulary.
3. CHANGELOG.md — timestamped record of AI-assisted repository changes.

The repository-root AGENTS.md is the Codex instruction entry point. The repository-root CLAUDE.md points Claude Code to the same shared rules. These files ask supported coding agents to read this guide before editing and log each change afterward. An AI tool that ignores repository instructions cannot be forced by these files; give it this folder explicitly if it does not load AGENTS.md or CLAUDE.md automatically.

For each task, also inspect the current user request, relevant PRD sections, code being changed, and any applicable nested instructions. Do not rely on an old handoff snapshot instead of current project context.

## Source of truth

- Current explicit user decisions take priority over older project notes.
- PROJECT_RULES.md captures confirmed product choices and constraints.
- PRODUCT_TERMS.md owns shared names for screens, records, dates, and settings.
- The PRD owns product requirements and open questions.
- CHANGELOG.md is append-only; it records when and why AI collaborators changed files. Git history remains the source for older committed changes.
- docs/HANDOFF_FOR_NEXT_AI.md is a task snapshot for the next AI. It is not an automatic instruction file.

## Change-log format

Append one entry after each set of repository edits. Use Asia/Seoul local time as YYYY-MM-DD HH:mm KST. Include the agent when known, changed paths, a short description, the reason, and validation evidence. State explicitly when tests were not run.
