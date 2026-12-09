"""로컬 Ollama, 승인된 Gemini 무료 등급, 로컬 규칙 제공자."""
import json
import logging
import os
import re
import socket
import threading
import urllib.error
import urllib.request
from urllib.parse import urlsplit

import decor as decor_rules
from scene_rules import fit_scene
import mock_story
from prompts import (BACKGROUNDS, CRISIS_FOOTER, CRISIS_NOTE, EXPRESSIONS, OBJECTS,
                     PAGE_PROMPT, POSES, SCENE_PROMPT, SYSTEM_PROMPT, WEATHERS,
                     is_crisis, memory_note, omitted_note)

log = logging.getLogger("nightcall")

MOCK_CLOSINGS = [
    "더 떠오르는 이야기가 있으면 천천히 말씀해 주세요. 오늘은 이 정도면 끊기를 눌러 페이지를 만들어도 좋아요.",
    "더 이야기하고 싶은 게 있나요? 없다면 끊기를 눌러 오늘의 페이지를 만들어도 괜찮아요.",
    "오늘 일을 충분히 들려주셨어요. 마음에 더 남은 이야기가 있으면 이어가고, 아니면 끊기를 눌러 페이지를 만들어도 좋아요.",
]

MOCK_FALLBACKS = [
    "천천히 더 들려주세요.",
    "네, 듣고 있어요.",
    "말씀해 주셔서 고마워요. 더 이야기하셔도 되고, 끊기를 눌러 정리해도 좋아요.",
]

class ProviderError(Exception):
    """사용자에게 보여줄 수 있는 짧은 메시지. status 는 앱에 돌려줄 HTTP 상태 코드다."""

    def __init__(self, message, status=502):
        super().__init__(message)
        self.status = status


def normalize(messages):
    """첫 메시지는 user로 시작하고, 연속된 같은 역할의 말은 합친다."""
    out = []
    for m in messages:
        if not out and m["role"] != "user":
            continue
        if out and out[-1]["role"] == m["role"]:
            out[-1] = {"role": m["role"], "content": out[-1]["content"] + "\n" + m["content"]}
        else:
            out.append({"role": m["role"], "content": m["content"]})
    return out


class Provider:
    name = "base"
    mode = "mock"

    def reply(self, messages, omitted=0, memories=None, today=None):
        """omitted: 통화가 길어 클라이언트가 처음 이야기와 최근 대화 사이에서 덜어낸 말의 수.
        memories: 앱이 브라우저의 기록에서 골라 보낸 관련 기록. today: 이 대화의 날짜(YYYY-MM-DD)."""
        system, msgs, crisis = self._prepare(messages, omitted, memories, today)
        return self._finish(self._reply(system, msgs), crisis)

    def reply_stream(self, messages, omitted=0, memories=None, today=None):
        """reply 와 같지만 답이 만들어지는 대로 조각을 낸다.

        ("delta", 조각) 을 차례로 내고, 마지막에 ("reply", 다듬은 전체 답) 을 한 번 낸다.
        조각은 미리 보여 주기용이고, 저장·읽어 주기는 마지막 답을 쓴다."""
        system, msgs, crisis = self._prepare(messages, omitted, memories, today)
        parts = []
        for piece in self._reply_stream(system, msgs):
            parts.append(piece)
            yield "delta", piece
        yield "reply", self._finish(_clean_reply("".join(parts)), crisis)

    def _prepare(self, messages, omitted, memories, today):
        msgs = normalize(messages)
        crisis = bool(msgs) and is_crisis(msgs[-1]["content"])
        # 덜어낸 말의 절반쯤은 사용자 말이다.
        turns = sum(m["role"] == "user" for m in msgs) + omitted // 2
        guidance = "" if crisis else self._conversation_guidance(turns)
        # 늘 같은 SYSTEM_PROMPT 를 맨 앞에 둬서, Ollama 가 앞부분 계산을 다시 쓰게 한다.
        system = (SYSTEM_PROMPT + (omitted_note(omitted) if omitted else "")
                  + memory_note(memories, today) + guidance)
        return system + (CRISIS_NOTE if crisis else ""), msgs, crisis

    @staticmethod
    def _finish(text, crisis):
        text = text.strip()
        if not text:
            raise ProviderError("빈 응답이 왔어요. 다시 시도해 주세요.")
        if crisis and "109" not in text:
            text = text + "\n\n" + CRISIS_FOOTER
        return text

    def _reply_stream(self, system, messages):
        """조각으로 나눠 만들 수 없는 제공자는 한 번에 낸다."""
        yield self._reply(system, messages)

    def warm_up(self):
        """대화 전에 미리 준비할 것이 있으면 한다(기본은 없음)."""

    @staticmethod
    def _conversation_guidance(user_turns):
        if user_turns >= 4:
            return ("\n[대화 후반] 핵심 사건을 들었다면 새 세부 사항을 캐묻지 말고, "
                    "사용자 말에 반응한 뒤 더 말하거나 페이지 만들기로 정리할 수 있는 선택지를 한 번 자연스럽게 주세요. "
                    "이전 턴에서 이미 안내했다면 반복하지 마세요.\n")
        if user_turns >= 3:
            return ("\n[대화 후반] 앞선 답변을 바탕으로 필요한 내용만 한 번 더 듣거나, "
                    "이미 충분하면 더 이야기하거나 페이지 만들기로 정리할 수 있다고 안내하세요. 장소·시간 질문으로 "
                    "새 질문지를 만들지 마세요.\n")
        return "\n[대화 초반] 사용자가 방금 말한 사건에 반응하고, 필요할 때만 관련 질문을 하나 하세요.\n"

    def page(self, messages):
        """끝난 통화를 일기 한 페이지와 장면으로 만든다. 위기 신호가 있었으면 도움 안내를 붙인다."""
        page = self._page(messages)
        said = "\n".join(m["content"] for m in messages if m["role"] == "user")
        page["scene"] = fit_scene(page["scene"], said)
        if any(m["role"] == "user" and is_crisis(m["content"]) for m in messages):
            page["support"] = CRISIS_FOOTER
        return page

    def _scene_with_mode(self, text, decor=None):
        return self._scene(text, decor), "mock"

    def scene(self, messages, decor=None):
        """글(사용자 메시지)을 읽고 장면만 다시 정한다. decor 는 다시 그리기 패널에서 고른 조건이다."""
        text = "\n".join(m["content"] for m in messages if m["role"] == "user")
        raw_scene, scene_mode = self._scene_with_mode(text, decor)
        scene = fit_scene(raw_scene, text)
        if decor:
            # 패널에서 사용자가 직접 고른 장소·요소가 그다음이다.
            scene = decor_rules.apply_decor(scene, decor, text)
        return {"scene": scene, "mode": scene_mode}

class MockProvider(Provider):
    name = "mock"

    def _reply(self, system, messages):
        if CRISIS_NOTE in system:
            return ("말씀해 주셔서 고맙습니다. 지금 많이 힘드신 것 같아서 마음이 쓰여요. "
                    "지금 안전한 곳에 계신가요?\n\n" + CRISIS_FOOTER)
        users = [m["content"] for m in messages if m["role"] == "user"]
        said = {m["content"] for m in messages if m["role"] == "assistant"}
        late = "[긴 통화]" in system
        # 이미 한 말은 되풀이하지 않는다.
        # 이야기가 담긴 말만 센다. 짧은 대답이나 고쳐 말한 것은 세지 않는다.
        told = sum(1 for u in users if not self._mock_short(u) and not self._mock_correction(u))
        offered = any(line in said for line in MOCK_CLOSINGS)
        for line in self._mock_lines(told, users[-1] if users else "", late, offered):
            if line not in said:
                return line
        return next((line for line in MOCK_FALLBACKS if line not in said), MOCK_FALLBACKS[-1])

    @staticmethod
    def _mock_short(text):
        text = text.strip()
        return len(text) <= 4 or bool(
            re.fullmatch(r"(네|응|어|음|그냥요?|몰라요?|글쎄요?|별로요?)[.!~]*", text))

    @staticmethod
    def _mock_correction(text):
        text = text.strip()
        return bool(re.match(r"(아니|아뇨|정정|잘못)", text) or re.search(r"아니라|말고", text))

    @classmethod
    def _mock_lines(cls, n, latest, late, offered=False):
        """임시 응답 후보. 앞에서부터 아직 하지 않은 말을 쓴다. n 은 이야기가 담긴 사용자 말의 수."""
        text = latest.strip()
        if re.search(r"(끝|그만|할 말 없|다예요|다에요|저장|마칠|끊을게)", text):
            return ["네, 들려주셔서 고마워요. 끊기를 누르면 오늘 이야기로 페이지를 만들 수 있어요.",
                    "네, 오늘은 여기까지 해요. 끊기를 누르면 페이지를 만들어 드릴게요."]
        if cls._mock_correction(text):
            return ["아, 제가 잘못 알아들었네요. 고쳐 주신 대로 이어서 들을게요. 그다음엔 어떻게 됐어요?",
                    "아, 그렇군요. 말씀하신 쪽으로 기억할게요. 그때 어떤 기분이셨어요?"]
        if cls._mock_short(text):
            return ["네, 편하게 떠오르는 대로 말씀해 주셔도 돼요.",
                    "괜찮아요. 더 떠오르는 게 있으면 그때 말씀해 주세요. 끝내고 싶으시면 끊기를 눌러도 돼요."]
        if text.endswith("?") and re.search(r"(너|당신|AI|에이아이)", text):
            return ["저는 오늘 이야기를 듣는 AI라 직접 겪은 일은 없어요. 들려주시는 이야기는 잘 듣고 있어요."]
        if (late or n >= 3) and not offered:
            return [MOCK_CLOSINGS[max(n - 3, 0) % len(MOCK_CLOSINGS)]]
        if n >= 3:
            # 끝낼 수 있다는 안내는 한 번만 한다. 그 뒤로는 듣는다.
            return ["네, 듣고 있어요. 그다음 이야기도 편하게 들려주세요.",
                    "그 이야기도 오늘의 한 장면이 되겠네요. 더 떠오르는 게 있으면 말씀해 주세요."]
        if n <= 1:
            if re.search(r"동생|형제|자매|언니|오빠|누나", text) and re.search(r"싸|다퉜|화났|화가", text):
                return ["동생분과 다투셔서 마음이 쓰이셨겠어요. 어떤 일로 시작됐는지 편한 만큼 들려주세요."]
            return ["그 일이 오늘 마음에 남으셨나 봐요. 어떤 점이 가장 기억에 남으세요?",
                    "듣고 있어요. 그 일이 있던 때를 조금 더 들려주실래요?"]
        if re.search(r"허락 없이|말도 없이|몰래|가져갔|빌려 갔", text):
            return ["허락 없이 가져가면 속상할 만해요. 돌려달라고 하셨을 때 상대는 뭐라고 했나요?"]
        if re.search(r"싸|다퉜|화났|화가", text):
            return ["서로 감정이 커졌나 보네요. 그 뒤에는 어떻게 됐어요?"]
        return ["말씀을 들으니 그 장면이 조금 그려져요. 그때 어떤 기분이 드셨어요?",
                "그 순간이 하루 중에서도 크게 남았겠어요. 그 뒤에는 어떻게 됐어요?"]

    def _page(self, messages):
        return {**mock_story.page([m["content"] for m in messages if m["role"] == "user"]), "mode": "mock"}

    def _scene(self, text, decor=None):
        return mock_story.scene(decor_rules.mock_text(text, decor) if decor else text)


# 이 컴퓨터의 Ollama. 다른 컴퓨터 주소는 받지 않는다.
OLLAMA_URL = "http://localhost:11434/api/chat"
OLLAMA_MODEL = "gemma3:4b"
OLLAMA_TIMEOUT = 180  # CPU 에서는 모델을 처음 올릴 때 오래 걸린다
_LOOPBACK = ("localhost", "127.0.0.1", "::1")

OLLAMA_DOWN = ("로컬 AI(Ollama)에 연결하지 못했어요. 이 컴퓨터에서 Ollama가 켜져 있는지 "
               "확인한 뒤 다시 보내 주세요. 쓴 글은 입력창에 그대로 있어요.")
OLLAMA_NO_MODEL = (f"로컬 AI 모델({OLLAMA_MODEL})이 없어요. 터미널에서 "
                   f"ollama pull {OLLAMA_MODEL} 를 실행한 뒤 다시 보내 주세요.")
OLLAMA_OFF = "로컬 AI(Ollama)가 꺼져 있어요. 이 컴퓨터에서 Ollama를 켠 뒤 이야기를 보내 주세요."
# 대화가 잠시 끊겨도 모델을 내리지 않는다. 다시 올리는 데 CPU 에서 수십 초가 걸린다.
KEEP_ALIVE = "30m"
OLLAMA_SLOW = "로컬 AI의 답이 너무 오래 걸려요. 잠시 뒤에 다시 보내 주세요."


def ollama_url():
    """테스트용 NIGHTCALL_OLLAMA_URL 도 이 컴퓨터(localhost) 주소일 때만 쓴다."""
    url = os.environ.get("NIGHTCALL_OLLAMA_URL", "").strip()
    if url:
        parts = urlsplit(url)
        if parts.scheme == "http" and parts.hostname in _LOOPBACK:
            return url
    return OLLAMA_URL


def _clean_reply(text):
    """작은 모델이 가끔 붙이는 마크다운 강조·목록 기호를 걷어 낸다."""
    text = text.replace("**", "").replace("__", "")
    lines = [re.sub(r"^\s*(?:[-*•#]+\s+)", "", line) for line in text.splitlines()]
    return "\n".join(lines).strip()


class OllamaProvider(MockProvider):
    """대화 답장만 로컬 Ollama 로 만든다. 글·장면은 MockProvider 의 무료 규칙을 그대로 쓴다."""
    name = "ollama"
    mode = "local"

    def __init__(self, url=None, model=OLLAMA_MODEL, timeout=OLLAMA_TIMEOUT):
        self.url = url or ollama_url()
        self.model = model
        self.timeout = timeout

    def _body(self, system, messages, stream, num_predict=300):
        return json.dumps({
            "model": self.model,
            "messages": [{"role": "system", "content": system}, *messages],
            "stream": stream,
            "keep_alive": KEEP_ALIVE,
            "options": {"temperature": 0.7, "num_predict": num_predict, "num_ctx": 4096},
        }).encode("utf-8")

    def _open(self, body, timeout=None):
        req = urllib.request.Request(self.url, data=body, method="POST",
                                     headers={"content-type": "application/json"})
        try:
            return urllib.request.urlopen(req, timeout=timeout or self.timeout)
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")
            if e.code == 404 and "not found" in detail:
                raise ProviderError(OLLAMA_NO_MODEL, status=503) from None
            raise ProviderError(OLLAMA_DOWN, status=503) from None
        except (TimeoutError, socket.timeout):
            raise ProviderError(OLLAMA_SLOW, status=504) from None
        except (urllib.error.URLError, OSError, ValueError) as e:
            if isinstance(getattr(e, "reason", None), (TimeoutError, socket.timeout)):
                raise ProviderError(OLLAMA_SLOW, status=504) from None
            raise ProviderError(OLLAMA_DOWN, status=503) from None

    def _reply(self, system, messages):
        return _clean_reply("".join(self._reply_stream(system, messages)))

    def _reply_stream(self, system, messages):
        """Ollama 의 stream 응답(한 줄에 JSON 하나)을 읽어 답 조각을 낸다."""
        got = False
        with self._open(self._body(system, messages, stream=True)) as r:
            try:
                for line in r:
                    if not line.strip():
                        continue
                    data = json.loads(line.decode("utf-8"))
                    if isinstance(data, dict) and data.get("error"):
                        raise ProviderError(OLLAMA_DOWN, status=503)
                    message = data.get("message") if isinstance(data, dict) else None
                    content = message.get("content") if isinstance(message, dict) else None
                    if not isinstance(content, str):
                        raise ProviderError(OLLAMA_DOWN, status=503)
                    got = True
                    if content:
                        yield content
            except (TimeoutError, socket.timeout):
                raise ProviderError(OLLAMA_SLOW, status=504) from None
            except (OSError, ValueError):
                raise ProviderError(OLLAMA_DOWN, status=503) from None
        if not got:
            raise ProviderError(OLLAMA_DOWN, status=503)

    def warm_up(self):
        """모델을 미리 메모리에 올리고 늘 같은 SYSTEM_PROMPT 앞부분을 계산해 둔다.
        CPU 에서 모델을 처음 올리는 데 수십 초가 걸려서, 앱을 열 때 미리 한다. 답은 버린다."""
        body = self._body(SYSTEM_PROMPT, [{"role": "user", "content": "안녕"}],
                          stream=False, num_predict=1)
        with self._open(body):
            pass

    def status(self):
        """첫 화면에서 미리 알려 줄 안내. 문제가 없으면 None."""
        tags = self.url.rsplit("/api/", 1)[0] + "/api/tags"
        try:
            with urllib.request.urlopen(tags, timeout=2) as r:
                data = json.loads(r.read().decode("utf-8"))
        except Exception:
            return OLLAMA_OFF
        names = {m.get("name") for m in data.get("models", []) if isinstance(m, dict)}
        return None if self.model in names else OLLAMA_NO_MODEL


GEMINI_MODEL = "gemini-3.5-flash-lite"
GEMINI_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/models"
GEMINI_TIMEOUT = 110
GEMINI_LIMIT_NOTICE = (
    "Gemini 무료 사용 한도에 닿아 AI 답변 요청을 멈췄어요. 결제는 시도하지 않아요. "
    "무료 한도가 다시 열리면 서버를 재시작한 뒤 이용해 주세요."
)
MAX_PAGE_TITLE = 40
MAX_PAGE_BODY = 1500
_VALID_BACKGROUNDS = set(BACKGROUNDS)
_VALID_WEATHERS = set(WEATHERS)
_VALID_OBJECTS = set(OBJECTS)
_VALID_EXPRESSIONS = set(EXPRESSIONS)
_VALID_POSES = set(POSES)


def _parse_json(raw_text):
    """모델 응답에서 JSON 객체 하나를 꺼낸다. 코드 블록 펜스가 있으면 걷어 낸다."""
    text = raw_text.strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*|\s*```$", "", text, flags=re.DOTALL).strip()
    try:
        data = json.loads(text)
    except ValueError:
        start, end = text.find("{"), text.rfind("}")
        if start == -1 or end <= start:
            raise ValueError("no json object") from None
        data = json.loads(text[start:end + 1])
    if not isinstance(data, dict):
        raise ValueError("json root is not dict")
    return data


def _normalize_scene(raw):
    """AI 가 고른 장면에서 허용된 도안·값만 남긴다. 이어서 fit_scene 이 한 번 더 검증한다."""
    desc = " ".join(str(raw.get("description") or "").split())[:120] or "오늘의 한 장면"
    bg = raw.get("background")
    weather = raw.get("weather")
    expr = raw.get("expression")
    pose = raw.get("pose")
    raw_objs = raw.get("objects") if isinstance(raw.get("objects"), list) else []
    objs = [o for o in raw_objs if isinstance(o, str) and o in _VALID_OBJECTS][:8]
    return {
        "description": desc,
        "background": bg if bg in _VALID_BACKGROUNDS else "plain",
        "weather": weather if weather in _VALID_WEATHERS else "clear",
        "objects": objs or ["person"],
        "expression": expr if expr in _VALID_EXPRESSIONS else "calm",
        "pose": pose if pose in _VALID_POSES else "stand",
    }


def _conversation_text(messages):
    return "\n".join(
        f"[{'사용자' if m['role'] == 'user' else '상대'}] {m['content']}"
        for m in messages
    )


class GeminiProvider(MockProvider):
    """Render 용 Gemini 무료 등급 답장·페이지·장면 생성. 키는 서버 환경변수에서만 읽는다.

    Google 의 429/quota 응답을 받으면 이 프로세스가 끝날 때까지 후속 Gemini 호출을 막는다.
    Render 프로젝트는 결제 계정을 연결하지 않는다는 운영 조건과 함께 과금을 차단한다.
    페이지와 장면은 한도 초과·오류 시 상위 MockProvider 의 무료 규칙으로 돌아간다.
    """
    name = "gemini-free"
    mode = "gemini-free"

    def __init__(self, api_key=None, model=GEMINI_MODEL, timeout=GEMINI_TIMEOUT):
        self.api_key = api_key if api_key is not None else os.environ.get("GEMINI_API_KEY", "").strip()
        self.model = model
        self.timeout = timeout
        self._quota_blocked = False
        self._quota_lock = threading.Lock()

    def status(self):
        if not self.api_key:
            return "Gemini API 키가 서버에 설정되지 않았어요. 앱 소유자가 Render 비밀 환경변수에 등록해야 해요."
        with self._quota_lock:
            return GEMINI_LIMIT_NOTICE if self._quota_blocked else None

    def _url(self):
        test_url = os.environ.get("NIGHTCALL_GEMINI_URL", "").strip()
        if test_url:
            parts = urlsplit(test_url)
            if parts.scheme == "http" and parts.hostname in _LOOPBACK:
                return test_url
        return f"{GEMINI_BASE_URL}/{self.model}:streamGenerateContent?alt=sse"

    def _reply(self, system, messages):
        return "".join(self._reply_stream(system, messages))

    def _reply_stream(self, system, messages):
        contents = [
            {"role": "model" if m["role"] == "assistant" else "user",
             "parts": [{"text": m["content"]}]}
            for m in messages
        ]
        yield from self._open_stream(system, contents, {"temperature": 0.7, "maxOutputTokens": 300})

    def _open_stream(self, system, contents, generation_config):
        with self._quota_lock:
            if self._quota_blocked:
                raise ProviderError(GEMINI_LIMIT_NOTICE, status=429)
        if not self.api_key:
            raise ProviderError(self.status(), status=503)

        body = {
            "systemInstruction": {"parts": [{"text": system}]},
            "contents": contents,
            "generationConfig": generation_config,
        }
        request = urllib.request.Request(
            self._url(),
            data=json.dumps(body, ensure_ascii=False).encode("utf-8"),
            method="POST",
            headers={
                "content-type": "application/json",
                "x-goog-api-key": self.api_key,
            },
        )
        try:
            response = urllib.request.urlopen(request, timeout=self.timeout)
        except urllib.error.HTTPError as e:
            try:
                error_body = json.loads(e.read().decode("utf-8", "replace"))
            except (ValueError, UnicodeError):
                error_body = {}
            status = error_body.get("error", {}).get("status")
            if e.code == 429 or status == "RESOURCE_EXHAUSTED":
                with self._quota_lock:
                    self._quota_blocked = True
                raise ProviderError(GEMINI_LIMIT_NOTICE, status=429) from None
            if e.code in (401, 403):
                raise ProviderError("Gemini API 키 또는 무료 등급 설정을 확인해 주세요.", status=503) from None
            raise ProviderError("Gemini 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.", status=502) from None
        except (TimeoutError, socket.timeout):
            raise ProviderError("Gemini 답변이 늦어지고 있어요. 잠시 뒤 다시 시도해 주세요.", status=504) from None
        except (urllib.error.URLError, OSError, ValueError):
            raise ProviderError("Gemini 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.", status=502) from None

        got = False
        try:
            with response as stream:
                for raw in stream:
                    line = raw.decode("utf-8", "replace").strip()
                    if not line.startswith("data:"):
                        continue
                    try:
                        data = json.loads(line[5:].strip())
                    except ValueError:
                        continue
                    candidates = data.get("candidates", []) if isinstance(data, dict) else []
                    if not candidates:
                        continue
                    content = candidates[0].get("content", {})
                    for part in content.get("parts", []):
                        text = part.get("text")
                        if isinstance(text, str) and text:
                            got = True
                            yield text
        except (TimeoutError, socket.timeout):
            raise ProviderError("Gemini 답변이 늦어지고 있어요. 잠시 뒤 다시 시도해 주세요.", status=504) from None
        except (OSError, ValueError):
            raise ProviderError("Gemini 응답을 읽지 못했어요. 잠시 뒤 다시 시도해 주세요.", status=502) from None
        if not got:
            raise ProviderError("Gemini가 답을 만들지 못했어요. 입력한 글은 남아 있어요.", status=502)

    def _generate_json(self, system, user_text, max_tokens):
        contents = [{"role": "user", "parts": [{"text": user_text}]}]
        raw = "".join(self._open_stream(
            system,
            contents,
            {"temperature": 0.3, "maxOutputTokens": max_tokens, "responseMimeType": "application/json"},
        ))
        return _parse_json(raw)

    def _page(self, messages):
        said = [m["content"] for m in messages if m["role"] == "user"]
        try:
            data = self._generate_json(PAGE_PROMPT, _conversation_text(messages), max_tokens=2048)
            raw_body = data.get("body")
            if not isinstance(raw_body, str) or not raw_body.strip():
                raise ValueError("empty body")
            body = raw_body.strip()[:MAX_PAGE_BODY]
            raw_title = data.get("title")
            title = " ".join(raw_title.split())[:MAX_PAGE_TITLE] if isinstance(raw_title, str) else ""
            if not title:
                title = mock_story.title(said)[:MAX_PAGE_TITLE]
            raw_scene = data.get("scene")
            if not isinstance(raw_scene, dict):
                raise ValueError("missing scene")
            return {"title": title, "body": body, "scene": _normalize_scene(raw_scene), "mode": self.mode}
        except (ProviderError, ValueError, KeyError, TypeError) as e:
            log.warning("gemini page fallback: %s", type(e).__name__)
            return super()._page(messages)

    def _scene_with_mode(self, text, decor=None):
        # 성적인 요청은 AI 에 넘기지 않고 바로 규칙(차단·안내)으로 처리한다.
        if decor and decor.get("refused"):
            return super()._scene(text, decor), "mock"
        parts = [f"[일기 내용]\n{text}"]
        if decor:
            parts.append(f"[그림 조건]\n{decor_rules.hints(decor)}")
        try:
            data = self._generate_json(SCENE_PROMPT, "\n\n".join(parts), max_tokens=512)
            raw_scene = data.get("scene") if isinstance(data.get("scene"), dict) else data
            if not isinstance(raw_scene, dict) or ("background" not in raw_scene and "objects" not in raw_scene):
                raise ValueError("missing scene")
            return _normalize_scene(raw_scene), self.mode
        except (ProviderError, ValueError, KeyError, TypeError) as e:
            log.warning("gemini scene fallback: %s", type(e).__name__)
            return super()._scene(text, decor), "mock"


def make_provider():
    """Provider 선택은 서버 환경변수만 따른다. 유료 제공자 경로는 없다."""
    provider = os.environ.get("AI_PROVIDER", "ollama").strip().lower()
    if provider == "gemini":
        return GeminiProvider()
    if provider == "mock":
        return MockProvider()
    return OllamaProvider()
