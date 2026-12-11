"""AI 그림 중계 점검. 실행: python tests/picture_test.py
실제 Cloudflare 에는 요청하지 않는다. 가짜 응답(opener)과 IMAGE_PROVIDER=mock 서버로만 확인한다."""
import base64, io, json, os, sys, urllib.error
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import image_relay
from image_relay import NEURONS_PER_IMAGE, PictureError, Relay, build_prompt


def check(name, cond):
    print(("PASS " if cond else "FAIL ") + name)
    if not cond:
        check.failed = True
check.failed = False

JPEG = (ROOT / "mock_picture.jpg").read_bytes()


class FakeResponse(io.BytesIO):
    def __enter__(self):
        return self

    def __exit__(self, *a):
        self.close()


class Opener:
    """요청을 밖으로 보내지 않고 정해 둔 답을 준다. 받은 요청을 기록한다."""

    def __init__(self, answer):
        self.answer = answer
        self.calls = []

    def __call__(self, request, timeout=None):
        self.calls.append(request)
        answer = self.answer
        if isinstance(answer, Exception):
            raise answer
        return FakeResponse(answer)


def ok_body(data=JPEG):
    return json.dumps({"success": True, "result": {"image": base64.b64encode(data).decode()}}).encode()


def http_error(code, text=b"{}"):
    return urllib.error.HTTPError("https://example.invalid", code, "err", {}, io.BytesIO(text))


def expect(relay, code):
    try:
        relay.generate("p")
    except PictureError as e:
        return e.code == code
    return False


# 키가 없으면 밖으로 보내지 않는다.
op = Opener(ok_body())
r = Relay(account="", token="", mock=False, opener=op)
check("no key: not configured, no upstream call", expect(r, "not_configured") and not op.calls)

# 정상: 이미지 바이트, 인증 머리말, 고정 모델.
op = Opener(ok_body())
r = Relay(account="acct", token="secret-token", mock=False, opener=op)
data = r.generate("a cat")
req = op.calls[0]
check("ok: returns image bytes", data == JPEG)
check("ok: fixed free model and bearer token", req.full_url.endswith("/ai/run/@cf/black-forest-labs/flux-1-schnell")
      and req.get_header("Authorization") == "Bearer secret-token")
check("ok: only prompt and steps are sent", set(json.loads(req.data)) == {"prompt", "steps"})

# 하루 예산: 무료 한도보다 먼저 멈춘다.
op = Opener(ok_body())
r = Relay(account="a", token="t", mock=False, opener=op, budget=NEURONS_PER_IMAGE * 2)
r.generate("1"); r.generate("2")
check("budget: third image stops before upstream", expect(r, "limit") and len(op.calls) == 2)
check("budget env is capped below free allocation", Relay(budget=None).budget <= image_relay.FREE_DAILY_NEURONS - 500)
os.environ["IMAGE_DAILY_NEURON_BUDGET"] = "999999"
check("huge budget env still capped", Relay().budget <= image_relay.FREE_DAILY_NEURONS - 500)
del os.environ["IMAGE_DAILY_NEURON_BUDGET"]

# 무료 한도(429)에 닿으면 오늘은 더 보내지 않는다. 다시 시도하지 않는다.
op = Opener(http_error(429, b'{"errors":[{"message":"you have used up your daily free allocation of 10,000 neurons"}]}'))
r = Relay(account="a", token="t", mock=False, opener=op)
first = expect(r, "limit")
op.answer = ok_body()
check("limit: 429 maps to limit and blocks the rest of the day", first and expect(r, "limit") and len(op.calls) == 1)

op = Opener(http_error(401))
check("auth error maps to not configured", expect(Relay(account="a", token="t", mock=False, opener=op), "not_configured"))
op = Opener(TimeoutError())
check("timeout maps to timeout", expect(Relay(account="a", token="t", mock=False, opener=op), "timeout"))
op = Opener(urllib.error.URLError(OSError("down")))
check("unreachable maps to unavailable", expect(Relay(account="a", token="t", mock=False, opener=op), "unavailable"))
op = Opener(http_error(500))
check("server error maps to unavailable", expect(Relay(account="a", token="t", mock=False, opener=op), "unavailable"))
for name, body in [("not json", b"<html>"), ("success false", b'{"success":false}'),
                   ("no image", b'{"success":true,"result":{}}'),
                   ("not an image", ok_body(b"hello world")), ("bad base64", b'{"success":true,"result":{"image":"@@@"}}')]:
    op = Opener(body)
    check(f"bad response ({name}) maps to bad_response",
          expect(Relay(account="a", token="t", mock=False, opener=op), "bad_response"))

# 그림 설명 문장: 글 앞부분만, 길이 제한.
prompt = build_prompt("바다에 간 날", "오늘 " + "바다 " * 1000, {"background": "beach", "weather": "sunny",
                                                               "objects": ["shell"]})
check("prompt is capped and uses only text", len(prompt) <= image_relay.MAX_PROMPT and "beach" in prompt
      and "shell" in prompt and "No text" in prompt)

# 서버: 키 없이, 또는 IMAGE_PROVIDER=mock 으로만 띄운다(실제 요청 없음).
import subprocess, time, urllib.request  # noqa: E402

PAYLOAD = {"session_id": "s1", "diary_id": "diary_default", "date": "2026-12-11", "title": "바다",
           "body": "바다에 갔어요", "scene": {"background": "beach", "weather": "sunny", "objects": ["shell"]}}


def call(port, path, payload=None):
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(f"http://127.0.0.1:{port}{path}", data=data,
                                 headers={"content-type": "application/json"}, method="POST" if data else "GET")
    try:
        with urllib.request.urlopen(req, timeout=10) as res:
            return res.status, json.loads(res.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())


def serve(port, env):
    e = {k: v for k, v in os.environ.items() if not k.startswith(("CF_", "IMAGE_", "NIGHTCALL_"))}
    e.update({"AI_PROVIDER": "mock", "NIGHTCALL_WARMUP": "0", "PORT": str(port)}, **env)
    proc = subprocess.Popen([sys.executable, "app.py"], cwd=ROOT, env=e,
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(50):
        try:
            call(port, "/api/health")
            return proc
        except Exception:
            time.sleep(0.2)
    proc.terminate()
    raise SystemExit("server did not start")


p = serve(18301, {})
try:
    st, j = call(18301, "/api/health")
    check("server without key: health says picture not ready", st == 200 and j.get("picture") is False)
    st, j = call(18301, "/api/picture", PAYLOAD)
    check("server without key: 503 not_configured", st == 503 and j.get("code") == "not_configured")
finally:
    p.terminate()

p = serve(18302, {"IMAGE_PROVIDER": "mock", "IMAGE_RATE_LIMIT_REQUESTS": "2"})
try:
    st, j = call(18302, "/api/picture", PAYLOAD)
    check("mock server: returns base64 JPEG and echoes ids",
          st == 200 and base64.b64decode(j["image"]).startswith(b"\xff\xd8\xff") and j["mime"] == "image/jpeg"
          and j["session_id"] == "s1" and j["diary_id"] == "diary_default" and j["date"] == "2026-12-11")
    st, j = call(18302, "/api/picture", {**PAYLOAD, "photo": "x", "body": ""})
    check("empty text is refused", st == 400 and j.get("code") == "bad_request")
    st, j = call(18302, "/api/picture", PAYLOAD)
    check("picture rate limit per IP", st == 429 and j.get("code") == "busy")
finally:
    p.terminate()

for result, status, code in [("limit", 429, "limit"), ("timeout", 504, "timeout"), ("bad", 502, "bad_response"),
                             ("fail", 502, "unavailable"), ("missing", 503, "not_configured")]:
    p = serve(18303, {"IMAGE_PROVIDER": "mock", "IMAGE_MOCK_RESULT": result})
    try:
        st, j = call(18303, "/api/picture", PAYLOAD)
        check(f"mock {result}: {status} {code}", st == status and j.get("code") == code and j.get("error"))
    finally:
        p.terminate()
        p.wait()

sys.exit(1 if check.failed else 0)
