"""Génère le gabarit du héros (docs/gabarits/) : un SVG à calques par vue et pivots.csv.
Usage : python3 tools/gabarit_heros.py"""
import csv
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "docs" / "gabarits"
HEAD = 240 / 3.5  # hauteur d'une tête : 3,5 têtes pour 240 px
TOP, FEET = 208, 448

# Articulations de chaque vue, en pixels sur le canevas 512 x 512.
JOINTS = {
    "avant": {
        "tete": (257, 279), "torse": (256, 352), "robe": (256, 362),
        "bras_d": (229, 294), "avant_bras_d": (221, 325), "main_d": (225, 354),
        "bras_g": (283, 290), "avant_bras_g": (291, 320), "main_g": (290, 349),
        "cuisse_d": (244, 370), "jambe_d": (242, 407), "pied_d": (240, 443),
        "cuisse_g": (268, 368), "jambe_g": (270, 403), "pied_g": (270, 435),
    },
    "arriere": {
        "tete": (255, 279), "torse": (256, 352), "robe": (256, 362),
        "bras_d": (283, 294), "avant_bras_d": (291, 325), "main_d": (289, 354),
        "bras_g": (229, 290), "avant_bras_g": (221, 320), "main_g": (222, 349),
        "cuisse_d": (268, 370), "jambe_d": (270, 407), "pied_d": (270, 443),
        "cuisse_g": (244, 368), "jambe_g": (242, 403), "pied_g": (240, 435),
    },
}
# Du fond vers l'avant : le côté droit du personnage est le plus proche.
# robe_fond (intérieur sombre de la robe) passe derrière les jambes ; il tourne avec la robe.
ORDER = ["bras_g", "avant_bras_g", "robe_fond", "cuisse_g", "jambe_g", "cuisse_d", "jambe_d",
         "robe", "torse", "tete", "bras_d", "avant_bras_d"]
NEXT = {"bras": "avant_bras", "avant_bras": "main", "cuisse": "jambe", "jambe": "pied"}
WIDTH = {"bras": 21, "avant_bras": 19, "cuisse": 25, "jambe": 21}
COLORS = {"tete": "#f2c14e", "torse": "#5aa9e6", "robe": "#8f7ae5", "robe_fond": "#4a3a86"}


def color(piece: str) -> str:
    if piece in COLORS:
        return COLORS[piece]
    return "#f2795c" if piece.endswith("_d") else "#5fbf8f"


def limb(a, b, w) -> str:
    """Membre à bouts ronds : le rond est centré sur l'articulation, donc pas de trou en tournant."""
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    dx, dy = -math.sin(ang) * w / 2, math.cos(ang) * w / 2
    r = w / 2
    return (f"M{a[0]+dx:.1f},{a[1]+dy:.1f} A{r},{r} 0 0 1 {a[0]-dx:.1f},{a[1]-dy:.1f} "
            f"L{b[0]-dx:.1f},{b[1]-dy:.1f} A{r},{r} 0 0 1 {b[0]+dx:.1f},{b[1]+dy:.1f} Z")


def shape(view: str, piece: str) -> str:
    j = JOINTS[view]
    if piece == "tete":
        cx = j["tete"][0]
        paths = [f"M{cx-32},{TOP+34} a32,34 0 0 1 64,0 c0,20 -14,{HEAD-34:.1f} -32,{HEAD-34:.1f} "
                 f"s-32,-15 -32,-{HEAD-34:.1f} Z",
                 f"M{cx-9},{TOP+HEAD-10:.1f} h18 v20 h-18 Z"]
    elif piece == "torse":
        paths = ["M230,284 Q256,274 282,284 L276,350 Q256,366 236,350 Z"]
    elif piece == "robe":
        paths = ["M235,342 Q256,334 277,342 Q282,372 293,396 Q256,414 219,396 Q230,372 235,342 Z"]
    elif piece == "robe_fond":
        paths = ["M236,350 L276,350 Q282,374 291,395 Q256,384 221,395 Q230,374 236,350 Z"]
    else:
        base, side = piece.rsplit("_", 1)
        end = j[f"{NEXT[base]}_{side}"]
        paths = [limb(j[piece], end, WIDTH[base])]
        if base == "avant_bras":
            paths.append(f"M{end[0]-12},{end[1]} a12,12 0 1 0 24,0 a12,12 0 1 0 -24,0 Z")
        if base == "jambe":
            tip = (end[0] + 15, end[1] + (5 if view == "avant" else -3))
            paths.append(limb((end[0] - 1, end[1] + 1), tip, 17))
    c = color(piece)
    # Contour d'abord, remplissage ensuite : les sous-formes d'une pièce fusionnent.
    return ("".join(f'<path d="{p}" fill="none" stroke="#1b1624" stroke-width="3"/>' for p in paths)
            + "".join(f'<path d="{p}" fill="{c}"/>' for p in paths))


def guides() -> str:
    out = ['<path d="M256,384 L384,448 L256,512 L128,448 Z" fill="#8a7fa3" fill-opacity=".18" '
           'stroke="#8a7fa3" stroke-width="1.5"/>']
    for i in range(4):
        y = TOP + i * HEAD
        out.append(f'<path d="M150,{y:.1f} H362" stroke="#8a7fa3" stroke-dasharray="5 5"/>')
    out.append('<path d="M150,448 H362 M256,196 V460" stroke="#d6336c" stroke-width="1.2"/>')
    return "".join(out)


def pivot(view: str, piece: str) -> tuple:
    return JOINTS[view]["robe" if piece == "robe_fond" else piece]


def pivots(view: str) -> str:
    return "".join(f'<circle cx="{pivot(view, p)[0]}" cy="{pivot(view, p)[1]}" r="3.5" '
                   f'fill="#fff" stroke="#d6336c" stroke-width="2"/>' for p in ORDER)


def layer(name: str, body: str) -> str:
    # La robe est translucide dans le gabarit, pour voir les cuisses dessous.
    alpha = ' opacity=".6"' if name == "robe" else ""
    return (f'<g id="{name}" inkscape:groupmode="layer" inkscape:label="{name}"{alpha}>{body}</g>\n')


def svg(view: str) -> str:
    body = layer("guides", guides())
    body += "".join(layer(p, shape(view, p)) for p in ORDER)
    body += layer("pivots", pivots(view))
    return ('<svg xmlns="http://www.w3.org/2000/svg" '
            'xmlns:inkscape="http://www.inkscape.org/namespaces/inkscape" '
            f'width="512" height="512" viewBox="0 0 512 512">\n{body}</svg>\n')


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with open(OUT / "pivots.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["vue", "piece", "x", "y"])
        for view, joints in JOINTS.items():
            (OUT / f"gabarit_heros_{view}.svg").write_text(svg(view), encoding="utf-8")
            for piece in ORDER:
                w.writerow([view, piece, *pivot(view, piece)])


if __name__ == "__main__":
    main()
