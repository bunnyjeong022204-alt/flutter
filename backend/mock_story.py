"""API 키가 없을 때 쓰는 임시 글·장면. 낱말 몇 개를 찾아 도안을 고를 뿐이고, 글은 말한 그대로 잇는다."""
import re

BACKGROUND_WORDS = [
    # 춤을 춘 곳은 연습실 안을 그린다(학원·연습실이어도 춤이 나오면 여기).
    ("studio", r"댄스|춤|안무|발레|연습실"),
    ("bus", r"버스"),
    ("subway", r"지하철|전철"),
    ("cafe", r"카페|커피숍"),
    ("restaurant", r"식당|음식점|레스토랑|밥집|맛집|외식"),
    ("sea", r"바다|해변|해수욕"),
    ("park", r"공원|산책"),
    ("school", r"학교|교실|강의실|수업|학원"),
    ("office", r"회사|사무실|출근|회의|발표"),
    ("street", r"길에|가는 길|퇴근|걸었|걸어"),
    ("room", r"집에서|집에 |방에|방에서|침대|누워|누웠|낮잠"),
]
# 인물의 자세. 사용자가 말한 상황에서만 고른다. 없으면 서 있다.
# 쪼그려 앉기는 '앉'보다 먼저 찾는다. 누운 모습은 침대(밖이면 돗자리)에 엎드린 모습이다.
POSE_WORDS = [
    ("lie", r"누워|누웠|눕|엎드려|엎드렸|엎드린|침대에|침대 위|낮잠|잠들|뒹굴"),
    ("dance", r"춤|댄스|안무|발레"),
    ("squat", r"쪼그려|쪼그리|쪼그린|쭈그려|쭈그리|쭈그린|웅크"),
    ("sit", r"앉아|앉았|앉고|앉은|의자에"),
]
# 그림에 세는 동물. 같은 이름이 여러 번이면 여러 마리를 그린다.
ANIMAL_WORDS = [
    ("dog", r"강아지|반려견|멍멍이|(?<![가-힣])개(?=[가는를와랑도]|\s|$)"),
    ("cat", r"고양이|냥이"),
    ("rabbit", r"토끼"),
    ("deer", r"사슴|고라니"),
]
NUMBERS = {"한": 1, "하나": 1, "두": 2, "둘": 2, "세": 3, "셋": 3, "네": 4, "넷": 4,
           "다섯": 5, "1": 1, "2": 2, "3": 3, "4": 4, "5": 5}
MAX_PEOPLE = 4
MAX_ANIMALS = 4
WEATHER_WORDS = [
    ("rain", r"비가|비 오|비 왔|비오|빗|우산|장마"),
    ("snow", r"눈이 (오|와|왔|내)|첫눈|함박눈"),
    ("night", r"밤|별|달빛"),
    ("sun", r"맑|햇살|햇빛|날씨가 좋"),
    ("cloud", r"흐리|흐렸|구름"),
]
EXPRESSION_WORDS = [
    ("angry", r"화났|화가 났|짜증|싸웠|다퉜|열받"),
    ("surprised", r"놀랐|놀라|깜짝"),
    ("sleepy", r"졸려|졸렸|피곤|잠들|낮잠|하품"),
    ("sad", r"슬펐|슬프|속상|울었|우울|서운"),
    ("smile", r"웃었|웃으|웃겨|웃음|즐거|재밌|재미있|신났|신나|행복|기뻤|좋았|설렜|맛있"),
]
# 구체적인 음식. 일기나 자유 요청에 나오면 그 음식 모양으로 그린다(2026-12-07 사용자 요청).
# 이름은 앱의 도안 이름(lib/features/stitch/objects.dart)과 같다. 앞에 있을수록 먼저 고른다.
FOOD_WORDS = [
    ("tteokbokki", r"떡볶이|떡꼬치"),
    ("gimbap", r"김밥"),
    ("noodles", r"라면|국수|우동|짜장면|짬뽕|냉면|파스타|스파게티|쌀국수"),
    ("pizza", r"피자"),
    ("burger", r"햄버거|버거"),
    ("chicken", r"치킨|통닭|닭다리"),
    ("sushi", r"초밥|스시"),
    ("stew", r"찌개|국밥|전골|감자탕|삼계탕|곰탕"),
    ("bread", r"빵|크루아상|베이글|샌드위치|토스트"),
    ("icecream", r"아이스크림|소프트콘|젤라또"),
    ("donut", r"도넛|도너츠"),
    ("fruit", r"과일|사과|딸기|귤|바나나|수박|복숭아"),
]
COMPANION = r"친구|엄마|아빠|할머니|할아버지|아저씨|아주머니|이모|삼촌|기사님|동생|언니|오빠|누나|선배|후배|동료|사람|연인|애인|가족|선생"
OBJECT_WORDS = [
    ("umbrella", r"우산"),
    ("cat", r"고양이"),
    ("dog", r"강아지|반려견"),
    ("rabbit", r"토끼"),
    ("deer", r"사슴|고라니"),
    ("bird", r"새를|새가|참새|비둘기|까치"),
    ("cake", r"케이크|생일"),
    ("gift", r"선물"),
    ("tumbler", r"텀블러|보온병"),
    ("cup", r"커피|라떼|음료|카페|차를 마"),
    *FOOD_WORDS,
    ("food", r"밥|점심|저녁|아침|먹|맛있"),
    ("laptop", r"노트북|컴퓨터|발표|회의|과제"),
    ("book", r"(?<!산)책|공부|시험|도서"),
    ("flower", r"꽃"),
    ("bus", r"버스"),
    ("car", r"자동차|운전|차를 타"),
    ("bicycle", r"자전거"),
    ("ball", r"축구|농구|야구|공놀이"),
    ("note", r"노래|음악|콘서트"),
    ("phone", r"전화|휴대폰|핸드폰"),
    ("balloon", r"축제|파티|놀이공원"),
    ("bed", r"잠을|잤|침대|낮잠"),
    ("tree", r"나무|공원|숲|등산"),
    ("house", r"집"),
    ("heart", r"좋아|좋았|사랑|설레|고마|감사|행복"),
]
TITLES = {"cafe": "카페에서 있었던 일", "sea": "바다에 다녀온 날", "park": "산책길의 하루",
          "school": "학교에서의 하루", "office": "일터에서의 하루", "street": "길 위에서 만난 순간",
          "room": "집에서 보낸 시간", "bus": "버스 안에서", "subway": "지하철에서", "plain": "오늘의 이야기"}


# 제목에 쓸 핵심 낱말. 사용자가 말한 낱말만 쓰고, 말하지 않은 행동이나 감정은 붙이지 않는다.
# 앞에 있을수록 먼저 고른다(하루의 사건 → 사물).
TOPIC_WORDS = [
    ("생일", r"생일"), ("면접", r"면접"), ("시험", r"시험"), ("발표", r"발표"),
    ("여행", r"여행"), ("첫눈", r"첫눈"), ("졸업", r"졸업"), ("입학", r"입학"),
    ("이사", r"이사(를|했|하|간|갔)"), ("공연", r"콘서트|공연"), ("영화", r"영화"),
    ("데이트", r"데이트"), ("다툼", r"싸웠|싸움|다퉜|다툼"), ("병원", r"병원"),
    ("우산", r"우산"), ("고양이", r"고양이"), ("강아지", r"강아지|반려견"),
    ("케이크", r"케이크"), ("선물", r"선물"), ("꽃", r"꽃"), ("커피", r"커피|라떼"),
    ("자전거", r"자전거"), ("음악", r"노래|음악"), ("산책", r"산책"),
]
# 함께한 사람. '사람'처럼 누구인지 모르는 말은 제목에 쓰지 않는다.
PEOPLE_WORDS = [
    r"남자친구|여자친구|친구", r"엄마|어머니", r"아빠|아버지", r"할머니", r"할아버지", r"동생",
    r"언니", r"오빠", r"누나", r"(?<![가-힣])형(?=이|과|하고|이랑|랑|한테|은|도)", r"선배",
    r"후배", r"동료", r"선생님|선생", r"가족", r"연인|애인",
]
# 사용자가 실제로 말한 장소. 아무 장소도 없을 때 그림이 고르는 기본 배경은 제목에 쓰지 않는다.
# 그림의 배경 낱말(산책·발표 등)과 달리 장소 이름을 직접 말했을 때만 쓴다.
PLACE_WORDS = [
    ("bus", r"버스"), ("subway", r"지하철|전철"), ("cafe", r"카페|커피숍"),
    ("sea", r"바다|해변"), ("park", r"공원"), ("school", r"학교|교실"),
    ("office", r"회사|사무실"), ("room", r"집에서|집에|우리 집|방에"),
]
PLACE_NAMES = {"bus": "버스", "subway": "지하철", "cafe": "카페", "sea": "바다", "park": "공원",
               "school": "학교", "office": "회사", "room": "집"}
DEFAULT_TITLE = "오늘의 이야기"
# 첫 문장을 제목으로 쓸 때 앞에서 덜어낼 말.
_LEAD = re.compile(r"^(오늘은?|어제는?|아까|그냥|사실은?|있잖아요?|저기요?|음+|어+)(?=[\s,.…~]|$)[\s,.…~]*")


def _person(text):
    """함께한 사람을 사용자가 부른 그대로(예: 어머니) 돌려준다."""
    for pattern in PEOPLE_WORDS:
        found = re.search(pattern, text)
        if found:
            return "선생님" if found.group(0) == "선생" else found.group(0)
    return None


def _with(name):
    """받침이 있으면 '과', 없으면 '와'."""
    last = name[-1]
    if "가" <= last <= "힣":
        return name + ("과" if (ord(last) - 0xAC00) % 28 else "와")
    return name + "와"


def _first_clause(said):
    """이야기가 담긴 첫 말의 첫 문장. 제목으로 쓰기에 길면 쓰지 않는다."""
    for line in said:
        line = " ".join(line.split())
        sentence = re.split(r"(?<=[.!?…~])\s", line, maxsplit=1)[0].rstrip(".!?…~ ")
        while (trimmed := _LEAD.sub("", sentence).strip()) != sentence:
            sentence = trimmed
        if len(sentence) >= 4:
            return sentence if len(sentence) <= 20 else ""
    return ""


def title(said):
    """말한 내용에 맞는 짧은 제목. 무료 규칙이라 사용자가 말한 낱말만 이어 붙인다.

    said: 사용자가 한 말의 목록. 고를 낱말이 없으면 첫 문장을, 그것도 없으면 기본 제목을 쓴다.
    """
    text = " ".join(said)
    topic = _first(TOPIC_WORDS, text, None)
    who = _person(text)
    place_key = _first(PLACE_WORDS, text, None)
    place = PLACE_NAMES.get(place_key)
    if topic and who:
        return f"{_with(who)} {topic}"
    if topic and place:
        return f"{place}에서의 {topic}"
    if topic:
        return f"{topic} 이야기"
    if who and place:
        return f"{_with(who)} {place}에서"
    if place:
        return TITLES[place_key]
    if who:
        return f"{who} 이야기"
    return _first_clause(said) or DEFAULT_TITLE


def _first(table, text, default):
    return next((name for name, pattern in table if re.search(pattern, text)), default)


def _number(word):
    return NUMBERS.get(word)


def animal_counts(text):
    """[(이름, 수)]. "강아지 두 마리", "두 마리의 강아지", "강아지들"을 센다. 말하지 않았으면 빼고, 수를 말하지 않았으면 1."""
    counts = []
    num = r"(한|두|세|네|다섯|[1-5])\s*마리"
    for name, pattern in ANIMAL_WORDS:
        found = re.search(pattern, text)
        if not found:
            continue
        n = 1
        after = re.search(rf"(?:{pattern})(?:들)?(?:이|가|를|와|랑|하고)?\s*{num}", text)
        before = re.search(rf"{num}(?:의)?\s*(?:{pattern})", text)
        if after:
            n = _number(after.group(1))
        elif before:
            n = _number(before.group(1))
        elif re.search(rf"(?:{pattern})들", text):
            n = 2
        counts.append((name, min(n or 1, MAX_ANIMALS)))
    return counts


def people_count(text):
    """나를 포함한 사람 수. 함께한 사람을 말하지 않았으면 나 혼자다."""
    explicit = re.search(r"(둘|셋|넷|두 명|세 명|네 명|2명|3명|4명)이서|(\S+)\s*(두|세|네|[2-4])\s*명", text)
    if re.search(r"혼자", text) and not re.search(COMPANION, text):
        return 1
    if explicit:
        word = explicit.group(1) or explicit.group(3)
        n = _number(word.replace(" 명", "").replace("명", "")) or 2
        # "친구 두 명"은 나를 더하고, "둘이서"는 나를 포함한 수다.
        return min(n if explicit.group(1) else n + 1, MAX_PEOPLE)
    companions = {m.group(0) for m in re.finditer(COMPANION, text)} - {"사람", "가족"}
    # "가족"은 여러 명이다. 나를 포함해 적어도 셋으로 그린다(함께 말한 사람이 더 많으면 그 수).
    if re.search(r"가족", text):
        return min(max(3, 1 + len(companions)), MAX_PEOPLE)
    if re.search(r"(친구|동료|선배|후배)들", text):
        return min(1 + max(2, len(companions)), MAX_PEOPLE)
    return min(1 + len(companions), MAX_PEOPLE) if companions or re.search(COMPANION, text) else 1


def scene(text):
    """말한 장소·상황·인원·동물 수로 장면을 고른다. 말하지 않은 것은 넣지 않는다."""
    background = _first(BACKGROUND_WORDS, text, "plain")
    pose = _first(POSE_WORDS, text, "stand")
    objects = ["person"] * people_count(text)
    for name, n in animal_counts(text):
        objects += [name] * n
    animals = {name for name, _ in ANIMAL_WORDS}
    objects += [name for name, pattern in OBJECT_WORDS
                if name not in animals and re.search(pattern, text)]
    if any(name in objects for name, _ in FOOD_WORDS) and "food" in objects:
        objects.remove("food")  # 무엇을 먹었는지 말했으면 그 음식만 그린다.
    if pose == "lie" and "bed" not in objects and re.search(r"침대", text):
        objects.append("bed")
    expression = _first(EXPRESSION_WORDS, text, None)
    if expression is None:
        # 감정을 말하지 않았으면 보이는 상황에 맞춘 얼굴: 누워 잠든 얼굴, 춤추며 웃는 얼굴.
        expression = ("sleepy" if pose == "lie" and re.search(r"잠|잤|졸|피곤|낮잠", text)
                      else "smile" if pose == "dance" else "calm")
    said = " ".join(text.split())
    return {"description": (said[:60] or "오늘의 한 장면"), "background": background,
            "weather": _first(WEATHER_WORDS, text, "clear"), "objects": objects[:8],
            "expression": expression, "pose": pose}


def page(said):
    """said: 사용자가 한 말의 목록."""
    sentences = []
    for line in said:
        line = " ".join(line.split())
        if line and line[-1] not in ".!?…~":
            line += "."
        sentences.append(line)
    picked = scene(" ".join(said))
    return {"title": title(said), "body": " ".join(sentences)[:1500],
            "scene": picked}
