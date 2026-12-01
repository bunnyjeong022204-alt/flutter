"""LLM 프로바이더. 외부 라이브러리 없이 표준 라이브러리(urllib)만 사용한다."""
import json
import logging
import os
import urllib.error
import urllib.request

from prompts import CRISIS_FOOTER, CRISIS_NOTE, SYSTEM_PROMPT, is_crisis

log = logging.getLogger("nightcall")

MOCK_REPLIES = [
    "그랬군요. 말씀해 주셔서 감사합니다. 그때는 어떤 기분이 드셨어요?",
    "오늘 그 일이 마음에 오래 남으셨나 봐요. 어떤 부분이 가장 기억나세요?",
    "네, 잘 듣고 있어요. 조금 더 이야기해 주셔도 괜찮습니다.",
    "그런 하루를 보내셨군요. 지금은 마음이 조금 어떠세요?",
]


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
    mode = "live"  # "mock" 이면 클라이언트가 임시 응답 배지를 보여준다.

    def reply(self, messages):
        msgs = normalize(messages)
        crisis = bool(msgs) and is_crisis(msgs[-1]["content"])
        text = self._generate(SYSTEM_PROMPT + (CRISIS_NOTE if crisis else ""), msgs).strip()
        if not text:
            raise ProviderError("빈 응답이 왔어요. 다시 시도해 주세요.")
        if crisis and "109" not in text:
            text = text + "\n\n" + CRISIS_FOOTER
        return text

    def _generate(self, system, messages):
        raise NotImplementedError


class MockProvider(Provider):
    name = "mock"
    mode = "mock"

    def _generate(self, system, messages):
        if CRISIS_NOTE in system:
            return ("말씀해 주셔서 고맙습니다. 지금 많이 힘드신 것 같아서 마음이 쓰여요. "
                    "지금 안전한 곳에 계신가요?\n\n" + CRISIS_FOOTER)
        n = sum(1 for m in messages if m["role"] == "user")
        return MOCK_REPLIES[(n - 1) % len(MOCK_REPLIES)]


class AnthropicProvider(Provider):
    name = "anthropic"

    def __init__(self):
        self.key = os.environ["ANTHROPIC_API_KEY"]
        self.model = os.environ.get("NIGHTCALL_MODEL", "claude-sonnet-5-5")
        self.base = os.environ.get("ANTHROPIC_BASE_URL", "https://api.anthropic.com").rstrip("/")

    def _generate(self, system, messages):
        data = _post_json(
            f"{self.base}/v1/messages",
            {"x-api-key": self.key, "anthropic-version": "2023-06-01"},
            {"model": self.model, "max_tokens": 400, "system": system, "messages": messages},
        )
        return "".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text")


class OpenAIProvider(Provider):
    name = "openai"

    def __init__(self):
        self.key = os.environ["OPENAI_API_KEY"]
        self.model = os.environ.get("NIGHTCALL_MODEL", "gpt-4.1-mini")
        self.base = os.environ.get("OPENAI_BASE_URL", "https://api.openai.com").rstrip("/")

    def _generate(self, system, messages):
        data = _post_json(
            f"{self.base}/v1/chat/completions",
            {"authorization": f"Bearer {self.key}"},
            {"model": self.model, "max_tokens": 400,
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
