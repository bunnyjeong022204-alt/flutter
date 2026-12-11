"""오늘의 페이지 그림(AI 그림)을 Cloudflare Workers AI 무료 플랜으로 만드는 중계(2026-12-11 사용자 결정).

- 키는 서버 환경변수에서만 읽는다(CF_ACCOUNT_ID, CF_IMAGES_API_TOKEN). 채팅용 GEMINI_API_KEY 와 따로다.
- 0원 원칙: Cloudflare 무료 플랜은 하루 10,000 Neurons 를 넘으면 요청이 오류로 멈춘다(공식 요금 문서).
  여기서도 하루 사용량을 넉넉히 어림해 세고 무료 한도보다 먼저 멈춘다. 다른 모델로 바꾸거나 다시 시도하지 않는다.
- 사진은 받지도 보내지도 않는다. 보내는 것은 기록 제목·글 앞부분과 장면 낱말로 만든 설명 문장뿐이다.
- 키·요청 원문·응답 그림은 로그에 남기지 않는다.
"""
import base64
import datetime
import json
import logging
import os
import socket
import threading
import urllib.error
import urllib.request

log = logging.getLogger("nightcall.picture")

MODEL = "@cf/black-forest-labs/flux-1-schnell"
STEPS = 4
# 공식 요금: 512×512 한 칸 4.80, 한 단계 9.60 Neurons. 크기 설정이 없어 1024×1024(4칸)로 어림하고 올려 센다.
NEURONS_PER_IMAGE = 60
FREE_DAILY_NEURONS = 10000
DEFAULT_BUDGET = 9000
TIMEOUT = 60
MAX_PROMPT = 2048
MAX_IMAGE_BYTES = 4 * 1024 * 1024
API = "https://api.cloudflare.com/client/v4/accounts/{account}/ai/run/" + MODEL


class PictureError(Exception):
    """사용자에게 그대로 보여 줄 짧은 안내와, 앱이 상태를 가를 code."""

    def __init__(self, code, message, status):
        super().__init__(message)
        self.code = code
        self.status = status


NOT_CONFIGURED = PictureError("not_configured", "그림 서버가 아직 준비되지 않았어요. 털실 그림으로 보여 드려요.", 503)
LIMIT = PictureError("limit", "오늘 쓸 수 있는 무료 그림 한도에 닿았어요. 내일(오전 9시 이후) 다시 만들 수 있어요.", 429)
TIMEOUT_ERROR = PictureError("timeout", "그림을 만드는 데 너무 오래 걸려 멈췄어요. 잠시 뒤 다시 해 주세요.", 504)
BAD = PictureError("bad_response", "그림 서버의 응답을 읽지 못했어요. 잠시 뒤 다시 해 주세요.", 502)
UNAVAILABLE = PictureError("unavailable", "그림 서버를 지금 쓸 수 없어요. 잠시 뒤 다시 해 주세요.", 502)


def _budget():
    try:
        value = int(os.environ.get("IMAGE_DAILY_NEURON_BUDGET", DEFAULT_BUDGET))
    except ValueError:
        value = DEFAULT_BUDGET
    # 어떤 값을 넣어도 무료 한도를 넘겨 세지 않는다.
    return max(0, min(value, FREE_DAILY_NEURONS - 500))


def _today():
    return datetime.datetime.now(datetime.timezone.utc).date()


class Relay:
    """하루(UTC) 사용량을 세고 Cloudflare 에 그림 한 장을 요청한다.

    mock: 로컬 확인용. 실제 요청 없이 저장소의 견본 그림이나 지정한 오류를 돌려준다.
    """

    def __init__(self, account=None, token=None, mock=None, opener=None, budget=None):
        self.account = (account if account is not None else os.environ.get("CF_ACCOUNT_ID", "")).strip()
        self.token = (token if token is not None else os.environ.get("CF_IMAGES_API_TOKEN", "")).strip()
        self.mock = mock if mock is not None else os.environ.get("IMAGE_PROVIDER", "").strip() == "mock"
        self.mock_result = os.environ.get("IMAGE_MOCK_RESULT", "ok").strip()
        self.budget = _budget() if budget is None else budget
        self._open = opener or urllib.request.urlopen
        self._lock = threading.Lock()
        self._day = None
        self._used = 0
        self._blocked_day = None

    @property
    def ready(self):
        return self.mock or bool(self.account and self.token)

    def _reserve(self):
        """한 장 몫을 먼저 센다. 무료 한도 안이라고 확실할 때만 True."""
        with self._lock:
            today = _today()
            if self._day != today:
                self._day, self._used = today, 0
            if self._blocked_day == today:
                return False
            if self._used + NEURONS_PER_IMAGE > self.budget:
                return False
            self._used += NEURONS_PER_IMAGE
            return True

    def _block_today(self):
        with self._lock:
            self._blocked_day = _today()

    def generate(self, prompt):
        """JPEG(또는 PNG) 바이트를 돌려준다. 실패하면 PictureError."""
        if not self.ready:
            raise NOT_CONFIGURED
        if not self._reserve():
            raise LIMIT
        if self.mock:
            return self._mock()
        body = json.dumps({"prompt": prompt[:MAX_PROMPT], "steps": STEPS}).encode("utf-8")
        request = urllib.request.Request(
            API.format(account=self.account), data=body, method="POST",
            headers={"Authorization": f"Bearer {self.token}", "Content-Type": "application/json"})
        try:
            with self._open(request, timeout=TIMEOUT) as response:
                raw = response.read(MAX_IMAGE_BYTES * 2)
        except urllib.error.HTTPError as e:
            raise self._http_error(e) from None
        except (TimeoutError, socket.timeout):
            raise TIMEOUT_ERROR from None
        except (urllib.error.URLError, OSError) as e:
            if isinstance(getattr(e, "reason", None), (TimeoutError, socket.timeout)):
                raise TIMEOUT_ERROR from None
            log.warning("picture upstream unreachable: %s", type(e).__name__)
            raise UNAVAILABLE from None
        return self._decode(raw)

    def _http_error(self, e):
        detail = ""
        try:
            detail = e.read(4096).decode("utf-8", "replace").lower()
        except Exception:
            pass
        # 상태 코드와 오류 번호만 남긴다(요청 원문·키는 남기지 않는다).
        log.warning("picture upstream error status=%s", e.code)
        if e.code == 429 or any(w in detail for w in ("neuron", "limit", "allocation", "quota")):
            # 무료 한도에 닿았으면 오늘은 더 보내지 않는다. 다시 시도하지 않는다.
            self._block_today()
            return LIMIT
        if e.code in (401, 403):
            return NOT_CONFIGURED
        if e.code in (408, 504):
            return TIMEOUT_ERROR
        return UNAVAILABLE

    @staticmethod
    def _decode(raw):
        try:
            data = json.loads(raw)
        except ValueError:
            raise BAD from None
        if not isinstance(data, dict) or data.get("success") is False:
            raise BAD
        result = data.get("result")
        image = result.get("image") if isinstance(result, dict) else None
        if not isinstance(image, str) or not image:
            raise BAD
        try:
            png_or_jpeg = base64.b64decode(image, validate=True)
        except ValueError:
            raise BAD from None
        return check_image(png_or_jpeg)

    def _mock(self):
        result = self.mock_result
        if result == "limit":
            raise LIMIT
        if result == "timeout":
            raise TIMEOUT_ERROR
        if result == "bad":
            raise BAD
        if result == "fail":
            raise UNAVAILABLE
        if result == "missing":
            raise NOT_CONFIGURED
        if result == "slow":
            # 기다리기·그만두기 확인용.
            import time
            time.sleep(30)
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "mock_picture.jpg")
        with open(path, "rb") as f:
            return check_image(f.read())


def check_image(data):
    """JPEG·PNG 인지, 크기가 알맞은지 본다."""
    if not data or len(data) > MAX_IMAGE_BYTES:
        raise BAD
    if not (data.startswith(b"\xff\xd8\xff") or data.startswith(b"\x89PNG\r\n\x1a\n")):
        raise BAD
    return data


def build_prompt(title, body, scene):
    """그림 설명 문장. 글은 앞부분만 쓰고, 사람 이름 같은 세부를 일부러 더하지 않는다."""
    parts = ["A gentle hand-drawn picture-book illustration in soft warm colors, cozy and calm.",
             "No text, no letters, no words, no signature."]
    if scene:
        bits = [scene.get("background"), scene.get("weather")]
        objects = ", ".join(scene.get("objects") or [])
        line = ", ".join(b for b in bits if b)
        if line:
            parts.append(f"Setting: {line}.")
        if objects:
            parts.append(f"Things in the picture: {objects}.")
    snippet = " ".join(body.split())[:400]
    parts.append(f"It illustrates a diary page titled \"{' '.join(title.split())[:80]}\": {snippet}")
    return " ".join(parts)[:MAX_PROMPT]
