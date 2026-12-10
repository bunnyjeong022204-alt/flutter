# Product terms

Use these names in product discussion, UI copy, requirements, prompts, and code comments. To change a term, update this file and append a changelog entry. Behaviour rules for these screens are in the PRD, not here.

| Preferred term | Meaning | Avoid |
|---|---|---|
| 오프닝 | First screen with the garden gate | 인트로, 전화기 화면 |
| 대화창 | One place for both spoken and typed conversation | Treating 통화 화면 and 채팅 화면 as separate places |
| 일기 끝 | 대화창 header button that ends the conversation and opens 오늘의 페이지. It does not save | 끊기, 페이지 만들기 (old labels; renamed 2026-12-10) |
| 오늘의 페이지 | Screen after 일기 끝 where the text and picture are reviewed, edited, and saved | 결과 화면, 스토리 미리보기 |
| 그림 테마 | Picture conditions (자유 요청, 배경, 분위기, 색감). Since 2026-12-10 they are chosen only in 오늘의 페이지 / 다이어리 ‘그림 다시 만들기’, not in 대화창. A theme kept in an older draft still applies | 스타일 프리셋 |
| 모양 아이콘 | 대화창 header palette icon (no text; screen-reader label ‘캐릭터와 대화창 배경 바꾸기’). Opens the same 모양 바꾸기 editor for 캐릭터 and 대화창 배경 only | 그림 테마 아이콘 |
| 임시 보관 | 오늘의 페이지 draft kept in this browser before saving. Shown as ‘임시 보관됨 · 아직 다이어리에 저장하지 않았어요’ only after the write succeeded. It is not a diary save | 저장, 자동 저장 |
| 다이어리에 저장 | 오늘의 페이지 button that puts the page in the diary | 저장하기 (old label) |
| 챕터 쓰기 | 설정 toggle on the ‘다이어리 시작일과 완성 기준’ card. Off: no start date or opening flower/leaf decoration applied; nothing is deleted | 권 기능 |
| 오늘의 페이지 그림 | 설정 toggle. Off: 오늘의 페이지 makes no new picture; the diary can still 그림 만들기 / 그림 버리기 | |
| 그림 다시 만들기 | Button on 오늘의 페이지 and 다이어리 that opens the same condition panel and redraws at once. The panel is called 그림 꾸미기 | 다시 그리기 미리보기 |
| 자유 요청 | Free text at the top of the condition panel. Its scene conditions come before the defaults | 프롬프트 |
| 기록 | One saved memory. One per date | Using 날짜 as the name of the saved item |
| 날짜 | Calendar date of a record. UI label is “날짜” | 기록 날짜, 기록날짜 |
| 다이어리 | Saved-record home: one book (each date's page shows picture and text together) plus 설정. Its name can be changed in 설정 | 내 책, 일지·그림 as separate books |
| 글 쪽 | The lined text sheet of a date's page | 일기책 |
| 그림 | The yarn/embroidery scene of a date, above the 글 쪽. One per date. Decorations over it never change the scene | 나의 그림책, 그림책, a separate 그림 book |
| 내 원문만 / AI 정리글 | The two 글 쪽 views: the user's typed text and recognized speech / the text saved from 오늘의 페이지. Both are always kept | Using a custom display label as an internal identifier |
| 꾸미기 | Screen for decorating a whole date page at once: photo, pen, highlighter, eraser | 사진 꾸미기, 사진·꾸미기 |
| 설정 | The one settings screen, opened from 다이어리 and from the 오프닝 icon | A second, separate settings screen |
| 모양 바꾸기 | 설정 card for diary cover, 대화창 배경 and 캐릭터: preview, shape chips, ‘사진 올리기’, ‘기본 이미지로’ | 테마 (그림 테마 is a different thing), 사진으로 바꾸기 as a separate card |
| 삭제 | Last 설정 card: storage notes and 모든 기록 삭제. ‘설정 저장’ sits right above it | 저장과 삭제 |
| 권 | One diary volume, from its start date until the chosen period has passed. Completed volumes are kept (보관). UI copy may also call it 챕터 (“나의 챕터를 완성해요”) | 시즌 |
| 한 권 완성 기준 | A volume's period: 15일, 30일, 2개월, 6개월, 1년, 2년 | 목표 일수 |
| 정원문 장식 | Yarn stems, leaves and flowers over the 오프닝 gate photo, one spot per recorded day of the current 권 | 꽃 점수, 보상 |

## Shared flow

오프닝 → 대화창 → 오늘의 페이지 → 다이어리(날짜별 글+그림 · 설정)
