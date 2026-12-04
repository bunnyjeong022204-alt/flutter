# 백엔드 (Python)

앱의 작은 서버예요. 대화창 답장은 이 컴퓨터의 Ollama(`gemma3:4b`)로 만들고, 글·장면은 무료 규칙(mock)으로 만들어요. 일필로는 백엔드와 AI 모델 사용료가 항상 0원이어야 하므로 유료·클라우드 AI API를 사용하지 않아요.

## 실행 방법

1. Python 3.10 이상을 준비해요.
2. 터미널에서 이 `backend` 폴더로 이동해요.
3. 필요한 패키지를 설치해요.
   ```
   pip install -r requirements.txt
   ```
4. [Ollama](https://ollama.com)를 설치하고 `ollama pull gemma3:4b`로 모델을 받아 둬요. 서버는 `http://localhost:11434/api/chat`만 써요(테스트용 `NIGHTCALL_OLLAMA_URL`도 이 컴퓨터 주소만 받아요). Ollama가 꺼져 있으면 대화창에 안내가 나오고, 글·장면 만들기는 그대로 돼요. API 키나 유료 제공자를 선택하는 설정은 지원하지 않아요.
5. 서버를 켜요.
   ```
   python app.py
   ```
6. 브라우저에서 **http://127.0.0.1:8000/** 을 열어요. 정원 대문으로 시작하는 Flutter 앱(`/app/`)으로 열려요(먼저 빌드해야 해요).

## 구조

| 파일 | 역할 |
|---|---|
| `app.py` | 서버. `GET /`(앱으로 이동), `GET /app/`(Flutter 빌드), `GET /api/health`, `POST /api/chat`, `/api/page`, `/api/scene` |
| `providers.py` | 대화 답장은 로컬 Ollama(`OllamaProvider`), 페이지·장면은 무료 규칙(`MockProvider`) |
| `prompts.py` | 대화·글·장면 프롬프트, 장면 도안 목록, 위기 신호 처리 |
| `mock_story.py` | 무료 규칙 기반 글·장면 |
| `tests/smoke_test.py` | `python tests/smoke_test.py` 로 서버를 자동 점검해요 (키·실제 모델 없이 가짜 Ollama로 실행) |

## API

모든 `POST`는 `{"session_id": "...", "messages": [{"role": "user"|"assistant", "content": "..."}]}` 를 받아요. `session_id`는 그대로 돌려줘서, 앱이 지난 대화의 늦은 응답을 가려내요. `/api/chat`은 선택으로 `memories`(앱이 브라우저 기록에서 고른 관련 기록, 최대 3개 `{date, title, text}`)와 `today`(`YYYY-MM-DD`)를 받아요. 응답의 `mode`는 대화가 `local`, 페이지·장면이 `mock`이에요. `GET /api/health`는 Ollama를 쓸 수 없을 때 `notice`에 안내 문장을 담아요.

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

로그인, 서버 저장, 스트리밍 응답, 로컬 음성 인식·출력, 날짜 기반 지난 일 묻기는 다음 단계예요. 지금의 지난 기록 찾기는 앱(브라우저)에서 낱말 비교로 해요.

## 기기 안 음성 답변 파일 (Supertonic 3)

대화창의 읽어 주기는 Supertonic 3 을 브라우저 안에서 돌린다. 모델과 onnxruntime-web 파일은 한 번 받아 둔다(약 470MB, git 에 올리지 않음).

```
python backend/fetch_voice_assets.py
```

- 받는 곳: Hugging Face `supertone-oss-archive/supertonic-3`(고정 리비전, OpenRAIL), npm `onnxruntime-web` 1.31.1(MIT).
- 둔 곳: `backend/voice_assets/`. 앱 서버가 `/voice/` 에서 이 컴퓨터의 브라우저에만 내려준다. 파일이 없으면 `/voice/` 는 404 이고 읽어 주기만 꺼진다.
- 받은 뒤에는 서버를 다시 켤 필요가 없다. 글·대화·음성은 이 스크립트로 어디에도 보내지 않는다.
