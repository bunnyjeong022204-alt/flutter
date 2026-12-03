"""무료 로컬 mock 대화 제공자."""
import re

import decor as decor_rules
from scene_rules import fit_scene
import mock_story
from prompts import CRISIS_FOOTER, CRISIS_NOTE, SYSTEM_PROMPT, is_crisis, omitted_note

MOCK_CLOSINGS = [
    "더 떠오르는 이야기가 있으면 천천히 말씀해 주세요. 오늘은 이 정도면 끊기를 눌러 페이지를 만들어도 좋아요.",
    "더 이야기하고 싶은 게 있나요? 없다면 끊기를 눌러 오늘의 페이지를 만들어도 괜찮아요.",
    "오늘 일을 충분히 들려주셨어요. 마음에 더 남은 이야기가 있으면 이어가고, 아니면 끊기를 눌러 페이지를 만들어도 좋아요.",
]

MOCK_FALLBACKS = [
    "천천히 더 들려주세요.",
    "네, 듣고 있어요.",
    "말씀해 주셔서 고마워요. 더 이야기하셔도 되고, 끊기를 눌러 정리해도 좋아요.",
]

class ProviderError(Exception):
    """사용자에게 보여줄 수 있는 짧은 메시지."""


def normalize(messages):
    """첫 메시지는 user로 시작하고, 연속된 같은 역할의 말은 합친다."""
    out = []
    for m in messages:
        if not out and m["role"] != "user":
            continue
        if out and out[-1]["role"] == m["role"]:
            out[-1] = {"role": m["role"], "content": out[-1]["content"] + "\n" + m["content"]}
        else:
            out.append({"role": m["role"], "content": m["content"]})
    return out


class Provider:
    name = "base"
    mode = "mock"

    def reply(self, messages, omitted=0):
        """omitted: 통화가 길어 클라이언트가 처음 이야기와 최근 대화 사이에서 덜어낸 말의 수."""
        msgs = normalize(messages)
        crisis = bool(msgs) and is_crisis(msgs[-1]["content"])
        # 덜어낸 말의 절반쯤은 사용자 말이다.
        turns = sum(m["role"] == "user" for m in msgs) + omitted // 2
        guidance = "" if crisis else self._conversation_guidance(turns)
        system = SYSTEM_PROMPT + (omitted_note(omitted) if omitted else "") + guidance
        text = self._reply(system + (CRISIS_NOTE if crisis else ""), msgs).strip()
        if not text:
            raise ProviderError("빈 응답이 왔어요. 다시 시도해 주세요.")
        if crisis and "109" not in text:
            text = text + "\n\n" + CRISIS_FOOTER
        return text

    @staticmethod
    def _conversation_guidance(user_turns):
        if user_turns >= 4:
            return ("\n[대화 후반] 핵심 사건을 들었다면 새 세부 사항을 캐묻지 말고, "
                    "사용자 말에 반응한 뒤 더 말하거나 끊을 수 있는 선택지를 한 번 자연스럽게 주세요. "
                    "이전 턴에서 이미 안내했다면 반복하지 마세요.\n")
        if user_turns >= 3:
            return ("\n[대화 후반] 앞선 답변을 바탕으로 필요한 내용만 한 번 더 듣거나, "
                    "이미 충분하면 더 이야기하거나 끊을 수 있다고 안내하세요. 장소·시간 질문으로 "
                    "새 질문지를 만들지 마세요.\n")
        return "\n[대화 초반] 사용자가 방금 말한 사건에 반응하고, 필요할 때만 관련 질문을 하나 하세요.\n"

    def page(self, messages):
        """끝난 통화를 일기 한 페이지와 장면으로 만든다. 위기 신호가 있었으면 도움 안내를 붙인다."""
        page = self._page(messages)
        said = "\n".join(m["content"] for m in messages if m["role"] == "user")
        page["scene"] = fit_scene(page["scene"], said)
        if any(m["role"] == "user" and is_crisis(m["content"]) for m in messages):
            page["support"] = CRISIS_FOOTER
        return page

    def scene(self, messages, decor=None):
        """글(사용자 메시지)을 읽고 장면만 다시 정한다. decor 는 다시 그리기 패널에서 고른 조건이다."""
        text = "\n".join(m["content"] for m in messages if m["role"] == "user")
        scene = fit_scene(self._scene(text, decor), text)
        if decor:
            # 패널에서 사용자가 직접 고른 장소·요소가 그다음이다.
            scene = decor_rules.apply_decor(scene, decor, text)
        return {"scene": scene}

class MockProvider(Provider):
    name = "mock"

    def _reply(self, system, messages):
        if CRISIS_NOTE in system:
            return ("말씀해 주셔서 고맙습니다. 지금 많이 힘드신 것 같아서 마음이 쓰여요. "
                    "지금 안전한 곳에 계신가요?\n\n" + CRISIS_FOOTER)
        users = [m["content"] for m in messages if m["role"] == "user"]
        said = {m["content"] for m in messages if m["role"] == "assistant"}
        late = "[긴 통화]" in system
        # 이미 한 말은 되풀이하지 않는다.
        # 이야기가 담긴 말만 센다. 짧은 대답이나 고쳐 말한 것은 세지 않는다.
        told = sum(1 for u in users if not self._mock_short(u) and not self._mock_correction(u))
        offered = any(line in said for line in MOCK_CLOSINGS)
        for line in self._mock_lines(told, users[-1] if users else "", late, offered):
            if line not in said:
                return line
        return next((line for line in MOCK_FALLBACKS if line not in said), MOCK_FALLBACKS[-1])

    @staticmethod
    def _mock_short(text):
        text = text.strip()
        return len(text) <= 4 or bool(
            re.fullmatch(r"(네|응|어|음|그냥요?|몰라요?|글쎄요?|별로요?)[.!~]*", text))

    @staticmethod
    def _mock_correction(text):
        text = text.strip()
        return bool(re.match(r"(아니|아뇨|정정|잘못)", text) or re.search(r"아니라|말고", text))

    @classmethod
    def _mock_lines(cls, n, latest, late, offered=False):
        """임시 응답 후보. 앞에서부터 아직 하지 않은 말을 쓴다. n 은 이야기가 담긴 사용자 말의 수."""
        text = latest.strip()
        if re.search(r"(끝|그만|할 말 없|다예요|다에요|저장|마칠|끊을게)", text):
            return ["네, 들려주셔서 고마워요. 끊기를 누르면 오늘 이야기로 페이지를 만들 수 있어요.",
                    "네, 오늘은 여기까지 해요. 끊기를 누르면 페이지를 만들어 드릴게요."]
        if cls._mock_correction(text):
            return ["아, 제가 잘못 알아들었네요. 고쳐 주신 대로 이어서 들을게요. 그다음엔 어떻게 됐어요?",
                    "아, 그렇군요. 말씀하신 쪽으로 기억할게요. 그때 어떤 기분이셨어요?"]
        if cls._mock_short(text):
            return ["네, 편하게 떠오르는 대로 말씀해 주셔도 돼요.",
                    "괜찮아요. 더 떠오르는 게 있으면 그때 말씀해 주세요. 끝내고 싶으시면 끊기를 눌러도 돼요."]
        if text.endswith("?") and re.search(r"(너|당신|AI|에이아이)", text):
            return ["저는 오늘 이야기를 듣는 AI라 직접 겪은 일은 없어요. 들려주시는 이야기는 잘 듣고 있어요."]
        if (late or n >= 3) and not offered:
            return [MOCK_CLOSINGS[max(n - 3, 0) % len(MOCK_CLOSINGS)]]
        if n >= 3:
            # 끝낼 수 있다는 안내는 한 번만 한다. 그 뒤로는 듣는다.
            return ["네, 듣고 있어요. 그다음 이야기도 편하게 들려주세요.",
                    "그 이야기도 오늘의 한 장면이 되겠네요. 더 떠오르는 게 있으면 말씀해 주세요."]
        if n <= 1:
            if re.search(r"동생|형제|자매|언니|오빠|누나", text) and re.search(r"싸|다퉜|화났|화가", text):
                return ["동생분과 다투셔서 마음이 쓰이셨겠어요. 어떤 일로 시작됐는지 편한 만큼 들려주세요."]
            return ["그 일이 오늘 마음에 남으셨나 봐요. 어떤 점이 가장 기억에 남으세요?",
                    "듣고 있어요. 그 일이 있던 때를 조금 더 들려주실래요?"]
        if re.search(r"허락 없이|말도 없이|몰래|가져갔|빌려 갔", text):
            return ["허락 없이 가져가면 속상할 만해요. 돌려달라고 하셨을 때 상대는 뭐라고 했나요?"]
        if re.search(r"싸|다퉜|화났|화가", text):
            return ["서로 감정이 커졌나 보네요. 그 뒤에는 어떻게 됐어요?"]
        return ["말씀을 들으니 그 장면이 조금 그려져요. 그때 어떤 기분이 드셨어요?",
                "그 순간이 하루 중에서도 크게 남았겠어요. 그 뒤에는 어떻게 됐어요?"]

    def _page(self, messages):
        return mock_story.page([m["content"] for m in messages if m["role"] == "user"])

    def _scene(self, text, decor=None):
        return mock_story.scene(decor_rules.mock_text(text, decor) if decor else text)


def make_provider():
    """유료 API 설정·키가 있어도 로컬 mock만 반환한다."""
    return MockProvider()
