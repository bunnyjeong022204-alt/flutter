# 백엔드

FastAPI/Starlette 서버가 대화 답장과 오늘의 페이지 글·장면을 만들어요. 로컬 개발은 Ollama, Render 배포는 Gemini 무료 등급으로 답하고, 페이지 글과 장면은 무료 규칙(`mock_story.py`, `scene_rules.py`, `wish_rules.py`, `decor.py`)으로 만들어요. 비용·개인정보 규칙은 PRD 6·7장, 배포 순서는 루트 [`README.md`](../README.md)의 ‘배포’에 있어요.

## 로컬 실행

1. `pip install -r backend/requirements.txt`
2. 기본은 로컬 Ollama `gemma3:4b`예요. `backend/.env.example`을 참고해 `backend/.env`를 만들어요(Git에 올리지 않아요).
3. `python backend/app.py`를 실행하고 http://127.0.0.1:8000/ 을 열어요. `build/web`이 있으면 `/app/`에서 함께 내려줘요.
4. 기기 안 음성 읽기(Supertonic 3) 파일은 `python backend/fetch_voice_assets.py`로 받아 `backend/voice_assets/`에 둬요.

Ollama 주소는 테스트 환경 외에는 localhost만 허용해요.

## Render

`render.yaml`이 무료 Web Service를 만들어요. Gemini는 `providers.py`에 고정한 무료 등급 모델만 쓰고, upstream이 429를 주면 그 프로세스는 이후 Gemini 요청을 막아요. 재시작 뒤에도 한도가 그대로면 다시 429를 받고 다시 막아요. 무료 서버는 잠들 수 있어 첫 요청이 약 1분 걸리고, 파일 시스템은 영구 저장소가 아니에요.

## 환경변수

| 변수 | 용도 |
|---|---|
| `AI_PROVIDER` | 로컬 `ollama`(기본), `mock`, Render `gemini` |
| `GEMINI_API_KEY` | 서버에만 두는 Gemini 비밀 키(Render 대시보드) |
| `HOST`, `PORT` | 로컬 기본 `127.0.0.1:8000`; Render는 `0.0.0.0`과 Render 포트 |
| `ALLOWED_ORIGINS` | 웹에서 부를 수 있는 출처(쉼표 구분). GitHub Pages 주소를 넣어요. Android 네이티브 호출은 CORS 대상이 아니에요 |
| `RATE_LIMIT_REQUESTS`, `RATE_LIMIT_WINDOW_SECONDS` | IP별 POST 요청 제한(기본 20회/60초) |
| `TRUST_PROXY_HEADERS` | 프록시가 전달한 원래 클라이언트 IP를 믿을지(로컬 `app.py` 실행용). Render는 `render.yaml`의 uvicorn 옵션으로 처리해요 |
| `CF_ACCOUNT_ID` | AI 그림용 Cloudflare 계정 ID(Render 비밀 환경변수). 채팅 키와 따로예요 |
| `CF_IMAGES_API_TOKEN` | AI 그림용 Cloudflare API 토큰(Render 비밀 환경변수). 권한은 Workers AI 읽기·편집만 |
| `IMAGE_DAILY_NEURON_BUDGET` | (선택) 하루(UTC) 그림 사용량 상한. 기본 9000, 9500을 넘겨 적어도 9500으로 막아요(무료 10,000 Neurons보다 먼저 멈춤) |
| `IMAGE_RATE_LIMIT_REQUESTS` | (선택) IP별 그림 요청 제한(기본 3회/60초) |
| `IMAGE_PROVIDER`, `IMAGE_MOCK_RESULT` | 로컬 확인 전용. `IMAGE_PROVIDER=mock`이면 Cloudflare에 요청하지 않고 `mock_picture.jpg`를 돌려줘요. `IMAGE_MOCK_RESULT`=`ok`·`slow`(30초 뒤 성공)·`limit`·`timeout`·`bad`·`fail`·`missing`으로 기다림과 실패를 흉내 내요. Render에는 넣지 마세요 |

### AI 그림(`POST /api/picture`) 설정 — Render

0원 원칙: Cloudflare 계정은 **Free 플랜**으로만 두세요. Workers Paid(월 $5~)로 바꾸면 무료 한도를 넘은 사용량이 청구돼요. Free 플랜은 하루 10,000 Neurons를 넘으면 요청이 오류로 멈춰요(00:00 UTC 초기화).

1. Cloudflare 무료 계정의 대시보드에서 계정 ID를 확인해요.
2. 'API 토큰'에서 Workers AI 읽기·편집 권한만 있는 토큰을 직접 만들어요.
3. Render 대시보드 → 이 Web Service → Environment에서 `CF_ACCOUNT_ID`, `CF_IMAGES_API_TOKEN`을 비밀 값으로 추가하고 다시 배포해요.

키가 없으면 `/api/picture`는 `not_configured`(503)로 답하고 앱은 털실 그림을 보여 줘요. 서버는 키·요청 글을 로그에 남기지 않고, 시간 초과(60초)·응답 형식(JPEG/PNG, 4MB 이하)을 확인해요. 실패하면 다시 시도하지 않고 다른 모델로 바꾸지 않아요. 모델은 `@cf/black-forest-labs/flux-1-schnell`(4단계)로 고정이고 크기 설정이 없어, 앱이 받은 그림을 긴 변 512px로 줄여 저장해요.

## 확인

```powershell
python backend/tests/smoke_test.py
```

가짜 Ollama와 가짜 Gemini 서버를 로컬에서만 띄워요. 실제 API 키나 유료 호출을 쓰지 않아요.

```powershell
python backend/tests/picture_test.py
```

AI 그림 중계를 가짜 응답과 `IMAGE_PROVIDER=mock` 서버로만 확인해요. Cloudflare에 요청하지 않아요.
