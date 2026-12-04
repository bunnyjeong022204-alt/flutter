"""기기 안 음성 답변(Supertonic 3)에 쓰는 파일을 한 번 내려받는다.

받는 것 (모두 git 에서 빠지는 backend/voice_assets/ 에 둔다):
- Hugging Face supertone-oss-archive/supertonic-3 (고정 리비전, 라이선스 OpenRAIL):
  ONNX 모델 4개, 설정 2개, 목소리 1개, LICENSE. 약 400MB.
- npm onnxruntime-web (고정 버전, MIT): 브라우저에서 모델을 돌리는 JS·wasm 파일.

이 스크립트는 파일을 받기만 한다. 사용자의 글·대화·사진·음성은 어디로도 보내지 않는다.
앱 서버(app.py)가 받은 파일을 /voice/ 에서 이 컴퓨터 안의 브라우저에만 내려준다.

    python backend/fetch_voice_assets.py
"""

import io
import sys
import tarfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent / "voice_assets"

HF_REPO = "supertone-oss-archive/supertonic-3"
HF_REVISION = "aafc6e32416a594460b32413efc49d7fe4ce6d46"
VOICE = "F1"
HF_FILES = [
    "LICENSE",
    "onnx/tts.json",
    "onnx/unicode_indexer.json",
    "onnx/duration_predictor.onnx",
    "onnx/text_encoder.onnx",
    "onnx/vector_estimator.onnx",
    "onnx/vocoder.onnx",
    f"voice_styles/{VOICE}.json",
]

ORT_VERSION = "1.31.1"
ORT_TARBALL = f"https://registry.npmjs.org/onnxruntime-web/-/onnxruntime-web-{ORT_VERSION}.tgz"
# WebGPU 와 WebAssembly 를 함께 쓰는 묶음과, 브라우저에 따라 고르는 wasm 들.
ORT_FILES = [
    "ort.webgpu.min.mjs",
    "ort-wasm-simd-threaded.asyncify.mjs",
    "ort-wasm-simd-threaded.asyncify.wasm",
    "ort-wasm-simd-threaded.jsep.mjs",
    "ort-wasm-simd-threaded.jsep.wasm",
    "ort-wasm-simd-threaded.jspi.mjs",
    "ort-wasm-simd-threaded.jspi.wasm",
    "ort-wasm-simd-threaded.mjs",
    "ort-wasm-simd-threaded.wasm",
]


def fetch(url):
    with urllib.request.urlopen(url, timeout=600) as r:
        return r.read()


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".part")
    tmp.write_bytes(data)
    tmp.replace(path)
    print(f"  {path.relative_to(ROOT)}  {len(data) / 1e6:.1f}MB")


def main():
    model_dir = ROOT / "supertonic-3"
    for name in HF_FILES:
        target = model_dir / name
        if target.exists():
            print(f"  있음: {target.relative_to(ROOT)}")
            continue
        url = f"https://huggingface.co/{HF_REPO}/resolve/{HF_REVISION}/{name}"
        print(f"받는 중: {url}")
        save(target, fetch(url))

    ort_dir = ROOT / "ort"
    missing = [f for f in ORT_FILES if not (ort_dir / f).exists()]
    if missing:
        print(f"받는 중: {ORT_TARBALL}")
        with tarfile.open(fileobj=io.BytesIO(fetch(ORT_TARBALL)), mode="r:gz") as tar:
            names = set(tar.getnames())
            for f in ORT_FILES:
                member = f"package/dist/{f}"
                if member not in names:
                    sys.exit(f"onnxruntime-web {ORT_VERSION} 에 {f} 가 없어요.")
                save(ort_dir / f, tar.extractfile(member).read())
            # 이 패키지에는 LICENSE 파일이 없어 package.json(라이선스: MIT)을 함께 둔다.
            save(ort_dir / "package.json", tar.extractfile("package/package.json").read())
    print("끝: 음성 답변 파일이 준비됐어요.")


if __name__ == "__main__":
    main()
