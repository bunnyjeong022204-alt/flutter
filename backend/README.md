# 백엔드 (Python)

앱의 mock 응답을 제공하는 작은 서버예요. 일필로는 백엔드와 AI 모델 사용료가 항상 0원이어야 하므로 유료 Claude/OpenAI API를 사용하지 않아요.

## 실행 방법

1. Python 3.10 이상을 준비해요.
2. 터미널에서 이 `backend` 폴더로 이동해요.
3. 필요한 패키지를 설치해요.
   ```
   pip install -r requirements.txt
   ```
4. 서버는 **mock 응답 모드**로만 동작해요. API 키나 유료 제공자를 선택하는 설정은 지원하지 않아요.
5. 서버를 켜요.
   ```
   python app.py
   ```
6. 브라우저에서 **http://127.0.0.1:8000/** 을 열어요. 정원 대문으로 시작하는 Flutter 앱(`/app/`)으로 열려요(먼저 빌드해야 해요).

## 구조

| 파일 | 역할 |
|---|---|
| `app.py` | 서버. `GET /`(앱으로 이동), `GET /app/`(Flutter 빌드), `GET /api/health`, `POST /api/chat`, `/api/page`, `/api/scene` |
| `providers.py` | 무료 mock 대화·페이지·장면 응답 |
| `prompts.py` | 대화·글·장면 프롬프트, 장면 도안 목록, 위기 신호 처리 |
| `mock_story.py` | 무료 규칙 기반 글·장면 |
| `tests/smoke_test.py` | `python tests/smoke_test.py` 로 서버를 자동 점검해요 (키 없이 실행 가능) |

## API

모든 `POST`는 `{"session_id": "...", "messages": [{"role": "user"|"assistant", "content": "..."}]}` 를 받아요. `session_id`는 그대로 돌려줘서, 앱이 지난 대화의 늦은 응답을 가려내요. 응답의 `mode`는 항상 `mock`이에요.

| 경로 | 조건 | 돌려주는 값 |
|---|---|---|
| `/api/chat` | 마지막 메시지가 `user`. 최근 30개만 사용 | `reply` |
| `/api/page` | `user` 말이 하나 이상. 최근 120개까지 사용 | `title`, `body`, `scene`, 위기 신호가 있었으면 `support` |
| `/api/scene` | 글을 `user` 메시지로 보냄 | `scene` |

`scene`은 `{"description","background","weather","objects"}` 이고, 이름은 `prompts.py`의 목록에 있는 것만 와요. 그 이름에 맞는 도안은 앱의 `lib/features/stitch/stitch_motifs.dart`에 있어요.

## 안전 장치

- 위기 신호(죽고 싶다, 자해 등)가 보이면 mock 응답을 보완하고, 자살예방상담전화 109(24시간, 무료)와 112/119 안내를 서버가 붙여요.
- 메시지당 2000자, 요청당 256KB, IP당 1분에 20회로 제한해요.
- 서버는 `127.0.0.1`(내 컴퓨터)에서만 열려요. 인터넷에 공개하려면 로그인(인증), HTTPS, 더 강한 요청 제한을 먼저 붙여야 해요.
- 제품 런타임에는 유료 AI API와 API 키 연결 코드가 없어요.

## 아직 없는 것

로그인, 서버 저장, 스트리밍 응답, 음성 입력·응답, 지난 통화 기억은 다음 단계예요.
