"""Génère docs/gabarits/gabarit_case.svg : canevas de dessin d'une case du sol (dessus et 2 faces).
Usage : python3 tools/gabarit_case.py"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "gabarits" / "gabarit_case.svg"
SIZE = 1024              # canevas de dessin (le jeu utilise la moitié)
CX, CY = 512, 256        # centre du dessus
HW, HH = 256, 128        # demi-losange
FACE = 400               # hauteur des faces (200 dans le jeu, GDD §3)


def text(x: float, y: float, content: str, size: int = 24, extra: str = "") -> str:
    return (f'<text x="{x}" y="{y}" font-family="sans-serif" font-size="{size}" fill="#5b5470" '
            f'text-anchor="middle" {extra}>{content}</text>')


def main() -> None:
    left, right, bottom = CX - HW, CX + HW, CY + HH
    line = 'stroke="#8a7fa3" stroke-width="3" stroke-linejoin="round"'
    parts = [
        f'<path d="M{left},{CY} L{CX},{bottom} v{FACE} L{left},{CY+FACE} Z" fill="#8a7fa3" fill-opacity=".38" {line}/>',
        f'<path d="M{right},{CY} L{CX},{bottom} v{FACE} L{right},{CY+FACE} Z" fill="#8a7fa3" fill-opacity=".6" {line}/>',
        f'<path d="M{CX},{CY-HH} L{right},{CY} L{CX},{bottom} L{left},{CY} Z" fill="#8a7fa3" fill-opacity=".16" {line}/>',
        f'<path d="M{CX-30},{CY} h60 M{CX},{CY-30} v60" stroke="#d6336c" stroke-width="2"/>',
        text(CX, CY - 46, "DESSUS"), text(CX, CY + 62, "512 × 256", 20),
        text(0, 0, "FACE GAUCHE", 24, f'transform="translate({CX-128} {CY+250}) skewY(26.565)"'),
        text(0, 0, "FACE DROITE", 24, f'transform="translate({CX+128} {CY+250}) skewY(-26.565)"'),
        text(CX, 60, "Case du sol : canevas 1024 × 1024"),
        text(CX, 850, "Faces : 400 de haut. Le bas doit se raccorder avec le haut.", 22),
        text(CX, 884, "Dépasse un peu des bords, le surplus sera découpé.", 22),
    ]
    OUT.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}" height="{SIZE}" '
                   f'viewBox="0 0 {SIZE} {SIZE}">\n' + "\n".join(parts) + "\n</svg>\n", encoding="utf-8")


if __name__ == "__main__":
    main()
