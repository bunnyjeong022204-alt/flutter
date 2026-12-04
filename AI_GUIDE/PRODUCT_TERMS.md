# Product terms

Use these names in product discussion, UI copy, requirements, prompts, and code comments. If a term needs to change, update this file and append a changelog entry.

| Preferred term | Meaning | Avoid |
|---|---|---|
| 오프닝 | First screen with the garden gate | 인트로, 전화기 화면 |
| 대화창 | One place for both spoken and typed conversation | Treating 통화 화면 and 채팅 화면 as separate places |
| 오늘의 페이지 | Screen shown after the user presses 페이지 만들기 in 대화창, where the text and scene are reviewed, edited, and saved | 결과 화면, 스토리 미리보기 |
| 페이지 만들기 | 대화창 header button that ends the conversation and opens 오늘의 페이지. It does not save | 끊기 (old label) |
| 그림 테마 | Picture conditions (배경, 분위기, 색감, 곁들일 요소, 표현, 그릴 순간, 자유 요청) chosen in 대화창 before the page is made | 스타일 프리셋 |
| 기록 | One saved memory, independent of its date | Using 날짜 as the name of the saved item |
| 날짜 | Calendar date associated with a record | 기록 날짜, 기록날짜 |
| 다이어리 | Saved-record home containing 일지, 그림, 설정 | 내 책 |
| 일지 | Text view of records | 일기책 |
| 그림 | Yarn/embroidery scene view of records | 나의 그림책, 그림책 |
| 권 | One diary volume. It starts on a date and is complete when the chosen calendar period has passed. Completed volumes are kept (보관) | 시즌, 챕터 |
| 한 권 완성 기준 | Settings choice for a volume's period: 15일, 30일, 2개월, 6개월, 1년, 2년. Applies from the next volume | 목표 일수 |
| 정원문 장식 | Yarn stems, leaves and flowers drawn over the 오프닝 gate photo, one spot per day of the current 권 | 꽃 점수, 보상 |
| 설정 | Settings screen inside 다이어리. The 오프닝 settings icon opens the same screen (2026-12-04 user request) | A second, separate settings screen |

## Record and date distinction

- A 기록 is the single saved item for one 날짜. Do not create multiple records for the same date.
- Saving 오늘의 페이지 to a date that already has a record asks whether to append (“취소” / “추가하기”). `다이어리 > 일지 > 날짜 > 글 수정` also appends. Appended text becomes part of the existing record and must not replace its earlier text.
- 날짜 is the date label/property for a record. Use the UI label “날짜”, not “기록” or “기록 날짜”.
- A day can have at most one photo. Attach that photo to that day's one record only.
- Voice transcripts and typed input are both user originals and belong to the same record.

## Journal content and custom labels

- The user can rename the 일지 and 그림 views separately in Settings and restore their defaults.
- Journal content can be set to “내 원문만” or “AI 정리글 (음성 메모 시 편해요)”.
- “내 원문만” means the user's typed text and recognized speech transcript, without AI replies or the AI-edited final.
- “AI 정리글” means the final text saved from 오늘의 페이지.
- Store both content sources. Switching this view setting must not edit or delete record data.
- Keep stable internal identifiers for these views; never use a user's custom display label as a model, API, or database identifier.

## Shared flow

오프닝 → 대화창 → 오늘의 페이지 → 다이어리(일지 · 그림 · 설정)
