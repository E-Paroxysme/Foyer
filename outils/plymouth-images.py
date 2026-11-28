#!/usr/bin/env python3
"""Génère les images de l'écran de démarrage Foyer (lecteur de disquette puis
logo disquette). Lancé à la main quand le dessin change ; les PNG sont versionnés
dans defaults/plymouth/. Usage : python3 outils/plymouth-images.py <polices> <sortie>"""
import sys, os
from PIL import Image, ImageDraw, ImageFont

POL, SORTIE = sys.argv[1], sys.argv[2]
K = 4  # dessin en 4x puis réduction : bords lisses
ACCENT = (255, 90, 31, 255)
ENCRE = (28, 28, 26, 255)
CORPS = (43, 42, 40, 255)
CREME = (244, 242, 238, 255)
TRAIT = (211, 206, 196, 255)

def toile(w, h):
    im = Image.new('RGBA', (w * K, h * K), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def r(d, box, rad=0, **kw):
    x0, y0, x1, y1 = (v * K for v in box)
    d.rounded_rectangle((x0, y0, x1 - 1, y1 - 1), rad * K, **kw)

def sauver(im, nom):
    w, h = im.size
    im.resize((w // K, h // K), Image.LANCZOS).save(os.path.join(SORTIE, nom))

def degrade(w, h, haut, bas):
    im = Image.new('RGBA', (w * K, h * K))
    for y in range(h * K):
        t = y / (h * K - 1)
        im.paste(tuple(int(haut[i] + (bas[i] - haut[i]) * t) for i in range(3)) + (255,), (0, y, w * K, y + 1))
    return im

def masque_arrondi(w, h, rads):
    m = Image.new('L', (w * K, h * K), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * K - 1, h * K - 1), rads * K, fill=255)
    return m

mono = lambda t: ImageFont.truetype(os.path.join(POL, 'GeistMono%5Bwght%5D.ttf'), t * K)
vt = lambda t: ImageFont.truetype(os.path.join(POL, 'VT323-Regular.ttf'), t * K)

# ---- Lecteur vu de dessus : capot (jusqu'au milieu de la fente) et lèvre du bas
W = 260
capot = degrade(W, 146, (243, 241, 236), (226, 222, 214))
m = Image.new('L', capot.size, 0)
ImageDraw.Draw(m).rounded_rectangle((0, 0, W * K - 1, 146 * K + 40 * K), 12 * K, fill=255)
fond = Image.new('RGBA', capot.size, (0, 0, 0, 0)); fond.paste(capot, (0, 0), m); capot = fond
d = ImageDraw.Draw(capot)
d.rounded_rectangle((0, 0, W * K - 1, 146 * K + 40 * K), 12 * K, outline=(196, 191, 181, 255), width=K)
for x in (12, W - 18):
    d.ellipse((x * K, 10 * K, (x + 6) * K, 16 * K), fill=(207, 202, 192, 255))
f = mono(10); t = 'LECTEUR A: · 1,44 MO'
tw = d.textlength(t, font=f); d.text(((W * K - tw) / 2, 38 * K), t, font=f, fill=(138, 133, 125, 255))
for y in (64, 70):
    d.rectangle((56 * K, y * K, (W - 56) * K, y * K + K), fill=TRAIT)
# lèvre avant (haut de la fente)
d.rectangle((0, 118 * K, W * K, 146 * K), fill=(219, 214, 206, 255))
d.line((0, 118 * K, W * K, 118 * K), fill=(196, 191, 181, 255), width=K)
d.rounded_rectangle((58 * K, 136 * K, (W - 58) * K, 152 * K), 5 * K, fill=ENCRE)  # moitié haute de la fente (coupée à 146)
d.rounded_rectangle((14 * K, 125 * K, 40 * K, 138 * K), 4 * K, fill=(240, 237, 231, 255), outline=(196, 191, 181, 255), width=K)
sauver(capot.crop((0, 0, W * K, 146 * K)), 'lecteur-capot.png')
# lèvre du bas (derrière la disquette)
im, d = toile(W, 16)
d.rounded_rectangle((0, -20 * K, W * K - 1, 16 * K - 1), 8 * K, fill=(211, 206, 196, 255), outline=(196, 191, 181, 255), width=K)
d.rounded_rectangle((58 * K, -10 * K, (W - 58) * K, 6 * K), 5 * K, fill=ENCRE)
sauver(im, 'lecteur-levre.png')
for nom, c in (('led-verte.png', (60, 207, 78, 255)), ('led-eteinte.png', (107, 106, 100, 255)), ('led-orange.png', ACCENT)):
    im, d = toile(9, 9); d.ellipse((0, 0, 9 * K - 1, 9 * K - 1), fill=c); sauver(im, nom)

# ---- Disquette (volet métallique en haut, étiquette en bas, coin coupé en haut à droite)
def disquette(w, h, etiquette_txt=None, volet=0, avec_volet=True):
    im, d = toile(w, h)
    c = int(w * 0.08)
    d.polygon([(0, 0), ((w - c) * K, 0), (w * K, c * K), (w * K, h * K), (0, h * K)], fill=CORPS)
    vx, vw, vh = int(w * 0.25), int(w * 0.5), int(h * 0.33)
    d.rectangle((vx * K, 0, (vx + vw) * K, vh * K), fill=ENCRE)
    ox = vx + volet
    if avec_volet:
        d.rectangle((ox * K, 0, (ox + vw) * K, vh * K), fill=(214, 210, 202, 255))
        d.rectangle(((ox + int(vw * .6)) * K, int(vh * .15) * K, (ox + int(vw * .6) + max(10, w // 10)) * K, int(vh * .82) * K), fill=CORPS)
    ex, eh = int(w * 0.1), int(h * 0.52)
    d.rectangle((ex * K, (h - eh) * K, (w - ex) * K, h * K), fill=CREME)
    d.rectangle((ex * K, (h - eh) * K, (w - ex) * K, (h - eh + max(7, h // 15)) * K), fill=ACCENT)
    if etiquette_txt is not None:
        f = vt(int(h * 0.2))
        d.text(((ex + 8) * K, (h - eh + h // 10) * K), etiquette_txt, font=f, fill=ENCRE)
        d.rectangle(((ex + 8) * K, (h - eh // 3) * K, (w - ex - 8) * K, (h - eh // 3) * K + K), fill=TRAIT)
    return im
sauver(disquette(120, 124, 'FOYER'), 'disquette.png')
# Logo : corps sans volet + volet à part (il glisse) + étiquettes « F », « FO »…
im = disquette(132, 132, avec_volet=False)
sauver(im, 'logo-corps.png')
im, d = toile(66, 43)
d.rectangle((0, 0, 66 * K, 43 * K), fill=(214, 210, 202, 255))
d.rectangle((40 * K, 7 * K, 53 * K, 36 * K), fill=CORPS)
sauver(im, 'logo-volet.png')
for n in range(6):
    im, d = toile(106, 68)
    d.rectangle((0, 0, 106 * K, 68 * K), fill=CREME)
    d.rectangle((0, 0, 106 * K, 9 * K), fill=ACCENT)
    d.text((9 * K, 8 * K), 'FOYER'[:n], font=vt(30), fill=ENCRE)
    d.rectangle((9 * K, 50 * K, 97 * K, 51 * K), fill=TRAIT)
    sauver(im, 'logo-etiquette-%d.png' % n)
for nom, c in (('barre-allumee.png', ACCENT), ('barre-eteinte.png', (201, 196, 186, 255))):
    im, d = toile(14, 6); d.rounded_rectangle((0, 0, 14 * K - 1, 6 * K - 1), 2 * K, fill=c); sauver(im, nom)
# Textes sous le lecteur
for nom, t in (('texte-inserer.png', 'INSÉRER LA DISQUETTE'), ('texte-lecture.png', 'LECTURE A:'), ('texte-chargement.png', 'CHARGEMENT DE FOYER')):
    f = vt(22); tw = int(ImageDraw.Draw(Image.new('L', (1, 1))).textlength(t, font=f) / K) + 4
    im, d = toile(tw, 24); d.text((2 * K, 0), t, font=f, fill=(87, 83, 76, 255)); sauver(im, nom)
print('ok')

# Dernière image de Plymouth, pour l'effet « téléviseur » (Allumage.qml)
I = lambda n: Image.open(os.path.join(SORTIE, n + '.png')).convert('RGBA')
im = Image.new('RGBA', (264, 162), (0, 0, 0, 0))
im.alpha_composite(I('logo-corps'), (66, 0)); im.alpha_composite(I('logo-volet'), (66 + 33 + 22, 0))
im.alpha_composite(I('logo-etiquette-5'), (66 + 13, 64))
for i in range(10): im.alpha_composite(I('barre-allumee'), (132 - 92 + i * 19, 156))
im.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'defaults', 'quickshell', 'foyer', 'logo-demarrage.png'))
