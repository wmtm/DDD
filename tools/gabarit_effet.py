"""Génère docs/gabarits/gabarit_effet.svg : canevas de dessin d'un effet sur une seule case.
Usage : python3 tools/gabarit_effet.py"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "gabarits" / "gabarit_effet.svg"
SIZE = 1024              # canevas de dessin (le jeu utilise la moitié : 512)
CX, CY = 512, 768        # centre de la case
HERO = 480               # hauteur du héros debout, pour comparer


def text(x: float, y: float, content: str, anchor: str = "middle") -> str:
    return (f'<text x="{x}" y="{y}" font-family="sans-serif" font-size="24" fill="#5b5470" '
            f'text-anchor="{anchor}">{content}</text>')


def main() -> None:
    top = CY - HERO
    parts = [
        f'<rect x="2" y="2" width="{SIZE-4}" height="{SIZE-4}" fill="none" stroke="#8a7fa3" stroke-width="4"/>',
        f'<path d="M{CX},{CY-128} l256,128 l-256,128 l-256,-128 Z" fill="#8a7fa3" fill-opacity=".2" stroke="#8a7fa3" stroke-width="3"/>',
        f'<ellipse cx="{CX}" cy="{CY}" rx="181" ry="90.5" fill="none" stroke="#8a7fa3" stroke-width="2" stroke-dasharray="10 10"/>',
        f'<path d="M{CX-300},{CY} h600 M{CX},{CY-160} v320" stroke="#d6336c" stroke-width="2"/>',
        f'<path d="M{CX-300},{top} h600" stroke="#8a7fa3" stroke-width="2" stroke-dasharray="10 10"/>',
        text(CX, top - 14, "hauteur du héros"),
        text(CX, CY + 170, "une case : 512 × 256 (pointillés : un cercle posé au sol)"),
        text(30, 50, "Bord du canevas : rien ne doit dépasser", "start"),
    ]
    OUT.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" '
                   f'viewBox="0 0 {SIZE} {SIZE}">\n' + "\n".join(parts) + "\n</svg>\n", encoding="utf-8")


if __name__ == "__main__":
    main()
