"""그림 테마·다시 그리기의 '자유 요청'에서 그릴 수 있는 장면 조건을 읽는다(2026-12-07 사용자 요청).

무료 규칙(정규식)으로만 읽는다. 읽은 조건은 일기에서 고른 기본 장면보다 앞선다.
- 인물: 머리색, 머리 길이, 성별, 인원수, 옷 색
- 손에 든 물건(떡볶이·텀블러 등), 배경의 물건(시계·화분·액자·조명), 동물, 장소
그릴 수 없는 말은 조용히 버리지 않고 scene["unmet"]에 담아 앱이 안내한다.
"""
import re

import mock_story
from scene_rules import named_places

MAX_PEOPLE = 4

# 성적인 요청(2026-12-07 사용자 요청). 말을 되풀이하지 않고 정중하게 안내하고, 요청은 그림에 쓰지 않는다.
SEXUAL = re.compile(r"야한|야하게|섹스|섹시|성관계|성행위|성적인|성적으로|알몸|나체|누드|벗은\s*몸|헐벗|음란|외설|19금|선정적|"
                    r"야동|포르노|자위하|자위행위|애무|속옷만|가슴\s*노출|노출\s*(?:심한|많은)")
SEXUAL_NOTE = "성적인 내용이 담긴 요청은 그릴 수 없는 그림이에요. 양해 부탁드려요."


def sexual(wish):
    return bool(SEXUAL.search(wish or ""))


def cannot_draw(words):
    """'{키워드}는 그릴 수 없는 그림이에요'. 받침에 따라 은/는을 붙인다."""
    words = [w for w in words if w]
    if not words:
        return ""
    last = words[-1][-1]
    has_final = "가" <= last <= "힣" and (ord(last) - 0xAC00) % 28 != 0
    return f"{', '.join(words)}{'은' if has_final else '는'} 그릴 수 없는 그림이에요"


MAX_OBJECTS = 12
MAX_HELD = 4

# 색 이름. 머리와 옷에 같이 쓴다. 값은 앱(lib/features/stitch/figures.dart)의 색 이름과 같다.
COLORS = [
    ("black", r"검은|검정|까만|까망|블랙"),
    ("navy", r"남색|네이비|곤색"),
    ("brown", r"갈색|밤색|브라운|초코"),
    ("beige", r"베이지|아이보리|크림색"),
    ("blonde", r"금색|노란|노랑|블론드|골드"),
    ("red", r"빨간|빨강|붉은|레드|와인색"),
    ("pink", r"분홍|핑크"),
    ("white", r"흰|하얀|하양|화이트"),
    ("grey", r"회색|은색|잿빛|그레이"),
    ("blue", r"파란|파랑|하늘색|블루"),
    ("green", r"초록|녹색|연두|그린|카키"),
    ("purple", r"보라|퍼플|라벤더"),
]
_COLOR = "|".join(f"(?:{p})" for _, p in COLORS)
_HAIR_WORD = r"(?:머리카락|머리|헤어|단발|장발)"
_CLOTH_WORD = (r"(?:옷|코트|셔츠|티셔츠|니트|후드티|후드|원피스|재킷|자켓|점퍼|패딩|스웨터|가디건|"
               r"블라우스|정장|치마|바지|교복|한복|트렌치)")
# 모양까지 바꿔 그릴 수는 없는 옷. 색만 반영하고 안내한다.
_SHAPED_CLOTHES = re.compile(r"원피스|치마|정장|교복|한복|트렌치")
_HAIR_ONLY = {"금발": "blonde", "흑발": "black", "은발": "grey", "백발": "white", "갈발": "brown"}

MALE = r"남자친구|남친|남자|남성|남학생|소년|남자아이|아저씨|할아버지|오빠|아빠|아버지|(?<![가-힣])형(?=[이과랑하은도]|\s|$)"
FEMALE = r"여자친구|여친|여자|여성|여학생|소녀|여자아이|아줌마|아주머니|할머니|언니|누나|엄마|어머니"
_COUNT = r"(한|두|세|네|하나|둘|셋|넷|[1-4])\s*(?:명|사람)?"
NUMBERS = {"한": 1, "하나": 1, "두": 2, "둘": 2, "세": 3, "셋": 3, "네": 4, "넷": 4,
           "1": 1, "2": 2, "3": 3, "4": 4}

# 손에 들 수 있는 것. 앞에 있을수록 구체적이다. 값은 앱의 도안 이름이다.
HELD = [
    *mock_story.FOOD_WORDS,
    ("cake", r"케이크|케익"),
    ("tumbler", r"텀블러|보온병|물병"),
    ("cup", r"커피|라떼|아메리카노|음료|컵|찻잔|차 한 잔|주스|버블티"),
    ("flower", r"꽃다발|꽃"),
    ("book", r"(?<!산)책|노트|공책"),
    ("phone", r"휴대폰|핸드폰|스마트폰|폰"),
    ("laptop", r"노트북"),
    ("gift", r"선물"),
    ("ball", r"공(?![부원연항장간])"),
    ("food", r"밥|도시락|음식|간식"),
]
# 손에 들지 않고 장면에 놓는 것.
PROPS = [
    ("clock", r"시계"),
    ("plant", r"화분|식물|선인장"),
    ("frame", r"액자|그림 한 점|포스터"),
    ("lamp", r"조명|스탠드|전등|램프|가로등"),
    ("umbrella", r"우산"),
    ("balloon", r"풍선"),
    ("heart", r"하트"),
    ("note", r"음표|노래|음악"),
    ("tree", r"나무"),
    ("house", r"집(?![에중])"),
    ("bicycle", r"자전거"),
    ("car", r"자동차|(?<![가-힣])차(?=[가를와랑]|\s|$)"),
    ("bus", r"버스(?! 안)"),
    ("bed", r"침대"),
    ("bird", r"새(?=[가를와랑]|\s|$)|참새|비둘기"),
]
PROP_NAMES = {"clock": "시계", "plant": "화분", "frame": "액자", "lamp": "조명", "balloon": "풍선",
              "heart": "하트", "note": "음표", "tree": "나무", "house": "집", "bicycle": "자전거",
              "car": "자동차", "bus": "버스", "bed": "침대", "bird": "새"}
# 읽기만 하고 따로 그리지 않아도 되는 말(장면 안에 이미 담기는 말, 조사·동사 같은 말).
_KNOWN_EXTRA = [
    r"손에|양손|한 손|들고|들어|쥐고|안고|먹고|마시고|있는|있고|있어|있게|서 있|앉아|누워|입은|입고|쓴|쓰고",
    r"배경|뒤에|뒤쪽|옆에|앞에|벽에|위에|아래|안에|그려|그리|넣어|해줘|해 줘|주세요|줘",
    r"사람|인물|모두|같이|함께|나란히|그리고|하고|머리|옷|명이|명과|명만|마리",
    r"분위기|느낌|스타일|예쁘|귀엽|따뜻|차분|밝게|밝은|어둡|은은|잔잔|포근|로맨틱|시크|미니멀|몽환",
    r"오늘|하루|장면|모습|순간|조금|많이|크게|작게|정도",
]
# 그릴 수 있는 자세(2026-12-07 사용자 요청). 이 밖의 자세는 다른 자세로 조용히 바꾸지 않고 알린다.
POSE_LABELS = {"stand": "서 있는", "sit": "의자에 앉은", "squat": "쪼그려 앉은",
               "lie": "엎드려 누운", "dance": "춤추는"}
UNSUPPORTED_POSES = [
    ("물구나무", r"물구나무"),
    ("달리기·점프", r"달리|달려|뛰어|뛰는|점프"),
    ("무릎 꿇기", r"무릎\s*꿇"),
    ("요가·스트레칭", r"요가|스트레칭"),
    ("기대기", r"기대어|기대고 있|기댄|기대 서"),
    ("업기·안기", r"업고|업힌|업혀|안고 있|안긴|안아|포옹"),
    ("수영", r"수영"),
    ("등 대고 눕기", r"바로 누|등을 대고|대자로|옆으로 누"),
]
_KNOWN_EXTRA = _KNOWN_EXTRA + [r"의자|벤치|침대|돗자리|자세|서기|서서|엎드"] + [p for _, p in UNSUPPORTED_POSES]

_PARTICLE = re.compile(r"(으로|에서|에게|한테|이랑|하고|까지|부터|처럼|같이|이|가|을|를|은|는|와|과|랑|에|로|도|의|만)$")
# 동사·형용사로 끝나는 낱말(그리다·나는·있어요 등). 그림에 넣을 대상이 아니다.
_VERBISH = re.compile(r"(다|요|줘|고|게|서|며|면|던|는|운|된|있|없|죠|네)$")


def _number(word):
    return NUMBERS.get(word)


def _color_of(word):
    return next((name for name, pattern in COLORS if re.fullmatch(pattern, word)), None)


def hair(wish):
    """(머리색, 머리 길이). 말하지 않았으면 None."""
    color = None
    found = re.search(rf"({_COLOR})\s*색?\s*(?:의\s*)?(?:긴\s*|짧은\s*)?{_HAIR_WORD}", wish)
    if found:
        color = _color_of(found.group(1))
    else:
        only = re.search("|".join(_HAIR_ONLY), wish)
        if only:
            color = _HAIR_ONLY[only.group(0)]
    length = None
    if re.search(r"긴\s*머리|장발|롱헤어|머리가 긴|긴 생머리", wish):
        length = "long"
    elif re.search(r"짧은\s*머리|단발|숏컷|커트 머리|머리가 짧은|짧게 자른", wish):
        length = "short"
    return color, length


def outfit(wish):
    """(옷 색, 모양을 못 그린 옷 이름 목록)."""
    color = None
    found = re.search(rf"({_COLOR})\s*색?\s*(?:의\s*)?{_CLOTH_WORD}", wish)
    if found:
        color = _color_of(found.group(1))
    shapes = list(dict.fromkeys(m.group(0) for m in _SHAPED_CLOTHES.finditer(wish)))
    return color, shapes


def people(wish):
    """(성별 목록, 전체 인원). 성별은 'm'·'f'. 말하지 않았으면 ([], None)."""
    genders = []
    for match in re.finditer(rf"({MALE}|{FEMALE})(?:\s*{_COUNT})?", wish):
        word, count = match.group(1), match.group(2)
        n = _number(count) if count else 1
        genders += ["m" if re.fullmatch(MALE, word) else "f"] * (n or 1)
    total = None
    together = re.search(r"(둘|셋|넷)이서|(두|세|네|[2-4])\s*(?:명|사람)(?:이서)?", wish)
    if re.search(r"혼자|한 명만|1인", wish):
        total = 1
    elif together:
        total = _number(together.group(1) or together.group(2))
    if total is None and genders:
        total = len(genders)
    if total is not None:
        total = max(1, min(total, MAX_PEOPLE))
        genders = genders[:total]
    return genders, total


def _found(table, wish):
    out = []
    for name, pattern in table:
        if re.search(pattern, wish) and name not in out:
            out.append(name)
    return out


def held(wish):
    """손에 드는 것. 음식이 구체적이면 그냥 '음식'은 빼고, 꽃다발은 꽃 하나로 센다."""
    names = _found(HELD, wish)
    if "food" in names and len(names) > 1:
        names.remove("food")
    return names[:MAX_HELD]


def props(wish):
    return _found(PROPS, wish)


def _known_patterns():
    tables = [p for _, p in COLORS] + [p for _, p in HELD] + [p for _, p in PROPS]
    tables += [p for _, p in mock_story.BACKGROUND_WORDS] + [p for _, p in mock_story.WEATHER_WORDS]
    tables += [p for _, p in mock_story.ANIMAL_WORDS] + [p for _, p in mock_story.POSE_WORDS]
    tables += [p for _, p in mock_story.EXPRESSION_WORDS] + [p for _, p in mock_story.OBJECT_WORDS]
    tables += [MALE, FEMALE, mock_story.COMPANION, _HAIR_WORD, _CLOTH_WORD, _COUNT, "|".join(_HAIR_ONLY),
               r"강의실|교실|식당|연습실|내 방|공원|숲|바다|거리|길|지하철|버스|밤하늘|하늘|별|달|눈|비",
               r"긴|짧은|장발|단발|혼자|둘이서|셋이서|넷이서"]
    tables += _KNOWN_EXTRA
    return re.compile("|".join(f"(?:{p})" for p in tables))


_KNOWN = _known_patterns()


def unmet(wish):
    """읽지 못한 말. 띄어쓴 낱말마다 조사를 떼고, 알아본 말로 시작하지 않는 명사만 남긴다."""
    words = []
    for raw in re.findall(r"[가-힣A-Za-z]+", wish):
        if _KNOWN.match(raw):
            continue
        word = _PARTICLE.sub("", raw)
        if len(word) < 2 or _KNOWN.match(word) or _VERBISH.search(raw):
            continue
        if word not in words:
            words.append(word)
    return words[:5]


def apply_wish(scene, wish, place_chosen=False):
    """자유 요청을 장면에 덮는다. 사용자가 적은 조건이 일기에서 고른 기본값보다 앞선다.

    place_chosen: 배경을 패널에서 직접 골랐으면 자유 요청의 장소로 바꾸지 않는다.
    """
    scene = dict(scene)
    before = dict(scene)
    notes = []
    places = named_places(wish)
    if places and not place_chosen:
        scene["background"] = places[0]

    color, length = hair(wish)
    if color:
        scene["hair"] = color
    if length:
        scene["hairLength"] = length
    cloth, shapes = outfit(wish)
    if cloth:
        scene["outfit"] = cloth
    if shapes:
        notes.append(cannot_draw(shapes))

    genders, total = people(wish)
    objects = list(scene["objects"])
    if total is not None:
        objects = [o for o in objects if o != "person"]
        objects = ["person"] * total + objects
    if genders:
        scene["genders"] = genders

    # 말한 동물은 말한 수만큼. 일기의 동물 수보다 앞선다.
    for name, n in mock_story.animal_counts(wish):
        objects = [o for o in objects if o != name]
        persons = objects.count("person")
        objects = objects[:persons] + [name] * n + objects[persons:]

    # 그릴 수 없는 자세의 말(물구나무 등)은 물건으로 읽지 않는다.
    things = without_unsupported_poses(wish)
    hand = held(things)
    if hand:
        scene["held"] = hand
    extra = props(things)
    # 사람·동물 다음에 자유 요청의 물건을 두어, 수가 넘쳐도 요청한 것이 먼저 남는다.
    lead = [o for o in objects if o == "person" or o in dict(mock_story.ANIMAL_WORDS)]
    rest = [o for o in objects if o not in lead]
    wished = [o for o in hand + extra if o not in lead]
    ordered = lead + wished + [o for o in rest if o not in wished]
    if hand and "food" in ordered and any(h != "food" for h in hand):
        ordered.remove("food")  # 구체적인 음식을 말했으면 일반 음식 그림은 빼고 그 음식을 그린다.
    if len(ordered) > MAX_OBJECTS:
        dropped = [o for o in wished if o not in ordered[:MAX_OBJECTS]]
        if dropped:
            notes.append("요청한 물건이 많아 일부는 넣지 못했어요")
        ordered = ordered[:MAX_OBJECTS]
    scene["objects"] = ordered

    inside = scene["background"] in ("room", "studio", "cafe", "school", "restaurant")
    if scene["background"] in ("bus", "subway"):
        hidden = [p for p in extra if p != "umbrella"]
        if hidden:
            notes.append("버스·지하철 안의 " + cannot_draw([PROP_NAMES.get(p, p) for p in hidden]))
    elif inside:
        hidden = [p for p in extra if p in ("tree", "house")]
        if hidden:
            notes.append("실내의 " + cannot_draw([PROP_NAMES[p] for p in hidden]))

    notes += _pose(scene, wish, objects=scene["objects"])

    words = unmet(wish)
    if words:
        notes.append(cannot_draw(words))
    if notes:
        scene["unmet"] = notes
    # 요청에서 그릴 수 있는 것이 하나도 없으면 다른 그림으로 바꾸지 않는다. 앱은 지금 그림을 그대로 두고 안내만 한다.
    if words and {k: v for k, v in scene.items() if k != "unmet"} == before:
        scene["blocked"] = True
    return scene


def without_unsupported_poses(wish):
    """그릴 수 없는 자세의 말을 지운 요청. 물구나무의 '나무'를 나무로 읽지 않게 한다."""
    return re.sub("|".join(p for _, p in UNSUPPORTED_POSES), " ", wish)


def _pose(scene, wish, objects):
    """자유 요청의 자세를 장면에 넣고, 그릴 수 없는 자세·조합은 안내 문장으로 돌려준다."""
    notes = []
    wanted = mock_story._first(mock_story.POSE_WORDS, wish, None)
    missing = [name for name, pattern in UNSUPPORTED_POSES if re.search(pattern, wish)]
    if wanted:
        scene["pose"] = wanted
    pose = scene.get("pose", "stand")
    if missing:
        notes.append(cannot_draw(missing))
    if not wanted:
        return notes
    if scene["background"] in ("bus", "subway") and wanted in ("lie", "squat", "dance"):
        notes.append(f"버스·지하철 안에서 {POSE_LABELS[wanted]} 모습은 그릴 수 없는 그림이에요")
    elif wanted == "lie":
        if re.search(r"침대", wish) and "bed" not in objects:
            persons = objects.count("person")
            scene["objects"] = (objects[:persons] + ["bed"] + objects[persons:])[:MAX_OBJECTS]
        if objects.count("person") > 1:
            notes.append("누운 모습은 한 사람만 그려요. 다른 사람은 곁에 서 있어요")
    return notes
