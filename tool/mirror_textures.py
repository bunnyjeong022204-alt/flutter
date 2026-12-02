"""종이 질감을 이어 붙여도 이음매가 안 보이게 거울처럼 2×2 로 붙인다.
실행: py tool/mirror_textures.py   (Pillow 필요, 한 번만 실행)"""
from pathlib import Path

from PIL import Image, ImageOps

for name in ("paper_mint", "paper_warm"):
    path = Path(__file__).resolve().parent.parent / "assets" / "textures" / f"{name}.webp"
    tile = Image.open(path).convert("RGB")
    if tile.size != (700, 332):
        print(f"{name}: 이미 바뀌었어요 {tile.size}")
        continue
    w, h = tile.size
    out = Image.new("RGB", (w * 2, h * 2))
    out.paste(tile, (0, 0))
    out.paste(ImageOps.mirror(tile), (w, 0))
    out.paste(ImageOps.flip(tile), (0, h))
    out.paste(ImageOps.flip(ImageOps.mirror(tile)), (w, h))
    out.save(path, "WEBP", quality=88)
    print(name, out.size, path.stat().st_size)
