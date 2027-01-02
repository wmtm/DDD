"""Génère docs/gabarits/gabarit_animation.svg : canevas de dessin image par image des héros.
Usage : python3 tools/gabarit_animation.py"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "gabarits" / "gabarit_animation.svg"
SIZE = 1536              # canevas de dessin (le jeu utilise la moitié : 768)
FX, FY = 768, 1200       # point des pieds
HERO = 480               # hauteur du héros debout
HEAD = HERO / 3.5


def text(x: float, y: float, content: str) -> str:
    return f'<text x="{x}" y="{y}" font-family="sans-serif" font-size="24" fill="#5b5470">{content}</text>'


def main() -> None:
    top = FY - HERO
    parts = [
        f'<rect x="2" y="2" width="{SIZE-4}" height="{SIZE-4}" fill="none" stroke="#8a7fa3" stroke-width="4"/>',
        f'<path d="M{FX},{FY-128} l256,128 l-256,128 l-256,-128 Z" fill="#8a7fa3" fill-opacity=".2" stroke="#8a7fa3" stroke-width="3"/>',
        f'<path d="M{FX-300},{FY} h600 M{FX},{top-40} V{FY+40}" stroke="#d6336c" stroke-width="2"/>',
    ]
    parts += [f'<path d="M{FX-300},{top+i*HEAD:.1f} h600" stroke="#8a7fa3" stroke-width="2" stroke-dasharray="10 10"/>'
              for i in range(4)]
    parts += [text(FX + 310, top + 8, "haut de la tête"), text(FX + 310, FY + 8, "pieds (sol)"),
              text(FX - 60, FY + 170, "une case"),
              text(30, 50, "Bord du canevas : rien ne doit dépasser"),
              text(FX + 310, top + HEAD + 8, "bas de la tête")]
    OUT.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" '
                   f'viewBox="0 0 {SIZE} {SIZE}">\n' + "\n".join(parts) + "\n</svg>\n", encoding="utf-8")


if __name__ == "__main__":
    main()
