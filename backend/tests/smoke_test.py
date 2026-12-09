"""표준 라이브러리만 쓰는 스모크 테스트. 실행: python tests/smoke_test.py
서버를 직접 띄워 mock 모드, 입력 검증, 위기 문구, 무료 설정을 확인한다."""
import json, os, subprocess, sys, time, urllib.request, urllib.error
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from scene_rules import fit_scene

HIST = [{"role": "assistant", "content": "여보세요?"}, {"role": "user", "content": "비가 와서 친구랑 우산을 썼어요"}]
ENDED = HIST + [{"role": "assistant", "content": "그러셨군요."}]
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
    # 모델 미리 올리기는 따로 점검한다. 다른 점검의 fake_seen 순서를 흐트러뜨리지 않게 끈다.
    e.update({"NIGHTCALL_OLLAMA_URL": FAKE_OLLAMA, "NIGHTCALL_WARMUP": "0"}, **env, PORT=str(port))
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

# 가짜 Ollama: 실제 모델 없이 대화 규칙을 점검한다. 받은 system 을 MockProvider 의 정해 둔 답에 넘긴다.
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import providers as _providers
FAKE_OLLAMA_PORT = 18190
FAKE_OLLAMA = f"http://127.0.0.1:{FAKE_OLLAMA_PORT}/api/chat"
fake_seen = []


class _FakeOllama(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, obj, code=200):
        data = json.dumps(obj).encode()
        self.send_response(code); self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data))); self.end_headers(); self.wfile.write(data)

    def do_GET(self):
        self._send({"models": [{"name": "gemma3:4b"}]})

    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["content-length"])))
        fake_seen.append(req)
        system, msgs = req["messages"][0]["content"], req["messages"][1:]
        self._send({"message": {"role": "assistant", "content": _providers.MockProvider()._reply(system, msgs)}})


threading.Thread(target=ThreadingHTTPServer(("127.0.0.1", FAKE_OLLAMA_PORT), _FakeOllama).serve_forever, daemon=True).start()
check("plain scene stays plain without made-up buildings",
      fit_scene({"description": "", "background": "plain", "weather": "clear", "objects": ["person"]}, "")
      ["background"] == "plain")

# 장면 규칙: 일기에 나온 장소가 먼저다
import logging as _logging
from scene_rules import log_scene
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


# 1) mock
p = start(18101, {})
try:
    st, j = call(18101, "/api/health"); check("health is local AI and ready", st == 200 and j["mode"] == "local" and "notice" not in j)
    st, j = call(18101, "/api/chat", {"session_id": "s-1", "messages": HIST})
    check("local reply echoes session", st == 200 and j["mode"] == "local" and j["reply"] and j["session_id"] == "s-1")
    sent = fake_seen[-1]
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
    check("mock page keeps what was said", st == 200 and j["mode"] == "mock" and j["body"] == "비가 와서 친구랑 우산을 썼어요." and j["title"] == "친구와 우산" and j["session_id"] == "s-2" and "support" not in j)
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
        ("친구랑 카페에서 이야기했어", "cafe", "stand", ["person", "person"]),
        ("학교 교실에서 수업을 들었어", "school", "stand", ["person"]),
        ("엄마랑 식당에 갔어", "restaurant", "stand", ["person", "person"]),
        ("가족이랑 식당에 갔어", "restaurant", "stand", ["person", "person", "person"]),
        ("가족과 엄마 아빠 동생이랑 바다에 갔어", "sea", "stand", ["person"] * 4),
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

# 1-4) 지난 기록을 로컬 모델의 문맥으로 넘긴다 (요청 제한을 피해 서버를 따로 띄운다)
p = start(18111, {})
try:
    check("chat goes to the local model gemma3:4b with the system prompt", sent["model"] == "gemma3:4b"
          and sent["messages"][0]["role"] == "system" and "이 기기에 저장해 둔 지난 기록" not in sent["messages"][0]["content"])
    memories =[{"date": "2026-12-02", "title": "면접 준비", "text": "내일 오전에 면접이 있어서 떨렸다."}]
    st, j = call(18111, "/api/chat", {"messages": HIST, "memories": memories, "today": "2026-12-03"})
    system = fake_seen[-1]["messages"][0]["content"]
    check("related records reach the local model as context", st == 200 and "[지난 기록]" in system
          and "2026-12-02 「면접 준비」 내일 오전에 면접이" in system and "2026-12-03" in system)
    for bad in ([memories[0]] * 4, [{"date": "어제", "title": "x", "text": "y"}], [{**memories[0], "text": "가" * 601}], "x"):
        st, j = call(18111, "/api/chat", {"messages": HIST, "memories": bad}); check(f"bad memories -> 400: {str(bad)[:20]}", st == 400)
    st, j = call(18111, "/api/chat", {"messages": HIST, "today": "12/03"}); check("bad today -> 400", st == 400)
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
    # 기기 안 음성 답변 파일은 /voice/ 에서 이 컴퓨터의 브라우저에만 내려준다. 없으면 404 로 꺼진다.
    voice = ROOT / "voice_assets"
    con.request("HEAD", "/voice/supertonic-3/onnx/tts.json"); r = con.getresponse(); r.read()
    has_voice = (voice / "supertonic-3" / "onnx" / "tts.json").is_file()
    check("voice model is served only when downloaded", r.status == (200 if has_voice else 404))
    if (voice / "ort" / "ort.webgpu.min.mjs").is_file():
        con.request("HEAD", "/voice/ort/ort.webgpu.min.mjs"); r = con.getresponse(); r.read()
        check("voice runtime module has a JS type", r.getheader("content-type", "").startswith("text/javascript"))
        con.request("HEAD", "/voice/ort/ort-wasm-simd-threaded.wasm"); r = con.getresponse(); r.read()
        check("voice runtime wasm has the wasm type", r.getheader("content-type", "").startswith("application/wasm"))
    con.request("GET", "/voice/../app.py"); r = con.getresponse(); r.read()
    check("voice folder does not expose server files", r.status == 404)
    con.close()
finally:
    p.terminate()

# 1-0b) 비용 0원: 유료 API 키가 있어도 허락 없이는 mock 이다.
p = start(18108, {"ANTHROPIC_API_KEY": "sk-real-looking", "OPENAI_API_KEY": "sk-also"})
try:
    st, j = call(18108, "/api/health")
    check("paid keys are ignored", st == 200 and j["mode"] == "local" and j["provider"] == "ollama")
finally:
    p.terminate()

# 1-1) 다시 그리기 꾸미기 선택 (요청 제한을 피해 서버를 따로 띄운다)
p = start(18104, {})
try:
    told = [{"role": "user", "content": "동생이랑 다퉜어요."}]
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {}})
    check("decor defaults to the city", st == 200 and j["scene"]["background"] == "plain")
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {
        "place": "rainy_garden", "mood": "calm", "palette": "sage", "extras": ["butterfly", "house", "star"],
        "event": "케이크를 나눠 먹었다", "wish": "따뜻하게"}})
    sc = j["scene"]
    check("decor place uses existing motifs", st == 200 and sc["background"] == "park" and sc["weather"] == "rain" and len(sc["objects"]) <= 8)
    check("chosen palette reaches the scene", sc.get("palette") == "sage")
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"palette": "pastel"}})
    check("old palette names are refused", st == 400)
    check("decor event comes before decorations", "cake" in sc["objects"] and sc["objects"].index("cake") < sc["objects"].index("flower"))
    st, j = call(18104, "/api/scene", {"messages": [{"role": "user", "content": "혼자 걸었다"}], "decor": {"extras": ["butterfly", "house", "flower"]}})
    check("decor extras map to existing motifs", st == 200 and {"bird", "house", "flower"} <= set(j["scene"]["objects"]))
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"extras": ["star"]}})
    check("decor star draws a night sky", st == 200 and j["scene"]["weather"] == "night")
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"place": "moon"}}); check("unknown decor -> 400", st == 400)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"wish": "가" * 201}}); check("long decor wish -> 400", st == 400)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"extras": ["cat"]}}); check("unknown extra -> 400", st == 400)
    # 그림 테마의 배경(2026-12-07): 고른 배경이 그대로 그림의 배경이 된다.
    # (요청 수 제한에 걸리지 않게 규칙을 바로 부른다.)
    import decor as _decor
    for key in ("street", "cafe", "restaurant", "school", "office", "studio", "room", "park", "sea", "bus", "subway"):
        _d, _err = _decor.clean_decor({"place": key})
        _sc = _decor.apply_decor({"background": "plain", "weather": "clear", "objects": ["person", "bus"],
                                  "expression": "calm", "pose": "stand"}, _d, "")
        check(f"theme place {key} is drawn", _err is None and _sc["background"] == key)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"place": "school"}})
    check("theme place reaches /api/scene", st == 200 and j["scene"]["background"] == "school")
    # 자유 요청: 머리색·성별·인원·손에 든 물건·배경 물건이 일기의 기본값보다 앞선다.
    st, j = call(18104, "/api/scene", {"messages": [{"role": "user", "content": "친구 셋이랑 밥 먹었다"}], "decor": {
        "wish": "금발 여자 둘이 손에 떡볶이와 텀블러를 들고 있고 벽에 시계"}})
    sc = j["scene"]
    check("wish people override the diary", st == 200 and sc["objects"].count("person") == 2
          and sc["genders"] == ["f", "f"] and sc["hair"] == "blonde")
    check("wish held items come first", sc["held"] == ["tteokbokki", "tumbler"]
          and sc["objects"][2:5] == ["tteokbokki", "tumbler", "clock"] and "food" not in sc["objects"])
    check("all supported wish -> no unmet note", "unmet" not in sc)
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"wish": "하늘을 나는 고래와 무지개, 빨간 원피스"}})
    sc = j["scene"]
    check("unsupported wish is reported, not dropped", st == 200 and any("고래" in n and "무지개" in n for n in sc["unmet"])
          and any("원피스" in n for n in sc["unmet"]) and sc["outfit"] == "red" and "dog" not in sc["objects"])
    st, j = call(18104, "/api/scene", {"messages": told, "decor": {"wish": "강의실에서 짧은 머리 남자 혼자"}})
    sc = j["scene"]
    check("wish place and hair length", st == 200 and sc["background"] == "school" and sc["hairLength"] == "short"
          and sc["objects"].count("person") == 1)
    # 자세: 자유 요청의 자세가 일기보다 앞서고, 그릴 수 없는 자세·조합은 알린다(서버를 거치지 않고 규칙만).
    import wish_rules as _wish
    _base = {"background": "school", "weather": "clear", "objects": ["person"], "expression": "calm", "pose": "stand"}
    _sc = _wish.apply_wish(_base, "침대에 누워 있다")
    check("wish lie in bed -> lie pose with a bed in the room", _sc["pose"] == "lie" and "bed" in _sc["objects"]
          and _sc["background"] == "room" and "unmet" not in _sc)
    check("wish squat / chair sit", _wish.apply_wish(_base, "쪼그려 앉아 있다")["pose"] == "squat"
          and _wish.apply_wish(_base, "의자에 앉아 있다")["pose"] == "sit")
    _sc = _wish.apply_wish(_base, "물구나무 서기")
    check("unsupported pose is reported, not silently replaced", any("물구나무" in n for n in _sc.get("unmet", []))
          and "tree" not in _sc["objects"])
    import decor as _dec
    check("unsupported pose words are not read as objects", "나무" not in _dec.mock_text("", {"event": "", "wish": "물구나무"}))
    _sc = _wish.apply_wish({**_base, "background": "bus"}, "누워 있다", place_chosen=True)
    check("lying in a bus is reported", any("버스" in n for n in _sc.get("unmet", [])))
    # 그릴 수 없는 요청: '{키워드}는 그릴 수 없는 그림이에요', 그릴 것이 없으면 그림을 바꾸지 않는다(blocked).
    _sc = _wish.apply_wish(_base, "고래")
    check("undrawable wish -> keyword notice and blocked", _sc.get("unmet") == ["고래는 그릴 수 없는 그림이에요"]
          and _sc.get("blocked") is True)
    _sc = _wish.apply_wish(_base, "빨간 옷에 고래")
    check("partly drawable wish is drawn, not blocked", _sc["outfit"] == "red" and "blocked" not in _sc
          and any("고래" in n for n in _sc["unmet"]))
    _d, _err = _dec.clean_decor({"wish": "야한 그림"})
    _sc = _dec.apply_decor(_base, _d, "")
    check("sexual wish is refused politely, not passed on", _err is None and _d["wish"] == "" and _sc["blocked"] is True
          and _sc["unmet"] == [_wish.SEXUAL_NOTE] and "야한" not in _dec.hints(_d))
    check("grades are not sexual", not _wish.sexual("성적표를 받았다"))
    _sc = _wish.apply_wish(_base, "여자 둘이 침대에 누워 있다")
    check("only one person lies down, reported", any("한 사람만" in n for n in _sc.get("unmet", [])))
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

# 2) 유료 설정과 키가 있어도 mock만 사용한다.
p = start(18109, {"NIGHTCALL_ALLOW_PAID": "1", "ANTHROPIC_API_KEY": "sk-test",
                  "OPENAI_API_KEY": "sk-test", "ANTHROPIC_BASE_URL": "http://127.0.0.1:1",
                  "OPENAI_BASE_URL": "http://127.0.0.1:1"})
try:
    st, j = call(18109, "/api/health")
    check("paid override cannot select a provider", st == 200 and j["mode"] == "local" and j["provider"] == "ollama")
    st, j = call(18109, "/api/chat", {"messages": [{"role": "user", "content": "안녕하세요"}]})
    check("paid credentials cannot leave the local model", st == 200 and j["mode"] == "local" and j["reply"]
          and fake_seen[-1]["model"] == "gemma3:4b")
finally:
    p.terminate()

# 3) Ollama 가 꺼져 있으면 알기 쉬운 한국어 안내를 돌려준다. 다른 컴퓨터 주소는 받지 않는다.
p = start(18110, {"NIGHTCALL_OLLAMA_URL": "http://127.0.0.1:9/api/chat"})
try:
    st, j = call(18110, "/api/health")
    check("health tells that Ollama is off", st == 200 and "Ollama" in j.get("notice", ""))
    st, j = call(18110, "/api/chat", {"messages": HIST})
    check("chat without Ollama -> 503 with a Korean notice", st == 503 and "Ollama" in j["error"] and "입력창" in j["error"])
    st, j = call(18110, "/api/page", {"messages": ENDED}); check("page still works without Ollama", st == 200)
finally:
    p.terminate()

# 4) 답을 만들어지는 대로 보낸다(NDJSON). 앱을 열면 로컬 AI 모델을 뒤에서 미리 올린다.
def stream_lines(port, payload):
    req = urllib.request.Request(f"http://127.0.0.1:{port}/api/chat", data=json.dumps(payload).encode(),
                                 headers={"content-type": "application/json"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, r.headers.get("content-type", ""), [json.loads(l) for l in r if l.strip()]
    except urllib.error.HTTPError as e:
        return e.code, e.headers.get("content-type", ""), [json.loads(e.read())]


seen = len(fake_seen)
# start() 가 서버를 기다리며 /api/health 를 부르므로, 미리 올리기는 그때 시작된다.
p = start(18112, {"NIGHTCALL_WARMUP": "1"})
try:
    st, j = call(18112, "/api/health")
    for _ in range(50):
        if len(fake_seen) > seen:
            break
        time.sleep(0.1)
    warm = fake_seen[seen] if len(fake_seen) > seen else {}
    check("health warms the local model up once in the background",
          st == 200 and warm.get("options", {}).get("num_predict") == 1 and warm.get("stream") is False
          and warm["messages"][0]["content"] == _providers.SYSTEM_PROMPT)
    call(18112, "/api/health"); time.sleep(0.3)
    check("warm-up is not repeated right away", len(fake_seen) == seen + 1)
    st, kind, lines = stream_lines(18112, {"session_id": "s-9", "messages": HIST, "stream": True})
    last = lines[-1] if lines else {}
    check("stream sends deltas then the final reply",
          st == 200 and "ndjson" in kind and any("delta" in l for l in lines)
          and last.get("session_id") == "s-9" and last.get("mode") == "local"
          and last.get("reply") == "".join(l["delta"] for l in lines if "delta" in l).strip()
          and fake_seen[-1]["stream"] is True)
    st, kind, lines = stream_lines(18112, {"messages": [{"role": "user", "content": "죽고 싶어요"}], "stream": True})
    check("streamed crisis reply still ends with 109", st == 200 and "109" in lines[-1].get("reply", ""))
    st, kind, lines = stream_lines(18112, {"messages": [], "stream": True})
    check("stream with bad input -> 400 json", st == 400 and "error" in lines[0])
    st, j = call(18112, "/api/chat", {"messages": HIST})
    check("without stream the reply comes at once as before", st == 200 and j["reply"])
finally:
    p.terminate()
p = start(18113, {"NIGHTCALL_OLLAMA_URL": "http://127.0.0.1:9/api/chat", "NIGHTCALL_WARMUP": "1"})
try:
    st, kind, lines = stream_lines(18113, {"messages": HIST, "stream": True})
    check("stream without Ollama -> 503 with a Korean notice", st == 503 and "Ollama" in lines[0]["error"])
finally:
    p.terminate()

# 5) Render/Gemini 무료 경로: 비밀 키는 서버에서만 쓰고, 429 뒤에는 프로세스 안에서 호출을 멈춘다.
from http.server import BaseHTTPRequestHandler as _BaseHandler, ThreadingHTTPServer as _HTTPServer
gemini_state = {"quota": False, "bad_json": False, "calls": 0, "key": None}

class _FakeGemini(_BaseHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        gemini_state["calls"] += 1
        gemini_state["key"] = self.headers.get("x-goog-api-key")
        raw_req = self.rfile.read(int(self.headers.get("content-length", "0")))
        req = json.loads(raw_req.decode("utf-8")) if raw_req else {}
        if gemini_state["quota"]:
            data = b'{"error":{"status":"RESOURCE_EXHAUSTED"}}'
            self.send_response(429); self.send_header("content-length", str(len(data)))
            self.end_headers(); self.wfile.write(data); return
        sys_text = req.get("systemInstruction", {}).get("parts", [{}])[0].get("text", "")
        if gemini_state["bad_json"]:
            reply_text = "not json"
        elif "일기 한 페이지와 실뜨기 장면으로 정리하는 작가" in sys_text:
            reply_text = json.dumps({
                "title": "비가 온 날 친구와 우산을 나눠 쓰고 걸었던 아주 길고 긴 제목이라 마흔 자가 넘어요",
                "body": "비가 와서 친구랑 우산 하나를 나눠 쓰고 걸었다.",
                "scene": {
                    "description": "우산을 쓰고 걷는 두 사람",
                    "background": "street",
                    "weather": "rain",
                    "objects": ["person", "umbrella", "unknown_thing"],
                    "expression": "smile",
                    "pose": "stand",
                },
            }, ensure_ascii=False)
        elif "실뜨기 장면을 정하는 작가" in sys_text:
            reply_text = json.dumps({
                "scene": {
                    "description": "카페에서 커피를 마시는 사람",
                    "background": "street",
                    "weather": "clear",
                    "objects": ["person", "cup", "rocket"],
                    "expression": "calm",
                    "pose": "stand",
                },
            }, ensure_ascii=False)
        else:
            reply_text = "오늘 이야기를 들려주셔서 고마워요."
        payload = json.dumps({"candidates": [{"content": {"parts": [{"text": reply_text}]}}]}, ensure_ascii=False)
        data = f"data: {payload}\n\n".encode("utf-8")
        self.send_response(200); self.send_header("content-type", "text/event-stream")
        self.send_header("content-length", str(len(data))); self.end_headers(); self.wfile.write(data)

_gemini_server = _HTTPServer(("127.0.0.1", 18191), _FakeGemini)
threading.Thread(target=_gemini_server.serve_forever, daemon=True).start()
p = start(18114, {"AI_PROVIDER": "gemini", "GEMINI_API_KEY": "test-secret",
                  "NIGHTCALL_GEMINI_URL": "http://127.0.0.1:18191/generate", "NIGHTCALL_WARMUP": "0"})
try:
    st, j = call(18114, "/api/health")
    check("Gemini server reports free provider without exposing its key",
          st == 200 and j["mode"] == "gemini-free" and "test-secret" not in json.dumps(j))
    st, j = call(18114, "/api/chat", {"messages": HIST})
    check("Gemini request streams text with server-only key", st == 200 and j["reply"]
          and gemini_state["key"] == "test-secret")
    st, j = call(18114, "/api/page", {"session_id": "g-1", "messages": ENDED})
    check("Gemini page uses AI text, caps title, and filters scene",
          st == 200 and j["mode"] == "gemini-free" and len(j["title"]) <= 40
          and j["body"] == "비가 와서 친구랑 우산 하나를 나눠 쓰고 걸었다."
          and j["scene"]["weather"] == "rain" and "umbrella" in j["scene"]["objects"]
          and "unknown_thing" not in j["scene"]["objects"]
          and j["scene"]["objects"].count("person") == 2)
    st, j = call(18114, "/api/page", {"messages": [{"role": "user", "content": "죽고 싶어요"}, {"role": "assistant", "content": "네"}]})
    check("Gemini page keeps crisis 109 notice", st == 200 and j["mode"] == "gemini-free" and "109" in j["support"])
    st, j = call(18114, "/api/scene", {"messages": [{"role": "user", "content": "카페에서 커피 마셨다"}]})
    check("Gemini scene filters objects and fits diary place",
          st == 200 and j["mode"] == "gemini-free" and j["scene"]["background"] == "cafe"
          and "cup" in j["scene"]["objects"] and "rocket" not in j["scene"]["objects"])
    st, j = call(18114, "/api/scene", {"messages": [{"role": "user", "content": "혼자 밥 먹었다"}], "decor": {
        "place": "school", "palette": "sage", "wish": "금발 여자 둘이 떡볶이를 들고"}})
    sc = j["scene"]
    check("Gemini scene applies decor and wish rules after AI",
          st == 200 and j["mode"] == "gemini-free" and sc["background"] == "school"
          and sc.get("palette") == "sage" and sc.get("hair") == "blonde"
          and sc.get("genders") == ["f", "f"] and sc.get("held") == ["tteokbokki"])
    before_sexual = gemini_state["calls"]
    st, j = call(18114, "/api/scene", {"messages": HIST, "decor": {"wish": "야한 그림"}})
    check("Gemini scene never sends sexual wish to AI",
          st == 200 and j["mode"] == "mock" and gemini_state["calls"] == before_sexual
          and j["scene"].get("blocked") is True)
    gemini_state["bad_json"] = True
    st, j = call(18114, "/api/page", {"messages": ENDED})
    check("Gemini bad JSON page falls back to mock rules", st == 200 and j["mode"] == "mock" and j["body"])
    st, j = call(18114, "/api/scene", {"messages": ENDED})
    check("Gemini bad JSON scene falls back to mock rules", st == 200 and j["mode"] == "mock" and j["scene"])
    gemini_state["bad_json"] = False
    gemini_state["quota"] = True
    st, j = call(18114, "/api/chat", {"messages": HIST})
    first_quota_calls = gemini_state["calls"]
    st2, j2 = call(18114, "/api/chat", {"messages": HIST})
    check("Gemini quota exhaustion blocks later upstream requests",
          st == 429 and "한도" in j["error"] and st2 == 429 and gemini_state["calls"] == first_quota_calls)
    st, j = call(18114, "/api/page", {"messages": ENDED})
    check("Gemini quota exhaustion falls back page to mock without upstream call",
          st == 200 and j["mode"] == "mock" and gemini_state["calls"] == first_quota_calls)
    st, j = call(18114, "/api/scene", {"messages": ENDED})
    check("Gemini quota exhaustion falls back scene to mock without upstream call",
          st == 200 and j["mode"] == "mock" and gemini_state["calls"] == first_quota_calls)
    st, j = call(18114, "/api/health")
    check("health discloses quota stop", st == 200 and "한도" in j.get("notice", ""))
finally:
    p.terminate()
    _gemini_server.shutdown()

import os as _os
_os.environ["NIGHTCALL_OLLAMA_URL"] = "http://example.com/api/chat"
check("remote Ollama address is refused", _providers.ollama_url() == "http://localhost:11434/api/chat")
sys.exit(1 if check.failed else 0)
