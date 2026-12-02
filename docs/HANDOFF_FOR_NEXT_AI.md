# Handoff — 하루를 수놓아 완성하는 두 권의 책

The product spec is `../diary_and_picture_book_prd.md`. Run and folder notes are in `../README.md`.

## Rules from the user
- Never decide product choices alone. Show options and let the user pick.
- The phone intro is final. Do not change its images, motion or timing (`lib/features/intro/`).
- Call screen text uses 에이투지체 only. Everything outside the call uses 느좋체.
- The picture book has two picture styles (yarn art and cross-stitch). Both stay.

## Current flow (Flutter, `lib/`)
1. Intro: ringing rotary phone, tap to answer. "내 책" button bottom left.
2. Voice screen: earpiece icon, 통화 중 + timer, 끊기. After 2 s a "채팅으로 할래요" button appears. No real voice yet.
3. Chat: a figure on a misty hill; words rise above the head like smoke. User text in color, AI text in translucent grey.
4. Hang up → today's page: AI title, body and scene, picture stitched in on a two-page spread; edit, redraw, save.
5. My Books: two thick floating books; tap to riffle open. Diary spread and picture book spread (text on/off, edits shared by both books).

## Backend (`backend/`)
Python server: `/api/chat`, `/api/page`, `/api/scene`. Without an API key it runs in labelled mock mode. Every request carries a `session_id`; replies for an old call are discarded.

## HTML prototype (`backend/web/index.html`)
The intro there is the original reference. The screens after answering are being refreshed to match the app.

## References
`docs/reference/` holds the user's visual references.
