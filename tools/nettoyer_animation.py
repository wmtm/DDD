"""Nettoie des images d'animation (fond blanc) : 3 couleurs nettes, fond transparent, poussières retirées.
Réglé pour le style des héros (noir, blanc rosé, croix rouge). Demande numpy, scipy et Pillow.
Usage : python3 tools/nettoyer_animation.py <dossier_images> <dossier_sortie>
Extraire d'abord les images d'une vidéo : ffmpeg -i attaque.mp4 images/%03d.png"""
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import find_objects, gaussian_filter as gf, label

INK = np.array([0, 0, 0.])
SKIN = np.array([253, 238, 239.])
RED = np.array([240, 52, 62.])


def clean(job: tuple[Path, Path]) -> None:
    src, dst = job
    im=Image.open(src).convert('RGB');size=im.size;k0=1920/max(size)
    im=im.resize((round(size[0]*k0),round(size[1]*k0)),Image.BICUBIC)
    a=np.asarray(im).astype(np.float32);G=gf(a[...,1],1.7);sat=gf(a[...,0]-a[...,1],3.5);sat_r=gf(a[...,0]-a[...,1],1.5)
    red=np.clip((sat_r-55)/35,0,1)
    L=np.maximum(G,red*255)
    ink=np.clip((150-L)/36,0,1)
    # poussières : petites taches d'encre isolées
    z0,_=label(ink<.5);bg0=z0[5,5]
    l,k=label(ink>.3,np.ones((3,3)));sz=np.bincount(l.ravel());ob=find_objects(l)
    for i in range(1,k+1):
        h,w=[s.stop-s.start for s in ob[i-1]]
        y0,x0=ob[i-1][0].start,ob[i-1][1].start
        if sz[i]<260 and max(h,w)<40 and z0[max(y0-3,0),max(x0-3,0)]==bg0: ink[ob[i-1]][l[ob[i-1]]==i]=0
    # aplats : chaque zone fermée prend une seule couleur, le fond est séparé par sa teinte
    fill=(sat>7.5).astype(np.float32)
    z,k=label(ink<.5);sz=np.bincount(z.ravel());bg=z[5,5];ob=find_objects(z)
    for i in range(1,k+1):
        if i==bg:continue
        s=ob[i-1];m=z[s]==i
        if sz[i]<140:
            if not (red[s][m].max()>.5): ink[s][m]=1   # petits trous dans le noir
            continue
        md=np.median(sat[s][m])
        if sz[i]<60000 or md>9: fill[s][m]=float(md>5.5)
    # zone de fond : retire les petites taches roses isolées
    f,k=label(fill>.5);sz=np.bincount(f.ravel())
    small=np.isin(f,np.where(sz<900)[0]);fill[small&(z==bg)]=0
    fill=np.clip((gf(fill,1.2)-.35)/.3,0,1);fill[ink>.02]=np.maximum(fill[ink>.02],ink[ink>.02])
    al=np.maximum(np.maximum(fill,ink),red)[...,None]
    c=SKIN*(1-red[...,None])+RED*red[...,None];c=c*(1-ink[...,None])+INK*ink[...,None]
    o=Image.fromarray(np.dstack([c,al*255]).round().astype(np.uint8),'RGBA').resize(size,Image.LANCZOS);o.save(dst)


if __name__ == "__main__":
    src_dir, dst_dir = Path(sys.argv[1]), Path(sys.argv[2])
    dst_dir.mkdir(parents=True, exist_ok=True)
    with Pool() as pool:
        pool.map(clean, [(p, dst_dir / p.name) for p in sorted(src_dir.glob("*.png"))])
