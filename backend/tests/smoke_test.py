"""표준 라이브러리만 쓰는 스모크 테스트. 실행: python tests/smoke_test.py
서버를 직접 띄워 mock 모드, 입력 검증, 위기 문구, 그리고 가짜 Claude/OpenAI 서버로 요청 형식을 확인한다."""
import json, os, subprocess, sys, threading, time, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
seen = []

PAGE = {"title": "우산을 같이 쓴 날", "body": "비가 오는 길에 누군가 우산을 씌워 주었다.",
        "scene": {"description": "비 오는 길의 두 사람", "background": "street", "weather": "rain",
                  "objects": ["person", "person", "umbrella", "spaceship"]}}


class Fake(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["content-length"])))
        seen.append((self.path, dict(self.headers), body))
        if self.path == "/v1/messages" and "JSON 객체" in body["system"]:
            said = body["messages"][0]["content"]
            record = json.dumps(PAGE, ensure_ascii=False)
            if "깨진" in said:
                record = "페이지를 만들 수 없어요"
            elif "제목 없음" in said:
                record = json.dumps({**PAGE, "title": ""}, ensure_ascii=False)
            out = {"content": [{"type": "text", "text": "```json\n" + record + "\n```"}]}
        elif self.path == "/v1/messages":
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
    # backend/.env 에 실제 키가 있어도 테스트에서는 쓰지 않는다 (빈 값을 먼저 넣으면 덮어쓰지 않는다).
    e.update({"ANTHROPIC_API_KEY": "", "OPENAI_API_KEY": "", "NIGHTCALL_PROVIDER": "auto"})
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

HIST = [{"role": "assistant", "content": "여보세요?"}, {"role": "user", "content": "비가 와서 친구랑 우산을 썼어요"}]
ENDED = HIST + [{"role": "assistant", "content": "그러셨군요."}]

# 1) mock
p = start(18101, {})
try:
    st, j = call(18101, "/api/health"); check("health mock", st == 200 and j["mode"] == "mock")
    st, j = call(18101, "/api/chat", {"session_id": "s-1", "messages": HIST})
    check("mock reply echoes session", st == 200 and j["mode"] == "mock" and j["reply"] and j["session_id"] == "s-1")
    three = [{"role": "user", "content": "x"}] * 1
    for _ in range(2):
        three = three + [{"role": "assistant", "content": "네"}, {"role": "user", "content": "x"}]
    st, j = call(18101, "/api/chat", {"messages": three}); check("mock offers page after 3 turns", "페이지를 만들어" in j["reply"])
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "죽고 싶어요"}]}); check("mock crisis has 109", st == 200 and "109" in j["reply"])
    st, j = call(18101, "/api/chat", {"messages": []}); check("empty -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "assistant", "content": "x"}]}); check("last must be user -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "a" * 2001}]}); check("too long -> 400", st == 400)
    st, j = call(18101, "/api/chat", {"messages": HIST, "session_id": "s" * 65}); check("bad session id -> 400", st == 400)
    st, j = call(18101, "/api/chat", raw=b"not json"); check("bad json -> 400", st == 400)
    long_call = [{"role": "user", "content": "가" * 1000}] * 30
    st, j = call(18101, "/api/chat", {"messages": long_call}); check("long call over 64KB accepted", st == 200)
    st, j = call(18101, "/api/chat", {"messages": [{"role": "user", "content": "x"}], "pad": "y" * 300000}); check("body too big -> 413", st == 413)
    st, j = call(18101, "/api/page", {"session_id": "s-2", "messages": ENDED})
    check("mock page keeps what was said", st == 200 and j["body"] == "비가 와서 친구랑 우산을 썼어요." and j["title"] and j["session_id"] == "s-2" and "support" not in j)
    sc = j["scene"]
    check("mock scene draws the story", sc["weather"] == "rain" and "umbrella" in sc["objects"] and sc["objects"].count("person") == 2)
    st, j = call(18101, "/api/page", {"messages": [{"role": "assistant", "content": "여보세요?"}]}); check("page without story -> 400", st == 400)
    st, j = call(18101, "/api/page", {"messages": [{"role": "user", "content": "죽고 싶어요"}, {"role": "assistant", "content": "네"}]})
    check("page crisis has 109", st == 200 and "109" in j["support"])
    st, j = call(18101, "/api/scene", {"messages": [{"role": "user", "content": "바다\n고양이를 봤다."}]})
    check("mock scene from text", st == 200 and j["scene"]["background"] == "sea" and "cat" in j["scene"]["objects"])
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
    st, j = call(18103, "/api/page", {"messages": ENDED})
    check("anthropic page parsed", st == 200 and j["title"] == PAGE["title"] and j["body"] == PAGE["body"])
    check("unknown motif dropped", j["scene"]["objects"] == ["person", "person", "umbrella"])
    st, j = call(18103, "/api/scene", {"messages": [{"role": "user", "content": "우산"}]}); check("anthropic scene", st == 200 and j["scene"]["weather"] == "rain")
    st, j = call(18103, "/api/page", {"messages": [{"role": "user", "content": "깨진 응답"}]}); check("bad page -> 502", st == 502 and j["error"])
    st, j = call(18103, "/api/page", {"messages": [{"role": "user", "content": "제목 없음"}]}); check("empty title -> 502", st == 502)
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
