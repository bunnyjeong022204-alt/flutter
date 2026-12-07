# 백엔드: 로컬 개발과 Render 배포

FastAPI/Starlette 서버가 대화 응답과 페이지·장면 생성을 제공해요. 로컬 기본은 Ollama, 온라인 Render 배포는 사용자 승인에 따라 Gemini API 무료 등급을 사용해요. 페이지 글과 장면은 무료 규칙으로 만들어요.

## 로컬 실행

1. Python 3.10 이상에서 `pip install -r backend/requirements.txt`를 설치해요.
2. 기본값은 로컬 Ollama `gemma3:4b`예요. `backend/.env.example`을 참고해 서버 환경값을 설정해요.
3. `python backend/app.py`를 실행하고 `http://127.0.0.1:8000/`을 열어요.

Ollama 주소는 테스트 환경 외에는 localhost만 허용해요. `backend/.env`는 Git에 올리지 않아요.

## Render 무료 서비스

저장소 루트의 `render.yaml`이 Free Web Service를 만들어요. 배포 환경변수는 `AI_PROVIDER=gemini`, `HOST=0.0.0.0`, `PORT`(Render 제공), 요청 제한 값으로 설정돼요. Render 대시보드의 Environment에 `GEMINI_API_KEY`를 비밀 값으로 등록해야 해요. API 키를 Flutter 앱이나 저장소에 넣지 마세요.

Gemini는 고정된 무료 등급 모델만 사용해요. Google Cloud Billing 계정을 프로젝트에 연결하지 않고, 무료 한도에 도달해 upstream이 429를 반환하면 해당 서버 프로세스가 이후 Gemini 요청을 차단해요. 배포 재시작 후에도 한도가 회복되지 않았다면 Google이 다시 429를 보내고 서버가 다시 차단해요. 유료 모델로 전환하거나 결제 API를 호출하는 경로는 없어요.

Render 무료 Web Service는 유휴 상태에서 잠들 수 있어요. 다시 깨어나는 첫 요청은 약 1분 걸릴 수 있고 파일 시스템은 영구 저장소가 아니에요. 사용자 기록은 앱 서버에 저장하지 않아요. 대화 글과 선택된 관련 기록만 답변 생성 중 서버와 Gemini에 전달돼요. 사진과 녹음 소리는 보내지 않아요. Gemini 무료 등급 입력은 Google 제품 개선에 사용될 수 있어요.

## Android

Render HTTPS 주소를 `API_BASE_URL` 빌드 define으로 전달해요.

```powershell
C:\Users\HK\flutter\bin\flutter.bat build apk --dart-define=API_BASE_URL=https://YOUR-SERVICE.onrender.com
```

개발용 Android emulator는 주소를 따로 주지 않으면 `http://10.0.2.2:8000`을 사용해요. 릴리스 APK는 주소를 지정하지 않으면 연결되지 않도록 해 두었어요. Android 음성 입력은 API 31 이상에서 on-device recognizer가 제공될 때만 가능해요. 기기에서 한국어 음성 모델을 사용할 수 없다면 글 입력으로 돌아가요. iOS는 Mac/Xcode 환경이 없어 이번 범위에서 제외해요.

## API와 환경변수

| 변수 | 용도 |
|---|---|
| `AI_PROVIDER` | 로컬 `ollama`(기본), `mock`, Render 배포 `gemini` |
| `GEMINI_API_KEY` | 서버에만 저장하는 Gemini 비밀 키 |
| `HOST`, `PORT` | 서버 bind 주소/포트. 로컬 기본 `127.0.0.1:8000`; Render는 `0.0.0.0`와 Render 포트 |
| `ALLOWED_ORIGINS` | 브라우저 웹 호출에 허용할 쉼표 구분 출처. Android 네이티브 호출은 CORS 대상이 아니에요 |
| `RATE_LIMIT_REQUESTS`, `RATE_LIMIT_WINDOW_SECONDS` | IP별 POST 요청 제한(기본 20회/60초) |
| `TRUST_PROXY_HEADERS` | 역방향 프록시의 원래 클라이언트 IP 전달을 신뢰하는 로컬 app.py 실행 설정 |

Render 배포는 HTTPS 종료 후 uvicorn proxy headers를 신뢰하도록 `render.yaml`의 명령으로 실행돼요.

## 확인

```powershell
python backend/tests/smoke_test.py
```

스모크 테스트는 가짜 Ollama와 가짜 Gemini 서버를 로컬에서만 실행하고 실제 API 키나 유료 호출을 하지 않아요.
