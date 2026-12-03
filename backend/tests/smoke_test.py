"""표준 라이브러리만 쓰는 스모크 테스트. 실행: python tests/smoke_test.py
서버를 직접 띄워 mock 모드, 입력 검증, 위기 문구, 그리고 가짜 Claude/OpenAI 서버로 요청 형식을 확인한다."""
import json, os, subprocess, sys, threading, time, urllib.request, urllib.error
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from providers import clean_scene
seen = []

PAGE = {"title": "우산을 같이 쓴 날", "body": "비가 오는 길에 누군가 우산을 씌워 주었다.",
        "scene": {"description": "비 오는 길의 두 사람", "background": "street", "weather": "rain",
                  "objects": ["person", "person", "umbrella", "spaceship"]}}


class Fake(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["content-length"])))
        seen.append((self.path, dict(self.headers), body))
        if self.path == "/v1/messages" and "핵심 사건을 먼저 정리" in body["system"]:
            event = {"event": "비 오는 길에서 친구와 우산을 쓴 일", "participants": ["화자", "친구"],
                     "action": "우산을 함께 씀", "reaction": "", "setting": "길", "objects": ["umbrella"]}
            out = {"content": [{"type": "text", "text": json.dumps(event, ensure_ascii=False)}]}
        elif self.path == "/v1/messages" and "JSON 객체" in body["system"]:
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
check("plain scene stays plain without made-up buildings", clean_scene({"description": "", "background": "plain",
      "weather": "clear", "objects": ["person"]})["background"] == "plain")

# 장면 규칙: 일기에 나온 장소가 먼저다
import logging as _logging
from scene_rules import fit_scene, log_scene
street = {"description": "", "background": "street", "weather": "clear", "objects": ["person", "bus", "house"]}
fixed = fit_scene(street, "퇴근길 버스 안에서 할머니께 자리를 양보했다")
check("named bus wins over a guessed street", fixed["background"] == "bus" and "bus" not in fixed["objects"])
check("subway is its own place", fit_scene(street, "지하철에서 친구를 만났다")["background"] == "subway")
check("a chosen place that the diary names is kept",
      fit_scene({**street, "background": "cafe"}, "버스를 타고 카페에 갔다")["background"] == "cafe")
check("no named place keeps the everyday default", fit_scene(street, "동생이랑 다퉜다")["background"] == "street")
check("scene defaults to calm and not dreamy", fit_scene(street, "")["expression"] == "calm" and fit_scene(street, "")["dreamy"] is False)
class _Keep(_logging.Handler):
    def __init__(self):
        super().__init__(); self.lines = []
    def emit(self, record):
        self.lines.append(record.getMessage())
_keep = _Keep(); _logging.getLogger("nightcall").addHandler(_keep); _logging.getLogger("nightcall").setLevel(_logging.INFO)
log_scene("/api/scene", "s-1", fixed)
check("final scene is logged without the diary text", _keep.lines and '"background": "bus"' in _keep.lines[-1]
      and "s-1" in _keep.lines[-1] and "할머니" not in _keep.lines[-1])

HIST = [{"role": "assistant", "content": "여보세요?"}, {"role": "user", "content": "비가 와서 친구랑 우산을 썼어요"}]
ENDED = HIST + [{"role": "assistant", "content": "그러셨군요."}]

# 1) mock
p = start(18101, {})
try:
    st, j = call(18101, "/api/health"); check("health mock", st == 200 and j["mode"] == "mock")
    st, j = call(18101, "/api/chat", {"session_id": "s-1", "messages": HIST})
    check("mock reply echoes session", st == 200 and j["mode"] == "mock" and j["reply"] and j["session_id"] == "s-1")
    sibling = [
        {"role": "user", "content": "오늘 동생이랑 싸웠어요"},
    ]
    st, j = call(18101, "/api/chat", {"messages": sibling})
    check("mock responds to the event", st == 200 and "동생분" in j["reply"] and "시작됐는지" in j["reply"])
    sibling += [
        {"role": "assistant", "content": j["reply"]},
        {"role": "user", "content": "제 물건을 말도 없이 가져갔어요"},
    ]
    st, j = call(18101, "/api/chat", {"messages": sibling})
    check("mock follow-up uses the new detail", st == 200 and "허락 없이" in j["reply"] and "뭐라고" in j["reply"])
    three = [{"role": "user", "content": "오늘 친구랑 카페에 갔어요"}]
    for said in ("음료를 쏟아서 둘 다 웃었어요", "그 뒤엔 같이 집에 왔어요"):
        three = three + [{"role": "assistant", "content": "네"}, {"role": "user", "content": said}]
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
    check("mock page keeps what was said", st == 200 and j["body"] == "비가 와서 친구랑 우산을 썼어요." and j["title"] == "친구와 우산" and j["session_id"] == "s-2" and "support" not in j)
    sc = j["scene"]
    check("mock scene draws the story", sc["weather"] == "rain" and "umbrella" in sc["objects"] and sc["objects"].count("person") == 2)
    st, j = call(18101, "/api/page", {"messages": [{"role": "assistant", "content": "여보세요?"}]}); check("page without story -> 400", st == 400)
    st, j = call(18101, "/api/page", {"messages": [{"role": "user", "content": "죽고 싶어요"}, {"role": "assistant", "content": "네"}]})
    check("page crisis has 109", st == 200 and "109" in j["support"])
    st, j = call(18101, "/api/scene", {"messages": [{"role": "user", "content": "바다\n고양이를 봤다."}]})
    check("mock scene from text", st == 200 and j["scene"]["background"] == "sea" and "cat" in j["scene"]["objects"])
    import mock_story
    check("title uses the person and topic that were said", mock_story.title(["어머니랑 영화 봤어"]) == "어머니와 영화")
    check("title uses a named place", mock_story.title(["카페에서 케이크 먹었어"]) == "카페에서의 케이크")
    check("title falls back to the first short sentence", mock_story.title(["오늘은 그냥 누워 있었어."]) == "누워 있었어")
    check("title has a safe default", mock_story.title(["응"]) == "오늘의 이야기" and mock_story.title([]) == "오늘의 이야기")
    for said, background, pose, objects in [
        ("댄스학원에 가서 친구랑 춤을 췄어", "studio", "dance", ["person", "person"]),
        ("침대 위에서 하루 종일 누워 있었어", "room", "lie", ["person"]),
        ("공원에서 강아지 두 마리를 만났어", "park", "stand", ["person", "dog", "dog"]),
        ("셋이서 바다에 갔어", "sea", "stand", ["person", "person", "person"]),
    ]:
        import providers
        sc = providers.MockProvider().scene([{"role": "user", "content": said}])["scene"]
        people_animals = [o for o in sc["objects"] if o in ("person", "dog", "cat", "rabbit", "deer")]
        check(f"scene follows place, pose and counts: {said}", sc["background"] == background
              and sc["pose"] == pose and people_animals == objects)
    st, j = call(18101, "/api/scene", {"messages": [{"role": "user", "content": "동생이랑 다퉜어요."}]})
    check("unspecified mock location stays ordinary", st == 200 and j["scene"]["background"] == "plain" and j["scene"]["expression"] == "angry" and j["scene"]["objects"].count("person") == 2)
finally:
    p.terminate()

# 1-0) 첫 화면은 정원 대문 앱이다. 예전 전화기 시안은 지웠다.
import http.client
p = start(18107, {})
try:
    con = http.client.HTTPConnection("127.0.0.1", 18107, timeout=5)
    con.request("GET", "/"); r = con.getresponse(); r.read()
    built = (ROOT.parent / "build" / "web" / "index.html").is_file()
    if built:
        check("root opens the garden app", r.status == 307 and r.getheader("location") == "/app/")
    else:
        check("root explains the app is not built", r.status == 503)
    con.request("GET", "/prototype"); r = con.getresponse(); r.read()
    check("old phone prototype is gone", r.status == 404)
    con.close()
finally:
    p.terminate()

# 1-0b) 비용 0원: 유료 API 키가 있어도 허락 없이는 mock 이다.
p = start(18108, {"ANTHROPIC_API_KEY": "sk-real-looking", "OPENAI_API_KEY": "sk-also"})
try:
    st, j = call(18108, "/api/health")
    check("paid keys are ignored without explicit opt-in", st == 200 and j["mode"] == "mock" and j["provider"] == "mock")
finally:
    p.terminate()

# 1-1) 다시 그리기 꾸미기 선택 (요청 제한을 피해 서버를 따로 띄운다)
p = start(18104, {})
try:
    told = [{"role": "user", "content": "동생이랑 다퉜어요."}]
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {}})
    check("decor defaults to the city", st == 200 and j["scene"]["background"] == "plain")
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {
        "place": "rainy_garden", "mood": "calm", "palette": "pastel", "extras": ["butterfly", "house", "star"],
        "event": "케이크를 나눠 먹었다", "wish": "따뜻하게"}})
    sc = j["scene"]
    check("decor place uses existing motifs", st == 200 and sc["background"] == "park" and sc["weather"] == "rain" and len(sc["objects"]) <= 8)
    check("decor event comes before decorations", "cake" in sc["objects"] and sc["objects"].index("cake") < sc["objects"].index("flower"))
    st, j = call(18104, "/api/scene", {"messages": [{"role": "user", "content": "혼자 걸었다"}], "decor": {"extras": ["butterfly", "house", "flower"]}})
    check("decor extras map to existing motifs", st == 200 and {"bird", "house", "flower"} <= set(j["scene"]["objects"]))
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"extras": ["star"]}})
    check("decor star draws a night sky", st == 200 and j["scene"]["weather"] == "night")
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"place": "moon"}}); check("unknown decor -> 400", st == 400)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"wish": "가" * 201}}); check("long decor wish -> 400", st == 400)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"extras": ["cat"]}}); check("unknown extra -> 400", st == 400)
finally:
    p.terminate()

# 1-3) 그림 장면: 장소·인물·표정, 몽환적은 고를 때만
p = start(18106, {})
try:
    bus_day = [{"role": "user", "content": "버스 안에서 할머니께 자리를 양보했다. 할머니가 웃으며 고맙다고 하셨다."}]
    st, j = call(18106, "/api/scene", {"messages": bus_day})
    sc = j["scene"]
    check("bus diary draws the inside of a bus", st == 200 and sc["background"] == "bus" and sc["objects"].count("person") == 2
          and sc["expression"] == "smile" and sc["dreamy"] is False)
    st, j = call(18106, "/api/page", {"messages": bus_day})
    check("page scene keeps the bus too", st == 200 and j["scene"]["background"] == "bus")
    st, j = call(18106, "/api/scene", {"messages": bus_day, "decor": {"dreamy": True}})
    check("dreamy changes only the look", st == 200 and j["scene"]["dreamy"] is True and j["scene"]["background"] == "bus"
          and j["scene"]["objects"].count("person") == 2)
    st, j = call(18106, "/api/scene", {"messages": bus_day, "decor": {"dreamy": "yes"}}); check("bad dreamy -> 400", st == 400)
finally:
    p.terminate()

# 1-2) 대화 맥락: 정정, 짧은 대답, 반복 피하기, 긴 통화
p = start(18105, {})
try:
    talk = [{"role": "user", "content": "오늘 친구랑 카페에 갔어요"}, {"role": "assistant", "content": "그 일이 오늘 마음에 남으셨나 봐요. 어떤 점이 가장 기억에 남으세요?"},
            {"role": "user", "content": "아니, 친구 말고 동생이랑 갔어요"}]
    st, j = call(18105, "/api/chat", {"messages": talk})
    check("mock follows a correction", st == 200 and "잘못 알아들었" in j["reply"])
    talk += [{"role": "assistant", "content": j["reply"]}, {"role": "user", "content": "네"}]
    st, j = call(18105, "/api/chat", {"messages": talk})
    check("mock does not press after a short answer", st == 200 and "편하게" in j["reply"] and j["reply"].count("?") == 0)
    talk += [{"role": "assistant", "content": j["reply"]}, {"role": "user", "content": "응"}]
    st, j = call(18105, "/api/chat", {"messages": talk})
    said = [m["content"] for m in talk if m["role"] == "assistant"]
    check("mock never repeats its own line", st == 200 and j["reply"] not in said)
    st, j = call(18105, "/api/chat", {"messages": talk + [{"role": "assistant", "content": j["reply"]}, {"role": "user", "content": "오늘은 그만할게요"}]})
    check("mock respects stopping", st == 200 and "끊기" in j["reply"])
    st, j = call(18105, "/api/chat", {"messages": [{"role": "user", "content": "산책했어요"}], "omitted": 30})
    check("long call is accepted with omitted count", st == 200 and j["reply"])
    st, j = call(18105, "/api/chat", {"messages": [{"role": "user", "content": "산책했어요"}], "omitted": -1}); check("bad omitted -> 400", st == 400)
    forty = [{"role": "user" if i % 2 == 0 else "assistant", "content": f"말 {i}"} for i in range(39)]
    st, j = call(18105, "/api/chat", {"messages": forty}); check("40-message window accepted", st == 200)
finally:
    p.terminate()

# 2) 가짜 LLM 서버
srv = HTTPServer(("127.0.0.1", 18102), Fake); threading.Thread(target=srv.serve_forever, daemon=True).start()
p = start(18103, {"NIGHTCALL_ALLOW_PAID": "1", "ANTHROPIC_API_KEY": "sk-test", "ANTHROPIC_BASE_URL": "http://127.0.0.1:18102"})
try:
    st, j = call(18103, "/api/chat", {"messages": HIST}); check("anthropic reply", st == 200 and j["mode"] == "live" and "그러셨군요" in j["reply"])
    path, hdr, body = seen[-1]
    lh = {k.lower(): v for k, v in hdr.items()}
    check("anthropic path/headers", path == "/v1/messages" and lh["x-api-key"] == "sk-test" and lh["anthropic-version"])
    check("leading assistant dropped, system sent", body["messages"][0]["role"] == "user" and "존댓말" in body["system"])
    check("reply prompt follows conversation context", "방금 말한 핵심" in body["system"])
    check("reply prompt keeps the call as one conversation", "하나의 통화" in body["system"] and "고친 내용을 기준" in body["system"] and "omitted" not in body["system"])
    long_call = [{"role": "user", "content": "처음 이야기: 동생과 카페에 갔어요"}, {"role": "assistant", "content": "네"}, {"role": "user", "content": "지금 이야기"}]
    st, j = call(18103, "/api/chat", {"messages": long_call, "omitted": 12})
    check("long call tells the model what was left out", st == 200 and "[긴 통화]" in seen[-1][2]["system"] and "12개" in seen[-1][2]["system"]
          and seen[-1][2]["messages"][0]["content"].startswith("처음 이야기"))
    st, j = call(18103, "/api/chat", {"messages": [{"role": "user", "content": "자살하고 싶어요"}]})
    check("crisis footer appended", st == 200 and "109" in j["reply"] and "위기 신호" in seen[-1][2]["system"])
    st, j = call(18103, "/api/page", {"messages": ENDED})
    check("anthropic page parsed", st == 200 and j["title"] == PAGE["title"] and j["body"] == PAGE["body"])
    check("unknown motif dropped", j["scene"]["objects"] == ["person", "person", "umbrella"])
    check("page structures the event before writing", "핵심 사건 구조" in seen[-1][2]["messages"][0]["content"] and "우산을 함께 씀" in seen[-1][2]["messages"][0]["content"] and "핵심 사건을 먼저 정리" in seen[-2][2]["system"])
    st, j = call(18103, "/api/scene", {"messages": [{"role": "user", "content": "우산"}]}); check("anthropic scene", st == 200 and j["scene"]["weather"] == "rain")
    st, j = call(18103, "/api/scene", {"messages": [{"role": "user", "content": "우산"}],
                                       "decor": {"mood": "cozy", "wish": "작은 고양이도"}})
    sent = seen[-1][2]["messages"][0]["content"]
    check("decor hints reach the model as data", st == 200 and "포근한" in sent and "작은 고양이도" in sent and "일기에 없는 사건" in sent and "도시의 일상" in sent)
    st, j = call(18103, "/api/scene", {"messages": [{"role": "user", "content": "버스 안에서 우산을 접었다"}]})
    check("model's street is corrected to the named bus", st == 200 and j["scene"]["background"] == "bus" and j["scene"]["expression"] == "calm")
    check("scene prompt puts the event and named place first", "1. 핵심 사건과 행동" in seen[-1][2]["system"] and "bus" in seen[-1][2]["system"] and "뒷모습" in seen[-1][2]["system"])
    st, j = call(18103, "/api/scene", {"messages": [{"role": "user", "content": "우산"}]})
    check("scene structures the event before drawing","핵심 사건" in seen[-1][2]["messages"][0]["content"] and "우산을 함께 씀" in seen[-1][2]["messages"][0]["content"] and "핵심 사건을 먼저 정리" in seen[-2][2]["system"])
    st, j = call(18103, "/api/page", {"messages": [{"role": "user", "content": "깨진 응답"}]}); check("bad page -> 502", st == 502 and j["error"])
    st, j = call(18103, "/api/page", {"messages": [{"role": "user", "content": "제목 없음"}]}); check("empty title falls back to a title from what was said", st == 200 and j["title"] == "제목 없음" and j["body"] == PAGE["body"])
finally:
    p.terminate()
p = start(18104, {"NIGHTCALL_ALLOW_PAID": "1", "OPENAI_API_KEY": "sk-oa", "OPENAI_BASE_URL": "http://127.0.0.1:18102"})
try:
    st, j = call(18104, "/api/chat", {"messages": HIST}); check("openai reply", st == 200 and j["reply"] == "네, 듣고 있어요.")
    path, hdr, body = seen[-1]
    check("openai request", path == "/v1/chat/completions" and body["messages"][0]["role"] == "system")
finally:
    p.terminate()

# 3) 연결 실패 시 키가 노출되지 않는다
p = start(18105, {"NIGHTCALL_ALLOW_PAID": "1", "ANTHROPIC_API_KEY": "sk-secret-123", "ANTHROPIC_BASE_URL": "http://127.0.0.1:1"})
try:
    st, j = call(18105, "/api/chat", {"messages": HIST}); check("provider down -> 502, no key leak", st == 502 and "sk-secret" not in json.dumps(j))
finally:
    p.terminate()
sys.exit(1 if check.failed else 0)
