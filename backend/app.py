"""Night Call 백엔드. 실행: python app.py  →  http://127.0.0.1:8000"""
import collections
import contextlib
import json
import logging
import mimetypes
import os
import re
import threading
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent


def load_env(path):
    """간단한 .env 로더 (python-dotenv 없이). 이미 설정된 환경변수는 덮어쓰지 않는다."""
    if not path.exists():
        return
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


load_env(HERE / ".env")

from starlette.applications import Starlette  # noqa: E402
from starlette.concurrency import run_in_threadpool  # noqa: E402
from starlette.middleware import Middleware  # noqa: E402
from starlette.middleware.cors import CORSMiddleware  # noqa: E402
from starlette.responses import HTMLResponse, JSONResponse, RedirectResponse, StreamingResponse  # noqa: E402
from starlette.routing import Mount, Route  # noqa: E402
from starlette.staticfiles import StaticFiles  # noqa: E402

import base64  # noqa: E402

from decor import clean_decor  # noqa: E402
from image_relay import PictureError, Relay, build_prompt  # noqa: E402
from providers import ProviderError, make_provider  # noqa: E402
from scene_rules import log_scene  # noqa: E402

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("nightcall")

provider = make_provider()
picture_relay = Relay()
# 긴 통화도 받은 뒤에 최근 말만 남긴다. 크기 제한은 비정상 요청을 막는 용도다.
MAX_BODY = 256 * 1024
# 대화 답장: 통화 첫 이야기 몇 마디 + 최근 말. 클라이언트가 그 사이를 덜어내고 덜어낸 수(omitted)를 함께 보낸다.
MAX_MESSAGES = 40
MAX_OMITTED = 100000
MAX_PAGE_MESSAGES = 120  # 페이지를 만들 때는 통화 앞부분까지 읽는다
MAX_SESSION_ID = 64
MAX_CHARS = 2000
RATE_LIMIT = max(1, int(os.environ.get("RATE_LIMIT_REQUESTS", "20")))
RATE_WINDOW = max(1, int(os.environ.get("RATE_LIMIT_WINDOW_SECONDS", "60")))
_hits = collections.defaultdict(collections.deque)


def rate_limited(ip):
    now = time.monotonic()
    q = _hits[ip]
    while q and now - q[0] > RATE_WINDOW:
        q.popleft()
    if len(q) >= RATE_LIMIT:
        return True
    q.append(now)
    return False


def validate(payload, last_must_be_user=True, limit=MAX_MESSAGES):
    msgs = payload.get("messages") if isinstance(payload, dict) else None
    if not isinstance(msgs, list) or not msgs:
        return None, "messages가 비어 있어요."
    clean = []
    for m in msgs[-limit:]:
        if not isinstance(m, dict) or m.get("role") not in ("user", "assistant"):
            return None, "role은 user 또는 assistant여야 해요."
        c = m.get("content")
        if not isinstance(c, str) or not c.strip():
            return None, "content가 비어 있어요."
        if len(c) > MAX_CHARS:
            return None, f"메시지는 {MAX_CHARS}자까지 보낼 수 있어요."
        clean.append({"role": m["role"], "content": c.strip()})
    if last_must_be_user and clean[-1]["role"] != "user":
        return None, "마지막 메시지는 user여야 해요."
    if not any(m["role"] == "user" for m in clean):
        return None, "남긴 이야기가 없어요."
    return clean, None


_NOT_BUILT = """<!doctype html><meta charset="utf-8"><title>Night Call</title>
<body style="font-family:sans-serif;max-width:32rem;margin:4rem auto;line-height:1.6">
<p>앱이 아직 빌드되지 않았어요. 프로젝트 폴더에서 아래 명령을 실행한 뒤 다시 열어 주세요.</p>
<pre>flutter build web --base-href /app/</pre></body>"""


async def index(request):
    """첫 화면은 정원 대문으로 시작하는 Flutter 앱이다."""
    if (FLUTTER_WEB / "index.html").is_file():
        return RedirectResponse("/app/", status_code=307)
    return HTMLResponse(_NOT_BUILT, status_code=503)



# `flutter build web --base-href /app/` 결과물. 있으면 /app/ 에서 함께 내려준다.
FLUTTER_WEB = HERE.parent / "build" / "web"

# 기기 안 음성 답변(Supertonic 3)과 onnxruntime-web 파일. fetch_voice_assets.py 로 받는다.
# 브라우저가 이 컴퓨터에서 받아 브라우저 안에서 돌린다. 없으면 /voice/ 는 404 이고 읽어 주기만 꺼진다.
VOICE_ASSETS = HERE / "voice_assets"
# Windows 에는 .mjs·.wasm 형식이 등록되지 않은 경우가 있다. 모듈과 wasm 은 형식이 맞아야 열린다.
mimetypes.add_type("text/javascript", ".mjs")
mimetypes.add_type("application/wasm", ".wasm")


WARM_EVERY = 10 * 60  # 초. 앱을 자주 열어도 미리 준비는 이 간격으로 한 번만 한다.
_warm = {"at": None}
_warm_lock = threading.Lock()


def warm_up_soon():
    """로컬 개발 모델을 미리 올린다. 온라인 Gemini 제공자는 따로 준비할 모델이 없다."""
    if os.environ.get("NIGHTCALL_WARMUP", "1") == "0":
        return
    with _warm_lock:
        now = time.monotonic()
        if _warm["at"] is not None and now - _warm["at"] < WARM_EVERY:
            return
        _warm["at"] = now

    def run():
        try:
            provider.warm_up()
        except Exception as e:  # 미리 준비하지 못해도 대화는 평소대로 된다.
            log.info("warm-up skipped: %s", e)
            with _warm_lock:
                _warm["at"] = None

    threading.Thread(target=run, daemon=True).start()


async def health(request):
    out = {"ok": True, "provider": provider.name, "mode": provider.mode, "picture": picture_relay.ready}
    status = getattr(provider, "status", None)
    if status:
        # Ollama 문제나 Gemini 무료 quota 상태를 대화창이 처음부터 안내한다.
        notice = await run_in_threadpool(status)
        if notice:
            out["notice"] = notice
        else:
            warm_up_soon()
    return JSONResponse(out)


async def run_provider(request, call, key=None, last_must_be_user=False, limit=MAX_MESSAGES, options=None,
                       mode=None):
    """요청 제한과 입력 확인을 거쳐 AI를 부른다.

    session_id 는 그대로 돌려줘서, 클라이언트가 지난 통화의 늦은 응답을 가려낼 수 있게 한다.
    """
    ip = request.client.host if request.client else "?"
    if rate_limited(ip):
        return JSONResponse({"error": "요청이 너무 잦아요. 잠시 후 다시 시도해 주세요."}, status_code=429)
    body = await request.body()
    if len(body) > MAX_BODY:
        return JSONResponse({"error": "요청이 너무 커요."}, status_code=413)
    try:
        payload = json.loads(body)
    except ValueError:
        return JSONResponse({"error": "JSON 형식이 아니에요."}, status_code=400)
    messages, err = validate(payload, last_must_be_user, limit)
    if err:
        return JSONResponse({"error": err}, status_code=400)
    session_id = payload.get("session_id")
    if session_id is not None and (not isinstance(session_id, str) or len(session_id) > MAX_SESSION_ID):
        return JSONResponse({"error": "session_id 형식이 아니에요."}, status_code=400)
    extra = ()
    if options:
        value, err = options(payload)
        if err:
            return JSONResponse({"error": err}, status_code=400)
        extra = (value,)
    try:
        result = await run_in_threadpool(call, messages, *extra)
    except ProviderError as e:
        return JSONResponse({"error": str(e)}, status_code=e.status)
    except Exception:
        log.exception("unexpected error")
        return JSONResponse({"error": "서버 내부 오류가 났어요."}, status_code=500)
    out = {key: result} if key else dict(result)
    result_mode = out.pop("mode", None)
    if isinstance(out.get("scene"), dict):
        log_scene(request.url.path, session_id, out["scene"])
    return JSONResponse({**out, "mode": mode or result_mode or provider.mode, "session_id": session_id})


def clean_omitted(payload):
    value = payload.get("omitted", 0)
    if isinstance(value, bool) or not isinstance(value, int) or not 0 <= value <= MAX_OMITTED:
        return None, "omitted 형식이 아니에요."
    return value, None


MAX_MEMORIES = 3
MAX_MEMORY_TITLE = 80
MAX_MEMORY_TEXT = 600
_DATE = re.compile(r"\d{4}-\d{2}-\d{2}")


def clean_chat(payload):
    """omitted 와 함께, 앱이 브라우저 기록에서 골라 보낸 관련 기록(memories)과 대화 날짜(today)를 확인한다."""
    omitted, err = clean_omitted(payload)
    if err:
        return None, err
    today = payload.get("today")
    if today is not None and (not isinstance(today, str) or not _DATE.fullmatch(today)):
        return None, "today 형식이 아니에요."
    raw = payload.get("memories", [])
    if not isinstance(raw, list) or len(raw) > MAX_MEMORIES:
        return None, "memories 형식이 아니에요."
    memories = []
    for m in raw:
        if not isinstance(m, dict):
            return None, "memories 형식이 아니에요."
        date, title, text = m.get("date"), m.get("title"), m.get("text")
        if (not isinstance(date, str) or not _DATE.fullmatch(date) or not isinstance(title, str)
                or not isinstance(text, str) or len(title) > MAX_MEMORY_TITLE or len(text) > MAX_MEMORY_TEXT):
            return None, "memories 형식이 아니에요."
        if text.strip():
            memories.append({"date": date, "title": " ".join(title.split()), "text": " ".join(text.split())})
    return {"omitted": omitted, "memories": memories, "today": today}, None


_DONE = object()


async def chat(request):
    """stream 이 true 면 답을 만들어지는 대로 한 줄에 JSON 하나씩 보낸다(NDJSON).

    {"delta": 조각} 들 뒤에 {"reply", "mode", "session_id"} 가 온다. 중간에 실패하면 {"error"} 가 온다.
    첫 조각 전에 실패하면 stream 이 아닐 때와 같은 오류 응답을 준다."""
    stream = {}

    def call(messages, opts):
        if not opts.pop("stream"):
            return provider.reply(messages, **opts)
        parts = provider.reply_stream(messages, **opts)
        stream["first"] = next(parts)  # 여기서 난 오류는 평소처럼 오류 응답이 된다
        stream["rest"] = parts
        return ""

    def options(payload):
        value, err = clean_chat(payload)
        if value is not None:
            value["stream"] = payload.get("stream") is True
        return value, err

    response = await run_provider(request, call, key="reply", last_must_be_user=True, options=options)
    if "first" not in stream:
        return response
    session_id = json.loads(response.body).get("session_id")

    def lines():
        events = [stream["first"]]
        rest = stream["rest"]
        while True:
            for kind, text in events:
                if kind == "delta":
                    yield json.dumps({"delta": text}, ensure_ascii=False) + "\n"
                else:
                    yield json.dumps({"reply": text, "mode": provider.mode, "session_id": session_id},
                                     ensure_ascii=False) + "\n"
            try:
                item = next(rest, _DONE)
            except ProviderError as e:
                yield json.dumps({"error": str(e)}, ensure_ascii=False) + "\n"
                return
            except Exception:
                log.exception("unexpected error while streaming")
                yield json.dumps({"error": "서버 내부 오류가 났어요."}, ensure_ascii=False) + "\n"
                return
            if item is _DONE:
                return
            events = [item]

    return StreamingResponse(lines(), media_type="application/x-ndjson",
                             headers={"cache-control": "no-store", "x-accel-buffering": "no"})


# 글과 장면은 Gemini 무료 등급으로 만들고, 한도(429)·오류 시에는 무료 규칙(mock)으로 돌아간다.
async def page(request):
    return await run_provider(request, provider.page, limit=MAX_PAGE_MESSAGES)


async def scene(request):
    # decor: 다시 그리기 패널의 선택(선택 사항). 사진은 받지 않는다.
    return await run_provider(request, provider.scene,
                              options=lambda payload: clean_decor(payload.get("decor")))


# AI 그림(Cloudflare Workers AI 무료 플랜). 대화 요청 제한과 따로, 더 좁게 막는다.
PICTURE_RATE = max(1, int(os.environ.get("IMAGE_RATE_LIMIT_REQUESTS", "3")))
PICTURE_WINDOW = 60
PICTURE_BODY = 16 * 1024
_picture_hits = collections.defaultdict(collections.deque)
MAX_TITLE = 80
MAX_PICTURE_TEXT = 1500
MAX_SCENE_WORD = 40


def _picture_limited(ip):
    now = time.monotonic()
    q = _picture_hits[ip]
    while q and now - q[0] > PICTURE_WINDOW:
        q.popleft()
    if len(q) >= PICTURE_RATE:
        return True
    q.append(now)
    return False


def clean_picture(payload):
    """기록 제목·글·장면 낱말만 받는다. 사진이나 그림 파일은 받지 않는다."""
    if not isinstance(payload, dict):
        return None, "JSON 형식이 아니에요."
    title, body = payload.get("title"), payload.get("body")
    session_id, diary_id, date = payload.get("session_id"), payload.get("diary_id"), payload.get("date")
    if not isinstance(session_id, str) or not session_id or len(session_id) > MAX_SESSION_ID:
        return None, "session_id 형식이 아니에요."
    if not isinstance(diary_id, str) or not diary_id or len(diary_id) > MAX_SESSION_ID:
        return None, "diary_id 형식이 아니에요."
    if not isinstance(date, str) or not _DATE.fullmatch(date):
        return None, "date 형식이 아니에요."
    if not isinstance(title, str) or len(title) > MAX_TITLE:
        return None, "title 형식이 아니에요."
    if not isinstance(body, str) or not body.strip() or len(body) > MAX_PICTURE_TEXT:
        return None, "그림을 만들 글이 없어요."
    scene = payload.get("scene")
    clean_scene = None
    if scene is not None:
        if not isinstance(scene, dict):
            return None, "scene 형식이 아니에요."
        words = lambda v: isinstance(v, str) and len(v) <= MAX_SCENE_WORD
        objects = scene.get("objects", [])
        if (not words(scene.get("background", "")) or not words(scene.get("weather", ""))
                or not isinstance(objects, list) or len(objects) > 12 or not all(words(o) for o in objects)):
            return None, "scene 형식이 아니에요."
        clean_scene = {"background": scene.get("background", ""), "weather": scene.get("weather", ""),
                       "objects": objects}
    return {"session_id": session_id, "diary_id": diary_id, "date": date, "title": title, "body": body,
            "scene": clean_scene}, None


async def picture(request):
    """그림 한 장. 실패하면 {"error", "code"} 로 끝내고 다시 시도하지 않는다."""
    if not picture_relay.ready:
        return JSONResponse({"error": "그림 서버가 아직 준비되지 않았어요. 털실 그림으로 보여 드려요.",
                             "code": "not_configured"}, status_code=503)
    ip = request.client.host if request.client else "?"
    if _picture_limited(ip):
        return JSONResponse({"error": "그림 요청이 너무 잦아요. 잠시 후 다시 해 주세요.", "code": "busy"},
                            status_code=429)
    body = await request.body()
    if len(body) > PICTURE_BODY:
        return JSONResponse({"error": "요청이 너무 커요.", "code": "bad_request"}, status_code=413)
    try:
        payload = json.loads(body)
    except ValueError:
        return JSONResponse({"error": "JSON 형식이 아니에요.", "code": "bad_request"}, status_code=400)
    value, err = clean_picture(payload)
    if err:
        return JSONResponse({"error": err, "code": "bad_request"}, status_code=400)
    prompt = build_prompt(value["title"], value["body"], value["scene"])
    try:
        data = await run_in_threadpool(picture_relay.generate, prompt)
    except PictureError as e:
        return JSONResponse({"error": str(e), "code": e.code}, status_code=e.status)
    except Exception:
        log.exception("unexpected picture error")
        return JSONResponse({"error": "그림 서버 내부 오류가 났어요.", "code": "unavailable"}, status_code=500)
    mime = "image/png" if data.startswith(b"\x89PNG") else "image/jpeg"
    return JSONResponse({"image": base64.b64encode(data).decode("ascii"), "mime": mime,
                         "session_id": value["session_id"], "diary_id": value["diary_id"],
                         "date": value["date"]}, headers={"cache-control": "no-store"})


# 브라우저 클라이언트의 출처를 제한한다. Android 네이티브 HTTP 요청은 CORS 대상이 아니다.
origins = [o.strip() for o in os.environ.get("ALLOWED_ORIGINS", "").split(",") if o.strip()]
middleware = [Middleware(CORSMiddleware, allow_origins=origins, allow_methods=["GET", "POST"],
                         allow_headers=["content-type"], max_age=600)] if origins else []

routes = [Route("/", index), Route("/api/health", health), Route("/api/chat", chat, methods=["POST"]),
          Route("/api/page", page, methods=["POST"]),
          Route("/api/scene", scene, methods=["POST"]),
          Route("/api/picture", picture, methods=["POST"])]
class _FreshStaticFiles(StaticFiles):
    """새로 빌드한 앱이 바로 보이도록, 브라우저가 앱 파일을 쓸 때마다 바뀌었는지 묻게 한다.
    바뀌지 않았으면 304 로 끝나 다시 받지 않는다."""

    def file_response(self, *args, **kwargs):
        response = super().file_response(*args, **kwargs)
        response.headers["cache-control"] = "no-cache"
        return response


if (FLUTTER_WEB / "index.html").is_file():
    routes.append(Mount("/app", app=_FreshStaticFiles(directory=FLUTTER_WEB, html=True)))
routes.append(Mount("/voice", app=StaticFiles(directory=VOICE_ASSETS, check_dir=False)))

@contextlib.asynccontextmanager
async def lifespan(app):
    # 서버를 켤 때도 모델을 미리 올린다(꺼 두려면 NIGHTCALL_WARMUP=0).
    warm_up_soon()
    yield


app = Starlette(routes=routes, middleware=middleware, lifespan=lifespan)

if __name__ == "__main__":
    import uvicorn

    log.info("provider=%s mode=%s", provider.name, provider.mode)
    uvicorn.run(
        app,
        host=os.environ.get("HOST", "127.0.0.1"),
        port=int(os.environ.get("PORT", "8000")),
        proxy_headers=os.environ.get("TRUST_PROXY_HEADERS", "0") == "1",
        forwarded_allow_ips="*" if os.environ.get("TRUST_PROXY_HEADERS", "0") == "1" else "127.0.0.1",
    )
