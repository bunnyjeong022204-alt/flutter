# Project rules and current decisions

## Product direction

- Product name is 일필로 (IL FILO). Brand meaning: Korean 일필(一筆), one brushstroke, combined with Italian Il filo, “the thread”; memories begin as one stroke and scenes join like threads. Slogan: “한 획으로 남기고, 한 올씩 잇다.”
- The product helps one person capture real moments by voice or text and keep them as tactile yarn or embroidery scenes with a photographic, real-material feel.
- Keep the scene faithful to the user's event, named place, people, and stated expression. Do not turn ordinary scenes into fantasy unless the user selects a dreamy style.
- The personal prototype is web-first. It has no account, public feed, or multi-user support.
- Use the two existing visual modes, yarn art and cross-stitch. Do not edit lib/features/stitch/cross_stitch.dart without explicit user direction.
- A later conversation should be able to retrieve relevant dated memories (RAG) and naturally follow up on a planned event, such as asking about an interview the day after the user mentioned it. This is a future feature, subject to the zero-cost and local-data constraints.
- Users should be able to personalize the yarn/embroidery scene while preserving the real event. A later share-card feature may combine a record illustration and a user-selected selfie into a vertical image for manual social sharing; do not auto-post or upload photos to the backend.

## User-confirmed feature rules

- Keep exactly one saved record per date. If the user has more to add, they open `다이어리 > 일지 > 날짜 > 글 수정` and append it to that record. A new same-date save must neither create a second record nor replace the existing record.
- There can be at most one photo for a date. That photo is attached to one record only.
- The Diary contains the Journal view, Picture view, and Settings.
- The user may rename the Journal and Picture views in Settings.
- Journal content can be switched between “내 원문만” and “AI 정리글 (음성 메모 시 편해요)”. Preserve both the user's original typed/transcribed text and the saved AI-edited final text. The display setting must not delete or overwrite either.
- Settings live inside the Diary.
- The screen flow is 오프닝 → 대화창 → 오늘의 페이지 → 다이어리.
- Portfolio presentation uses a garden-themed invitation as the entry to the IL FILO page, not the app's garden gate. The portfolio itself should carry garden, yarn, and cross-stitch motifs.
- A portfolio voice demonstration may show the intended microphone interaction as a clearly labeled concept prototype until browser speech input/output is actually implemented.

## Cost and privacy limits

- Total backend and AI model cost must be 0 KRW. Do not call paid Claude or OpenAI APIs.
- Prefer local processing or a clearly labeled mock when no free option is confirmed. Never assume a free tier will remain free.
- Keep records and photos local for this personal prototype. Photos must not be uploaded to the app backend.
- The current local storage is not encrypted. Do not describe it as secure or suitable for sensitive records.

## Collaboration rules

- Do not decide open product questions alone. Present options and let the user choose.
- Before edits, read the shared AI_GUIDE documents, the latest user request, the relevant PRD, and the affected code.
- After edits, append a dated Asia/Seoul entry to CHANGELOG.md.
- Preserve the README section titled “임시 결정”; it records earlier assumptions. Clearly follow newer explicit user decisions when that section conflicts with them.

## Current implementation gaps

The PRD and changelog describe product decisions; inspect code before assuming implementation is complete. Current known gaps include browser voice input/output, the Settings screen, user-renamable view labels, and switching Journal content between raw text and the AI-edited final.
