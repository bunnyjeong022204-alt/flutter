# Product terms

Use these names in product discussion, UI copy, requirements, prompts, and code comments. If a term needs to change, update this file and append a changelog entry.

| Preferred term | Meaning | Avoid |
|---|---|---|
| 오프닝 | First screen with the garden gate | 인트로, 전화기 화면 |
| 대화창 | One place for both spoken and typed conversation | Treating 통화 화면 and 채팅 화면 as separate places |
| 오늘의 페이지 | Screen shown after the user presses 페이지 만들기 in 대화창, where the text and scene are reviewed, edited, and saved | 결과 화면, 스토리 미리보기 |
| 페이지 만들기 | 대화창 header button that ends the conversation and opens 오늘의 페이지. It does not save | 끊기 (old label) |
| 그림 테마 | Picture conditions (자유 요청, 배경, 분위기, 색감) chosen in 대화창 before the page is made | 스타일 프리셋 |
| 자유 요청 | Free text in 그림 테마 / 그림 꾸미기. Scene conditions written there (사람·머리색·손에 든 것·배경 물건·자세) come before the defaults; what cannot be drawn is shown as ‘자유 요청 안내’ | 프롬프트 |
| 기록 | One saved memory, independent of its date | Using 날짜 as the name of the saved item |
| 날짜 | Calendar date associated with a record | 기록 날짜, 기록날짜 |
| 다이어리 | Saved-record home and its one book: each date's page shows the text and the picture together; plus 설정. The book's name can be changed in 설정 | 내 책, 일지·그림 as separate books |
| 글 쪽 | The lined text sheet of a date's page | 일기책 |
| 그림 | The yarn/embroidery scene of a date, shown above the 글 쪽 on the same page. One per date. Decorations over it never change the scene | 나의 그림책, 그림책, a separate 그림 book |
| 꾸미기 | Screen for decorating a whole date page at once: photo, pen, highlighter, eraser anywhere on it | 사진 꾸미기, 사진·꾸미기 |
| 모양 바꾸기 | One 설정 card for diary cover, 대화창 배경, 캐릭터: preview, shape chips, ‘사진 올리기’ and ‘기본 이미지로’ together (the former ‘사진으로 바꾸기’ card was merged in, 2026-12-07) | 테마 (그림 테마 is a different thing), 사진으로 바꾸기 as a separate card |
| 삭제 | Last 설정 card: storage notes and 모든 기록 삭제 (was ‘저장과 삭제’). ‘설정 저장’ sits right above it | 저장과 삭제 |
| 권 | One diary volume. It starts on a date and is complete when the chosen calendar period has passed. Completed volumes are kept (보관) | 시즌, 챕터 |
| 한 권 완성 기준 | Settings choice for a volume's period: 15일, 30일, 2개월, 6개월, 1년, 2년. Set separately for the current volume and the next volume | 목표 일수 |
| 정원문 장식 | Yarn stems, leaves and flowers drawn over the 오프닝 gate photo, one spot per day of the current 권 | 꽃 점수, 보상 |
| 설정 | Settings screen inside 다이어리. The 오프닝 settings icon opens the same screen (2026-12-04 user request) | A second, separate settings screen |

## Record and date distinction

- A 기록 is the single saved item for one 날짜. Do not create multiple records for the same date.
- Saving 오늘의 페이지 to a date that already has a record asks whether to append (“취소” / “추가하기”). `다이어리 > 날짜 > 글 수정` also appends. Appended text becomes part of the existing record and must not replace its earlier text.
- 날짜 is the date label/property for a record. Use the UI label “날짜”, not “기록” or “기록 날짜”.
- A day can have at most one photo. Attach that photo to that day's one record only.
- Voice transcripts and typed input are both user originals and belong to the same record.

## Journal content and custom labels

- The user can rename the 다이어리 in Settings and restore the default name “다이어리”. (The separate 일지/그림 names were retired on 2026-12-04.)
- Journal content can be set to “내 원문만” or “AI 정리글 (음성 메모 시 편해요)”.
- “내 원문만” means the user's typed text and recognized speech transcript, without AI replies or the AI-edited final.
- “AI 정리글” means the final text saved from 오늘의 페이지.
- Store both content sources. Switching this view setting must not edit or delete record data.
- Keep stable internal identifiers for these views; never use a user's custom display label as a model, API, or database identifier.

## Shared flow

오프닝 → 대화창 → 오늘의 페이지 → 다이어리(날짜별 글+그림 · 설정)
