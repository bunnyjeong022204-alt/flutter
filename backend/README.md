# Night Call 백엔드 (Python)

채팅 화면과 AI(Claude 또는 OpenAI)를 이어 주는 작은 서버예요. API 키는 이 서버의 `.env`에만 두고, 브라우저에는 절대 보내지 않아요.

## 실행 방법

1. Python 3.10 이상을 준비해요.
2. 터미널에서 이 `backend` 폴더로 이동해요.
3. 필요한 패키지를 설치해요.
   ```
   pip install -r requirements.txt
   ```
4. `.env.example` 파일을 복사해서 `.env`로 이름을 바꾸고, 쓰는 쪽 키를 채워요.
   ```
   ANTHROPIC_API_KEY=sk-ant-...      # Claude
   # 또는
   OPENAI_API_KEY=sk-...             # OpenAI
   ```
   키가 없으면 **가짜 응답(mock) 모드**로 켜져요. 화면 아래에 "개발용 임시 응답 모드"라고 표시돼요.
5. 서버를 켜요.
   ```
   python app.py
   ```
6. 브라우저에서 **http://127.0.0.1:8000** 으로 열어요.
   `index.html`을 더블클릭해서 여는 방식(`file://`)은 서버와 주소가 달라서 막혀요. 꼭 위 주소로 여세요.

## 구조

| 파일 | 역할 |
|---|---|
| `app.py` | 서버. `GET /`(화면), `GET /api/health`, `POST /api/chat` |
| `providers.py` | Mock / Claude / OpenAI 연결. 새 AI를 붙이려면 여기에 클래스를 추가해요 |
| `prompts.py` | 시스템 프롬프트(존댓말, 한 번에 질문 하나), 위기 신호 처리 |
| `web/index.html` | 채팅 화면(미리보기). 서버가 `/`에서 내려줘요 |
| `tests/smoke_test.py` | `python tests/smoke_test.py` 로 서버를 자동 점검해요 (키 없이 실행 가능) |

`POST /api/chat` 은 `{"messages":[{"role":"user"|"assistant","content":"..."}]}` 를 받고 `{"reply":"...","mode":"live"|"mock"}` 를 돌려줘요. 마지막 메시지는 `user`여야 해요.

## 모델 바꾸기

기본값은 Claude `claude-sonnet-5-5`, OpenAI `gpt-4.1-mini` 예요. 바꾸려면 `.env`에 `NIGHTCALL_MODEL=모델이름`을 적어요. 모델 이름은 각 회사 문서에서 현재 사용 가능한 것으로 확인해 주세요.

## 안전 장치

- 위기 신호(죽고 싶다, 자해 등)가 보이면 AI에게 진지하게 답하라고 지시하고, 답에 109가 빠져 있으면 자살예방상담전화 109(24시간, 무료)와 112/119 안내를 서버가 붙여요.
- 한 번에 최대 30개 메시지, 메시지당 2000자, IP당 1분에 20회로 제한해요. 키가 새거나 요금이 폭주하는 걸 막기 위한 최소한의 제한이에요.
- 서버는 `127.0.0.1`(내 컴퓨터)에서만 열려요. 인터넷에 공개하려면 로그인(인증), HTTPS, 더 강한 요청 제한을 먼저 붙여야 해요.
- API 키 사용에는 요금이 들어요. `.env`는 `.gitignore`에 들어 있어서 GitHub에 올라가지 않아요. 키를 채팅이나 코드에 붙여 넣지 마세요.

## 아직 없는 것

대화 저장(기록·삭제), 로그인, 스트리밍 응답(글자가 하나씩 나오는 방식), A2UI 컴포넌트, 음성(VUI), RAG(지난 통화 기억)는 다음 단계예요.
