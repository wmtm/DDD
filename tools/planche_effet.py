"""Rassemble les dessins d'un effet en une seule planche, pour que le jeu n'ait qu'une image à charger.
Usage : python3 tools/planche_effet.py pics_de_glace
Lit assets/effets/sources/<effet>/*.png (canevas 1536, case centrée en (768, 1200)) et écrit
assets/effets/<effet>.png et .json. Chaque image est rognée et réduite de moitié (taille du jeu)."""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "assets" / "effets"
# Point d'accroche sur le dessin : centre de la case, sauf pour les petites formes, dessinées au centre du canevas.
ANCHORS = {"croix": (767, 794), "cercle": (767, 794)}
DEFAULT_ANCHOR = (768, 1200)
PAD = 4


def main() -> None:
    name = sys.argv[1]
    items = []
    for path in sorted((ROOT / "sources" / name).glob("*.png")):
        kind = re.sub(r"_\d+$", "", path.stem)
        ax, ay = ANCHORS.get(kind, DEFAULT_ANCHOR)
        img = Image.open(path).convert("RGBA")
        a = np.asarray(img)[..., 3]
        ys, xs = np.where(a > 8)
        # bornes alignées sur l'ancre, en nombre pair de pixels, pour que la moitié tombe juste
        x0 = ax - 2 * ((ax - xs.min()) // 2 + 1)
        y0 = ay - 2 * ((ay - ys.min()) // 2 + 1)
        w = 2 * ((xs.max() - x0) // 2 + 1)
        h = 2 * ((ys.max() - y0) // 2 + 1)
        crop = img.crop((x0, y0, x0 + w, y0 + h))
        # réduction en alpha prémultiplié : pas de liseré sombre au bord
        small = crop.convert("RGBa").resize((w // 2, h // 2), Image.LANCZOS).convert("RGBA")
        items.append((path.stem, kind, small, ((x0 - ax) / 2, (y0 - ay) / 2)))
    x = PAD
    width = PAD + sum(i[2].width + PAD for i in items)
    height = 2 * PAD + max(i[2].height for i in items)
    sheet = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    out: dict[str, list] = {}
    for stem, kind, small, off in items:
        sheet.paste(small, (x, PAD))
        out.setdefault(kind, []).append({"nom": stem, "region": [x, PAD, small.width, small.height],
                                         "decalage": [float(off[0]), float(off[1])]})
        x += small.width + PAD
    sheet.save(ROOT / f"{name}.png", optimize=True)
    (ROOT / f"{name}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(name, sheet.size, {k: len(v) for k, v in out.items()})


if __name__ == "__main__":
    main()
