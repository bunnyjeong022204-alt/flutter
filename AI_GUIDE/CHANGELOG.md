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
