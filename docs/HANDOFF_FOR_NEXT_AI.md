# Handoff — 일필로 (IL FILO) 시제품

This file is a task handoff snapshot, not the mandatory pre-edit guide. Before changing files, read the repository-root `AGENTS.md` or `CLAUDE.md` and all required documents in `AI_GUIDE/`. The product spec is `../diary_and_picture_book_prd.md`; canonical terms are in `../AI_GUIDE/PRODUCT_TERMS.md`; run and folder notes are in `../README.md`.

## Rules from the user
- Never decide product choices alone. Show options and let the user pick.
- Use `AI_GUIDE/PRODUCT_TERMS.md` as the canonical vocabulary across plans, prompts, UI copy and code comments. Do not introduce alternate labels for those screens, records, or dates.
- The phone intro was dropped. The app starts on a closed garden gate. Do not bring the phone back.
- The shared flow terms are 오프닝 → 대화창 → 오늘의 페이지 → 다이어리. 다이어리 contains 일지, 그림, 설정. The user may rename the 일지 and 그림 views and choose `내 원문만` or `AI 정리글 (음성 메모 시 편해요)` for the 일지 content in settings. Preserve both sources.
- A saved item is a 기록; its calendar label is 날짜. Keep one record per date. To add more, edit that date in `다이어리 > 일지 > 날짜 > 글 수정` and append text while preserving the existing body. At most one photo per day is attached to that record.
- The MVP is a personal web-first prototype with a zero-cost requirement, including AI model usage. Do not send paid Claude/OpenAI API requests under this constraint.
- 대화창 text uses 에이투지체 only. Everything outside it uses 느좋체.
- 그림 artwork has two styles (yarn art and cross-stitch). Both stay. Do not edit `lib/features/stitch/cross_stitch.dart` without asking.
- Pictures follow the diary: event first, then the named place, then the people (front-facing, with the feeling the user named). Default is a realistic everyday scene; the fairy-tale look is only for 몽환적.
- Keep the README section `임시 결정` as is.

## Current flow (Flutter, `lib/`)
1. 오프닝: photographed wrought-iron garden gate. Tap to swing it open into the garden.
2. 대화창: one shared voice/text conversation space. A figure on a misty hill, words rising above the head. Speech support is not connected yet.
3. 끊기 → 오늘의 페이지: title, body and scene on a two-page spread; edit, redraw (A2UI decorate panel), save.
4. 다이어리: 일지 (text view), 그림 (art view), and settings. Current code still has older display labels. Same-date new saves are blocked; use the existing date's 글 수정 screen to append text.

## Backend (`backend/`)
Python server: `/` redirects to the app at `/app/`; `/api/chat`, `/api/page`, `/api/scene`. Without an API key it runs in labelled mock mode. Every request carries a `session_id`; replies for an old call are discarded. Chat keeps the call's first exchanges plus recent turns. Final scenes are logged without the diary text.

## References
`docs/reference/` holds the user's visual references.
