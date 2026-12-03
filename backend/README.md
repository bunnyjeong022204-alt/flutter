# 백엔드 (Python)

앱과 AI(Claude 또는 OpenAI)를 이어 주는 작은 서버예요. API 키는 이 서버의 `.env`에만 두고, 앱에는 보내지 않아요.

## 실행 방법

1. Python 3.10 이상을 준비해요.
2. 터미널에서 이 `backend` 폴더로 이동해요.
3. 필요한 패키지를 설치해요.
   ```
   pip install -r requirements.txt
   ```
4. 비용 0원 원칙 때문에 서버는 기본으로 **임시 응답(mock) 모드**로 켜지고, 화면에도 임시라고 표시돼요. `.env`에 Claude·OpenAI 키가 있어도 쓰지 않아요.
   유료 API를 쓰려면 사용자가 비용을 직접 허락한 뒤 `.env`에 아래처럼 적어요. 요금이 나올 수 있어요.
   ```
   NIGHTCALL_ALLOW_PAID=1
   ANTHROPIC_API_KEY=sk-ant-...      # Claude
   # 또는
   OPENAI_API_KEY=sk-...             # OpenAI
   ```
5. 서버를 켜요.
   ```
   python app.py
   ```
6. 브라우저에서 **http://127.0.0.1:8000/** 을 열어요. 정원 대문으로 시작하는 Flutter 앱(`/app/`)으로 열려요(먼저 빌드해야 해요).

## 구조

| 파일 | 역할 |
|---|---|
| `app.py` | 서버. `GET /`(앱으로 이동), `GET /app/`(Flutter 빌드), `GET /api/health`, `POST /api/chat`, `/api/page`, `/api/scene` |
| `providers.py` | Mock / Claude / OpenAI 연결과 결과 형식 확인. 새 AI를 붙이려면 여기에 클래스를 추가해요 |
| `prompts.py` | 대화·글·장면 프롬프트, 장면 도안 목록, 위기 신호 처리 |
| `mock_story.py` | 키가 없을 때의 임시 글·장면 |
| `tests/smoke_test.py` | `python tests/smoke_test.py` 로 서버를 자동 점검해요 (키 없이 실행 가능) |

## API

모든 `POST`는 `{"session_id": "...", "messages": [{"role": "user"|"assistant", "content": "..."}]}` 를 받아요. `session_id`는 그대로 돌려줘서, 앱이 지난 대화의 늦은 응답을 가려내요. 응답에는 `mode`(`live`|`mock`)가 함께 와요.

| 경로 | 조건 | 돌려주는 값 |
|---|---|---|
| `/api/chat` | 마지막 메시지가 `user`. 최근 30개만 사용 | `reply` |
| `/api/page` | `user` 말이 하나 이상. 최근 120개까지 사용 | `title`, `body`, `scene`, 위기 신호가 있었으면 `support` |
| `/api/scene` | 글을 `user` 메시지로 보냄 | `scene` |

`scene`은 `{"description","background","weather","objects"}` 이고, 이름은 `prompts.py`의 목록에 있는 것만 와요. 그 이름에 맞는 도안은 앱의 `lib/features/stitch/stitch_motifs.dart`에 있어요.

## 모델 바꾸기

기본값은 Claude `claude-sonnet-5-5`, OpenAI `gpt-4.1-mini` 예요. 바꾸려면 `.env`에 `NIGHTCALL_MODEL=모델이름`을 적어요. 모델 이름은 각 회사 문서에서 현재 사용 가능한 것으로 확인해 주세요.

## 안전 장치

- 위기 신호(죽고 싶다, 자해 등)가 보이면 AI에게 진지하게 답하라고 지시하고, 답에 109가 빠져 있으면 자살예방상담전화 109(24시간, 무료)와 112/119 안내를 서버가 붙여요.
- 메시지당 2000자, 요청당 256KB, IP당 1분에 20회로 제한해요. 키가 새거나 요금이 폭주하는 걸 막기 위한 최소한의 제한이에요.
- 서버는 `127.0.0.1`(내 컴퓨터)에서만 열려요. 인터넷에 공개하려면 로그인(인증), HTTPS, 더 강한 요청 제한을 먼저 붙여야 해요.
- API 키 사용에는 요금이 들어요. `.env`는 GitHub에 올라가지 않아요. 키를 채팅이나 코드에 붙여 넣지 마세요.

## 아직 없는 것

로그인, 서버 저장, 스트리밍 응답, 음성 입력·응답, 지난 통화 기억은 다음 단계예요.
