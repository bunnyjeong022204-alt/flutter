# IL FILO — 다음 AI를 위한 핸드오프

**작성 기준:** 2026-12-07 (Asia/Seoul). 지금 상태와 진행 중인 일만 적는다. 규칙은 [`AI_GUIDE/`](../AI_GUIDE/README.md), 요구사항은 [PRD](../diary_and_picture_book_prd.md), 구현 상세는 [`FEATURE_CATALOG.md`](FEATURE_CATALOG.md)를 먼저 읽는다. 이 문서보다 최신 사용자 요청이 앞선다.

## 지금 상태

- **저장소:** https://github.com/bunnyjeong022204-alt/flutter (`main`). 로컬 체크아웃은 `Desktop\클로드 코딩\night-call`의 `fix-rising-lines-layout` 브랜치이고, `git push origin HEAD:main`으로 올린다.
- **웹 앱:** GitHub Pages https://bunnyjeong022204-alt.github.io/flutter/ (`gh-pages` 브랜치). 마지막 배포는 `main` `eb50316`의 빌드다. 배포 방법은 README ‘배포’.
- **서버:** Render `il-filo-api` (https://il-filo-api.onrender.com), Gemini 무료 등급. `/api/health`는 정상이다. 최신 `main`으로 다시 배포됐는지는 Render 대시보드에서 확인해야 한다.
- **Android APK:** 빌드 방법은 README에 있다. 이 환경에는 Android SDK가 없어 빌드와 실기기 확인을 하지 않았다.

## 확인하지 못한 것

- 모바일 웹에서 키보드 위로 입력줄이 올라오는지 실제 휴대폰으로는 확인하지 않았다.
- Android 실기기의 마이크·서버 연결.

## 사용자가 정해 두었고 아직 하지 않은 일

- **방문 통계 안내:** GTM(`GTM-TXT3J8P6`)으로 화면 이동 등 이벤트를 보내고 있지만 설정 화면에 알리지 않는다. 사용자가 나중에 설정에 알리도록 바꾸기로 했다(2026-12-07). 끌 수 있게 할지는 PRD 10장 7번.
- **GA4 설정(사용자 작업):** 이벤트를 GA4 보고서에 보이게 하려면 GTM에서 변수·트리거·태그를 만들어야 한다. 방문 1번이 `page_view` 2번으로 세어지는 문제는 GA4 데이터 스트림의 ‘브라우저 기록 기반 페이지 조회’를 끄면 된다.
- **배포된 웹의 답장 읽어 주기:** GitHub Pages에는 Supertonic 모델 파일이 없고 경로도 사이트 맨 위(`/voice/`)를 봐서 동작하지 않을 것으로 보인다(코드로만 확인). 사용자가 나중에 넣기로 했다(2026-12-07).
- **정량 조사:** 진행 중이다. 결과가 나오기 전에는 수치나 결론을 결과처럼 쓰지 않는다. 정성 조사 1차 피드백과 반영 상태는 [`QUALITATIVE_RESEARCH_FEEDBACK.md`](QUALITATIVE_RESEARCH_FEEDBACK.md).

## 포트폴리오 작업(보류)

사용자의 포트폴리오(https://oak-light-66293033.figma.site, 사용자 소유, 편집 허용)에 일필로 상세 페이지와 슬라이드 PDF를 추가하는 계획이 있다. 구성은 PRD 3.1, 색·글꼴은 `DESIGN_SYSTEM.md` 8장을 따른다. 앱 화면 캡처는 사용자가 직접 준다. 영상은 나중에 정한다. 외부에 게시하기 전에는 사용자에게 확인한다.

## 작업할 때 주의

- 두 세션이 서로 다른 복사본에서 `gh-pages`를 배포하면 앞의 배포를 지운다. 항상 `main`에 먼저 합친 뒤 배포한다.
- 커밋·푸시·배포는 사용자가 요청할 때만 한다.
- 브라우저로 확인할 때는 사용자의 기록·설정을 바꾸지 않는다.
