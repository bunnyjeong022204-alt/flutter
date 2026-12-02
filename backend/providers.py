"""LLM 프로바이더. 외부 라이브러리 없이 표준 라이브러리(urllib)만 사용한다."""
import json
import logging
import os
import urllib.error
import urllib.request

import mock_story
from prompts import (BACKGROUNDS, CRISIS_FOOTER, CRISIS_NOTE, OBJECTS, PAGE_PROMPT,
                     SCENE_PROMPT, SYSTEM_PROMPT, WEATHERS, is_crisis)

log = logging.getLogger("nightcall")

MOCK_REPLIES = [
    "그랬군요. 그 일은 어디에서 있었나요?",
    "그 장면이 기억에 남으셨나 봐요. 그때 곁에는 무엇이 보였어요?",
    "이야기 잘 들었어요. 끊기를 누르시면 오늘의 페이지를 만들어 드릴게요.",
    "네, 더 들려주셔도 괜찮아요. 준비되면 끊기를 눌러 주세요.",
]

PAGE_ERROR = "페이지를 만들지 못했어요. 다시 시도해 주세요."
MAX_TITLE = 40
MAX_BODY_CHARS = 1500


class ProviderError(Exception):
    """사용자에게 보여줄 수 있는 짧은 메시지만 담는다. 키나 응답 본문은 넣지 않는다."""


def normalize(messages):
    """첫 메시지는 user, 같은 역할은 하나로 합친다 (Anthropic 요구사항을 만족)."""
    out = []
    for m in messages:
        if not out and m["role"] != "user":
            continue
        if out and out[-1]["role"] == m["role"]:
            out[-1] = {"role": m["role"], "content": out[-1]["content"] + "\n" + m["content"]}
        else:
            out.append({"role": m["role"], "content": m["content"]})
    return out


def _extract_json(text):
    """AI가 돌려준 글에서 JSON 객체를 꺼낸다."""
    try:
        data = json.loads(text[text.index("{"):text.rindex("}") + 1])
    except ValueError:
        raise ProviderError(PAGE_ERROR) from None
    if not isinstance(data, dict):
        raise ProviderError(PAGE_ERROR)
    return data


def _text(value, limit):
    if not isinstance(value, str) or not value.strip():
        raise ProviderError(PAGE_ERROR)
    return value.strip()[:limit]


def clean_scene(scene):
    """목록에 없는 도안은 버리고, 그림을 그릴 수 있는 형태로 맞춘다."""
    if not isinstance(scene, dict):
        raise ProviderError(PAGE_ERROR)
    objects = scene.get("objects")
    objects = [o for o in objects if o in OBJECTS] if isinstance(objects, list) else []
    background, weather = scene.get("background"), scene.get("weather")
    description = scene.get("description")
    return {
        "description": description.strip()[:100] if isinstance(description, str) else "",
        "background": background if background in BACKGROUNDS else "plain",
        "weather": weather if weather in WEATHERS else "clear",
        "objects": objects[:5] or ["person"],
    }


def _post_json(url, headers, payload, timeout=40):
    req = urllib.request.Request(
        url, data=json.dumps(payload).encode("utf-8"),
        headers={"content-type": "application/json", **headers}, method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return json.loads(r.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        log.error("provider HTTP %s", e.code)
        if e.code in (401, 403):
            raise ProviderError("API 키가 올바르지 않거나 권한이 없어요.") from None
        if e.code == 429:
            raise ProviderError("요청이 많아요. 잠시 후 다시 시도해 주세요.") from None
        raise ProviderError("AI 서버에서 오류가 났어요.") from None
    except (urllib.error.URLError, TimeoutError, OSError) as e:
        log.error("provider connection error: %s", type(e).__name__)
        raise ProviderError("AI 서버에 연결하지 못했어요.") from None


class Provider:
    name = "base"
    mode = "live"  # "mock" 이면 클라이언트가 임시 응답 표시를 보여준다.

    def reply(self, messages):
        msgs = normalize(messages)
        crisis = bool(msgs) and is_crisis(msgs[-1]["content"])
        text = self._reply(SYSTEM_PROMPT + (CRISIS_NOTE if crisis else ""), msgs).strip()
        if not text:
            raise ProviderError("빈 응답이 왔어요. 다시 시도해 주세요.")
        if crisis and "109" not in text:
            text = text + "\n\n" + CRISIS_FOOTER
        return text

    def page(self, messages):
        """끝난 통화를 일기 한 페이지와 장면으로 만든다. 위기 신호가 있었으면 도움 안내를 붙인다."""
        page = self._page(messages)
        if any(m["role"] == "user" and is_crisis(m["content"]) for m in messages):
            page["support"] = CRISIS_FOOTER
        return page

    def scene(self, messages):
        """글(사용자 메시지)을 읽고 장면만 다시 정한다."""
        return {"scene": self._scene("\n".join(
            m["content"] for m in messages if m["role"] == "user"))}

    def _reply(self, system, messages):
        return self._generate(system, messages, 400)

    def _page(self, messages):
        transcript = "\n".join(
            ("사용자: " if m["role"] == "user" else "상대: ") + m["content"] for m in messages)
        data = _extract_json(self._generate(
            PAGE_PROMPT, [{"role": "user", "content": transcript}], 1200))
        return {"title": _text(data.get("title"), MAX_TITLE),
                "body": _text(data.get("body"), MAX_BODY_CHARS),
                "scene": clean_scene(data.get("scene"))}

    def _scene(self, text):
        data = _extract_json(self._generate(
            SCENE_PROMPT, [{"role": "user", "content": text}], 500))
        return clean_scene(data.get("scene"))

    def _generate(self, system, messages, max_tokens):
        raise NotImplementedError


class MockProvider(Provider):
    name = "mock"
    mode = "mock"

    def _reply(self, system, messages):
        if CRISIS_NOTE in system:
            return ("말씀해 주셔서 고맙습니다. 지금 많이 힘드신 것 같아서 마음이 쓰여요. "
                    "지금 안전한 곳에 계신가요?\n\n" + CRISIS_FOOTER)
        n = sum(1 for m in messages if m["role"] == "user")
        return MOCK_REPLIES[min(n, len(MOCK_REPLIES)) - 1]

    def _page(self, messages):
        return mock_story.page([m["content"] for m in messages if m["role"] == "user"])

    def _scene(self, text):
        return mock_story.scene(text)


class AnthropicProvider(Provider):
    name = "anthropic"

    def __init__(self):
        self.key = os.environ["ANTHROPIC_API_KEY"]
        self.model = os.environ.get("NIGHTCALL_MODEL", "claude-sonnet-5-5")
        self.base = os.environ.get("ANTHROPIC_BASE_URL", "https://api.anthropic.com").rstrip("/")

    def _generate(self, system, messages, max_tokens):
        data = _post_json(
            f"{self.base}/v1/messages",
            {"x-api-key": self.key, "anthropic-version": "2023-06-01"},
            {"model": self.model, "max_tokens": max_tokens, "system": system, "messages": messages},
        )
        return "".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")


class OpenAIProvider(Provider):
    name = "openai"

    def __init__(self):
        self.key = os.environ["OPENAI_API_KEY"]
        self.model = os.environ.get("NIGHTCALL_MODEL", "gpt-4.1-mini")
        self.base = os.environ.get("OPENAI_BASE_URL", "https://api.openai.com").rstrip("/")

    def _generate(self, system, messages, max_tokens):
        data = _post_json(
            f"{self.base}/v1/chat/completions",
            {"authorization": f"Bearer {self.key}"},
            {"model": self.model, "max_tokens": max_tokens,
             "messages": [{"role": "system", "content": system}, *messages]},
        )
        return (data.get("choices") or [{}])[0].get("message", {}).get("content") or ""


def make_provider():
    choice = os.environ.get("NIGHTCALL_PROVIDER", "auto").lower()
    if choice == "auto":
        choice = ("anthropic" if os.environ.get("ANTHROPIC_API_KEY")
                  else "openai" if os.environ.get("OPENAI_API_KEY") else "mock")
    if choice == "anthropic" and os.environ.get("ANTHROPIC_API_KEY"):
        return AnthropicProvider()
    if choice == "openai" and os.environ.get("OPENAI_API_KEY"):
        return OpenAIProvider()
    if choice not in ("mock", "auto"):
        log.warning("%s 키가 없어 mock 모드로 시작합니다.", choice)
    return MockProvider()
