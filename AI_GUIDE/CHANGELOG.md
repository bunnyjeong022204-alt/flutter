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
