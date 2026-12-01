"""Night Call 백엔드. 실행: python app.py  →  http://127.0.0.1:8000"""
import collections
import json
import logging
import os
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
from starlette.responses import FileResponse, JSONResponse  # noqa: E402
from starlette.routing import Route  # noqa: E402

from providers import ProviderError, make_provider  # noqa: E402

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("nightcall")

provider = make_provider()
MAX_BODY = 64 * 1024
MAX_MESSAGES = 30
MAX_CHARS = 2000
RATE_LIMIT, RATE_WINDOW = 20, 60  # IP당 60초에 20회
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


def validate(payload):
    msgs = payload.get("messages") if isinstance(payload, dict) else None
    if not isinstance(msgs, list) or not msgs:
        return None, "messages가 비어 있어요."
    clean = []
    for m in msgs[-MAX_MESSAGES:]:
        if not isinstance(m, dict) or m.get("role") not in ("user", "assistant"):
            return None, "role은 user 또는 assistant여야 해요."
        c = m.get("content")
        if not isinstance(c, str) or not c.strip():
            return None, "content가 비어 있어요."
        if len(c) > MAX_CHARS:
            return None, f"메시지는 {MAX_CHARS}자까지 보낼 수 있어요."
        clean.append({"role": m["role"], "content": c.strip()})
    if clean[-1]["role"] != "user":
        return None, "마지막 메시지는 user여야 해요."
    return clean, None


async def index(request):
    return FileResponse(HERE / "web" / "index.html")


async def health(request):
    return JSONResponse({"ok": True, "provider": provider.name, "mode": provider.mode})


async def chat(request):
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
    messages, err = validate(payload)
    if err:
        return JSONResponse({"error": err}, status_code=400)
    try:
        text = await run_in_threadpool(provider.reply, messages)
    except ProviderError as e:
        return JSONResponse({"error": str(e)}, status_code=502)
    except Exception:
        log.exception("unexpected error")
        return JSONResponse({"error": "서버 내부 오류가 났어요."}, status_code=500)
    return JSONResponse({"reply": text, "mode": provider.mode})


# 같은 주소(127.0.0.1:8000)에서 연 페이지만 API를 쓰는 게 기본값. 다른 주소가 필요하면 .env의 ALLOWED_ORIGINS.
origins = [o.strip() for o in os.environ.get("ALLOWED_ORIGINS", "").split(",") if o.strip()]
middleware = [Middleware(CORSMiddleware, allow_origins=origins, allow_methods=["GET", "POST"],
                         allow_headers=["content-type"])] if origins else []

app = Starlette(
    routes=[Route("/", index), Route("/api/health", health), Route("/api/chat", chat, methods=["POST"])],
    middleware=middleware,
)

if __name__ == "__main__":
    import uvicorn

    log.info("provider=%s mode=%s", provider.name, provider.mode)
    uvicorn.run(app, host="127.0.0.1", port=int(os.environ.get("PORT", "8000")))
