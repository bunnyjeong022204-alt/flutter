# Project rules and current decisions

## Product direction

- Product name is 일필로 (IL FILO). Brand meaning: Korean 일필(一筆), one brushstroke, combined with Italian Il filo, “the thread”; memories begin as one stroke and scenes join like threads. Slogan: “한 획으로 남기고, 한 올씩 잇다.”
- The product helps one person capture real moments by voice or text and keep them as tactile yarn or embroidery scenes with a photographic, real-material feel.
- Keep the scene faithful to the user's event, named place, people, and stated expression. Do not turn ordinary scenes into fantasy unless the user selects a dreamy style.
- The personal prototype is web-first. It has no account, public feed, or multi-user support.
- Use the two existing visual modes, yarn art and cross-stitch. Do not edit lib/features/stitch/cross_stitch.dart without explicit user direction.
- A later conversation should be able to retrieve relevant dated memories (RAG) and naturally follow up on a planned event, such as asking about an interview the day after the user mentioned it. A first local version exists (2026-12-04): when the user sends a message, the app picks up to 3 related saved records in this browser by keyword match (no vector DB, no external service) and passes them with the date to the local model. Planned-event follow-up by date (e.g. always recalling yesterday) is not built.
- Users should be able to personalize the yarn/embroidery scene while preserving the real event. A later share-card feature may combine a record illustration and a user-selected selfie into a vertical image for manual social sharing; do not auto-post or upload photos to the backend.

## User-confirmed feature rules

- Keep exactly one saved record per date. When 오늘의 페이지 is saved to a date that already has a record, first ask “이 날짜에는 이미 기록이 있어요. YYYY년 MM월 DD일 기록에 이어서 추가할까요?” with “취소” and “추가하기”. 추가하기 appends the new body (and the user's new original words) to that record, keeping its ID, date, first-saved time, title and photo. Each date keeps one picture: if a new picture was made, 오늘의 페이지 shows ‘그림 고르기’ next to the picture, which previews the existing and new pictures, and only the chosen one is saved (default: the existing picture; user request, 2026-12-04). 취소 saves nothing and keeps the draft. `다이어리 > 날짜 > 글 수정` remains another way to append. A same-date save must never create a second record or replace the existing one.
- There can be at most one photo for a date. That photo is attached to one record only. Appending to a record never replaces its photo.
- Titles are generated from what the user said, using free rules when no paid model is enabled. If no fitting title can be made, or the user leaves it empty, use “오늘의 이야기”. Never overwrite a title the user typed when the record is edited or appended to.
- The Diary is one book plus Settings (user request, 2026-12-04; it replaced the separate Journal and Picture views). Each date has one page: date, then that date's picture (large, on top), then the lined text sheet (user request, 2026-12-04, with a reference image). Do not show the note “그림은 하루에 한 장만 저장할 수 있어요” on the diary page, but keep the one-picture-per-date limit (user request, 2026-12-04). The page width stops at 560px so a line stays about twenty characters; text wraps at word boundaries. Tapping the picture opens it enlarged (close button or back returns to the same page). 글 수정 has one body field holding the whole text the diary shows (the original when 내 원문만 is set, otherwise the AI summary); there is no separate ‘기록에 덧붙일 내용’ field (user request, 2026-12-04). Editing the original saves `originalEdit` and clears `additions`; the conversation is kept.
- The user may rename the Diary in Settings (one ‘다이어리 이름’ field, default “다이어리”). Older saved 일지/그림 names stay in storage but are no longer shown.
- The decorate screen is called ‘꾸미기’ (not ‘사진 꾸미기’). It decorates the whole date page at once (date, picture and text together); there is no separate text/picture mode or area (user request, 2026-12-04). Its tools (photo, pen, highlighter, eraser, undo) work anywhere on the page. Decorations are stored in the record's `pageDecor` in page coordinates; the scene, seed, style and text are never changed by them, and they stay when the page is reopened, the style is switched or the picture is redrawn. Older `journal` / `pictureDecor` decorations are drawn in the same place and moved into `pageDecor` when the page is next saved in 꾸미기. One photo per date, placed anywhere on the page; text flows around it. The photo sticker does not count as the day's one picture. ‘그림 다운로드’ exports the original picture without decorations.
- Users can change the diary cover, the 대화창 background and the character in 설정 (‘모양 바꾸기’, user request 2026-12-04). Choices apply at once and are saved in this browser (`app.look.v1`), not cleared by 모든 기록 삭제. Options use only existing assets or yarn drawing code, no downloads or generated images: covers 갈색 가죽 / 분홍 하트 자물쇠; backgrounds 안개 낀 저녁 (default) / 분홍 새벽 / 깊은 밤; characters 책 든 소녀 (default) / 털실 사람 / 털실 토끼 / 털실 고양이. The option set was chosen by the AI and may be changed by the user.
- Journal content can be switched between “내 원문만” and “AI 정리글 (음성 메모 시 편해요)”. Preserve both the user's original typed/transcribed text and the saved AI-edited final text. The display setting must not delete or overwrite either.
- Settings live inside the Diary.
- The screen flow is 오프닝 → 대화창 → 오늘의 페이지 → 다이어리.
- The 대화창 header is [날짜] [그림 테마] [페이지 만들기] (user request, 2026-12-04). It replaced the call timer, “대화 중” and “끊기”.
  - 날짜 opens a date picker (no future dates). If the chosen date already has a record, ask the same append question (“취소” / “추가하기”) before switching. If the user chose 추가하기 there, saving 오늘의 페이지 to that same date appends without asking again (user decision, 2026-12-04). If the date is changed again in 오늘의 페이지, or the record appeared later, the save-time question is asked as usual.
  - 그림 테마 opens an A2UI panel that reuses the 그림 꾸미기 fields, without drawing, preview or reference photo. The theme is kept with the draft and applied through the free mock `/api/scene` when the page is made.
  - 페이지 만들기 ends the conversation and opens 오늘의 페이지. It never saves.
- Diary volumes and gate decorations (user request and decisions, 2026-12-04):
  - The 오프닝 keeps the real iron-gate photo. Decorations are yarn drawings (Yarn API) over it; no paid or external image APIs.
  - The first volume's start date is chosen by the user with a date picker on the gate. Never pick it on the user's behalf. The first volume is 30일.
  - Each distinct date with a record inside the current volume's period [start, completion) grows one decoration. Same-date edits/appends add nothing. Deleting a record removes that date's decoration. 모든 기록 삭제 clears decorations but never changes a volume's start or completion date.
  - Completion = start date plus the calendar period, using the device's local date (months/years keep the day; a missing day becomes the month's last day). Not converted to a fixed number of days.
  - 한 권 완성 기준 (15일, 30일, 2개월, 6개월, 1년, 2년) for the next volume is saved at once and applies from the next volume.
  - In Settings the user can also change the current volume's start date and period (user request, 2026-12-04). The start date cannot be in the future or before the last archived volume's completion date. Changing them recalculates the completion date; records are not changed.
  - When complete, ‘새 다이어리 시작’ archives the volume; the new volume starts the day the user moves on, and the gate returns to the plain iron gate.
- User requests, 2026-12-04 (later batch):
  - The 오프닝 shows “오늘 하루를 말하거나 적어주세요” directly under the iron gate, larger than before (22px). It is plain text: it must not look like or act as a button or link (superseded the earlier tappable invitation). Tapping the gate still opens 대화창.
  - The whole app uses one font, A2Z (에이투지체). Neujot was removed.
  - AI words in 대화창 stay grey but must be clearly readable over the sky; other screens keep their colours.
  - Chat replies stay on the free local Ollama model. Replies are streamed as they are generated; the model is warmed up when the server starts and when the app opens. Do not switch to paid APIs or download models on the user's behalf.
  - 다이어리 shows “나의 챕터를 완성해요” above the single diary book.
  - Settings show 다이어리 시작일 and 한 권 완성 기준 in one card.
- Portfolio presentation uses a garden-themed invitation as the entry to the IL FILO page, not the app's garden gate. The portfolio itself should carry garden, yarn, and cross-stitch motifs.
- A portfolio voice demonstration may show the intended microphone interaction as a clearly labeled concept prototype until browser speech input/output is actually implemented.

## Cost and privacy limits

- Total backend and AI model cost must be 0 KRW. Do not call paid Claude or OpenAI APIs.
- This is an unconditional product rule: no paid or cloud AI. 대화창 replies come from Ollama running on this computer (`http://localhost:11434/api/chat`, model `gemma3:4b`; user request, 2026-12-04). The backend accepts only a localhost Ollama address. 오늘의 페이지 text and scenes still use the free local rules (mock). Paid provider classes, API keys, and provider-selection overrides must not be present in the runtime. Never rely on a temporary free tier.
- If Ollama is off or the model is missing, the 대화창 shows a Korean notice (at start and on send), keeps the typed text, and the app keeps working.
- Reference-photo influence on generated scenes and further location-specific backgrounds are phase-two work. Café, school (classroom) and restaurant interiors were built on 2026-12-03 at the user's request, alongside the studio and room interiors; other places (office, etc.) remain phase two. The current prototype's simple local photo tint is experimental, not an MVP promise.
- There is no sound-effect icon on screen. Sound is turned on or off with the ‘효과음’ switch in 설정, saved in this browser (`app.sound.v1`). When off, no sound effect plays. Sound is ON by default (user decision, 2026-12-03; the switch was added on user request, 2026-12-04).
- 설정 has one screen. The 오프닝 settings icon (bottom right) and the 다이어리 settings icon both open it (user request, 2026-12-04).
- Read-aloud (TTS) reads only the AI reply to a message the user sent by voice. Typed messages are not read aloud (user-confirmed, 2026-12-03).
- Voice must be processed on the device (user request, 2026-12-04). Speech input uses only the browser's on-device recognition mode (Web Speech API `processLocally = true`, `ko-KR`). Never fall back to the default cloud recognition or a cloud API. If the browser has no on-device mode, the microphone is shown off and the 대화창 asks for typed text. If Chrome needs the Korean language pack, the app asks before calling `install()`. Read-aloud uses Supertonic 3 running in the browser (onnxruntime-web, WebGPU or WebAssembly). Its model files are downloaded once with `backend/fetch_voice_assets.py` into `backend/voice_assets/` (not in git) and served by the app server at `/voice/`. The browser's `speechSynthesis` is not used, because it may pick online voices. No hosted Supertonic API.
- The backend has no paid-AI path at all. Do not describe paid AI as something that could be switched on.
- Keep records and photos local for this personal prototype. Photos must not be uploaded to the app backend.
- The current local storage is not encrypted. Do not describe it as secure or suitable for sensitive records.

## Collaboration rules

- Do not decide open product questions alone. Present options and let the user choose.
- Before edits, read the shared AI_GUIDE documents, the latest user request, the relevant PRD, and the affected code.
- After edits, append a dated Asia/Seoul entry to CHANGELOG.md.
- Preserve the README section titled “임시 결정”; it records earlier assumptions. Clearly follow newer explicit user decisions when that section conflicts with them.

## Current implementation gaps

The PRD and changelog describe product decisions; inspect code before assuming implementation is complete. Browser voice input/output, the Settings screen, renamable view labels and the 원문/AI 정리글 switch were implemented on 2026-12-03. Since 2026-12-04, speech input is on-device only (`processLocally`) and read-aloud is Supertonic in the browser; see the voice rule above. 대화창 replies use the local Ollama model; pages and scenes use the free mock rules.
