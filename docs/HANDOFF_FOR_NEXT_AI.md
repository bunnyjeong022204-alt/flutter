# Handoff — 하루를 수놓아 완성하는 두 권의 책

The product spec is `../diary_and_picture_book_prd.md`. Run and folder notes are in `../README.md`.

## Rules from the user
- Never decide product choices alone. Show options and let the user pick.
- The phone intro was dropped. The app starts on a closed garden gate. Do not bring the phone back.
- Conversation screen text uses 에이투지체 only. Everything outside it uses 느좋체.
- The picture book has two picture styles (yarn art and cross-stitch). Both stay. Do not edit `lib/features/stitch/cross_stitch.dart` without asking.
- Pictures follow the diary: event first, then the named place, then the people (front-facing, with the feeling the user named). Default is a realistic everyday scene; the fairy-tale look is only for 몽환적.
- Keep the README section `임시 결정` as is.

## Current flow (Flutter, `lib/`)
1. Gate: a photographed wrought-iron garden gate. Tap to swing it open into the garden. "내 책" button bottom left.
2. Garden conversation: one screen. A figure on a misty hill, words rising above the head. Text input with a crocheted mic toggle (UI state only, no speech yet) and a crocheted balloon send button.
3. Hang up → today's page: title, body and scene stitched on a two-page spread; edit, redraw (A2UI decorate panel), save.
4. My Books: two real diary photos (brown leather = diary book, pink heart-lock = picture book). Tap to open; pages turn like a real book (button or swipe).

## Backend (`backend/`)
Python server: `/` redirects to the app at `/app/`; `/api/chat`, `/api/page`, `/api/scene`. Without an API key it runs in labelled mock mode. Every request carries a `session_id`; replies for an old call are discarded. Chat keeps the call's first exchanges plus recent turns. Final scenes are logged without the diary text.

## References
`docs/reference/` holds the user's visual references.
