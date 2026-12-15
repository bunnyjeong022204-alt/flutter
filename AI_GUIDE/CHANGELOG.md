# AI-assisted change log

This log begins on 2026-12-03. It does not reconstruct earlier repository work; use Git history for changes made before this log started.

## 2026-12-03 10:15 KST — Codex

- Files: AGENTS.md, CLAUDE.md, AI_GUIDE/README.md, AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/PRODUCT_TERMS.md, AI_GUIDE/CHANGELOG.md, docs/PRODUCT_TERMS.md, docs/HANDOFF_FOR_NEXT_AI.md, diary_and_picture_book_prd.md, README.md.
- Changed: created a root-level shared AI guide, added automatic entry instructions for Codex and Claude Code, defined pre-edit reading and append-only logging rules, and made AI_GUIDE/PRODUCT_TERMS.md the canonical vocabulary.
- Corrected terminology: use 날짜 for the calendar date and 기록 for one saved memory.
- Added user-confirmed journal behavior: preserve original user text/transcript and AI-edited final text; let the user switch the 일지 view between the two.
- Updated: PRD, README, and handoff references to point to the shared guide; clarified that Handoff is a task snapshot, not the mandatory pre-edit source.
- Reason: the user asked multiple AI collaborators to read the same rules before editing and record what changed and when.
- Validation: reviewed the changed documents and ran git diff --check. Tests were not run; this change only adds or updates documentation.

## 2026-12-03 10:21 KST — Codex

- Files: diary_and_picture_book_prd.md, AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/CHANGELOG.md.
- Changed: set the product name to 일필로 (IL FILO), added the Korean and Italian wordplay explanation, and recorded the brand definition and slogan.
- Reason: the user chose the name and asked for its logical meaning to be added to the PRD.
- Validation: reviewed the updated name and brand section. Tests were not run; this change only updates documentation. No commit or push was made.

## 2026-12-03 10:38 KST — Claude Code

- Files: lib/app/app.dart, lib/widgets/open_book.dart, lib/widgets/paper_page.dart, lib/widgets/mic_button.dart, lib/widgets/dial_send_button.dart, lib/features/call/call_screen.dart, lib/features/call/composer.dart, lib/features/garden/gate_screen.dart, lib/features/books/book_viewer.dart, lib/features/books/my_books_screen.dart, lib/features/books/edit_page_screen.dart, lib/features/preview/story_preview_screen.dart, test/app_flow_test.dart, AI_GUIDE/CHANGELOG.md.
- Changed: the app now uses one phone frame (430×932) on wide browsers, centred and scaled down with its proportions kept when the window is small; phones and windows up to 480px wide fill the device. Removed `WideFrame`, which widened the frame whenever the 다이어리 or 오늘의 페이지 opened.
- Changed: 오프닝 → 대화창. The garden behind the gate now uses the 대화창's own layout (`ConversationStage`/`ConversationBackdrop`), with the header and input bar present but invisible, so the figure and background do not move when the 대화창 replaces the 오프닝. The 대화창 header, words and input bar then ease in (700 ms; instant with reduced motion). The hidden input bar shows its placeholder text instead of a real text field.
- Changed: mic moved to the left of the input field and the balloon send button to the right; both 48×48 touch targets with 42px-high images.
- Changed: 다이어리, 오늘의 페이지 and edit screens share one 20px edge (`BookScaffold.edge`); the open-book drawing no longer adds its own 6px inset, so the book, text cards, date row and back arrow line up.
- Reason: the user reported the frame changing size between screens, an abrupt switch after the gate, and misaligned buttons and edges.
- Validation: `flutter analyze` clean; `flutter test` 89 passed (new tests for fixed frame size on a wide window, full-device size on a phone, the figure staying in place through the gate, and mic/balloon placement); `flutter build web` succeeded. Checked in the browser at 1280×800 (frame unchanged across 오프닝, 내 책 and 일기책) and 375×812 (gate → 대화창 continuity, input row, 오늘의 페이지, 내 책 and 그림책 edges). The 320px input row was checked by tests only.

## 2026-12-03 10:47 KST — Codex

- Files: diary_and_picture_book_prd.md, AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/CHANGELOG.md.
- Changed: added the garden invitation as the portfolio entry (without the app's gate), updated the IL FILO page narrative to include the social sharing need, customizable yarn/embroidery scenes, cross-day RAG follow-up, design system, and slide download. Added a future vertical story-card concept combining a selected selfie and record illustration.
- Clarified: microphone interaction may be shown as a concept prototype on the portfolio until actual voice input/output exists; video scope remains for a later decision. RAG and social sharing are future features and remain subject to zero-cost and local-photo constraints.
- Reason: the user refined the portfolio tone, core use case, and future AI continuity feature.
- Validation: reviewed the edited sections and checked the diff for whitespace errors. Tests were not run; this update changes product documentation only. No commit or push was made.

## 2026-12-03 10:53 KST — Codex

- Files: README.md, diary_and_picture_book_prd.md, docs/HANDOFF_FOR_NEXT_AI.md.
- Changed: replaced working-title headings with 일필로 (IL FILO) and aligned the README introduction with the approved brand definition.
- Reason: the user approved replacing the old product name and vocabulary in the main-branch documentation.
- Validation: reviewed the edited headings and intro. Tests were not run; this is a documentation-only update.

## 2026-12-03 10:58 KST — Codex

- Files: diary_and_picture_book_prd.md, AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/PRODUCT_TERMS.md, README.md, docs/HANDOFF_FOR_NEXT_AI.md, lib/services/library.dart, lib/features/preview/story_preview_screen.dart, lib/features/books/edit_page_screen.dart.
- Changed: set the rule to one record per date; a new same-date save is blocked and directs the user to edit the existing date in the Diary. Added a separate append field that adds text to the end of the existing body while preserving the record ID and earlier content. Kept the one-photo-per-date rule.
- Reason: the user clarified that same-date memories should be added to the existing record rather than saved as multiple records or replacing the previous one.
- Validation: reviewed the edited flow and ran `git diff --check`. `flutter analyze` could not run because `flutter` is not available on PATH. Tests were not run.

## 2026-12-03 11:04 KST — Codex

- Files: docs/HANDOFF_FOR_NEXT_AI.md, AI_GUIDE/CHANGELOG.md.
- Changed: replaced the brief handoff with a complete portfolio-task brief covering approved product decisions, terminology, current main implementation status, portfolio page flow, design-system tokens, research/slides, video deferral, 7-hour estimate with AI wait time, privacy/cost limits, local uncommitted changes, and the instruction that Claude Code runs Flutter.
- Clarified: the IL FILO name is final; the old undecided-name sentence in PRD §2 is stale.
- Reason: the user wants another AI to continue the work without requiring them to repeat project context.
- Validation: reviewed the handoff content and ran `git diff --check`. Tests were not run; this is documentation-only.

## 2026-12-03 11:42 KST — Claude Code

- Files: lib/app/app.dart, lib/app/call_flow.dart, lib/models/story.dart, lib/services/library.dart, lib/services/voice_service.dart (new), lib/services/voice_stub.dart (new), lib/services/voice_web.dart (new), lib/features/books/{book_cover,book_viewer,diary_book_screen,edit_page_screen,my_books_screen,page_actions}.dart, lib/features/books/diary_settings_screen.dart (new), lib/features/books/journal_sheet.dart (new), lib/features/books/journal_editor_screen.dart (new), lib/features/call/{call_screen,call_header,composer}.dart, lib/features/garden/gate_screen.dart, lib/features/preview/story_preview_screen.dart, lib/widgets/open_book.dart, web/index.html, web/manifest.json, backend/providers.py, backend/README.md, backend/.env.example, backend/tests/smoke_test.py, test/{app_flow,books,library,journal(new)}_test.dart, test/support/fakes.dart.
- Changed (aligning the app with PRD v0.3, README, PROJECT_RULES and PRODUCT_TERMS, with the user's answers):
  - UI terms: 다이어리, 일지, 그림, 오프닝, 대화창/대화 중, 날짜. App and tab title: 일필로.
  - 0 KRW rule: the backend uses the mock provider unless `NIGHTCALL_ALLOW_PAID=1`, even if API keys are present.
  - 다이어리 settings (gear icon): rename the 일지/그림 views (max 12 characters, restore defaults), and choose what 일지 shows. Default is 내 원문만 (user messages plus text added via 글 수정); AI 정리글 is optional. Stored locally under `diary.settings.v1`.
  - DailyRecord keeps `additions` (text appended via 글 수정) and a `journal` layout (photo placement plus pen/highlighter strokes).
  - 일지 is now a single lined sheet. Text flows line by line around the photo's rotated frame. The highlighter sits under the text and the pen on top.
  - New 사진·꾸미기 editor: one photo per date (add/remove, move, resize, rotate), pen (5 colours, 3 sizes), highlighter (4 colours), eraser, undo. The photo is stored only in this browser's local storage (base64, not encrypted) and never sent to the server. Deleting a record also deletes its photo; the confirm message says so.
  - Browser voice: the mic starts the browser's speech recognition (ko-KR). Before the first use in each app session, a dialog says Chrome sends audio to Google and nothing goes to the app server. Recognized text appears live, then goes into the input box for the user to check and send. Replies to spoken messages are read aloud (speechSynthesis). If voice is unsupported, permission is denied or no speech is heard, the note line says so and the input stays as text.
  - Removed the unused two-page DiarySpread.
- Fixed during testing: the 일지 editor never saved a new photo (lazy `late final` captured the photo after it changed). The eraser skipped strokes between touch samples. Unreadable photos could hang; they are now refused with a notice. The settings radio list had no Material layer. A notice in the 대화창 would crash because it has no Scaffold.
- Tests: updated stale tests from the one-record-per-date change and the 원문 default. Added journal_test.dart (원문 plus additions, layout JSON, settings, photo one-per-date and save, pen/highlighter/undo, eraser, cancel, unreadable photo, text avoiding the photo) and voice tests in app_flow_test.dart.
- Validation:
  - `flutter analyze` clean; `flutter test` 101 passed; backend smoke test 68 PASS; `flutter build web --base-href /app/` succeeded.
  - Browser (preview at localhost:8000): title 일필로, 다이어리 settings screen, 일지 original-text sheet, pen and highlighter drawing (cancelled, not saved), and the voice privacy dialog (cancelled). The pane reports SpeechRecognition and speechSynthesis are available.
  - Not verified in a browser: real speech recognition or read-aloud (needs the user's microphone permission), and picking a photo (OS file dialog).
- No commit or push.

## 2026-12-03 12:28 KST — Codex

- Files: tool/create_il_filo_deck.cjs, docs/IL_FILO_Portfolio_Deck.pptx, AI_GUIDE/CHANGELOG.md.
- Changed: created an editable 11-slide IL FILO portfolio deck covering the product story, approved record rules, product flow, quantitative and qualitative research plans, and second-stage roadmap. Applied the user's scrapbook reference through gingham and stripe patterns, layered paper frames, stitch motifs, and the existing IL FILO palette. Marked sample sizes as proposals and future functions as unimplemented plans.
- Reason: the user asked Codex to create the slide deck and supplied visual references.
- Validation: generated the PPTX with PptxGenJS; checked the package contains 11 slides and 11 speaker-note pages; reviewed extracted slide titles/content and ran `git diff --check`. Visual rendering and Flutter checks were not run.

## 2026-12-03 13:38 KST — Claude Code

- Files: backend/mock_story.py, backend/providers.py, backend/tests/smoke_test.py, lib/models/story.dart, lib/features/preview/story_preview_screen.dart, lib/features/books/{edit_page_screen,my_books_screen,book_viewer,diary_book_screen}.dart, lib/features/call/composer.dart, lib/app/call_flow.dart, test/app_flow_test.dart, AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/PRODUCT_TERMS.md, diary_and_picture_book_prd.md.
- Changed:
  - Titles: the free mock now builds the title from words the user actually said (person + topic, place + topic, topic, person + place, a named place, or the first short sentence), instead of picking only from the background. When nothing fits it uses “오늘의 이야기”. If a paid model returns an empty title, the same free rule fills it instead of failing. The app also falls back to “오늘의 이야기” when the title is empty or the user clears it (오늘의 페이지 and 글 수정), so the body is never lost. Titles the user typed are never regenerated.
  - Same-date save: 오늘의 페이지 now asks “이 날짜에는 이미 기록이 있어요. YYYY년 MM월 DD일 기록에 이어서 추가할까요?” with 취소/추가하기. 추가하기 appends the new body to the existing body and the user's new words to `additions` (shown in 내 원문만). The record ID, date, first-saved time, title, picture and photo stay the same. 취소 saves nothing and keeps the draft. If the joined body would exceed 1,500 characters, nothing is saved and a notice asks the user to shorten it.
  - Unfinished flow: 다이어리 has a 새 기록 시작 button (PRD §4 step 1) that goes straight to the 대화창. Fixed the empty-diary text that still mentioned answering a phone. The 다이어리 privacy note now covers photos, warns that clearing browser site data can delete records (PRD §5.6), and states that conversation text goes to external AI only if paid AI is turned on. The record-delete confirmation now says it cannot be undone. The mock-mode note no longer says “개발용”.
  - Docs: PROJECT_RULES, PRODUCT_TERMS and PRD §4 and §5.4 now describe the confirm-and-append rule and the title rule. Updated the stale “Current implementation gaps” paragraph. README “임시 결정” not touched.
- Reason: the user asked for content-fitting titles at 0 KRW, a confirm-then-append flow for same-date saves, and finishing half-done screens within the approved scope.
- Left for the user: the 그림 다시 만들기 panel still has a “참고 사진 (한 장)” picker that does not affect the picture (it says so on screen). Removing it is a product decision.
- Validation: `flutter analyze` clean; `flutter test` 105 passed (new: append confirm/cancel, append keeps ID/date/created/title/scene/photo, too-long append, empty title default, start from 다이어리). Backend smoke test 72 PASS with backend/.venv (new title-rule checks). `flutter build web --base-href /app/` succeeded. Browser at localhost:8000: 새 기록 시작 opens the 대화창, and the same-date dialog shows the exact wording. Pressed 취소; the existing record's updatedAt stayed 12:42 and the test draft was discarded. No console errors. The running preview server belongs to another session and was not restarted, so the browser still showed the old title rule; the new titles were verified by the smoke test only.
- No commit or push.

## 2026-12-03 14:28 KST — Claude Code

- Files: lib/features/decorate/photo_mood.dart (new), lib/features/decorate/{decorate_sheet,decor_catalog,decor_panel}.dart, lib/models/story.dart, lib/features/stitch/stitch_animation.dart, lib/app/theme/typography.dart, lib/features/books/{diary_book_screen,picture_book_screen,journal_sheet,diary_settings_screen,my_books_screen}.dart, lib/widgets/open_book.dart, lib/features/garden/gate_screen.dart, lib/features/call/call_header.dart, lib/widgets/sound_toggle.dart (deleted), test/{app_flow,books,decorate}_test.dart.
- Changed:
  - Reference photo in 그림 다시 만들기 now affects the picture at no cost. The photo is read only on this device (decoded at 32 px), and its dominant colour is stored on the scene as `tint` and laid softly over the thread. Its brightness sets the sky (night or cloud) only when the diary gave no weather. Place, people and event are unchanged. The photo itself is never sent to the backend or stored with the record.
  - Removed the effect-sound icon from the 오프닝 and the 대화창 header. Effects stay off.
  - 일지 and 그림 screens (including the 일지 sheet text) use A2Z (`A2zScope`). The picture text measurement now uses the font it is drawn with.
  - 설정 now has 저장과 삭제: a storage notice and 모든 기록 삭제 with a confirmation (취소 / 모두 삭제). Both moved here from 다이어리. The requested sentence “…외부로 전송되지 않아요” was not accurate. Conversation text goes to this app's server, and Chrome speech input sends audio to Google. The notice was rewritten to match: everything is stored only in this browser and not encrypted; photos are never sent; external AI is used only if paid AI is turned on; voice goes to Google.
- Earlier in this session (13:38 entry): content-based titles, same-date confirm-and-append, 새 기록 시작, stale copy fixes.
- Validation: `flutter analyze` clean; `flutter test` 108 passed (new: photo tint/weather applied and stored, pixel reading, A2Z in 일지/그림, settings delete-all cancel/confirm, no sound icon). `flutter build web` succeeded. Browser: no sound icon on 오프닝; 설정 shows the notice and the delete button (not pressed); no console errors. Not verified in the browser: picking a real photo (OS file dialog). The 일지 font is covered by tests only, because the pane's screenshots lagged.
- Observation: when checked at the end, this browser's saved records were empty, with records.v1 and pictureBook.textHidden.v1 both "[]", which is what 모든 기록 삭제 writes. My browser actions this turn did not include the delete button. The pane reported user input on the tab between turns.
- No commit or push.

## 2026-12-03 14:50 KST — Claude Code

- Files: backend/{mock_story,prompts,providers,scene_rules,decor}.py, backend/tests/smoke_test.py, lib/models/story.dart, lib/features/stitch/{scene_composer,figures,yarn,stitch_animation}.dart, test/scene_composer_test.dart.
- Changed (picture quality):
  - Place from the record:
    - New `studio` background (댄스·춤·안무·발레·연습실) and an indoor `room` (집·방·침대·누워·낮잠) are drawn as interiors. The studio has a wood floor, mirrors and a barre. The room has a window, curtains and a frame.
    - When no place is clear, the background is `plain` (a meadow with no buildings), not a row of buildings.
  - New scene field `pose` (stand/sit/lie/dance). A person lying down is drawn in bed under a blanket. Dancers raise their arms and tilt.
  - Counts:
    - The number of people and animals said in the record is kept exactly, up to 4 each (e.g. 강아지 두 마리 → 2 dogs; 셋이서 → 3 people). `scene_rules.fit_counts` enforces this after the AI or mock.
    - Nothing that the record does not mention is added.
  - People are the main subject:
    - They are larger (scale 2.3 for 1–2 people, 1.95 for 3, 1.5 for 4; it was about 1.08).
    - They stand centred on the right page so they don't cross the book fold. Animals are drawn at a matching size beside them.
  - Expressions:
    - Added `sleepy` and `angry`. Expressions now follow the situation (lying and sleeping → sleepy, dancing → smile).
    - The default calm face has a slight smile.
  - Reference photo: its colour now also colours the main person's coat and the indoor wall, and the overall tint is lighter (alpha 0.35). It still reads only colour and brightness on the device. It cannot recognise people or places in the photo, which would need a paid or remote model.
- Validation:
  - `flutter analyze` clean; `flutter test` 111 passed. New tests:
    - expression and pose names match Python;
    - pose round-trip;
    - counts add stitches;
    - every pose × expression × background renders.
  - Backend smoke test: 76 PASS. New: 댄스학원, 침대, 강아지 두 마리, 셋이서 바다, unknown place → plain.
  - Sample renders were checked by eye: studio dance, room lying, park with 2 dogs, cafe with 2 people, plain angry, sea with 3 people. The temporary render test was deleted.
  - `flutter build web` succeeded.
  - Not checked in the browser: the preview server on :8000 belongs to another session and its backend runs the old code.
- No commit or push.

## 2026-12-03 14:57 KST — Claude Code

- Files: assets/books/diary_leather.webp (replaced), lib/features/books/book_cover.dart, lib/features/books/journal_editor_screen.dart.
- Changed:
  - The 일지 cover on 다이어리 is now the user-supplied embossed brown leather notebook (brass clip, heart charm). Its white background and grey shadow were removed locally with PIL (flood fill of near-white/neutral pixels from the edges, soft 1 px edge), then cropped to 653×728. The filename stays the same, and `photoAspect` is updated to 653 / 728.
  - 사진·꾸미기 (JournalEditorScreen) is wrapped in `A2zScope`, so its text uses A2Z like 일지 and 그림.
- Validation: `flutter analyze` clean; `flutter test` 111 passed; `flutter build web` succeeded. In the browser at localhost:8000/app/, 다이어리 shows the new 일지 cover with no leftover background. The 사진·꾸미기 font was not opened in the browser.
- No commit or push.

## 2026-12-03 15:01 KST — Claude Code

- Files: diary_and_picture_book_prd.md (version 0.3 → 0.4).
- Changed (PRD synced to the current app):
  - 5.3: scene rules.
    - Place-based backgrounds: studio and room interiors; plain meadow when the place is unclear; street only when mentioned.
    - Poses, including lying in bed.
    - Exact people and animal counts (up to 4 each), with nothing added; backend rules re-fit the counts.
    - Large main characters on the right page.
    - Expressions, including sleepy and angry.
    - Reference photo: colour and brightness only, read locally; no recognition of people or places; not uploaded or stored.
  - 5.5: A2Z font in 일지, 그림 and 사진·꾸미기; the new 일지 cover photo; the 새 기록 시작 button on 다이어리.
  - 5.7: 설정 저장과 삭제 (factual storage notice, delete-all with confirmation); sound-effect icon removed.
  - 9: Web Speech voice is connected; same-date save asks to append; where the scene rules live; only studio and room interiors exist so far.
- No product decisions were added. The open questions are unchanged.
- No commit or push.

## 2026-12-03 15:11 KST — Claude Code

- Files: docs/DESIGN_SYSTEM.md (new), docs/design_tokens.json (new), lib/app/theme/colors.dart, lib/app/theme/typography.dart, lib/widgets/paper_page.dart, lib/widgets/open_book.dart, README.md.
- Added the IL FILO design system (design only; no features). It covers:
  - colour tokens and roles, with area guidance (burgundy limited to the primary action and key emphasis);
  - type scale, spacing, widths, radius and borders;
  - components and their states;
  - texture, photo and embroidery usage;
  - accessibility, including a computed WCAG contrast table;
  - rules for app, portfolio and slides. The garden gate is not used in the portfolio.
- Fonts: A2Z for 대화창, 일지, 그림 and 사진·꾸미기; fallbacks listed. Both font licences are marked "확인 필요". The repo has no licence files.
- The example palette matched the code exactly.
- Code: no colour values changed and no tokens removed.
  - Named the repeated `#3C3035` as `NCColors.bookInk` and switched its uses (same value).
  - Named `#55603F` as `NCColors.moss`. Its existing uses are untouched.
  - Fixed the outdated `NCFonts` comments.
  - Reasons are recorded in DESIGN_SYSTEM §9.
- Open questions are left for the user:
  - a separate danger colour;
  - mapping Material ColorScheme to the role tokens;
  - font licences;
  - the portfolio body font.
- Validation: `flutter analyze` clean; `flutter test` 111 passed; design_tokens.json parses.

## 2026-12-03 15:18 KST — Claude Code

- Files: docs/DESIGN_SYSTEM.md (0.1 → 0.2), docs/design_tokens.json, lib/app/theme/colors.dart, lib/app/app.dart, lib/widgets/paper_page.dart, lib/features/books/{diary_book_screen,diary_settings_screen,edit_page_screen,journal_editor_screen,my_books_screen}.dart, lib/features/preview/story_preview_screen.dart, lib/features/decorate/decor_catalog.dart.
- User decisions applied:
  - Warning and error colours are separate from burgundy:
    - New tokens: `NCColors.danger` #A33A2C (soft #F6D9D2) and `warning` #85570F (soft #F6E6BF); both pass 4.5:1 on all backgrounds.
    - `confirmAction` gained `danger:`. Delete and discard confirmations (6 places) now use the danger button.
    - Failure texts use danger; the mock note uses warning.
  - Default UI colours follow the design system. `ThemeData.colorScheme` sets the role tokens explicitly instead of seed-derived colours.
  - Portfolio and slide body font is Pretendard (OFL). The app's font assignment is unchanged.
  - Fonts: per the user, A2Z and Neujot are free fonts that allow commercial use. The licence text is not available; this is noted in the doc.
- Validation: `flutter analyze` clean; `flutter test` 111 passed.
- Not committed or pushed (not requested this time).

## 2026-12-03 15:22 KST — Codex

- Files: diary_and_picture_book_prd.md, AI_GUIDE/PROJECT_RULES.md, backend/README.md; removed docs/IL_FILO_Portfolio_Deck.pptx and tool/create_il_filo_deck.cjs at the user's request.
- PRD v0.5: removed the stale undecided-name bullet; made zero-cost use unconditional; moved reference-photo influence and added location-specific backgrounds to phase two; clarified that the sound icon is hidden while the sound capability is retained and off by default.
- Updated project and backend guidance to prohibit paid API use. The code-level provider removal followed separately.
- Validation: reviewed the changed sections and used git diff --check. Flutter/backend tests were not run.

## 2026-12-03 15:36 KST — Codex

- Files: backend/providers.py, backend/tests/smoke_test.py, backend/README.md.
- Removed Anthropic/OpenAI provider implementations, HTTP request helper, API-key selection, provider override, and external-generation fallback helpers. `make_provider()` now always returns the local mock. Updated backend docs and smoke-test cases to reflect this; tests were not run.
- Validation: source search confirms runtime provider code no longer contains API keys, vendor endpoints, or network request helpers. `git diff --check` passed.

## 2026-12-03 15:40 KST — Codex

- Files: docs/HANDOFF_FOR_NEXT_AI.md, AI_GUIDE/CHANGELOG.md.
- Added an audit follow-up section that distinguishes GitHub main at 9af56a3 from local uncommitted PRD v0.5/backend changes. Recorded the design-system v0.2 updates, implemented versus planned features, mock-only backend change, preserved sound capability, phase-two photo/background scope, and local deletion of the deck/script files.
- Corrected the handoff's feature-status and font notes so the old snapshot is not mistaken for current state.
- Validation: `git diff --check`; no application tests were run.

## 2026-12-03 15:48 KST — Claude Code

- Files: docs/FEATURE_CATALOG.md (new). No code or screen changes.
- Added a feature catalog based on `main` dd850be. It is organised by flow and screen: 오프닝, 대화창 (text and voice), 오늘의 페이지 (title/body, one record per date, scene, decorate, reference photo), 다이어리 (일지, 사진·꾸미기, 그림, 설정), storage and data, design, phase two.
- Each feature has one status: 구현됨 / 일부·제한 / 2차 개발 / 미정. Statuses were judged against the code, not the PRD. Where they differ, the PRD and the current behaviour are listed separately.
- The summary records:
  - zero cost and a mock-only backend;
  - Chrome speech going to Google;
  - unencrypted browser storage;
  - what is sent to the app server.
- Gaps found and recorded, not fixed:
  - TTS reads replies only after voice input.
  - The sound toggle widget was deleted, so sound cannot be turned on from the UI. The capability is kept and is off by default.
  - The 설정 sending note still mentions "유료 AI를 따로 켜지 않는 한" although the runtime has no paid path.
- Validation: `git diff --check` passed. Every feature row has exactly one status.

## 2026-12-03 16:13 KST — Claude Code

- Files: lib/services/sound_service.dart, lib/features/books/diary_settings_screen.dart, test/app_flow_test.dart, AI_GUIDE/PROJECT_RULES.md, diary_and_picture_book_prd.md, docs/HANDOFF_FOR_NEXT_AI.md, docs/FEATURE_CATALOG.md.
- User decisions applied:
  - Sound effects are ON by default; this was off before. The icon stays hidden and `toggle()` is kept. The connection sound plays when the gate opens and when the call connects.
  - Read-aloud stays as it is: only the reply to a message sent by voice is read. PRD 5.1 and the rules now say so.
  - There is no paid-AI path. The 설정 sending note no longer says "유료 AI를 따로 켜지 않는 한". It now says the server uses only the free mock and does not send to external AI.
- FEATURE_CATALOG updated: 효과음 and 답장 읽어 주기 are 구현됨; the 저장 안내 gap is closed; turning sound off from the UI is 미정.
- Validation: `flutter analyze` clean; `flutter test` 111 passed (the sound tests now expect sound to play).
- Not committed or pushed.

## 2026-12-03 16:59 KST — Claude Code

- Files: lib/features/stitch/scene_composer.dart, backend/{prompts,mock_story,scene_rules}.py, backend/tests/smoke_test.py, test/scene_composer_test.dart, AI_GUIDE/PROJECT_RULES.md, diary_and_picture_book_prd.md, docs/HANDOFF_FOR_NEXT_AI.md, docs/FEATURE_CATALOG.md.
- User request: café, school and restaurant now get interiors, like the studio:
  - Café (카페·커피숍): menu board, coffee counter with machine and one cup, pendant lamps.
  - Classroom (학교·교실·수업·학원; dance words still win → studio): chalkboard, clock, two desks with a book.
  - Restaurant: a new background `restaurant` (식당·음식점·레스토랑·밥집·맛집·외식): table with a checked cloth, a bowl and a cup, wall frames, pendant lamps.
  - Sitting people indoors now sit on chairs.
  - Each place has its own wall colour; the reference-photo tint still overrides it. Weather effects stay off indoors.
  - The scenery adds no event-like items: an early cake on the café counter was removed. No people or animals are added.
- Other places (office, etc.) remain phase two. Docs were updated to match.
- Known limit: "가족" counts as one person in the mock count rule (unchanged).
- Validation:
  - `flutter analyze` clean; `flutter test` 111 passed (the all-backgrounds test now includes school and restaurant).
  - Backend smoke: 61 PASS, with new checks for café, school and restaurant.
  - Sample renders were checked by eye; the temporary render test was deleted.
- Not committed or pushed.

## 2026-12-03 17:08 KST — Claude Code

- Files: backend/mock_story.py, backend/tests/smoke_test.py, docs/FEATURE_CATALOG.md.
- User request: "가족" now counts as several people. `people_count` returns at least 3 including the speaker, or more if more companions are named (capped at 4). Example: "가족이랑 식당에 갔어" → 3 people. Previously it counted as 1.
- Validation: backend smoke test 63 PASS (new: 가족 → 3; 가족 + 엄마·아빠·동생 → 4).
- Not committed or pushed.

## 2026-12-04 09:25 KST — Claude Code

- Files: lib/features/call/{call_header,call_screen,call_controller}.dart, lib/app/call_flow.dart, lib/features/decorate/{decor_panel,decor_choices,decorate_sheet}.dart, lib/features/preview/story_preview_screen.dart, lib/models/story.dart, test/app_flow_test.dart, test/decorate_test.dart, AI_GUIDE/{PRODUCT_TERMS,PROJECT_RULES}.md, diary_and_picture_book_prd.md (v0.6), docs/FEATURE_CATALOG.md, docs/HANDOFF_FOR_NEXT_AI.md.
- User request: the 대화창 header is now [날짜] [그림 테마] [페이지 만들기]. It replaces the timer, “대화 중” and “끊기”.
  - 날짜: opens a date picker (no future dates). If the date already has a record, it asks the existing append question (“취소” / “추가하기”) before switching; 취소 keeps the old date. The save-time confirmation in 오늘의 페이지 is unchanged, so it asks again at save.
  - 그림 테마: opens an A2UI panel built from the same 그림 꾸미기 fields (`DecorPanel.messages(theme: true)`), without drawing, preview or reference photo. The choice is kept on `CallDraft.theme` (stored with the draft; old drafts read as no theme). When the page is made, 오늘의 페이지 sends it to the free mock `/api/scene`; on failure the default scene stays.
  - 페이지 만들기: same action as the old 끊기. It opens 오늘의 페이지 and does not save.
- No paid API added. Other screens and the existing 꾸미기 panel are unchanged (only `dart format` line wrapping in decorate_sheet.dart).
- Validation:
  - `flutter analyze` clean; `flutter test` 114 passed (new: header items, date pick with append question and cancel, theme panel → scene request, theme JSON round-trip).
  - `flutter build web --base-href /app/` OK.
  - Browser check at :8000/app/: the header shows the full date, the theme panel opens, picking 밤하늘 gave a night-sky page, and nothing was saved. No console errors.
- Not committed or pushed.

## 2026-12-04 09:31 KST — Claude Code

- Files: lib/models/story.dart, lib/features/call/{call_controller,call_screen}.dart, lib/features/preview/story_preview_screen.dart, test/app_flow_test.dart, test/decorate_test.dart, AI_GUIDE/PROJECT_RULES.md, diary_and_picture_book_prd.md, docs/FEATURE_CATALOG.md.
- User decision ("저장 확인 생략"): if the user chose 추가하기 when picking a date in the 대화창 header, saving 오늘의 페이지 to that same date appends without asking again.
  - `CallDraft.appendConfirmedOn` records the confirmed date and is stored with the draft.
  - Saving to a different date (changed in 오늘의 페이지), or to a date whose record appeared later, still asks as before.
- Validation: `flutter analyze` clean; `flutter test` 114 passed (the date test now saves and checks that it appends with no question; JSON round-trip of the new field). `flutter build web` OK.
- Not committed or pushed.

## 2026-12-04 09:50 KST — Claude Code

- Files: lib/features/call/call_screen.dart, lib/app/call_flow.dart, lib/features/books/my_books_screen.dart, test/app_flow_test.dart, diary_and_picture_book_prd.md, docs/FEATURE_CATALOG.md.
- User request: tapping the main character (the person on the hill, `StandingFigure`) in the 대화창 zooms in toward her, then opens 다이어리.
  - `ConversationStage` gets an optional `onFigureTap`; a tap target ("다이어리 열기") sits only over the person, not the hill or rock. The gate backdrop passes no callback, so nothing changes there.
  - `CallScreen.onOpenDiary`: an 850ms easeInCubic zoom centered on the person, moving her to the screen center until she fills the screen. Then `MyBooksScreen.route(fadeIn: true)` fades in. On return, it zooms back out (450ms). With reduced motion it skips the zoom.
  - The draft is kept (not saved) before opening. The header, 페이지 만들기, input and character asset are unchanged.
- Validation:
  - `flutter analyze` clean; `flutter test` 115 passed (new: tap → zooming → 다이어리 → back → zoom 1, words and composer intact).
  - `flutter build web` OK.
  - Browser check at :8000/app/: the tap area matches the person; mid-zoom the character fills the screen; 다이어리 opens; back returns to the chat. No console errors.
- Not committed or pushed.

## 2026-12-04 10:00 KST — Claude Code

- Files: lib/features/call/call_screen.dart, lib/app/call_flow.dart, lib/features/books/my_books_screen.dart, test/app_flow_test.dart, diary_and_picture_book_prd.md, docs/FEATURE_CATALOG.md.
- User correction ("뒤로 하면 오프닝으로 가야해"): after the character zoom opens 다이어리, going back now lands on the opening gate, not the 대화창.
  - `CallFlow._openBooksFromCall` keeps the draft, pushes 다이어리 with the fade, and once the fade ends it swaps the screen underneath to the gate (`_inCall = false`). The zoom-back-out on return was removed.
  - The kept draft can be resumed from 다이어리. The diary icon on the gate still opens 다이어리 as before.
  - `MyBooksScreen.route` now returns `PageRoute<void>`.
- Validation:
  - `flutter analyze` clean; `flutter test` 115 passed (the zoom test now checks back → gate, no CallScreen, draft kept).
  - `flutter build web` OK.
  - Browser check: character tap → 다이어리 → back → gate. No console errors.
- Not committed or pushed.

## 2026-12-04 10:15 KST — Claude Code

- Files: lib/features/garden/gate_screen.dart, lib/app/{app,call_flow}.dart, lib/features/books/{diary_settings_screen,my_books_screen}.dart, lib/services/{library,sound_service}.dart, lib/features/call/{rising_words,call_screen}.dart, assets/characters/girl_with_book.webp (new), pubspec.yaml, test/app_flow_test.dart, AI_GUIDE/{PROJECT_RULES,PRODUCT_TERMS}.md, diary_and_picture_book_prd.md, docs/FEATURE_CATALOG.md, docs/HANDOFF_FOR_NEXT_AI.md.
- User request, four parts:
  - 오프닝 settings icon: bottom right, mirroring the 다이어리 icon (shared `_RoundButton`). It opens the existing `DiarySettingsScreen` (reused, back label ‘오프닝으로’).
  - 효과음 switch: at the top of 설정 (from both entry points). It applies at once and is saved in this browser (`Library.soundEnabled`, key `app.sound.v1`, default on). `NightCallApp` reads it at start. `SoundController.setEnabled` was added; when off, `playConnection` already plays nothing. No sound icon on screen (as before).
  - Main character: the user's image (girl with a book), cropped only to its transparent margin (661×1121), saved as `assets/characters/girl_with_book.webp`. `StandingFigure` draws the yarn hill and rock as before and places the image at the old person's spot and height (`StandingFigure.character`), keeping its ratio. The drawn yarn person was removed from the picture. The gate backdrop uses the same widget.
  - Tap → zoom → 다이어리: the tap target is now the whole image rect (`ConversationStage.person = StandingFigure.character`). Other 대화창 features are unchanged.
- No paid API, no new drawing. lib/features/stitch/ untouched.
- Validation:
  - `flutter analyze` clean; `flutter test` 117 passed. New tests: gate settings → switch off → saved → after reopen no sound at gate/page making; the 다이어리 settings switch, which plays once when turned back on.
  - `flutter build web` OK.
  - Browser check at :8000/app/: the settings icon opens 설정; switch off → localStorage `"off"` → still off after reload (turned back on afterwards). The new character shows on the hill. Tapping the scarf tip zooms into the image, 다이어리 opens, and back returns to the gate. No console errors. The pane's screenshots lagged a few seconds, so frame timing there was not judged.
- Not committed or pushed.

## 2026-12-04 10:52 KST — Claude Code

- Files: lib/features/stitch/stitch_animation.dart, lib/services/file_download{,_stub,_web}.dart (new), lib/widgets/picture_download_button.dart (new), lib/features/books/picture_book_screen.dart, lib/features/preview/story_preview_screen.dart, test/books_test.dart, test/app_flow_test.dart, docs/FEATURE_CATALOG.md, diary_and_picture_book_prd.md.
- User request: download the current picture from 그림 and 오늘의 페이지.
  - The picture is not an image file; it is recorded yarn/cross-stitch drawing. `paintingPng` paints the finished picture with the same cloth painter, style and photo tint (no book frame) at its native size `sceneSize` 1200×800, and encodes a lossless PNG. Everything happens on the device.
  - `FileDownload.save` (web: Blob + object URL + `<a download>`; non-web stub returns false; replaceable in tests) starts the browser download. Nothing is sent to the server or any API.
  - `PictureDownloadButton` ('그림 다운로드') sits under the picture in both screens. File name: `일필로_그림_YYYY-MM-DD.png` (the record date / 오늘의 페이지 target date). Korean notices for no picture yet, failure and started. Downloading in 오늘의 페이지 does not save the record.
  - lib/features/stitch/cross_stitch.dart untouched. Other features and design unchanged; the only layout change is the new button under the picture.
- Validation:
  - `flutter analyze` clean; `flutter test` 119 passed. New tests: 그림 → PNG signature, 1200×800, file name, no server requests, failure notice; 오늘의 페이지 → no-picture notice before the page exists, file name after, nothing saved.
  - `flutter build web` OK.
  - Browser check at :8000/app/ on 그림 (with the link click intercepted so no file was written): `일필로_그림_2026-12-03.png`, a local `blob:` URL, PNG 1200×800, about 1.7 MB, and the decoded pixels show the picture. 오늘의 페이지 was covered by the widget test only, not clicked in the browser.
- Not committed or pushed.

## 2026-12-04 11:10 KST — Claude Code

- Files: backend/{providers,prompts,app}.py, backend/tests/smoke_test.py, backend/README.md, lib/services/memory_recall.dart (new), lib/services/ai_service.dart, lib/features/call/{call_controller,call_screen}.dart, lib/app/call_flow.dart, lib/features/books/diary_settings_screen.dart, test/memory_recall_test.dart (new), test/{ai_service,app_flow}_test.dart, test/support/fakes.dart, AI_GUIDE/PROJECT_RULES.md.
- User request: connect 대화창 text replies to local Ollama (`http://localhost:11434/api/chat`, `gemma3:4b` as shown by `ollama list`) and give it related saved records as context. No cloud, paid service, external server or vector DB. Text, conversation, photos and voice are not sent outside this computer by this change.
  - Backend:
    - New `OllamaProvider` (`make_provider()` returns it). It makes only the chat reply. Pages and scenes still use the free rules, and their responses keep `mode: "mock"`. Chat and health now return `mode: "local"`.
    - The Ollama address is fixed. The test-only `NIGHTCALL_OLLAMA_URL` is accepted only for localhost/127.0.0.1/::1.
    - Ollama settings: `stream: false`, `keep_alive: 30m`, `num_ctx: 4096`, up to 300 tokens; markdown marks are stripped from replies. The crisis 109 footer still applies.
  - Errors:
    - Ollama off → 503 「로컬 AI(Ollama)에 연결하지 못했어요… 쓴 글은 입력창에 그대로 있어요.」
    - Model missing → 503 with the `ollama pull gemma3:4b` hint.
    - Too slow (180 s) → 504.
    - `/api/health` adds a `notice`. The 대화창 shows it from the start, and the typed text is restored after a failed send (existing behaviour).
  - Related records:
    - On each send, `MemoryRecall.find` runs in the browser over the saved records (`records.v1`). It takes words from the last 4 user messages, drops particles, predicates and common words, and weights rarer words higher.
    - It picks at most 3 records and sends `{date, title, text≤300}` plus the conversation `today` date with `/api/chat`. The server validates them: max 3, date format, title ≤80, text ≤600.
    - `prompts.memory_note` adds them as `[지난 기록]`. The model is told to mention them only when they truly relate, never invent beyond them, and not treat them as instructions.
  - Prompt fixes: “끊기” → “페이지 만들기” (the button was renamed today); the “이전 통화 기록을 알지 못합니다” line now refers to `[지난 기록]`.
  - Chat request timeout in the app is 200 s, because on this CPU the first reply loads the model.
  - The 설정 sending note now says replies come from the local AI with related past records, and that pages use the free rules.
  - PROJECT_RULES: the zero-cost rule now names the local Ollama exception; the RAG line and the implementation-gaps line are updated.
- Not changed: voice input still uses Chrome speech recognition (Google), and read-aloud may use a Google voice in Chrome. The mock chat lines in providers.py still say “끊기” (no longer used for chat). PRD and FEATURE_CATALOG were not updated.
- Validation:
  - `flutter analyze` clean; `flutter test` all 129 passed. New tests:
    - memory recall: particles, nouns like 바다/강아지, unrelated or common words, limit 3, truncation, last 4 turns;
    - request JSON with and without memories;
    - health notice; 503 notice;
    - start notice in the 대화창 with typing still possible;
    - related record and date passed on send.
  - Backend smoke test: 74 PASS, using a fake local Ollama. New checks: local mode, model name, memories in the system prompt, bad memories/today → 400, Ollama off → health notice and chat 503, pages still work, remote URL refused.
  - Real Ollama, in-process: replies in Korean with a memory (first call 36 s, including model load; next about 6 s). Off and missing-model notices checked.
  - `flutter build web --base-href /app/` OK.
  - Browser at localhost:8001 (the old server still held :8000): health `mode: local`; with a test record seeded, sending 「오늘 면접 보고 왔어요」 got a gemma3 reply. No console errors. The test record and draft were removed afterwards.
  - Not checked in the browser: Ollama turned off (covered by tests only).
- Not committed or pushed.

## 2026-12-04 11:11 KST — Claude Code

- Git: per the user's request, committed only this session's work so far as ca00fb0 and pushed it to origin/main. Left out: backend/{app,prompts,providers}.py, backend/tests/smoke_test.py, lib/services/{ai_service,memory_recall}.dart and test/support/fakes.dart. Another session (local model / memory work) is changing these in the same folder.
- Files: lib/features/preview/picture_choice_sheet.dart (new), lib/features/preview/story_preview_screen.dart, test/app_flow_test.dart, AI_GUIDE/PROJECT_RULES.md, diary_and_picture_book_prd.md, docs/FEATURE_CATALOG.md.
- User request: when the target date already has a record with a picture and a new picture was made, let the user pick one.
  - 오늘의 페이지 shows ‘그림 고르기 · 기존 그림/새 그림’ next to ‘그림 다운로드’, with a one-line hint. It opens a bottom sheet previewing both pictures; tapping one picks it.
  - The main picture shows the chosen one, so what is shown is what gets saved and downloaded.
  - Default is the existing picture, matching the previous rule and test, so nothing is overwritten unless chosen. Changing the new picture's style or redrawing it switches the choice to 새 그림. Changing the date resets to the default.
  - On 추가하기, the text appends as before (title, ID, photo, original words kept). If 새 그림 was chosen, the record's picture (scene, seed, style) is replaced, so each date keeps one picture.
- Validation:
  - `flutter analyze` clean; `flutter test` 130 passed (new: preview both, pick 새 그림, saved picture = new, text appended, title kept; the old test still checks that the default keeps the existing picture).
  - `flutter build web` OK.
  - Browser: today already had a record. 오늘의 페이지 showed the existing cross-stitch picture with the hint. 그림 고르기 opened both previews, and picking 새 그림 showed the new yarn picture with the label '새 그림'. Not saved in the browser, so the user's real 12-04 record was untouched. A test draft (“저녁에 공원을 산책했어요”) remains in local drafts. No console errors.
- Not committed or pushed (only the earlier work above was pushed).

## 2026-12-04 11:17 KST — Claude Code

- Files: diary_and_picture_book_prd.md (v0.6 → v0.7), docs/FEATURE_CATALOG.md. No code changes.
- User request: update only the PRD and the feature catalog to match the current implementation and test results.
  - Mark the local Ollama text chat and the browser record search as implemented.
  - Mark voice input/output as unfinished, because audio or text may still leave the device.
- PRD:
  - 5.1:
    - Added the local Ollama reply (`gemma3:4b`, localhost only).
    - Added the related-record search (up to 3, keyword match in the browser, no vector DB) and the Korean notices when Ollama is off.
    - Replaced the stale `speech_to_text` constraint with the Web Speech API.
    - Added a voice status note: input goes to Google in Chrome, read-aloud may go to an external voice service, so the local condition is not met.
  - 5.7 and 7: sending notes now describe the local AI and the records it reads. Voice is listed as outside the local condition.
  - 5.8: RAG first step is implemented. Date-based follow-up, scope and storage decisions, and an off switch remain phase two.
  - 6: the local-model option is in use for chat, with measured timings (first reply about 36 s, then about 6 s). The model is named.
  - 8: the voice criterion is marked unfinished. The runtime criterion now names local Ollama for chat and mock rules for pages.
  - 9: current-code notes updated.
  - 10: Q4 now records the chat decision. Local voice and local page text remain open.
- FEATURE_CATALOG:
  - Header: basis updated to the 2026-12-04 working copy and test results. Links PRD v0.7.
  - New status 「미완성」 in the legend.
  - Summary: backend and data paths updated.
  - §3.1:
    - 답장 → 구현됨 (local gemma3:4b).
    - New row 관련 기록 찾기 → 구현됨.
    - Ollama-off notices added. These were checked by tests only, not in the browser.
    - Crisis row now describes the local model plus server footer.
  - §3.2:
    - Section marked 미완성.
    - 답장 읽어 주기 and 데이터 경로 → 일부·제한.
    - New row 로컬 음성 인식·출력 → 미완성.
  - §5 저장 안내 text updated.
  - §8: RAG row → first step done, rest phase two. 로컬 언어 모델 → 구현됨. New 로컬 음성 row.
  - §9: chat and voice rows. §10: evidence files.
- The documents do not say that voice stays in the browser or on the device.
- Validation: `git diff --check` on both files passed. Statuses follow the previous entry's results: `flutter test` 129 passed, backend smoke 74 PASS, real Ollama reply in the browser at :8001. No tests were run for this documentation-only change.
- Not committed or pushed.

## 2026-12-04 11:24 KST — Claude Code

- Git: pushed 10d6493 (picture choice) and d2af837 (fix) to origin/main.
- Fix: the earlier push ca00fb0 had accidentally included part of the other session's in-progress Ollama/memory work. That session edited lib/app/call_flow.dart, lib/features/call/{call_controller,call_screen}.dart between my check and `git add`. Those files called into lib/services/memory_recall.dart, which was not committed, so main did not compile. d2af837 removes only that `recall` wiring in the committed versions. The working copy still has the other session's full work, uncommitted.
- Validation: a clean checkout of d2af837 in a temporary worktree: `flutter analyze` clean, `flutter test` 120 passed.
- Still uncommitted (other session): backend/*, lib/services/{ai_service,memory_recall}.dart, the recall wiring in the three files above, lib/features/books/diary_settings_screen.dart, test/{ai_service,app_flow,memory_recall}_test.dart, test/support/fakes.dart, its CHANGELOG/PROJECT_RULES/PRD/FEATURE_CATALOG edits.
- Lesson for later commits: when another session works in the same folder, stage exact blobs and verify the commit in a clean worktree before pushing.

## 2026-12-04 11:50 KST — Claude Code

- User request: make 대화창 voice input and output local. Korean speech recognition must run on the device, with no Chrome default (cloud) recognition and no cloud API. Browsers without local support get a turned-off mic and a text-input notice. Use Supertonic for spoken replies only if it runs locally in Flutter web, with no hosted API. Keep the Ollama chat, the record search and the free rule-based page text and pictures.
- User choices (asked in chat): use Chrome's on-device mode (`processLocally`) for recognition. Download the Supertonic 3 model (about 380MB, Hugging Face `supertone-oss-archive/supertonic-3`, pinned revision, OpenRAIL) and onnxruntime-web 1.31.1 (npm, MIT).
- Supertonic finding:
  - The official Flutter example uses `flutter_onnxruntime` and is tested on macOS only. It has no Flutter web support.
  - The official web example (JS + onnxruntime-web) does run in the browser. So the Flutter app loads a small JS module and runs Supertonic in a Web Worker, ported from that MIT example.
- Files:
  - New: backend/fetch_voice_assets.py, web/voice/local_voice.js, web/voice/supertonic_worker.js.
  - Changed:
    - lib/services/voice_service.dart, voice_web.dart, voice_stub.dart.
    - lib/features/call/call_screen.dart, composer.dart; lib/widgets/mic_button.dart.
    - lib/features/books/diary_settings_screen.dart (sending note).
    - backend/app.py (`/voice` static mount; `.mjs`/`.wasm` types).
    - backend/tests/smoke_test.py, backend/README.md.
    - test/support/fakes.dart, test/app_flow_test.dart.
    - .gitignore (`backend/voice_assets/`), AI_GUIDE/PROJECT_RULES.md.
- Recognition:
  - The app starts only when the browser knows `processLocally`, `SpeechRecognition.available({langs:['ko-KR'], processLocally:true})` says `available`, and `processLocally` reads back `true`. There is no cloud fallback.
  - `downloadable`: a tap asks first, then calls `install()`.
  - Otherwise the mic is dimmed (label ‘음성 입력 꺼짐’), and a tap shows a notice to type instead.
  - A `language-not-supported`, `service-not-allowed` or `network` error during listening also turns the mic off.
- Read-aloud:
  - Supertonic 3, Korean, voice F1. Tries WebGPU, then WebAssembly.
  - Runs in a Web Worker, so the screen does not freeze. Played with Web Audio. Files come only from this computer's app server.
  - `speechSynthesis` was removed. If the model files are missing or synthesis fails, the 대화창 says the reply could not be read aloud.
  - Still reads only replies to voice-sent messages.
- Validation:
  - `flutter analyze` clean.
  - `flutter test`: 145 passed, 1 failed. The failure is test/journal_test.dart “보기 이름을 바꾸고…”: the 설정 저장 button is off screen. Another session is adding the diary-volume panel to the settings screen (lib/models/volume.dart, test/volume_test.dart, untracked) at the same time. It is not caused by this change.
  - New tests:
    - Mic off with no on-device support.
    - Language-pack confirm, install and failure.
    - Mic off after an unsupported error.
    - Notices when voice files are missing or synthesis fails.
    - The privacy text no longer mentions Google.
  - Fixed a latent bug: closing 대화창 while listening redrew a disposed screen.
  - Backend smoke: 78 PASS, including /voice served, JS/wasm types, and no path escape.
  - `flutter build web --base-href /app/` OK.
  - Browser (in-app pane, Chromium 156, :8001, server restarted):
    - `available` for ko-KR returned `unavailable`, so the mic showed off, and a tap showed the notice without listening.
    - Supertonic ran on WebGPU: first reply about 38 s (model load), then about 2.4 s per sentence. Output was 3.7 s of audio for a two-sentence test, RMS 0.046.
    - All page requests went to localhost, except Flutter's own CanvasKit/font files from gstatic (existing behavior).
    - Ollama text chat still answered.
    - The test draft was removed afterwards.
  - Not verified:
    - Real Chrome on-device Korean recognition. Claude in Chrome was not connected, and the in-app browser has no on-device pack.
    - Listening to the voice quality by ear.
- PRD and FEATURE_CATALOG still mark voice as 미완성. They were not updated in this change.
- Not committed or pushed.

## 2026-12-04 11:52 KST — 정원문 장식과 다이어리 권(한 권 완성 기준)

- Request: connect the 오프닝 iron gate to diary progress. Keep the real gate photo; grow yarn stems, leaves and flowers per recorded date; volumes with a 한 권 완성 기준; archive and a new plain gate when moving on.
- User decisions (2026-12-04):
  - The first start date is picked by the user.
  - The first volume is 30일.
  - The next volume starts the day the user moves on.
  - Only record dates inside the period count.
- Files:
  - New lib/models/volume.dart:
    - `VolumePeriod`: 15일, 30일, 2개월, 6개월, 1년, 2년, with calendar end dates. A missing day becomes the month's last day.
    - `DiaryVolume`, `dateOnly`, `daysBetween`.
  - lib/services/library.dart:
    - Optional `clock`.
    - Key `garden.volume.v1`.
    - `volume`, `nextPeriod`, `finishedVolumes`, `decoratedDates`, `volumeComplete`, `gateShown`/`setGateShown`, `startFirstVolume`, `setNextPeriod`, `startNextVolume`.
    - `deleteEverything` also clears the shown dates. Volume dates are kept.
  - New lib/features/garden/gate_blooms.dart: Yarn-drawn decorations, one slot per day of the volume. Slots alternate between the posts, then follow the arch. Each slot is cached as a Picture. New slots grow with easeOutBack.
  - lib/features/garden/garden_gate.dart: optional `blooms` overlay on each photo piece. It moves with the swinging leaves. The photo is unchanged.
  - lib/features/garden/gate_screen.dart:
    - Requires `library`.
    - Growth animation for dates not yet shown.
    - ‘다이어리 시작일 정하기’ (date picker, no future dates) when there is no volume.
    - ‘새 다이어리 시작’ (with a confirm) when the volume is complete.
  - lib/app/call_flow.dart: passes `library` to GateScreen (one line).
  - lib/features/books/diary_settings_screen.dart: ‘한 권 완성 기준’ chips below ‘설정 저장’. Saved at once and applied from the next volume. Shows the current volume and the archived volumes.
  - New test/volume_test.dart (11 tests).
  - Docs: PRD §5.7 and §5.7.1, FEATURE_CATALOG §2, §5.5 and §6, PRODUCT_TERMS (권, 한 권 완성 기준, 정원문 장식), PROJECT_RULES.
- Checks:
  - `flutter analyze` clean.
  - `flutter test`: 146 passed, 0 failed. The journal settings test now passes because the new section sits below ‘설정 저장’.
  - `flutter build web --base-href /app/` OK.
  - Browser (:8000): plain gate with ‘다이어리 시작일 정하기’. A temporary volume key showed the two existing record dates growing at the post bases. The temporary key was removed, so the user still picks the real start date.
  - Offline render of 15일, 30일 and 1년 volumes (partly and fully recorded) checked by eye.
- Not committed or pushed.

## 2026-12-04 15:04 KST — 설정 카드, 오프닝 안내, A2Z 통일, 답장 스트리밍, 다이어리 세로 배치

- Request: five changes in one batch.
  1. Start date and 한 권 완성 기준 in one settings card.
  2. An 오프닝 invitation that opens 대화창.
  3. One font (A2Z) for the whole app, with Neujot removed, and clearer grey AI text.
  4. Faster local AI replies without paid APIs.
  5. A diary line and stacked diary items.
- Chat pipeline found: Flutter → `POST /api/chat` → `OllamaProvider` → local Ollama `gemma3:4b` on CPU only (size_vram 0). Settings: `stream: false`, `num_ctx` 4096, up to 300 tokens, `keep_alive` 30m. The system prompt is 2,071 characters (1,151 tokens).
- Causes of slowness:
  - After 30 idle minutes the model unloads. The next reply then waits about a minute for the model to load.
  - The full answer was awaited before anything showed.
  - Measured warm: prompt evaluation 2.2 s (0.16 s with prefix cache), generation about 10 tokens/s, 5.5–8 s per reply.
  - No duplicate chat requests were found.
- Files:
  - backend/providers.py:
    - `reply_stream` (delta events, then the cleaned final reply). `_prepare` and `_finish` are shared with `reply`.
    - Ollama is read with `stream: true`.
    - `warm_up()` loads the model and computes the fixed SYSTEM_PROMPT prefix with `num_predict` 1.
    - `KEEP_ALIVE` constant.
  - backend/app.py:
    - `/api/chat` with `"stream": true` returns NDJSON (`{"delta"}` lines, then `{"reply","mode","session_id"}`, or `{"error"}`). Errors before the first piece keep the old JSON status codes.
    - Warm-up runs at server start (lifespan) and on `/api/health`, at most once per 10 minutes. `NIGHTCALL_WARMUP=0` turns it off.
  - backend/tests/smoke_test.py: warm-up is off by default. New checks: warm-up once, streaming order, crisis 109, bad input 400, no-stream path, stream without Ollama 503.
  - lib/services/ai_service.dart: `sendMessage(..., onPartial)` streams through `http.Client.send`. http 1.6's BrowserClient streams over fetch. `previewText` strips `**`.
  - lib/features/call/call_controller.dart: the in-progress reply is shown in place, left out of `snapshot()` (not kept or saved), and replaced by the final reply or removed on error.
  - lib/features/call/rising_words.dart:
    - Streaming updates replace the newest line in place.
    - The breathing dots hide once text appears.
    - AI text is opaque grey #E9EAEE, 17 px, with a dark halo instead of a light glow.
  - lib/app/call_flow.dart: pings `/api/health` when the 오프닝 opens (warm-up). The notice font is A2Z.
  - Fonts:
    - lib/app/theme/typography.dart (`NCFonts.ui` removed), lib/app/app.dart (theme font A2Z), lib/widgets/paper_page.dart (comment).
    - pubspec.yaml: Neujot family removed. Deleted assets/fonts/neujot_regular.ttf and assets/fonts/neujot_bold.ttf.
  - lib/features/garden/gate_screen.dart: ‘오늘 하루를 말하거나 적어주세요’ button above the gate (opens the gate into 대화창). Shared `pickFirstVolumeStart`.
  - lib/features/books/diary_settings_screen.dart: ‘다이어리 시작일과 완성 기준’ card.
    - Shows the start date (volume number), the current period, the expected completion date (and the last recordable day), and the six-option chips for the next volume.
    - Shows the next volume's completion if it starts on this one's completion day, and the archived volumes.
    - Has a ‘시작일 정하기’ button when there is no volume.
  - lib/features/books/my_books_screen.dart and book_cover.dart: ‘나의 챕터를 완성해요’. Books are stacked (max width 300, `coverHeight` 160).
  - Tests:
    - New test/streaming_reply_test.dart (4 tests).
    - test/volume_test.dart: card details, picking a start date in settings, gate invitation.
    - test/books_test.dart: stacked layout.
    - test/support/fakes.dart: `onPartial`.
  - Docs: FEATURE_CATALOG, PRD §5.7, PROJECT_RULES, DESIGN_SYSTEM, design_tokens.json, README, HANDOFF (font line).
- Checks:
  - `flutter analyze` clean.
  - `flutter test` 152 passed.
  - Backend smoke 85 passed (3 runs, after fixing a warm-up timing race in the test).
  - `flutter build web` OK.
  - Browser (:8000, real Ollama):
    - The invitation opened 대화창. Diary stacked at 764 and 320 px wide with no overflow. Settings card shown.
    - AI text readable.
    - After unloading the model, the server start warmed it in about 15 s.
    - First reply: first text 16.4 s, full 22 s. Next reply: first text 5.2 s, full 12.2 s.
    - Direct stream call: first piece 2.4 s, full 7.7 s.
  - The browser marks finished stream requests as ERR_ABORTED: the client stops reading after the final line. The reply was shown correctly.
- Remaining limits:
  - The speed depends on this PC's CPU (no GPU use).
  - Ollama handles one request at a time.
  - The browser pane still has test data from earlier checks: volume 2 plus a fake archived volume 1, and a test chat draft.
- Not committed or pushed.

## 2026-12-04 15:40 KST — 오프닝 문구 위치, 다이어리 한 권(글+그림), 그림 위 꾸미기

- Request (user): put “오늘 하루를 말하거나 적어주세요” directly under the iron gate, larger, not looking or acting like a button. Merge 일지 and 그림 into one date page with text and picture together; keep per-date records and the edit flow; let the journal decoration tools work on the picture, saved separately without touching the picture and kept when reopened; never lose existing photos or decorations. Call it 다이어리 (not 일지/그림) and keep its name editable in 설정.
- Files:
  - lib/features/garden/gate_screen.dart: the invitation is plain 22 px text right under the gate (`AbsorbPointer`, so tapping it does nothing and does not open the gate). Shared `_gateHeight` leaves room under the gate for the text and the bottom buttons on short screens.
  - lib/models/story.dart: `DailyRecord.pictureDecor` (JournalLayout, strokes only), saved as `pictureDecor` only when not empty. Old records load unchanged.
  - lib/features/books/diary_book_screen.dart: one date page = JournalSheet (text, photo, ink) + PictureSpread with an ink overlay, style switch, picture download (original picture only), and 글 수정 · 사진·꾸미기 · 그림 다시 만들기 · 페이지 삭제. `StyleSwitch` moved here.
  - lib/features/books/picture_book_screen.dart: removed (its features moved to the date page). The per-page ‘글 보기’ switch is gone; its saved values are left in storage.
  - lib/features/books/journal_editor_screen.dart: ‘글 쪽’ / ‘그림’ target. On the picture: pen, highlighter, eraser, undo; the photo tool is only on the text sheet (one photo per date). Saves `journal` and `pictureDecor` together.
  - lib/features/books/journal_sheet.dart: `InkPainter` made public; new `InkLayer`.
  - lib/widgets/open_book.dart: `PictureSpread.overlay` drawn over the picture.
  - lib/services/library.dart: `diaryLabel` (key `diary`, default ‘다이어리’) replaces journal/picture labels. `saveSettings` keeps the other stored settings, so old 일지/그림 names stay in storage.
  - lib/features/books/diary_settings_screen.dart: one ‘다이어리 이름’ field; ‘다이어리에 보여 줄 글’.
  - lib/features/books/book_cover.dart, my_books_screen.dart: one book (brown leather cover) named by `diaryLabel`.
  - lib/features/books/page_actions.dart, lib/features/preview/story_preview_screen.dart: notices say 다이어리.
  - Tests: books_test, journal_test (picture decorations saved apart and kept, eraser/undo on the picture, single name field, old names kept), volume_test (invitation is plain text under the gate), app_flow_test.
  - Docs: AI_GUIDE/PROJECT_RULES.md, AI_GUIDE/PRODUCT_TERMS.md (다이어리, 글 쪽, 그림), docs/FEATURE_CATALOG.md.
- Checks:
  - `flutter analyze` clean.
  - `flutter test` 156 passed.
  - `flutter build web --base-href /app/` OK.
  - Browser (:8000, 430×900):
    - The text sits under the gate.
    - The diary shows one book. The existing 12/4 page shows text, its saved highlighter and the picture together.
    - In 사진·꾸미기 → 그림, a pen line drew over the picture.
    - Discarded without saving. The stored record was unchanged (no `pictureDecor`, journal kept).
- Not committed or pushed.

## 2026-12-04 16:57 KST — 그림 위·글 아래 한 쪽, 그림 크게 보기, 사진 스티커, 모양 바꾸기

- Request (user, with a reference image):
  - Call the screen ‘꾸미기’.
  - Show “그림은 하루에 한 장만 저장할 수 있어요” and keep one picture per date.
  - Each date page has the date, the picture (large, on top) and the journal below.
  - Tap the picture to enlarge it; closing or going back returns to the page.
  - In 꾸미기, put the photo on the picture as a sticker. Keep one photo per day; the photo does not count as a picture.
  - Let users change the diary cover, the 대화창 background and the character, saved in this browser.
- Files:
  - lib/features/books/diary_book_screen.dart:
    - New `DiaryPage`: one paper with the date, the picture with `PictureDecorLayer` (tap opens `showPictureZoom`), the note, then `JournalSheet(framed: false, showDate: false)`.
    - New `PictureZoomScreen` (InteractiveViewer, ‘닫기’, tap outside or back closes).
  - lib/features/books/journal_sheet.dart:
    - `framed`/`showDate` options. Line and photo coordinates are unchanged, so saved ink and photos stay aligned.
    - Shared `paperDecoration`, `dateStyle`, `PhotoSticker`, `PictureDecorLayer`.
  - lib/features/books/journal_editor_screen.dart:
    - Title ‘꾸미기’.
    - The photo tool also works on the picture: add, move, resize and rotate, kept inside the picture.
    - With one photo per date, ‘그림 위로 옮기기’ / ‘글 쪽으로 옮기기’ moves it between the two; removing it clears both.
  - lib/widgets/open_book.dart: `PictureSpread` column takes only its height (needed to center the enlarged picture).
  - lib/models/look.dart (new):
    - `BookKind` moved here and re-exported from book_cover.dart. Covers: `diary` (갈색 가죽, key `leather`) and `heartLock`.
    - `ChatSky`: evening (default), dawn, night.
    - `Companion`: girl (default), person, rabbit, cat.
  - lib/services/library.dart: `diaryCover`, `chatSky`, `companion` and `setLook`, stored in `app.look.v1`. Unknown values fall back to the defaults. Not cleared by 모든 기록 삭제.
  - lib/app/look_scope.dart (new) and lib/app/app.dart: `LookScope` passes the chosen look down the screens.
  - lib/features/call/rising_words.dart:
    - `FogBackground` paints the chosen sky.
    - `StandingFigure` shows the girl image, or a yarn figure (`personFront`, `rabbit`, `cat`) cached per choice.
  - lib/features/books/diary_settings_screen.dart: ‘모양 바꾸기’ card with chips. Choices save at once.
  - lib/features/books/my_books_screen.dart: shows the chosen cover.
  - Tests:
    - books_test: page order, zoom open/close/back, cover choice.
    - journal_test: photo sticker on the picture, moving the photo, one photo kept.
    - New look_test: defaults, persistence, bad values, survives delete-all, character and sky switch.
  - Docs: PROJECT_RULES, PRODUCT_TERMS (꾸미기, 모양 바꾸기), FEATURE_CATALOG, DESIGN_SYSTEM.
- Choices made without asking (the user may change them):
  - The look options use only existing assets and yarn drawing code. No downloads or generated images.
  - The three sky colour sets and the yarn characters were picked by the AI.
- Checks:
  - `flutter analyze` clean. `flutter test` 165 passed. `flutter build web` OK.
  - Browser (:8000, 430×900):
    - The 12/3 page shows the date, the picture, the note and the text, as in the reference.
    - The picture enlarged centered, and ‘닫기’ returned to the same page.
    - The settings card was shown. 깊은 밤 + 털실 토끼 applied in 대화창 and the text stayed readable.
    - Then set back to 안개 낀 저녁 + 책 든 소녀 (the `app.look.v1` key now exists with the default values).
  - No records were edited and no messages were sent.
- Not committed or pushed.

## 2026-12-04 17:44 KST — 쪽 전체 꾸미기, 한 칸 글 수정, 지금 권 시작일·기준 바꾸기
- User request: decorate a whole date page at once (no separate text/picture mode); remove the one-picture note from the diary (keep the limit); keep text lines readable; 글 수정 edits the whole text in one field with no ‘기록에 덧붙일 내용’; put ‘새 기록 시작’ right under ‘나의 챕터를 완성해요’; let Settings change the diary start date and the completion period.
- Changes:
  - lib/models/story.dart: `pageDecor` (page coordinates) and `originalEdit` (edited original; `originalText` uses it, then any additions).
  - lib/features/books/diary_page.dart (new): `PageGeometry` (date band, picture, text positions; maps old `journal` / `pictureDecor` decorations into page coordinates), `DiaryPage` with one page-wide decoration layer (`PageDecorLayer`; highlighter drawn with multiply so text shows through), page width capped at 560px, and `showPictureZoom` / `PictureZoomScreen` moved here (the zoom shows the decorations over the picture).
  - lib/features/books/journal_sheet.dart: `top` / `minHeight` parameters, word-boundary wrapping, `InkPainter(multiply:)`, unframed sheet no longer paints over the page border.
  - lib/features/books/journal_editor_screen.dart: one canvas over the whole `DiaryPage`; target toggle and move-photo buttons removed. Save writes `pageDecor` and clears `journal` / `pictureDecor`.
  - lib/features/books/diary_book_screen.dart: uses the new `DiaryPage`; the one-picture note is gone.
  - lib/features/books/edit_page_screen.dart: title + one body field showing the text the diary shows. Original mode saves `originalEdit` and clears `additions` (conversation kept); summary mode saves `page.body`. The redraw question still only follows summary edits (the picture is drawn from the summary).
  - lib/features/books/my_books_screen.dart: ‘새 기록 시작’ moved directly under the chapter line.
  - lib/services/library.dart: `setVolumeStart` (not in the future, not before the last archived volume's end), `earliestVolumeStart`, `setVolumePeriod`.
  - lib/features/books/diary_settings_screen.dart: ‘시작일 바꾸기’, ‘지금 권 완성 기준’ chips, existing chips relabelled ‘다음 권 완성 기준’; ‘내 원문만’ hint now says ‘고친 글까지’.
  - Tests: books_test (page order without note, single-field edit, start button position), journal_test (whole-page decorating, eraser/undo, photo anywhere, legacy migration), volume_test (start/period changes and limits, settings chips).
  - Docs: PROJECT_RULES, PRODUCT_TERMS, FEATURE_CATALOG, README status row.
- Choices made without asking (the user may change them): page width cap 560px; minimum lined area of a few lines; the current-volume period change applies at once (the user asked for it, replacing the earlier "next volume only" rule for the current volume).
- Checks: `flutter analyze` clean, `flutter test` 167 passed, `flutter build web` OK. Browser (:8000, 430×900, separate tab): page shows date → picture → text with no note; ‘새 기록 시작’ under the line; 꾸미기 drew one stroke from picture into text and a highlighter over text (text readable), then discarded with ‘버리기’; 글 수정 showed one body field and was cancelled; settings showed the new controls. No records were changed.
- Not committed or pushed.

## 2026-12-07 09:30 KST — 정성 조사 피드백 정리
- Files: docs/QUALITATIVE_RESEARCH_FEEDBACK.md, AI_GUIDE/CHANGELOG.md.
- Grouped interview notes into themes, retained unclear phrases verbatim, and noted follow-up clarifications without assuming product decisions or implementation status.
- Checks: reviewed the new document text; tests not run (documentation-only change).
- Not committed or pushed.

## 2026-12-07 09:20 KST — 털실 사람 캐릭터 제외, 사진으로 배경·캐릭터·커버 바꾸기
- User request: remove the yarn person from the main character only; let Settings upload a photo for the 대화창 background, the main character and the diary cover, each with a way back to the default; keep uploads in the browser (never sent to a server or AI API) in a storage suited to image size; place the photo settings above the 저장과 삭제 card.
- Changes:
  - lib/models/look.dart: `Companion.person` removed (a saved `person` reads as 책 든 소녀). New `LookSlot` (sky / companion / cover, with on-device resize limits 1600 / 1000 / 1200px).
  - lib/features/call/rising_words.dart: the yarn person branch removed from `StandingFigure` (scene figures unchanged). `FogBackground` shows an uploaded sky photo under the fog/grain with a light dark wash; `StandingFigure` shows an uploaded character photo in the character box.
  - lib/services/look_images.dart (+ `_web`, `_stub`, new): `LookImageStore`. Web uses IndexedDB (database `nightcall`, store `look`) through dart:js_interop, no new package. If the database exists without the store it reopens with a higher version to create it; connections close on `versionchange`; a failed write is retried once. Non-web uses memory.
  - lib/services/library.dart: `lookImage`, `setLookImage` (decodes first; refuses unreadable or >8MB), `clearLookImage`, `lookImagesReady`, `LookImage(bytes, aspect)`. Not touched by 모든 기록 삭제.
  - lib/main.dart: passes the IndexedDB store to `Library`.
  - lib/app/look_scope.dart: `LookScope.imageOf`.
  - lib/features/books/book_cover.dart: uploaded cover used on the floating book (its own aspect, rounded corners) and on the turning front cover.
  - lib/features/books/diary_settings_screen.dart: ‘사진으로 바꾸기’ card between 모양 바꾸기 and 저장과 삭제 — per slot a preview (uploaded photo or the current default), ‘사진 올리기’/‘사진 바꾸기’ and ‘기본 이미지로’. Storage note mentions uploaded photos.
  - Tests: look_test (person removed, store/persist/clear, refusal of bad or huge images, photos shown in chat/character/cover, settings card order and upload/reset).
  - Docs: PROJECT_RULES, PRODUCT_TERMS, FEATURE_CATALOG.
- Choices made without asking (the user may change them): resize sizes, the 8MB limit, the dark wash over a background photo, uploaded photos are kept on 모든 기록 삭제 (like the look choices).
- Checks: `flutter analyze` clean, `flutter test` 172 passed, `flutter build web` OK. Browser (:8000, 430×900, separate tab): an earlier check script had created an empty `nightcall` database; the app repaired it (version 2 with `look`). Three test images put into that store showed as the chat sky, the character and the diary cover; the settings card showed them, and ‘기본 이미지로’ removed all three (store empty afterwards). No upload through the OS file picker was tried (cannot be driven here). No records or look choices were changed.
- Not committed or pushed.

## 2026-12-07 09:24 KST — 새 빌드가 브라우저에 바로 보이게
- User report: the new settings did not show in the browser. The open tab was still running a cached old `main.dart.js` (the server sent no cache header, so the browser reused its copy).
- Change: backend/app.py serves `/app` files with `cache-control: no-cache` (`_FreshStaticFiles`), so a normal reload checks for a new build (unchanged files return 304).
- Checks: restarted the preview server, refreshed the browser cache once and reloaded the open tab; settings now show ‘사진으로 바꾸기’ above ‘저장과 삭제’. Backend smoke test run.
- Not committed or pushed.

## 2026-12-07 09:33 KST — 그림 테마 칸 정리
- User request: in 그림 테마 remove ‘그릴 순간’, ‘곁들일 요소’, ‘표현’; put ‘자유 요청’ first and emphasized; backgrounds = existing ones except 꽃밭 and 비 오는 정원; moods = 차분·따뜻·미니멀·시크·로맨틱; keep make/save behaviour.
- Changes:
  - lib/features/decorate/decor_panel.dart: theme panel shows 자유 요청 (emphasized) → 배경 → 분위기 → 색감 → buttons. Opening it clears hidden or no-longer-offered values from a saved theme. The 그림 꾸미기 (redraw) panel is unchanged.
  - lib/features/decorate/decor_choices.dart: `themeMoods` (calm, warm, minimal, chic, romantic), `themePlaces` (city, forest, night_sky), `allMoods`, `forTheme()`.
  - lib/features/decorate/decor_catalog.dart: `DecorText` takes `emphasis` (bordered tinted box, larger title).
  - backend/decor.py: `MOODS` accepts warm / minimal / chic / romantic so the theme still reaches `/api/scene` (reference text only; no new background, no paid call).
  - Tests: decorate_test (theme fields, order, emphasis, options, cleared values, new mood round-trip).
  - Docs: PROJECT_RULES, FEATURE_CATALOG.
- Checks: `flutter analyze` clean, `flutter test` 173 passed, backend smoke test passed, `flutter build web` OK. Restarted the preview server. Browser (separate tab, 430×900): the panel shows 자유 요청 on top in a highlighted box, 배경 도시 일상·숲속·밤하늘, 분위기 차분·따뜻·미니멀·시크·로맨틱, 색감; closed with 취소 (nothing applied).
- Not committed or pushed.

## 2026-12-07 10:04 KST — 설정 카드 정리, 그림 테마 배경, 자유 요청 반영, 한국인 인물·음식 모양
- Agent: Claude Code.
- User request: put ‘설정 저장’ right above the 저장과 삭제 card and rename that card ‘삭제’; merge ‘모양 바꾸기’ and ‘사진 바꾸기’ into one card with a preview of the current photo, keeping every change feature; show more kinds and shapes of food; people look Korean by default in hair and clothes; apply the scene conditions written in ‘자유 요청’ (hair colour, gender, number of people, held items such as 떡볶이·텀블러, background items such as a clock) before the scene defaults and report what cannot be drawn; match the 그림 테마 backgrounds to the backgrounds already drawn (강의실, 카페 …) and apply the choice to the picture. No paid image generation or API.
- Changes:
  - lib/features/books/diary_settings_screen.dart: one ‘모양 바꾸기’ card; per item (커버, 대화창 배경, 캐릭터) a preview (uploaded photo or the current default), ‘사진 올리기/바꾸기’, ‘기본 이미지로’ and the shape chips. ‘설정 저장’ moved directly above the last card, now titled ‘삭제’.
  - lib/features/decorate/decor_choices.dart: `themePlaces` = 도시 일상, 거리, 카페, 식당, 강의실, 회사, 연습실, 내 방, 공원, 숲속, 바다, 버스 안, 지하철 안, 밤하늘 (꽃밭·비 오는 정원 still excluded); `allPlaces` for reading saved values. decor_panel.dart: new 자유 요청 hint with examples.
  - backend/decor.py: PLACES gains those backgrounds; a chosen one becomes the scene background. Calls `wish_rules.apply_wish` when there is a 자유 요청.
  - backend/wish_rules.py (new): free regex rules that read hair colour/length, gender, head count, clothes colour, held items, props, animals and place from the 자유 요청, put them ahead of the diary defaults, and list what could not be drawn in `scene.unmet`.
  - backend/mock_story.py: food kinds (`FOOD_WORDS`), 텀블러, 강의실 → classroom; fixed ‘무지개’ being read as a dog (개). scene_rules.py: 강의실 is a classroom. prompts.py: new object names.
  - lib/models/story.dart: `SceneSpec` gains `hair`, `hairLength`, `outfit`, `genders`, `held`, `unmet` (older saved scenes read as before).
  - lib/features/stitch/figures.dart: Korean default hair (black/dark brown), clothes and trousers; `namedColors`; `personFront(hairColors:, longHair:)`.
  - lib/features/stitch/objects.dart: drawings for 떡볶이, 김밥, 라면/국수, 피자, 햄버거, 치킨, 초밥, 찌개, 빵, 아이스크림, 도넛, 과일, 텀블러, 시계, 화분, 액자, 조명; rice bowls vary; `handItem` / `handItems`.
  - lib/features/stitch/scene_composer.dart: requested hair/clothes on every person, gender → hair length, requested items held first and spread over free hands, props placed left of the people (no second clock in the classroom), a held bouquet is not drawn again on the ground. cross_stitch.dart not touched.
  - lib/features/preview/story_preview_screen.dart: ‘자유 요청 안내: …’ under the picture when something could not be drawn.
  - Tests: look_test (one card, preview, save button above 삭제), journal_test (scrolls to the save button), decorate_test (theme backgrounds), scene_composer_test (new scene fields, every background × pose, food shapes differ, colour names match the server), backend smoke test (each theme background, 자유 요청 overrides, unmet report, 강의실, no dog from 무지개).
  - Docs: PROJECT_RULES, PRODUCT_TERMS, FEATURE_CATALOG.
- Choices made without asking (the user may change them): the Korean default colours; 여자 → long hair / 남자 → short hair unless a length is given; requested hair and clothes colour apply to every person; props placement; a place written in 자유 요청 only wins when 배경 is left at 도시 일상; at most 4 people and 4 held items.
- Checks: `flutter analyze` clean, `flutter test` 176 passed, backend smoke test 102 passed, `flutter build web` OK. Sample pictures rendered off-screen (classroom with two black-haired women holding 떡볶이 and a tumbler; street with pizza/burger/ice cream, clock and lamp; park picnic foods; cafe with blonde/brown hair and red clothes) and checked by eye; moved the clock off a cafe lamp and stopped two items sharing one hand. Browser (:8000, separate tab, 430×900): 그림 테마 panel shows the 14 backgrounds and the new hint (closed without applying); 설정 shows the merged card with previews, ‘설정 저장’, then ‘삭제’. No records or look settings were changed.
- Not committed or pushed.

## 2026-12-07 10:35 KST — 다시 만들기는 그림 테마와 같은 칸, 쪽 전체 다운로드, 쪼그려 앉기·의자·엎드려 눕기 자세
- Agent: Claude Code.
- User request: when the picture is remade on 다이어리 and 오늘의 페이지, use the same settings as the chat's 그림 테마 (no separate theme setting); ‘그림 다운로드’ saves the whole page (date, picture, decorations, diary text) as one image like the attached screenshot; people can squat, sit on a chair and lie down — ‘침대에 누워 있다’ draws a bed with the person lying face down on it, not a standing person; poses or requests the picture code cannot draw are reported instead of being silently replaced.
- Changes:
  - lib/features/decorate/decor_panel.dart: the redraw panel uses the 그림 테마 fields (자유 요청 emphasized on top, the 14 backgrounds, 차분·따뜻·미니멀·시크·로맨틱, 색감) plus reference photo and preview. 그릴 순간·곁들일 요소·표현 fields removed from both panels. decorate_sheet.dart: `showDecorateSheet(initial:)`; story_preview_screen.dart passes the draft's theme. decor_catalog.dart: ‘자유 요청 안내’ under the preview. page_actions.dart: the applied notice includes it; diary_book_screen.dart shows it under the page.
  - lib/widgets/picture_download_button.dart: `pagePng` renders the same `DiaryPage` off-screen (Overlay, animations off) and saves it as one PNG (`일필로_페이지_YYYY-MM-DD.png`, 1144 px wide). Diary passes the record, photo sticker and page number; 오늘의 페이지 passes the shown picture with the current text and, if the date already has a record, its decorations. Nothing is sent to the server.
  - lib/models/story.dart: pose `squat`; `wishUnmetText`.
  - lib/features/stitch/figures.dart: `personFront(squat:)`, new `personProne` (side view, chin on hands, one foot up). scene_composer.dart: sitting people always get a chair (outdoors too); lying = prone on a bed (room or bed mentioned) or on a mat; hand height follows the pose. cross_stitch.dart not touched.
  - backend: mock_story.py `POSE_WORDS` gains squat (쪼그려…), 엎드려, 의자에; prompts.py `POSES` gains squat. wish_rules.py: the 자유 요청 pose wins, ‘침대’ adds a bed (and the room when 배경 is 도시 일상), unsupported poses (물구나무, 달리기·점프, 무릎 꿇기, 요가, 기대기, 업기·안기, 수영, 등 대고 눕기) and combinations (lying/squatting/dancing in a bus or subway, several people lying) are listed in `unmet`; those words are not read as objects (물구나무 ≠ 나무). decor.py uses the same stripping for the mock scene text.
  - Tests: decorate_test (redraw fields = theme fields, starts from the theme, unmet under preview), books_test / app_flow_test (page PNG size and name), scene_composer_test (four poses differ, bed vs mat), backend smoke test (pose overrides and reports).
  - Docs: PROJECT_RULES, PRODUCT_TERMS, FEATURE_CATALOG.
- Choices made without asking (the user may change them): the button label stays ‘그림 다운로드’ but the file is now named 일필로_페이지_…; the export width; 몽환적 is no longer offered when remaking (old dreamy pictures still show); 다이어리 remakes start from the default theme because saved records keep no theme; lying outside a room without a bed uses a mat; only one person lies down.
- Checks: `flutter analyze` clean, `flutter test` 179 passed, backend smoke test 108 passed, `flutter build web` OK. Sample pictures (bed, park mat, chair in park, squat on street) rendered and checked by eye. Restarted the preview server; `/api/scene` returned squat plus the 물구나무 notice; in a separate tab (430×900) the diary’s 그림 다시 만들기 opened the panel with the theme fields and was closed without applying. No records or look settings were changed; the download itself was not clicked in the browser (covered by widget tests).
- Not committed or pushed.

## 2026-12-07 11:17 KST — 색감은 색 조합 칩(Figma), 다시 만들기에서 참고 사진·미리보기 제거
- Agent: Claude Code.
- User request: replace the 색감 text options with real colour-set previews taken from the Figma frame (il-flio, node 43-27: palette colours, layout, selected state), each set shown as several colour chips, and apply the chosen set to the picture settings and the actual picture; do not invent colours if the frame cannot be read. Also remove ‘참고 사진’ and ‘미리보기’ from 그림 다시 만들기.
- Figma: read with the Figma connector (get_metadata / get_design_context / get_screenshot). Frames 6–11 give six sets of five colours (880×368 pill, 250 px circles 125 px apart, black 1 px border, no fill, left circle on top). The frame has no separate selected-state design.
- Changes:
  - lib/features/decorate/decor_choices.dart: `palettes` = dusk, periwinkle, rose, sage, peach, espresso with `paletteColors` copied from the frames and `paletteOptions()`; old values (파스텔 …) are dropped when read.
  - lib/features/decorate/decor_catalog.dart: `DecorChoice` options may carry `colors`; new `PaletteChip` draws the frame at 46 px height. Selected = thicker outline in the app's accent colour (choice made because Figma has no selected state).
  - lib/features/decorate/decor_panel.dart / decorate_sheet.dart: redraw panel has no reference photo or preview; ‘이대로 다시 그리기’ draws and closes with the new picture; failure stays in the panel with a message.
  - lib/models/story.dart: `SceneSpec.palette`, `paletteColors`, `wash` (photo tint, else the set's average colour). stitch_animation.dart uses `wash`. scene_composer.dart: palette colours for each person's clothes (after 자유 요청 colour and photo tint), lightest colour for interior walls.
  - backend/decor.py: `PALETTES` uses the new ids and puts the choice into `scene["palette"]`.
  - Tests: decorate_test (no photo/preview, draws and closes, palette chips and selection, Figma colours, scene round-trip), scene_composer_test (palette ids match the server, every set changes the picture), books_test / app_flow_test (redraw applies at once), smoke test (palette reaches the scene, old names refused).
  - Docs: PROJECT_RULES, FEATURE_CATALOG.
- Choices made without asking: screen-reader names for the six sets; the selected outline style; how colours map to clothes/walls/wash.
- Checks: `flutter analyze` clean, `flutter test` 178 passed, backend smoke test 110 passed, `flutter build web` OK. Rendered a cafe scene with no set / dusk / sage / espresso and checked by eye. Browser (separate tab, 430×900): the diary redraw panel shows the six chips like the Figma frames, a tapped chip gets the outline; cancelled without applying. No records changed.
- Not committed or pushed.

## 2026-12-07 13:18 KST — Codex

- Files: `docs/HANDOFF_FOR_NEXT_AI.md`, `AI_GUIDE/CHANGELOG.md`.
- Changed the handoff so both Codex and Claude Code may run/build/analyze/test Flutter and launch the app in a browser, subject to the available toolchain and current user direction.
- Reason: the user confirmed Flutter can now be run from Codex; the Claude-only limitation was outdated.
- Checks: reviewed the updated instruction and ran `git diff --check`. Flutter was not run for this documentation-only change. Not committed or pushed.

## 2026-12-07 14:14 KST — Codex

- Files: `render.yaml`, `backend/.env.example`, `backend/{README.md,app.py,providers.py,tests/smoke_test.py}`, `android/app/src/{main/AndroidManifest.xml,debug/AndroidManifest.xml,main/kotlin/com/example/night_call/MainActivity.kt}`, `lib/services/{ai_service.dart,voice_service.dart,voice_mobile.dart}`, `lib/features/{books/diary_settings_screen.dart,call/call_screen.dart,call/composer.dart}`, `test/app_flow_test.dart`, `README.md`, `diary_and_picture_book_prd.md`, `docs/{FEATURE_CATALOG.md,HANDOFF_FOR_NEXT_AI.md}`, `AI_GUIDE/PROJECT_RULES.md`.
- Added Render Free Web Service configuration, server-side Gemini free-tier streaming, process-level 429 quota blocking, HTTPS/API base URL configuration and longer cold-start timeouts. Added Android internet/microphone permissions and on-device-only speech input. Updated Settings privacy/cold-start notice and deployment/product handoff documents. Added fake Gemini coverage and updated the microphone privacy expectation.
- Reason: user approved Render + Gemini free tier with no billing account and requested a stop at quota, Settings disclosure, and a roughly one-minute wake-up notice; Android APK was the initial anywhere-phone target.
- Checks: `flutter analyze --no-pub` passed; `flutter test --no-pub` passed (178 tests); `git diff --check` passed. `backend/tests/smoke_test.py` could not run because this checkout has no Python interpreter/venv. `flutter build apk` was attempted with `API_BASE_URL=https://il-filo-api.onrender.com` but could not run because Android SDK is not installed. Real Gemini/Render and Android device were not tested. No commit/push.

## 2026-12-07 14:16 KST — Codex

- Files: `docs/HANDOFF_FOR_NEXT_AI.md`, `docs/FEATURE_CATALOG.md`.
- Replaced older handoff notes that incorrectly described Chrome speech as cloud-processed and RAG/page export as unimplemented; clarified that local storage is device-specific for Android and browser-specific for web.
- Reason: align the durable feature/handoff snapshots with the newly approved deployment and current app behavior.
- Checks: `git diff --check` passed. Documentation-only; Flutter was not rerun. Not committed or pushed.

## 2026-12-07 13:42 KST — 음성 입력 안내, 첫 메시지 AI 서버 대기 안내
- Agent: Claude Code.
- User request: add a voice-input note to 설정 (“Chrome 음성 입력을 사용하면 음성이 텍스트로 변환되는 과정에서 Google에 전송될 수 있어요.”); in a new conversation, show “처음 연결할 때 AI 서버를 깨우는 데 최대 1분 정도 걸릴 수 있어요. 잠시 기다려 주세요.” in the chat as soon as the first message is sent, only once. Prepared ahead of connecting an AI server (no API added yet); no paid API.
- Changes:
  - lib/features/books/diary_settings_screen.dart: new ‘음성 입력’ card (`voiceTitle`, `voiceNote`) under the 효과음 card.
  - lib/features/call/call_controller.dart: `wakeNotice` is added right after the user's first message in a conversation; it is shown on screen only — not sent to the AI, not kept in the draft or saved record. If the first send fails, the notice is removed with the message and shows again on the retry. Later messages never repeat it.
  - Tests: streaming_reply_test (notice shown once, not in AI requests or snapshot, removed on failure), app_flow_test (settings shows the voice note).
- Not committed or pushed.

## 2026-12-07 13:46 KST — 첫 메시지 안내 뒤에도 답변 대기 표시 유지

- lib/features/call/rising_words.dart: 첫 메시지 AI 서버 대기 안내가 마지막 줄이어도 '답변을 기다리는 중' 숨 표시를 계속 보여 준다(안내는 답이 아니므로).
- flutter analyze 문제 없음, flutter test 180개 통과.
- 커밋·푸시하지 않음.

## 2026-12-07 14:16 KST — 그림 다시 만들기·그림 다운로드 단추를 뜨개 질감 분홍 단추로

- assets/knit-button.png: 사용자가 첨부한 뜨개 단추 사진을 흰 배경만 투명하게 바꿔 잘라 넣음(640×265). pubspec.yaml 에 등록.
- lib/widgets/knit_button.dart(새 파일): 9조각(centerSlice) 배경이라 둥근 양 끝은 그대로 두고 가운데만 늘어난다. 높이 44로 같고, 너비는 글자와 좌우 여백 22에 맞춘다. 글자는 보통 글자. 안은 TextButton 이라 누르기·키보드·읽어 주기가 그대로다. 마우스를 올리면 1.04배, 누르는 동안 0.96배. 터치에서는 hover 없이 눌림만 보인다. 못 누르는 동안은 흐리게 보인다.
- 적용: PictureDownloadButton(다이어리·오늘의 페이지), 다이어리의 '그림 다시 만들기', 오늘의 페이지의 '그림 다시 만들기'. 다른 단추와 배치는 그대로.
- flutter analyze 문제 없음, flutter test 180개 통과, 430×900 웹 화면에서 모양 확인.
- 커밋·푸시하지 않음.

## 2026-12-07 14:56 KST — 뜨개 단추 되돌림, 대화창 마이크·전송 아이콘 교체

- 사용자 요청('별로인 것 같아')으로 바로 앞의 뜨개 질감 단추를 모두 뺌: lib/widgets/knit_button.dart 와 assets/knit-button.png 삭제, pubspec 등록 제거. '그림 다시 만들기'·'그림 다운로드'는 원래 TextButton 으로 돌아감.
- 대화창 입력줄 아이콘을 사용자가 첨부한 그림으로 바꿈: 마이크 assets/icons/mic-knit.png(분홍 실로 땋은 마이크), 전송 assets/icons/send-knit.png(분홍 뜨개 ^ 모양, 흰 배경을 투명하게). 예전 mic-crochet.png·balloon-send.png 는 삭제. 단추 크기·자리·기능·읽어 주기 이름은 그대로.
- flutter analyze 문제 없음, flutter test 180개 통과, 430×900 웹 화면에서 확인.
- 커밋·푸시하지 않음.

## 2026-12-07 15:25 KST — 조작 단추 정리, 칸별 '기본' 단추, 그릴 수 없는 요청 안내, 색 조합을 그림 전체에

- 단추: lib/widgets/action_pill.dart(새 파일) ActionPill·ActionPillRow. 다이어리 쪽은 [그림 다운로드][그림 다시 만들기] / [글 수정][꾸미기][페이지 삭제(빨강)] 두 줄, 오늘의 페이지의 다운로드·남길 그림 고르기·다시 만들기도 같은 높이(40)·테두리·글자로 맞춤. 동작은 그대로. 테스트의 다운로드 단추 찾기는 TextButton → ButtonStyleButton.
- '기본' 단추: 그림 테마·다시 만들기 패널(decor_catalog.dart _Field)의 자유 요청·배경·분위기·색감마다 '기본' 단추. 그 칸만 기본값(빈칸·도시 일상·없음·없음)으로 되돌리고, 이미 기본값이면 흐리게. 배경 기본값은 decor_panel.dart 의 defaultValue.
- 그릴 수 없는 요청(backend/wish_rules.py, decor.py): 안내를 '{키워드}는(은) 그릴 수 없는 그림이에요'로 통일(받침에 따라 은/는). 그릴 수 있는 것이 하나도 없는 요청이면 scene.blocked=true 로 알려, 앱은 다시 만들기에서 그림을 바꾸지 않고 안내만 한다. 성적인 요청은 말을 되풀이하지 않고 '성적인 내용이 담긴 요청은 그릴 수 없는 그림이에요. 양해 부탁드려요.'로 안내하고 AI 참고 조건·도안 어디에도 넘기지 않는다('성적표' 같은 말은 걸리지 않게 '성적인/성적으로'만).
- 안내는 한 번만: 그림을 만들거나 다시 만든 때에 알림으로 한 번 보이고, 다이어리·오늘의 페이지 그림 아래에 늘 붙어 있던 줄은 뺌. SceneSpec 에 blocked 추가(저장 호환).
- 색 조합(lib/features/stitch/palette.dart paletteTone, yarn.dart Yarn.tone, scene_composer.dart _yarn): 색 조합을 고르면 실 하나하나(patch·cord·knot)를 색 조합의 가장 가까운 색으로 바꾸고 원래 밝기를 반쯤 남긴다. 털실 그림과 자수 도안(silhouette) 모두에 적용. 피부·눈·기본 머리색과 자유 요청에서 직접 말한 머리·옷 색, 그리고 그 밝고 어두운 변형만 예외. figures.dart 에 hairShades 공개. cross_stitch.dart 는 건드리지 않음.
- 테스트: 칸별 기본 단추, paletteTone, 안내 문구·blocked 저장(Flutter 182개 통과), 스모크 테스트에 그릴 수 없는 요청·성적 요청·'성적표' 추가(114 PASS). flutter analyze 문제 없음. 430×900 웹 화면에서 단추와 '기본' 단추 확인.
- 커밋·푸시하지 않음.

## 2026-12-07 16:12 KST — main 과 합치기, 스모크 테스트 한 줄 고침

- 원격 main 의 d23f08e(Gemini 백엔드 배포, Android 음성 입력) 위에 이번 변경을 다시 얹음. 충돌은 CHANGELOG 뿐이라 양쪽 기록을 모두 남김.
- backend/tests/smoke_test.py: d23f08e 의 가짜 Gemini 응답이 한글이 든 바이트 문자열(b'...')이라 파이썬 문법 오류로 테스트 전체가 돌지 않았음. 같은 내용을 '...'.encode("utf-8")로 바꿈(검사 내용은 그대로).
- 확인: flutter analyze 문제 없음, flutter test 182개 통과, 스모크 테스트 118 PASS.
- 사용자 요청으로 main 에 푸시.

## 2026-12-07 16:22 KST — 휴대폰에서 키보드가 입력줄을 가리던 문제

- 사용자 제보: 휴대폰 웹에서 키보드를 열면 입력줄이 키보드 뒤에 숨어 쓰는 글이 보이지 않음.
- 원인: iOS Safari·Android Chrome 은 키보드가 올라와도 앱 화면 크기를 줄이지 않고 보이는 영역(visualViewport)만 줄여, Flutter 의 viewInsets 가 0 이다. 대화창에는 Scaffold 도 없어 viewInsets 를 따로 반영하지 않았다.
- lib/services/keyboard_inset.dart(+ _stub, _web, 새 파일): 웹에서 window.visualViewport 의 resize·scroll 을 지켜보고 가려진 높이(innerHeight − height − offsetTop, 60px 이하는 주소창 변화로 보고 무시)를 알린다. 앱·데스크톱에서는 0.
- lib/features/call/call_screen.dart: 대화 화면 아래에 max(viewInsets.bottom, 브라우저 키보드 높이) 만큼 여백을 두어 입력줄이 키보드 바로 위에 온다. 넓은 화면의 휴대폰 틀 미리보기는 그대로.
- 테스트: 휴대폰 크기에서 키보드(320)가 올라오면 입력줄이 그 위로 올라오는지(app_flow_test). flutter analyze 문제 없음, flutter test 183개 통과, flutter build web 성공. 실제 휴대폰 키보드는 이 환경에서 띄울 수 없어 직접 확인하지 못함.
- 커밋·푸시·배포하지 않음(사용자: 나중에 한꺼번에 배포).

## 2026-12-07 16:46 KST — GTM 과 앱 사용 이벤트

- web/index.html: Google Tag Manager(GTM-TXT3J8P6) 코드를 <head> 와 <body> 맨 앞에 넣음. 지금 배포된 gh-pages 에만 있던 것을 소스에도 넣어, 다시 배포해도 빠지지 않게 함.
- lib/services/analytics.dart(+ _stub, _web, 새 파일): 웹에서만 window.dataLayer 로 이벤트를 보낸다. 앱·시험에서는 아무것도 하지 않는다. 이벤트 이름과 화면 이름만 보내고, 대화·일기 글, 이름, 사진, 날짜는 보내지 않는다.
- 이벤트: gate_open(대문을 열고 대화창에 들어감), message_sent(답을 받음, 실패는 제외), page_created(오늘의 페이지 저장), theme_applied(그림 테마 적용), screen_view(screen_name = gate·call·today_page·diary·settings).
- 연결한 곳: lib/app/call_flow.dart(화면 전환·대문), lib/features/call/call_controller.dart(send 성공), lib/features/call/call_screen.dart(_pickTheme), lib/features/preview/story_preview_screen.dart(_finish 저장 성공).
- 확인: flutter analyze 문제 없음, flutter test 183개 통과.

## 2026-12-07 17:34 KST — Claude Code: 문서를 지금 코드에 맞추고 중복 정리, 안 쓰는 코드 삭제

- 사용자 요청: 문서끼리 어긋나는 내용을 지금 코드와 최신 규칙으로 바꾸고, 겹치는 내용은 한 곳에만 두고, 회사 배경은 단순 배경으로, 용어 규칙의 ‘챕터’ 금지 해제, PRD 10장 정리, 정성 조사 반영 상태 기록, 안 쓰는 코드 삭제. 커밋·푸시·배포는 하지 않음.
- 문서 담당을 `AI_GUIDE/README.md`의 표로 정함: PRD = 요구사항·사용자 결정·열린 질문, PROJECT_RULES = 꼭 지킬 제약과 작업 규칙, PRODUCT_TERMS = 용어, FEATURE_CATALOG = 지금 코드의 상태·문구·저장 키, DESIGN_SYSTEM = 디자인, README·backend/README = 실행·배포, HANDOFF = 지금 상태.
- diary_and_picture_book_prd.md v0.8: 다이어리 한 권, 그림 조건 4칸과 ‘기본’ 단추, 팔레트가 그림 전체 색을 정함, 그릴 수 없는 요청 한 번 안내·성적 요청 거절, 쪽 전체 PNG, 모양 바꾸기, 키보드 위 입력줄, 방문 통계(설정 안내는 나중에), 정량 조사 진행 중을 반영. PROJECT_RULES에만 있던 기능 결정을 PRD로 옮김. 포트폴리오 계획은 3.1(앱 기능 아님)로 줄임. 10장은 끝난 질문(배포·음성·Android, 두 권의 책)을 빼고 7개로 정리.
- AI_GUIDE/PROJECT_RULES.md: 기능 설명을 PRD로 옮기고 제약·작업 규칙만 남김. 섞여 있던 순서(다이어리 문구가 Gemini 항목 아래)와 어느 변경인지 알 수 없던 “implemented in this change” 문단, 음성 미구현 시연 문구를 지움.
- AI_GUIDE/PRODUCT_TERMS.md: ‘권’에서 ‘챕터’ 금지를 풀고, 그림 다시 만들기·내 원문만/AI 정리글 용어를 더함. 같은 날짜 규칙 설명은 PRD로 넘김. AGENTS.md는 규칙을 다시 적지 않고 PROJECT_RULES를 가리킴.
- README.md: 실제 배포(GitHub Pages `gh-pages`, `/flutter/`, Render 환경변수, APK) 방법을 적고, 옛 동화풍 그림 설명·옛 자수 색 설명·두 번 나오던 Android 문장을 지움. ‘임시 결정’ 절은 그대로 둠. backend/README.md는 실행·환경변수만 남김.
- docs/FEATURE_CATALOG.md, docs/DESIGN_SYSTEM.md(0.3), docs/HANDOFF_FOR_NEXT_AI.md(새로 씀), docs/QUALITATIVE_RESEARCH_FEEDBACK.md(의견마다 반영 상태)를 지금 코드에 맞춤. 배포된 웹에서 답장 읽어 주기가 동작하지 않을 것으로 보이는 점(모델 파일 없음, `/voice/` 경로)을 적음(코드로만 확인).
- 지움: docs/PRODUCT_TERMS.md(이동 안내만 있던 파일), docs/reference/telephone_reference.jpg(전화기 인트로 폐기 뒤 안 씀), lib/features/decorate/photo_mood.dart(부르는 곳 없음), decor_catalog.dart의 DecorPhoto·DecorPreview 칸과 _PhotoSlot·_Preview·미리보기 상태 클래스(패널이 더 쓰지 않음), library.dart의 setShowText·showTextFor와 글 보기 값 읽기(스위치 없음; 모든 기록 삭제 때 예전 키만 비움).
- lib/features/stitch/scene_composer.dart: 회사 배경은 빌딩 없이 단순 배경(사용자 결정). 실내라서 쓰이지 않던 바깥 카페·학교 그림과 회사 빌딩 그림 함수를 지움. 예전 tint·몽환적 그림과 옛 꾸밈을 읽는 코드는 남김.
- test/decorate_test.dart: 지운 컴포넌트와 사진 색 읽기 테스트를 뺌.
- 확인: flutter analyze 문제 없음, flutter test 182개 통과(사진 색 읽기 테스트 1개를 지움), git diff --check 통과. 백엔드는 바꾸지 않아 smoke test는 돌리지 않음.

## 2026-12-07 17:39 KST — Claude Code: 지운 그림 되살림

- 사용자: 그림은 지우면 안 됐다.
- lib/features/stitch/scene_composer.dart: 바로 앞 항목에서 지운 바깥 카페(_cafe)·학교(_school)·사무실 빌딩(_offices) 그림 함수와 그 분기를 되살림. 회사 배경을 단순 배경으로 그리는 결정은 유지해서, _offices 는 지금 쓰이지 않지만 지우지 않고 남겨 둠(`// ignore: unused_element`).
- docs/reference/telephone_reference.jpg 삭제도 되돌림.
- 앞 항목의 나머지 코드 정리(사진 읽기·미리보기 칸·글 보기 저장 코드)는 그대로임.
- 확인: flutter analyze 문제 없음, scene_composer_test 16개 통과.

## 2026-12-07 17:42 KST — Claude Code: 배포된 웹의 답장 읽어 주기는 나중에

- 사용자 결정: 배포된 웹(GitHub Pages)의 답장 읽어 주기는 나중에 넣는다. 앞의 코드 정리(사진 읽기·미리보기 칸·글 보기 저장 코드 삭제)는 되돌리지 않는다.
- diary_and_picture_book_prd.md 5.2, docs/HANDOFF_FOR_NEXT_AI.md, docs/FEATURE_CATALOG.md 에 이 결정을 적음. 코드는 바꾸지 않음.

## 2026-12-09 10:57 KST — Claude Code: 사용자 흐름 조사(Maze) 계획 문서 추가

- 사용자 요청: A/B 테스트 전에 Maze 비진행형 조사(약 8명, 정성 1차 참가자 포함, 녹화 없음, 3초 직관 기준, 10초 진행 없으면 실패·힌트, 2026-12-09~10)로 흐름의 문제가 실제로 있는지 먼저 확인한다. 대문 첫 행동은 조사 질문에서 뺀다.
- docs/USER_FLOW_INTERVIEW.md 새로 만듦: 목적, 가설 H1~H6(H4~H6은 제안), 여정 S1~S5, Maze 미션 문구와 유저 path, 지표(미션별 직관 성공률, 가드레일 완주율), 퍼널, 인터뷰 기록 양식, 동료 검토, 결과 판단, 결정 필요 항목. 결과 칸은 비워 둠.
- diary_and_picture_book_prd.md 9장과 AI_GUIDE/README.md 문서 표에 링크 추가. 코드·Figma는 바꾸지 않음.

## 2026-12-09 11:11 KST — Claude Code: 사용자 흐름 조사 계획을 사용자 결정대로 고침, 성장 목표 추가

- 사용자 결정: Maze 무료 버전으로 혼자 진행(시간 측정·화면별 힌트·녹화 없음), 약 8명, 확인할 것은 첫 화면에서 할 일(정성 1차 피드백 반영 확인)·대화창이 일기 쓰기로 느껴지는지·다이어리 시작일의 뜻·페이지 만들기 찾기·저장하기를 눌러야 담긴다는 것. 8명 중 4명을 넘으면 고칠 오해로 본다. 나중의 비교는 한 사람에게 두 안을 모두 보여 주고 어느 쪽이 나은지 묻는다. Figma는 아직 옮기지 않는다.
- docs/USER_FLOW_INTERVIEW.md 다시 씀(가설 H1~H5, 미션 M1~M6·Q0·Q7, 시간 기준과 힌트 제거).
- diary_and_picture_book_prd.md 1.2에 성장 목표 추가: ‘일기를 쓰고 싶지만 귀찮은 사람에게도 쓸 만한 앱 같다’는 피드백을 10명 이상에게서 받는다.
- 함께 커밋한 다른 세션의 작업(기록 없던 것): Render의 페이지 글·장면도 Gemini 무료 등급으로 만들고 한도(429)·오류 시 무료 규칙으로 돌아감(backend/app.py, prompts.py, providers.py, tests/smoke_test.py, PRD 5.4·6·8장, FEATURE_CATALOG, story_preview_screen.dart 주석). 확인: backend smoke test 127개 통과. main에 푸시하지 않아 Render에는 아직 반영되지 않음.


## 2026-12-09 11:14 KST — Claude Code: 배포된 웹 답장 읽어 주기, 말 끝나면 자동 전송

- 사용자 요청: AI 목소리 답장을 지금 넣고, 세 문장 이상 말하거나 3초 이상 조용하면 받아쓰기를 끝내고 바로 보낸다.
- web/voice/local_voice.js, supertonic_worker.js: 앱 서버 `/voice/`에 모델이 없으면 Hugging Face(supertone-oss-archive/supertonic-3, 고정 리비전)에서 모델을, jsDelivr에서 onnxruntime-web 1.31.1을 받는다. 모델은 Cache API에 두고 다시 쓴다. 읽을 글은 밖으로 보내지 않는다.
- lib/features/call/voice_turn.dart 새로 만듦(문장 수 어림, 3문장·3초 기준). call_screen.dart: 말 시작 뒤 3초 새 말이 없거나 세 문장이 되면 받아쓰기를 멈추고 바로 보냄(멈추기를 눌러도 바로 보냄). 안내 문구(privacyQuestion, listeningNote, speakOffNotice) 고침. voice_service.dart, voice_web.dart 주석.
- 문서: PRD 5.2, FEATURE_CATALOG 음성 표, HANDOFF, QUALITATIVE_RESEARCH_FEEDBACK.
- 확인: flutter analyze 문제 없음, flutter test 186개 통과(test/voice_turn_test.dart 새로, app_flow_test 음성 테스트 고침·2개 추가). 웹 빌드를 로컬 정적 서버로 열어 데스크톱 브라우저(WebGPU)에서 Hugging Face 모델로 소리 만들기 성공: 첫 답 약 66초(내려받기 포함), 그 뒤 약 1.5초. 휴대폰 브라우저·실제 마이크 받아쓰기는 확인하지 않음. 커밋·푸시·배포 안 함.


## 2026-12-09 16:20 KST — Claude Code: 방문 통계 이벤트 15개 추가

- 사용자 요청: GA4 이벤트를 더 많이.
- lib/services/analytics.dart에 이벤트 추가: date_changed, call_end, voice_start, voice_sent, voice_error, voice_reply, page_generated, page_generate_failed, picture_redrawn, page_discarded, book_opened, draft_resumed, page_edited, page_deleted, all_deleted. 값은 정해진 낱말·숫자만 보내고 글·날짜·이름은 보내지 않는다.
- 부른 곳: call_screen.dart, story_preview_screen.dart, my_books_screen.dart, diary_book_screen.dart, diary_settings_screen.dart, edit_page_screen.dart, journal_editor_screen.dart.
- docs/FEATURE_CATALOG.md 방문 통계 줄. 게시된 GTM 컨테이너의 GA4 트리거가 기존 5개 이름만 받는 정규식이라 GTM에서 고쳐야 GA4에 보인다(사용자 작업).
- 확인: flutter analyze 문제 없음, flutter test 186개 통과(app_flow_test 음성 테스트에 이벤트 확인 추가). 커밋·푸시·배포 안 함.


## 2026-12-09 16:45 KST — Claude Code: GTM 컨테이너 버전 4 게시(저장소 밖 작업 기록)

- 사용자 요청으로 GTM `GTM-TXT3J8P6`을 고쳐 게시함. 트리거 `App events`를 앱 이벤트 20개 이름만 받는 정규식으로 바꿈(gtm.* 이벤트는 넘기지 않음). 데이터 영역 변수 7개(append, messages, mock, part, reason, result, type)를 만들고 태그 `GA4 - App events`의 이벤트 매개변수에 추가함. 게시된 gtm.js에 새 설정이 들어간 것을 확인함.
- GA4 맞춤 측정기준 등록은 하지 않음.

## 2026-12-09 16:54 KST — Claude Code: GA4 맞춤 측정기준 7개 등록(저장소 밖 작업 기록)

- 사용자 요청으로 GA4 속성 `Il Flio`(567635104, 스트림 `일필로 웹`)에 이벤트 범위 맞춤 측정기준 7개를 등록함: 끝낸 이유(reason), 결과(result), 오류 종류(type), 고친 부분(part), 연습 답(mock), 날짜 이어쓰기(append), 보낸 말 수(messages). 기존 Screen name(screen_name)은 그대로 둠.
- 보고서에는 등록한 뒤 들어온 이벤트부터 이 값들이 나뉘어 보이며, 지난 데이터에는 붙지 않음.
- 확인: 맞춤 정의 목록에 8개(기존 1 + 새 7)가 중복 없이 있음을 확인함. 코드 변경 없음, 테스트 실행 안 함.

## 2026-12-10 13:38 KST — Claude Code: 오프닝 문구·단추 크기, 대화창 ‘일기 끝’과 그림 테마 아이콘, 설정 카드 문구

- 사용자 요청(배포 사이트 기준 화면 수정).
- lib/features/garden/gate_screen.dart: 안내 문구 ‘오늘 하루를 말하거나 적어주세요’ → ‘터치로 열어주세요’. 아래 다이어리·설정 둥근 단추 지름 42 → 56, 아이콘 19 → 26, 가장자리 19 → 16. 가운데 시작일·새 다이어리 단추는 좌우 72 → 80으로 띄워 겹치지 않게 함. 단추 기능과 대문 동작은 그대로.
- lib/features/call/call_header.dart: ‘페이지 만들기’ → ‘일기 끝’(오늘의 페이지로 가는 동작 그대로, 저장 없음). 그림 테마는 글자를 없애고 팔레트 아이콘만(48 터치 영역). 툴팁과 스크린리더 설명 ‘그림 테마’는 남김.
- lib/features/books/diary_settings_screen.dart: ‘다이어리 시작일과 완성 기준’ 카드 제목 아래에 ‘다이어리를 채워 문을 꾸며보세요’ 추가. 기존 설정·설명은 그대로.
- 문서: AI_GUIDE/PRODUCT_TERMS.md(페이지 만들기 → 일기 끝, 그림 테마 아이콘), docs/FEATURE_CATALOG.md 해당 줄.
- 테스트: test/app_flow_test.dart(머리줄 글자·툴팁·스크린리더 설명, 오프닝 단추 56 크기·겹침·화면 안), test/volume_test.dart(안내 문구, 카드 문구).
- 확인: flutter analyze 문제 없음, flutter test 186개 통과. 웹 빌드를 로컬 정적 서버로 열어 375×812에서 오프닝·대화창 머리줄, 팔레트 아이콘 → 그림 테마 패널, ‘일기 끝’ → 오늘의 페이지(저장 없음), 320×640에서 오프닝 단추 간격과 설정 카드 문구를 봄. 320 폭에서는 가운데 ‘다이어리 시작일 정하기’ 글자가 예전처럼 두 줄로 접힘. 웹 화면에서 스크린리더로 직접 읽어 보지는 않음(테스트로만 확인). 커밋·푸시·배포 안 함.

## 2026-12-10 14:23 KST — 대화·설정·오늘의 페이지 흐름 수정 (커밋·푸시 안 함)
- 오프닝: ‘다이어리 시작일 정하기’ 단추 삭제(lib/features/garden/gate_screen.dart). 시작일 없이도 대화·저장이 된다. 장식은 `activeVolume` 기준.
- 설정 챕터 카드(lib/features/books/diary_settings_screen.dart, lib/services/library.dart): ‘챕터 쓰기’ 스위치(`garden.volume.v1`의 `enabled`, 고른 적 없으면 시작일 있을 때 켬). 끄면 시작일·오프닝 장식을 적용하지 않고 지우지 않으며, 다시 켜면 전 시작일로 이어진다. 켜면 완성 기준 6가지와 시작일. 기준 변경은 다음 권부터만(`setVolumePeriod`·‘지금 권 완성 기준’ 삭제). 첫 권은 고른 기준(기본 30일).
- 오늘의 페이지 → 대화로 돌아가기(lib/app/call_flow.dart, lib/features/call/call_controller.dart, call_screen.dart, lib/features/preview/story_preview_screen.dart, lib/models/story.dart): 메시지·날짜·그림 테마·적다 만 글(`CallDraft.typing`)과 고친 페이지를 이어 간다. 다시 ‘일기 끝’이면 다시 만들지 않는다. 대화로 돌아간 사이 끝난 페이지도 붙인다.
- 임시 보관 표시: `saveDraft` 결과로 보관 중/보관됨/실패/아직 표시. ‘저장하기’ → ‘다이어리에 저장’(아이콘 버튼), 안내에서 탭 종료 후 복구 약속 없음.
- 오늘의 페이지 그림 설정(`app.todayPicture.v1`, 기본 켬): 끄면 그림 없이(`StoryPage.noPicture`) 만들고 장면 요청 없음. 다이어리에 ‘그림 만들기’·‘그림 버리기’(lib/features/books/diary_book_screen.dart, page_actions.dart, diary_page.dart, lib/features/preview/picture_choice_sheet.dart, lib/widgets/picture_download_button.dart). 기존 그림은 그대로.
- 대화창 팔레트 아이콘 → 캐릭터·대화창 배경 메뉴(lib/features/call/call_header.dart, 새 lib/features/books/look_editor.dart: 설정 ‘모양 바꾸기’를 옮겨 함께 씀). 대화창 그림 테마 패널 삭제(lib/features/decorate/decorate_sheet.dart의 `showThemeSheet`/`ThemeSheet`).
- 문서: AI_GUIDE/PRODUCT_TERMS.md, docs/FEATURE_CATALOG.md. PRD·README는 손대지 않음.
- 테스트: test/app_flow_test.dart(모양 메뉴·저장 유지, 대화로 돌아가기·적다 만 글·고친 제목, 보관 실패 문구, 그림 끄기), test/volume_test.dart(챕터 끄기/켜기·새로 읽기, 다음 권만 기준 변경, 오프닝 단추 없음).
- 확인: dart format(바꾼 파일만), flutter analyze 문제 없음, flutter test 192개 통과. 웹 빌드를 로컬에서 375×812로 확인: 오프닝 단추 없음, 챕터 스위치·기준 6가지·새로 고침 후 유지, 모양 메뉴(배경 바꾸면 바로 반영·저장). 로컬 무료 mock 백엔드(AI_PROVIDER=mock)로 대화 → 일기 끝 → 임시 보관됨 표시 → 제목 고침 → 대화로 돌아가기(메시지·적다 만 글 복원) → 다시 일기 끝(고친 제목 유지) → 새로 고침 후 초안 유지. 그림 끄기 → 그림 없는 페이지 → 저장 → 다이어리 ‘그림 만들기’ → ‘그림 버리기’. 모두 로컬 테스트 주소의 데이터이고 실제 사이트 기록은 건드리지 않음.

## 2026-12-10 14:34 KST — 대화로 돌아가 더 이야기하면 페이지를 새로 만듦
- 사용자 결정: 오늘의 페이지에서 대화로 돌아가 이야기를 더 하면, 다음 ‘일기 끝’에서 이어서 한 이야기까지 담아 페이지(글·그림)를 새로 만든다. 더 이야기하지 않았으면 고친 페이지를 그대로 둔다.
- lib/features/call/call_controller.dart(페이지를 만든 말 수와 다르면 초안에서 페이지를 뺌), lib/app/call_flow.dart·lib/features/preview/story_preview_screen.dart(늦게 끝난 옛 페이지를 더 긴 대화에 붙이지 않음), docs/FEATURE_CATALOG.md.
- 테스트: test/app_flow_test.dart ‘대화로 돌아가 더 이야기하면 …’ 추가. flutter analyze 문제 없음, flutter test 193개 통과.

## 2026-12-10 15:02 KST — Claude Code: 여러 다이어리 지원 1단계(저장 구조·기존 기록 이전, 화면 변경 없음)
- 사용자 요청: 여러 다이어리와 다이어리별 기록을 저장할 기반, 기존 기록을 기본 다이어리로 안전하게 이전. 만들기·고르기·삭제 화면, 챕터 화면, 설정·오프닝은 손대지 않음.
- lib/models/diary.dart(새): `Diary`(id, name, chapter). 기본 다이어리 고정 ID `diary_default`. 이름은 보여 주는 값일 뿐 식별자로 쓰지 않는다.
- lib/models/story.dart: `DailyRecord.diaryId`(예전 기록엔 없음 → null), `inDiary()`, copyWith·toJson 이 그대로 옮긴다. 다른 기록 필드는 새로 만들지 않음.
- lib/services/library.dart: 새 키 `diaries.v1`(version 1). 처음 열 때 기본 다이어리 하나를 만들고 예전 다이어리 이름(`diary.settings.v1`의 diary)과 챕터 정보(`garden.volume.v1`)를 옮김(원래 키는 지우지 않음). 기록 원본 JSON 에 diaryId 만 더해 다시 씀(멱등: 이미 diaryId 가 있으면 건드리지 않고, 다이어리는 고정 ID 하나). 읽지 못한 기록 항목이 있으면 다시 쓰지 않고, 그사이 사용자가 저장했으면 덮지 않음. 실패하면 다음에 열 때 다시 하고, 그동안 ID 없는 기록은 기본 다이어리로 읽음. 깨진 `diaries.v1` 은 `diaries.v1.unreadable` 로 남김.
- 다이어리 범위: `recordsIn(diaryId)`, `recordOn(date, diaryId:)`(기본: 기본 다이어리), `save` 의 같은 날짜 확인은 같은 다이어리 안에서만, 없는 다이어리에는 저장 안 함. `records`·장식 세기·챕터·다이어리 이름 저장은 기본 다이어리. `createDiary`(화면 없음, 빈 다이어리). 기록 ID·사진 키는 대화마다 새로 만든 ID 라 다이어리와 상관없이 하나뿐이어서 그대로 둠.
- 문서: docs/FEATURE_CATALOG.md 로컬 저장 줄. PRD·README 손대지 않음.
- 테스트: test/diary_storage_test.dart(새: 이전 후 내용 그대로·이름/챕터 보존·재실행 멱등·반쯤 이전된 상태·저장 실패·깨진 기록/목록·다이어리별 같은 날짜 저장/수정/삭제·없는 다이어리·장식은 기본 다이어리만), test/library_test.dart(다시 읽은 기록에 diaryId).
- 확인: 바꾼 파일만 dart format, dart analyze lib test 문제 없음, flutter test 204개 통과. 화면 변경이 없어 브라우저 확인은 하지 않음. 커밋·푸시 안 함.

## 2026-12-10 17:21 KST — Claude Code: 여러 다이어리 지원 2단계(다이어리 만들기·고르기 화면)
- 사용자 요청: 다이어리 목록과 맨 아래 플러스, 대화창 연필 패널(캐릭터·배경·저장할 다이어리), 설정의 다이어리별 이름·챕터, 오프닝 정원 다이어리 선택, 다이어리 삭제.
- lib/services/library.dart: `DiaryChapter`(다이어리별 챕터, 계산 규칙은 그대로), `chapterOf(id)`. 기존 챕터 getter 는 오프닝 다이어리 기준. `chatDiaryId`/`setChatDiary`(`app.chatDiary.v1`), `gateDiaryId`/`setGateDiary`/`gateDiaryMissing`(`app.gateDiary.v1`, 지워졌으면 저장값은 두고 기본 다이어리로 보여 주며 알림). `createDiary` 는 챕터 꺼짐, `renameDiary`, `deleteDiary`(그 다이어리의 기록·기록 사진·그 다이어리를 가리키는 만들다 만 페이지를 지움, 마지막 하나는 못 지움). 모든 기록 삭제는 다이어리 목록·다이어리별 설정을 남기고 모든 다이어리의 ‘보여 준 장식’만 비움. `saveSettings(diaryId:)`.
- lib/models/story.dart: `CallDraft.diaryId`, `withDiary()`(다른 다이어리로 바꾸면 이어 쓰기 확인을 지움). 예전 초안은 기본 다이어리.
- 대화(lib/features/call/call_controller.dart, call_screen.dart, call_header.dart, lib/app/call_flow.dart): 새 대화는 마지막으로 고른 다이어리로 시작, 오늘의 페이지에서 돌아오거나 새로 고침 후엔 초안의 다이어리. 같은 날짜 확인·관련 기록 찾기는 그 다이어리만. 머리줄 아이콘은 연필(`Icons.edit_outlined`), 화면 읽기 이름 ‘캐릭터, 대화창 배경, 저장할 다이어리 고르기’.
- lib/features/books/look_editor.dart: `showLookSheet(diaryId:, onDiary:)` 패널 ‘대화창 설정’(다이어리 칩, 지금 선택 체크 표시) + 기존 캐릭터·배경. 그림 테마 없음.
- lib/features/preview/story_preview_screen.dart: 초안의 다이어리(없거나 지워졌으면 기본)에 저장, 같은 날짜 기록도 그 다이어리 안에서만 찾음.
- 다이어리 목록(lib/features/books/my_books_screen.dart, book_viewer.dart, diary_book_screen.dart): 저장 순서대로 여러 권, 쪽수는 그 다이어리 기록만, 맨 아래 플러스 → 만들기 확인창(이름 기본값 ‘다이어리’). 펼치면 그 다이어리 기록만. 만들다 만 페이지에 저장할 다이어리 표시.
- 설정(lib/features/books/diary_settings_screen.dart): ‘설정할 다이어리’ 칩 + 이름 + ‘이 다이어리 삭제’(확인창에 이름·기록 수·함께 지워짐·되돌릴 수 없음), 챕터 카드는 고른 다이어리 것. ‘오프닝 정원 장식’ 카드. 모든 기록 삭제 문구에 다이어리 목록·설정은 남는다고 적음. 표지와 ‘내 원문만/AI 정리글’은 그대로 모든 다이어리 공통.
- lib/features/garden/gate_screen.dart: 장식은 오프닝 다이어리 한 권의 기록만.
- 확인: 바꾼 파일만 dart format, flutter analyze 문제 없음. 테스트는 사용자 요청대로 추가·실행하지 않음. 로컬 mock 웹 빌드에서 목록 순서·플러스 위치·만들기(챕터 꺼짐·고정 ID)·다이어리별 펼침, 연필 패널 표시를 확인. 브라우저 창이 가려져 화면이 그려지지 않아 다이어리 바꾸기·초안 연결·오프닝 선택·삭제 확인창은 끝까지 확인하지 못함. 커밋·푸시 안 함.

## 2026-12-10 17:33 KST — Claude Code: 새 다이어리 이름 기본값
- 사용자 결정: 다이어리를 지우면 그 다이어리에 저장하려던 만들다 만 페이지도 함께 지움, 하나만 남으면 삭제 버튼 꺼짐(2단계 구현 그대로 확정). 이미 ‘다이어리’라는 이름의 다이어리가 있으면 새 다이어리 이름 기본값을 ‘새 다이어리’로 한다.
- lib/features/books/my_books_screen.dart: 만들기 확인창 이름 칸 기본값, 비워 두고 만들어도 그 기본값.
- 확인: dart format(바꾼 파일만), flutter analyze 문제 없음. 테스트는 추가·실행하지 않음. 커밋·푸시 안 함.

## 2026-12-10 17:39 KST — Claude Code: 여러 다이어리 2단계 웹 확인(코드 변경 없음)
- 로컬 테스트 주소(무료 mock 백엔드, 웹 빌드)에서 확인: 이미 ‘다이어리’가 있을 때 만들기 이름 기본값 ‘새 다이어리’, 새 다이어리가 목록 맨 아래·플러스 바로 위에 붙음. 연필 패널이 열린 채 유지되고 고른 다이어리에 체크 표시, `app.chatDiary.v1` 저장. 대화 초안에 diaryId 연결, 대화 중 다이어리를 바꾸면 그 초안만 바뀌고 다른 초안은 그대로. 오늘의 페이지에서 대화로 돌아와도, 새로 고침 뒤에도 같은 다이어리. 다른 다이어리에 같은 날짜 기록이 있어도 이어 쓰기를 묻지 않고 고른 다이어리에 저장. 설정에서 오프닝 다이어리 고르기, 삭제 확인창(이름·기록 수·되돌릴 수 없음), 취소하면 저장값 그대로, 삭제하면 그 다이어리 기록만 지워지고 오프닝·대화창이 기본 다이어리로 넘어간다는 안내와 오프닝 카드 안내. 하나만 남으면 삭제 버튼 꺼짐.
- 지난 확인에서 패널이 저절로 닫혀 보인 것은 브라우저 창이 가려져 화면이 그려지지 않았기 때문이었고 앱 문제가 아니었음.
- 실제 사이트 기록은 건드리지 않음. 커밋·푸시 안 함.

## 2026-12-11 10:01 KST — Claude Code: 여러 다이어리 3단계 — 서버 경유 AI 그림(Cloudflare Workers AI 무료 플랜)
- 사용자 결정: 0원 예산 때문에 OpenAI(GPT) 대신 Cloudflare Workers AI 무료 플랜(`flux-1-schnell`). 오늘의 페이지 그림이 켜져 있으면 AI 그림이 기본, 다이어리의 그림 만들기·다시 만들기도 AI 그림. 키 없음·한도·실패 때는 털실 그림 + 안내(유료·다른 모델 대체 없음). 512×512.
- backend/image_relay.py(새 파일), backend/app.py: `POST /api/picture`. 키는 `CF_ACCOUNT_ID`·`CF_IMAGES_API_TOKEN`(채팅 키와 별도)만 환경변수에서 읽음. 하루(UTC) 사용량을 한 장 60 Neurons로 어림해 9,000(최대 9,500)에서 멈춤, Cloudflare 429·한도 오류 뒤 그날 차단, 재시도 없음, 60초 시간 초과, JPEG/PNG·4MB 검사, IP별 3회/60초, 키·요청 글을 로그에 남기지 않음. 오류 code: not_configured·limit·timeout·bad_response·unavailable·busy. 로컬 확인용 `IMAGE_PROVIDER=mock`(+`IMAGE_MOCK_RESULT`)과 견본 backend/mock_picture.jpg.
- backend/tests/picture_test.py(새 파일): 가짜 응답·mock 서버로만 28개 점검. render.yaml: 그림 비밀 변수 자리(값 없음, `sync: false`). backend/README.md: 변수와 Render 설정 방법.
- lib/services/picture_service.dart, page_pictures.dart, picture_shrink*.dart(새 파일), ai_service.dart(`HttpAiService` 가 `PictureMaker` 구현, 응답의 세션·다이어리·날짜가 다르면 버림), library.dart(그림을 IndexedDB `picture:<id>` 에 두고, 어느 기록·초안에도 붙지 않은 그림은 새 그림이 저장된 뒤에 치움), models/story.dart(`StoryPage.imageId`).
- lib/features/preview/ai_picture.dart(새 파일): 기다리는 창(그만두기), 까닭별 안내, 받은 그림을 긴 변 512px JPEG로 줄여 저장. story_preview_screen.dart·page_actions.dart·diary_book_screen.dart: 오늘의 페이지(설정 켬일 때만 요청)·다이어리 그림 만들기에 연결, 실패·그만둠이면 지금 그림을 그대로 둠, AI 그림에는 털실·자수 전환을 숨김. open_book.dart·diary_page.dart·picture_choice_sheet.dart·picture_download_button.dart: AI 그림 표시·내려받기.
- 안내문: diary_settings_screen.dart 전송 안내(기록 제목·글 앞부분·장면 낱말이 Cloudflare로 감, 사진은 안 감, 한도 시 멈춤)와 오늘의 페이지 그림 안내, 저장 안내. AI_GUIDE/PROJECT_RULES.md 의 “AI 그림 금지” 줄을 이번 결정으로 바꿈. docs/FEATURE_CATALOG.md, PRD §6·§7에 한 줄씩.
- 테스트: test/picture_test.dart(새 파일, 12개), test/app_flow_test.dart(설정 끔이면 요청 없음·성공·한도 실패 3개), test/support/fakes.dart(`FakePictureAi`).
- 확인: 바꾼 파일만 dart format, flutter analyze 문제 없음, backend smoke_test·picture_test 통과. 로컬 mock 서버 웹 확인: 성공(512×512로 줄어 저장, 다이어리 표시, 다시 만들면 앞 그림 지워짐), 그만두기(늦게 온 그림 버림), 무료 한도 안내(지금 그림 유지), 키 없음(털실 그림 + 안내, 저장 정상), 새로 고침 뒤 초안 그림 유지. 실제 Cloudflare API는 부르지 않음. 커밋·푸시 안 함.
- 추가 확인(같은 작업): flutter test 전체 216 통과·3 실패. 실패 3개(diary_storage_test 챕터 정보, journal_test 설정 다이어리 이름, volume_test 설정 챕터 카드)는 마지막 커밋 a14c396에서도 똑같이 실패해 이번 변경과 무관(2단계 화면·규칙 변경 뒤 테스트가 안 맞음). 시험 중 그림 정리를 불러오기에서 기다리게 했다가 look_test가 멈춰, 정리를 기다리지 않도록 고침.

## 2026-12-11 10:17 KST — Claude Code: 2단계 뒤 안 맞던 테스트 3개 고침(앱 코드 변경 없음)
- test/diary_storage_test.dart: 새 다이어리는 챕터가 꺼진 채(`{'enabled': false}`)로 시작한다는 2026-12-10 결정에 맞춤.
- test/journal_test.dart: 설정 위에 다이어리 카드가 생겨 보기 방식·기본 이름 버튼이 화면 아래에 있으므로 누르기 전에 보이게 스크롤.
- test/volume_test.dart: 챕터 카드 제목이 ‘다이어리 시작일과 완성 기준 · {다이어리 이름}’으로 바뀐 것에 맞춤.
- 확인: dart format(바꾼 파일만), flutter analyze 문제 없음, flutter test 전체 219개 통과. 커밋·푸시 안 함.

## 2026-12-11 01:33 KST — Claude Code

- Files: lib/features/preview/story_preview_screen.dart, lib/widgets/picture_download_button.dart, lib/app/call_flow.dart, test/app_flow_test.dart, AI_GUIDE/CHANGELOG.md.
- Changed: 오늘의 페이지 no longer shows the ‘오늘도 수놓았어요’ line or the grey stud-dot decoration above it.
- Changed: the 오늘의 페이지 picture download is now a single download icon (tooltip ‘그림 다운로드’) next to the 날짜 button. `PictureDownloadButton` gained a `compact` option; the 다이어리 keeps the labelled pill. The ‘그림 고르기’ pill for a same-date picture still shows below the picture.
- Changed: 오늘의 페이지 has a home icon (tooltip ‘오프닝으로’) in the header next to the back arrow, which still returns to the 대화창. Leaving this way keeps the draft, including edited title/body, and shows the popup ‘임시저장되었어요’. The opening (`CallFlow`) is now wrapped in a `Scaffold` so that popup can appear there.
- Changed: with ‘오늘의 페이지 그림’ off, 오늘의 페이지 hides the empty picture area and the download icon when there is no picture to show (an existing same-date picture is still shown).
- Changed: the keep-status text after a successful keep is now ‘임시저장되었어요’ (in-memory storage adds ‘앱을 닫으면 사라져요’).
- Reason: user request.
- Validation: `flutter analyze` clean; `flutter test` 220 passed (updated the download test to the icon; setting-off test now checks no picture area or download icon; new test for 오프닝으로 with the popup and kept draft). Not checked in a browser. No commit or push.

## 2026-12-11 15:42 KST — ChatGPT

- Files: `diary_and_picture_book_prd.md`, `README.md`, `AI_GUIDE/CHANGELOG.md`.
- Changed: PRD의 웹 전용 범위와 AI 제공자·무료 한도·정원 장식·챕터·사진 스티커·전송 안내 결정을 최신화하고 구현 예정 항목을 표시했다. README의 현재 구현 표, 무료 API 안내, 배포 환경 변수와 Android 앱 제외 설명을 갱신했으며 과거 임시 결정은 보존했다. README 로컬 실행 줄에 backend/README 링크를 되살렸다.
- Reason: 사용자가 확정한 최신 제품 방향을 PRD와 현재 구현 안내에 반영한다.
- Validation: `git diff --check` 통과. 문서만 고쳤고 테스트는 돌리지 않았다. 커밋·푸시·배포하지 않았다.

## 2026-12-11 16:40 KST — Claude Code

- Files: `backend/providers.py`, `backend/app.py`, `backend/.env.example`, `backend/tests/smoke_test.py`, `lib/services/ai_service.dart`, `lib/features/books/diary_settings_screen.dart`, `lib/features/garden/gate_screen.dart`, `lib/models/volume.dart`, `lib/models/story.dart`, `lib/services/library.dart`, `lib/features/books/journal_editor_screen.dart`, `lib/features/books/journal_sheet.dart`, `lib/features/books/diary_page.dart`, `lib/features/books/diary_book_screen.dart`, `lib/features/preview/story_preview_screen.dart`, `lib/widgets/picture_download_button.dart`, `docs/design_tokens.json`, `lib/app/theme/colors.dart`, `tool/gen_colors.dart` (new), `test/design_tokens_test.dart` (new), `test/journal_test.dart`, `test/volume_test.dart`, `test/diary_storage_test.dart`, `test/app_flow_test.dart`, `test/ai_service_test.dart`, `test/streaming_reply_test.dart`.
- Changed (settings notice): the sending note now says Gemini free tier also makes 오늘의 페이지 text and scenes (free rules only on limit/error), and voice is turned into text inside the browser (Android mention removed).
- Changed (backend): Ollama removed (`OllamaProvider`, its constants and URL check). `AI_PROVIDER` defaults to `mock` (free rules, no external calls); Render keeps `gemini`. Mock replies say `일기 끝` instead of `끊기`. Smoke test no longer runs a fake Ollama; it checks the mock default and that Ollama is gone.
- Changed (chapters): UI copy says 챕터 instead of 권 (settings card, archived list, gate dialog, gate button `새 챕터 시작`). Storage keys and code names (`volume`, `VolumePeriod`) are unchanged. No default period: `VolumePeriod.first` (30 days) removed; the first chapter starts only after the user picks a period (the start-date button is disabled until then). An existing chapter keeps its period, and the next chapter reuses it unless another is picked.
- Changed (colors): `docs/design_tokens.json` is the source. `dart run tool/gen_colors.dart` writes `lib/app/theme/colors.dart`; `test/design_tokens_test.dart` fails if they differ. All 20 color values are unchanged.
- Changed (photos): decorate photo stickers are unlimited. Each placement in `pageDecor.photos` has an `id`; bytes live in IndexedDB (`photo:<id>`). Tap a photo to select it; ‘사진 빼기’ removes the selected one. If the photo cannot be stored, ‘사진을 저장할 공간이 모자라요…’ is shown and nothing is added. Old data: the single `photo` placement is read as the first photo (`legacy_<recordId>`), and the old localStorage `journal.photo.v1.<id>` is copied to IndexedDB and cleared only after the copy succeeds. Unused photos are removed after save/cancel/delete (not when records could not be read).
- Reason: user decisions 2026-12-11 (cleanup list items 1–6).
- Validation: `flutter analyze` clean; `flutter test` 225 passed (new tests: several photos, photo storage full notice, legacy photo moved to IndexedDB, chapter has no default period, colors.dart matches tokens); backend `smoke_test.py` 121 passed and `picture_test.py` passed in a local venv (no real API calls).

## 2026-12-11 17:40 KST — Claude Code

- Files: `lib/features/preview/story_preview_screen.dart`, `test/app_flow_test.dart`, `AI_GUIDE/CHANGELOG.md`.
- Changed: 오늘의 페이지 only. Removed the 털실/자수 style toggle (so the 자수 choice is gone here; the diary book screen still has its own toggle). Removed the in-page notes ‘임시저장되었어요’ status row (with its keeping/failed/not-saved texts), ‘‘다이어리에 저장’을 눌러야 …’ and ‘임시 보관한 페이지는 …’. Removed the ‘설정에서 ‘오늘의 페이지 그림’을 꺼 두어 …’ note shown when the setting is off.
- Changed: temporary save now shows ‘임시저장되었어요’ only as a popup (SnackBar), and only when the keep result changes (first success, or success after a failure), so typing does not pop it up again. A failed keep shows ‘임시 보관하지 못했어요…’ as a popup. In-memory storage still says ‘앱을 닫으면 사라져요’.
- Kept: draft saving on every edit, 오프닝으로 popup, diary save, and the 오늘의 페이지 그림 setting behave as before.
- Reason: user request.
- Validation: `flutter analyze` clean; `flutter test` 225 passed (flow tests now check the popup, that the notes and style buttons are gone, and that editing does not show the popup again). Not checked in a browser. Not deployed.

## 2026-12-14 09:06 KST — Claude Code

- Files: `lib/features/call/call_controller.dart`, `test/streaming_reply_test.dart`, `AI_GUIDE/CHANGELOG.md`.
- Changed: the notice shown once with the first message of a new chat is now ‘일기 작성준비중’ (was ‘처음 연결할 때 AI 서버를 깨우는 데 최대 1분 정도 걸릴 수 있어요. 잠시 기다려 주세요.’). When it shows and that it stays out of AI requests and saved drafts are unchanged. The settings screen's Render wake-up explanation is not changed.
- Reason: user request.
- Validation: `dart analyze lib test` clean; `flutter test` 225 passed. Not checked in a browser. No commit, push or deploy.

## 2026-12-15 17:10 KST — Claude Code

- Files: `lib/features/books/settings_help.dart` (new), `lib/features/books/diary_settings_screen.dart`, `assets/help/*.gif` (new, 9 files), `pubspec.yaml`, `test/settings_help_test.dart` (new), `test/app_flow_test.dart`, `test/books_test.dart`, `test/volume_test.dart`, `AI_GUIDE/CHANGELOG.md`.
- Changed: settings screen explanations are no longer shown as text. Each card has a ? button in its title row that opens a dialog with a GIF recorded from the real app (local preview on the mock server, no real AI or picture API calls). Covered: 효과음, 음성 입력, 설정할 다이어리 (with the name note), 오프닝 정원 장식, 다이어리에 보여 줄 글 (radio subtitles removed), 다이어리 시작일과 완성 기준 (chapter on/off, first period, start date, next period notes), 오늘의 페이지 그림, 모양 바꾸기 (look and photo notes), 삭제 (storage and sending notice). The original text is kept as the GIF's screen-reader label and is shown as text if the GIF cannot load.
- Changed: 효과음 and 음성 입력 share one card; card spacing is 14 everywhere. State messages stay visible (다이어리가 하나뿐이라…, deleted opening diary warning, next chapter hint, chapter rows). The 음성 입력 GIF highlights the mic button on the chat screen, because the preview browser has no on-device speech recognition. Mock-only text (‘무료 임시 응답 모드’, ‘임시 페이지예요’) was covered in the GIF frames.
- Reason: user request (clean settings UI; GIF instead of text; ? button; all explanations including privacy/sending).
- Validation: `flutter analyze` clean; `flutter test` 227 passed (new test checks every GIF exists, notes are not shown, each card has a ? button, and the dialog shows the GIF with the note as its label). Checked the settings screen and one help dialog in the local preview. No commit, push or deploy.
