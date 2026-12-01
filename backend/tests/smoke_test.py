"""표준 라이브러리만 쓰는 스모크 테스트. 실행: python tests/smoke_test.py
서버를 직접 띄워 mock 모드, 입력 검증, 위기 문구, 그리고 가짜 Claude/OpenAI 서버로 요청 형식을 확인한다."""
import json, os, subprocess, sys, threading, time, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
seen = []


class Fake(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["content-length"])))
        seen.append((self.path, dict(self.headers), body))
        if self.path == "/v1/messages":
            out = {"content": [{"type": "text", "text": "그러셨군요. 어떤 점이 가장 힘드셨어요?"}]}
        else:
            out = {"choices": [{"message": {"content": "네, 듣고 있어요."}}]}
        data = json.dumps(out).encode()
        self.send_response(200); self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data))); self.end_headers(); self.wfile.write(data)

    def log_message(self, *a):
        pass


def call(port, path, payload=None, raw=None):
    data = raw if raw is not None else (json.dumps(payload).encode() if payload is not None else None)
    req = urllib.request.Request(f"http://127.0.0.1:{port}{path}", data=data,
                                 headers={"content-type": "application/json"}, method="POST" if data is not None else "GET")
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())


def start(port, env):
    e = {k: v for k, v in os.environ.items() if not k.startswith(("ANTHROPIC_", "OPENAI_", "NIGHTCALL_"))}
    e.update(env, PORT=str(port))
    p = subprocess.Popen([sys.executable, "app.py"], cwd=ROOT, env=e, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(50):
        try:
            call(port, "/api/health"); return p
        except Exception:
            time.sleep(0.2)
    p.terminate(); raise SystemExit("server did not start")


def check(name, cond):
    print(("PASS " if cond else "FAIL ") + name)
    if not cond:
        check.failed = True
check.failed = False

HIST = [{"role": "assistant", "content": "여보세요?"}, {"role": "user", "content": "오늘 힘들었어요"}]

# 1) mock
p = start(18101, {})
try:
    st, j = call(18101, "/api/health"); check("health mock", st == 200 and j["mode"] == "mock")
    st, j = call(18101, "/api/chat", {"messages": HIST}); check("mock reply", st == 200 and j["mode"] == "mock" and j["reply"])
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "죽고 싶어요"}]}); check("mock crisis has 109", st == 200 and "109" in j["reply"])
    st, j = call(18101, "/api/chat", {"messages": []}); check("empty -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "assistant", "content": "x"}]}); check("last must be user -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "a" * 2001}]}); check("too long -> 400", st == 400)
    st, j = call(18101, "/api/chat", raw=b"not json"); check("bad json -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "x"}], "pad": "y" * 70000}); check("body too big -> 413", st == 413)
finally:
    p.terminate()

# 2) 가짜 LLM 서버
srv = HTTPServer(("127.0.0.1", 18102), Fake); threading.Thread(target=srv.serve_forever, daemon=True).start()
p = start(18103, {"ANTHROPIC_API_KEY": "sk-test", "ANTHROPIC_BASE_URL": "http://127.0.0.1:18102"})
try:
    st, j = call(18103, "/api/chat", {"messages": HIST}); check("anthropic reply", st == 200 and j["mode"] == "live" and "그러셨군요" in j["reply"])
    path, hdr, body = seen[-1]
    lh = {k.lower(): v for k, v in hdr.items()}
    check("anthropic path/headers", path == "/v1/messages" and lh["x-api-key"] == "sk-test" and lh["anthropic-version"])
    check("leading assistant dropped, system sent", body["messages"][0]["role"] == "user" and "존댓말" in body["system"])
    st, j = call(18103, "/api/chat", {"messages": [{"role": "user", "content": "자살하고 싶어요"}]})
    check("crisis footer appended", st == 200 and "109" in j["reply"] and "위기 신호" in seen[-1][2]["system"])
finally:
    p.terminate()
p = start(18104, {"OPENAI_API_KEY": "sk-oa", "OPENAI_BASE_URL": "http://127.0.0.1:18102"})
try:
    st, j = call(18104, "/api/chat", {"messages": HIST}); check("openai reply", st == 200 and j["reply"] == "네, 듣고 있어요.")
    path, hdr, body = seen[-1]
    check("openai request", path == "/v1/chat/completions" and body["messages"][0]["role"] == "system")
finally:
    p.terminate()

# 3) 연결 실패 시 키가 노출되지 않는다
p = start(18105, {"ANTHROPIC_API_KEY": "sk-secret-123", "ANTHROPIC_BASE_URL": "http://127.0.0.1:1"})
try:
    st, j = call(18105, "/api/chat", {"messages": HIST}); check("provider down -> 502, no key leak", st == 502 and "sk-secret" not in json.dumps(j))
finally:
    p.terminate()
sys.exit(1 if check.failed else 0)
