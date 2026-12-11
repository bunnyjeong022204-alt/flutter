# 일필로 (IL FILO)

기억을 한 획으로 시작해, 하루하루의 장면을 한 올의 실로 이어 모으는 기록 앱이에요.

- **써 보기:** https://bunnyjeong022204-alt.github.io/flutter/
- **제품 기준:** [`diary_and_picture_book_prd.md`](diary_and_picture_book_prd.md) (요구사항·사용자 결정·열린 질문)
- **지금 구현된 기능:** [`docs/FEATURE_CATALOG.md`](docs/FEATURE_CATALOG.md)
- **AI 공통 지침과 문서 안내:** [`AI_GUIDE/README.md`](AI_GUIDE/README.md) (어떤 내용을 어느 문서에 적는지도 여기 있어요)

## 현재 구현 상태

| 기능 | 상태 |
|---|---|
| 오프닝(정원 대문), 대화창, 오늘의 페이지, 다이어리, 설정 | 됨 |
| AI 대화 | Render 서버의 Gemini 무료 등급. 무료 한도에 닿으면 해당 서버 프로세스에서 멈춰요. 결제 계정은 없고 Render 재시작 뒤 다시 요청할 수 있어요 |
| 음성 입력 | 기기 안에서만 인식(웹 지원 브라우저) |
| 오늘의 페이지 글·장면 | Render 서버의 Gemini 무료 등급으로 만들고, 무료 한도·오류 때는 무료 규칙으로 돌아가요 |
| AI 그림 | Render 서버를 거쳐 Cloudflare Workers AI 무료 플랜으로 만들어요. 결제 계정 없이 무료 한도 안에서만 쓰고, 한도에 닿으면 요청을 멈춰요 |
| 털실·자수 그림 | 오늘의 페이지 그림 설정이 꺼져 있거나 AI 그림 생성에 실패하면 앱이 직접 그려요 |
| 쪽 전체 PNG 다운로드 | 됨 |
| 알림, 문체 선택, 기록 전체 백업·내보내기 | 후속 단계 |

기록은 이 기기에만 암호화 없이 저장되고, 무엇이 서버로 가는지는 PRD 7장에 있어요.

> 아래는 과거 기록이며, 최신 사용자 결정이 우선합니다. 최신 기준은 PRD와 공통 용어 문서에 있습니다.

### PRD 17 미정 사항에 둔 임시 결정

- 그림: 이미지 생성 AI 대신 앱이 장면을 털실로 그림 (비용 없음, 화풍 통일) (이후 Cloudflare 무료 AI 그림으로 바뀜, 2026-12-11)
- 글: 한 화면 분량, 따뜻한 문체 하나
- 입력: 텍스트 먼저
- 책: 하나의 책에 모든 기간, 날짜당 한 페이지 (다시 저장하면 바꿀지 확인)
- 수정 이력은 보관하지 않음. 글 보기 설정은 그림책 전체에 적용

## 로컬에서 실행하기

Flutter 3.50 이상과 Python 3.10 이상이 필요해요. 서버 설정은 [`backend/README.md`](backend/README.md)를 봐요. 지금은 키 없이 실행하면 서버 기본값이 Ollama예요. 키 없이 외부 호출 없는 무료 규칙(mock) 응답을 기본으로 쓰도록 바꾸기로 했어요. (2026-12-11 사용자 결정, 구현 예정)

```powershell
flutter build web --base-href /app/
```

```powershell
python backend/app.py
```

http://127.0.0.1:8000/ 을 열면 `/app/`의 앱으로 가요.

## 확인

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
python backend/tests/smoke_test.py
```

그림 예시는 `flutter test tool/render_scenes.dart`로 `build/scenes/`에 뽑아 볼 수 있어요.

## 배포

배포는 항상 `main`에서 해요. 다른 복사본에서 배포하면 서로의 변경을 덮어써요.

### 웹 앱: GitHub Pages

주소는 https://bunnyjeong022204-alt.github.io/flutter/ 이고, `gh-pages` 브랜치의 파일이 그대로 올라가요.

1. `main`에서 빌드해요. GTM 코드는 `web/index.html`에 있어서 빌드에 함께 들어가요.

   ```powershell
   flutter build web --base-href /flutter/ --dart-define=API_BASE_URL=https://il-filo-api.onrender.com
   ```

2. `build/web`의 내용으로 `gh-pages` 브랜치를 바꿔요. `index.html`을 `404.html`로 한 부 복사하고, `.nojekyll`은 남겨요.
3. `gh-pages` 브랜치를 푸시하면 몇 분 안에 사이트에 반영돼요.

### 서버: Render

`render.yaml`의 무료 Web Service(`il-filo-api`)가 `main`의 `backend/`를 실행해요. Render 대시보드의 Environment에는 다음을 넣어요.

- `GEMINI_API_KEY`: 비밀 값. 앱이나 저장소에 넣지 않아요. Google Cloud Billing 계정은 연결하지 않아요.
- `CF_ACCOUNT_ID`, `CF_IMAGES_API_TOKEN`: AI 그림을 위한 비밀 환경변수. Cloudflare 계정은 Free 플랜으로만 사용하고, 키 값은 앱이나 저장소에 넣지 않아요. 결제 계정을 연결하지 않아요.
- `ALLOWED_ORIGINS`: 웹 앱 주소(`https://bunnyjeong022204-alt.github.io`)

Android·iOS 앱은 만들지 않아요. 웹 MVP만 범위예요. (2026-12-11 사용자 결정)

## 폴더

| 위치 | 내용 |
|---|---|
| `lib/features/` | `garden` 정원 대문, `call` 대화창, `preview` 오늘의 페이지, `decorate` 그림 조건 패널, `books` 다이어리·설정·꾸미기, `stitch` 털실·자수 그림 |
| `lib/models/`, `lib/services/` | 기록 모델, AI 연결, 저장, 음성, 효과음, 방문 통계 |
| `assets/` | 대문·다이어리 사진, 캐릭터, 아이콘, 종이 질감, 글꼴, 효과음 |
| `web/` | 웹 진입 파일(GTM 포함), 기기 안 음성 읽기 파일 |
| `backend/` | Python 서버 |
| `docs/` | 기능 카탈로그, 디자인 시스템, 조사 피드백, 참고 이미지(`docs/reference/`) |
| `tool/` | 효과음 생성 스크립트, 그림 예시 뽑기 |
