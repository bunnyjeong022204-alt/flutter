# Repository-wide AI instructions

Before changing any repository file, read these shared project documents:

1. AI_GUIDE/README.md
2. AI_GUIDE/PROJECT_RULES.md
3. AI_GUIDE/PRODUCT_TERMS.md
4. AI_GUIDE/CHANGELOG.md

Then inspect the files relevant to the requested change and any more specific instructions in nested AGENTS.md files.

After every repository edit, append one entry to AI_GUIDE/CHANGELOG.md. Use Asia/Seoul time in the format YYYY-MM-DD HH:mm KST. Include the files changed, what changed, why, and the checks performed. Do not rewrite or remove prior entries. If no files were changed, do not add a log entry.

The current user request takes precedence over older project notes. AI_GUIDE holds shared, durable project context. docs/HANDOFF_FOR_NEXT_AI.md is a task handoff snapshot; it is not the mandatory pre-edit guide.

Do not choose unresolved product decisions on the user's behalf. Do not make paid API calls: the user's budget limit is 0 KRW, including model usage. Preserve the README section titled “임시 결정”; newer user-confirmed requirements may supersede its old assumptions.
