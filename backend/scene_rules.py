"""장면을 마지막으로 다듬는 규칙. AI와 임시 응답 모두 이 단계를 거친다.

일기에 장소가 분명히 나왔는데 다른 곳이 골라졌으면 일기의 장소로 바로잡는다.
최종 장면은 개발 로그에 남겨, 일기의 장소·사건이 들어갔는지 확인할 수 있게 한다.
"""
import json
import logging
import re

from prompts import EXPRESSIONS

log = logging.getLogger("nightcall")

# 일기에 이 말이 있으면 그 장소가 분명히 나온 것으로 본다. 위에 있을수록 구체적인 장소다.
PLACE_WORDS = [
    ("bus", re.compile(r"버스")),
    ("subway", re.compile(r"지하철|전철")),
    ("cafe", re.compile(r"카페|커피숍")),
    ("sea", re.compile(r"바다|해변|해수욕")),
    ("school", re.compile(r"학교|교실")),
    ("office", re.compile(r"회사|사무실")),
    ("park", re.compile(r"공원|정원")),
]
VEHICLES = ("bus", "subway")


def named_places(text):
    """일기에 나온 장소들. 먼저 나온 순서."""
    found = []
    for name, pattern in PLACE_WORDS:
        match = pattern.search(text)
        if match:
            found.append((match.start(), name))
    return [name for _, name in sorted(found)]


def fit_scene(scene, text):
    """골라진 장소가 일기에 나온 장소가 아니면, 일기에 먼저 나온 장소로 바꾼다."""
    scene = dict(scene)
    places = named_places(text)
    if places and scene["background"] not in places:
        scene["background"] = places[0]
    if scene["background"] in VEHICLES:
        # 버스·지하철은 배경이다. 그 안에 버스 도안을 또 그리지 않는다.
        scene["objects"] = [o for o in scene["objects"] if o != "bus"] or ["person"]
    if scene.get("expression") not in EXPRESSIONS:
        scene["expression"] = "calm"
    scene["dreamy"] = bool(scene.get("dreamy"))
    return scene


def log_scene(kind, session_id, scene):
    """그림으로 넘어가는 최종 장면. 일기 원문은 남기지 않는다."""
    log.info("scene %s session=%s %s", kind, session_id or "-",
             json.dumps(scene, ensure_ascii=False))
