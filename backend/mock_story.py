"""API 키가 없을 때 쓰는 임시 글·장면. 낱말 몇 개를 찾아 도안을 고를 뿐이고, 글은 말한 그대로 잇는다."""
import re

BACKGROUND_WORDS = [
    ("bus", r"버스"),
    ("subway", r"지하철|전철"),
    ("cafe", r"카페|커피숍"),
    ("sea", r"바다|해변|해수욕"),
    ("park", r"공원|산책"),
    ("school", r"학교|교실|수업"),
    ("office", r"회사|사무실|출근|회의|발표"),
    ("street", r"길에|가는 길|퇴근|걸었|걸어"),
    ("room", r"집에서|방에|침대"),
]
WEATHER_WORDS = [
    ("rain", r"비가|비 오|비 왔|비오|빗|우산|장마"),
    ("snow", r"눈이 (오|와|왔|내)|첫눈|함박눈"),
    ("night", r"밤|별|달빛"),
    ("sun", r"맑|햇살|햇빛|날씨가 좋"),
    ("cloud", r"흐리|흐렸|구름"),
]
EXPRESSION_WORDS = [
    ("surprised", r"놀랐|놀라|깜짝"),
    ("sad", r"슬펐|슬프|속상|울었|우울|서운"),
    ("smile", r"웃었|웃으|웃겨|웃음|즐거|재밌|재미있|신났|행복|기뻤"),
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
    ("cup", r"커피|라떼|음료|카페|차를 마"),
    ("food", r"밥|점심|저녁|아침|먹|맛있|라면"),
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


def _first(table, text, default):
    return next((name for name, pattern in table if re.search(pattern, text)), default)


def scene(text):
    background = _first(BACKGROUND_WORDS, text, "street")
    objects = ["person"]
    if re.search(COMPANION, text):
        objects.append("person")
    objects += [name for name, pattern in OBJECT_WORDS if re.search(pattern, text)]
    said = " ".join(text.split())
    return {"description": (said[:60] or "오늘의 한 장면"), "background": background,
            "weather": _first(WEATHER_WORDS, text, "clear"), "objects": objects[:5],
            "expression": _first(EXPRESSION_WORDS, text, "calm")}


def page(said):
    """said: 사용자가 한 말의 목록."""
    sentences = []
    for line in said:
        line = " ".join(line.split())
        if line and line[-1] not in ".!?…~":
            line += "."
        sentences.append(line)
    picked = scene(" ".join(said))
    return {"title": TITLES[picked["background"]], "body": " ".join(sentences)[:1500],
            "scene": picked}
