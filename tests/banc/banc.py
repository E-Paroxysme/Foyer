#!/usr/bin/env python3
"""Banc d'essai Foyer : charge l'interface Quickshell avec des modules factices
et prend des captures. Usage : banc.py [theme] [scenario...]

Scénarios : accueil · vue:<nom> · touche:Down|Return|Shift+Right… · appel:objet.methode[:arg] · lire:objet.prop ·
cap:objet=nom · obj:fenetre/objectName.prop=json · vprop:vueX.prop=json ·
appelobj:fenetre/objectName.methode · prop:objet.nom=json · attente:ms · audit
Variables : LANGUE=en, DISPOSITION=fichier.json (disposition du hub imposée),
BANC_TRAVAIL=dossier des captures."""
import json, os, re, shutil, subprocess, sys
from PySide6.QtCore import QTimer, QUrl, QObject
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow

# Dépôt Foyer (deux dossiers au-dessus) ; travail et captures dans BANC_TRAVAIL
# (par défaut tests/banc/travail, ignoré par git). Les modules factices de
# Quickshell (Hyprland, Pipewire, Greetd…) sont dans stubs/.
ICI = os.path.dirname(os.path.abspath(__file__))
R = os.path.abspath(os.path.join(ICI, '..', '..'))
B = os.environ.get('BANC_TRAVAIL', os.path.join(ICI, 'travail'))
STUBS = os.path.join(ICI, 'stubs')
os.makedirs(B, exist_ok=True)
theme = sys.argv[1] if len(sys.argv) > 1 else 'atelier'
scenarios = sys.argv[2:] or ['accueil']
H = os.path.join(B, 'home')
shutil.rmtree(os.path.join(B, 'conf'), ignore_errors=True)
os.makedirs(os.path.join(B, 'conf'))
for f in os.listdir(f'{R}/defaults/quickshell/foyer'):
    if not f.endswith(('.qml', '.js', '.json')):
        shutil.copy(f'{R}/defaults/quickshell/foyer/{f}', os.path.join(B, 'conf', f)); continue
    src = open(f'{R}/defaults/quickshell/foyer/{f}').read()
    if f.endswith('.qml'):
        src = re.sub(r'^\s*Wlr(Layershell|KeyboardFocus)?\.[^\n]*$', '', src, flags=re.M)
    open(os.path.join(B, 'conf', f), 'w').write(src)
with open(os.path.join(B, 'conf', 'qmldir'), 'w') as q:
    for f in sorted(os.listdir(os.path.join(B, 'conf'))):
        if f.endswith('.qml') and f != 'shell.qml':
            s0 = open(os.path.join(B, 'conf', f)).read()
            q.write(('singleton ' if 'pragma Singleton' in s0 else '') + f[:-4] + ' 1.0 ' + f + '\n')
os.makedirs(f'{H}/.config/quickshell/foyer', exist_ok=True)
os.makedirs(f'{H}/.config/foyer', exist_ok=True)
# PALETTE=fichier.json : couleurs du fond (bin/foyer-palette) posées sur le thème
couches = [f'{R}/defaults/foyer/theme.json', f'{R}/defaults/themes/{theme}.json'] + ([os.environ['PALETTE']] if os.environ.get('PALETTE') else [])
fusion = subprocess.run(['jq', '-s', 'reduce .[] as $c ({}; . * $c)'] + couches, capture_output=True, text=True).stdout
open(f'{H}/.config/quickshell/foyer/theme.json', 'w').write(fusion)
# Langue de l'interface : LANGUE=en tests/banc/banc.py … (français par défaut)
open(f'{H}/.config/foyer/langue', 'w').write(os.environ.get('LANGUE', 'fr') + '\n')
os.makedirs(f'{H}/.local/share', exist_ok=True)
if not os.path.lexists(f'{H}/.local/share/foyer'):
    os.symlink(R, f'{H}/.local/share/foyer')
for f in ('tuiles.json', 'disposition.json'):
    shutil.copy(f'{R}/defaults/foyer/{f}', f'{H}/.config/foyer/{f}')
if os.environ.get('DISPOSITION'):
    shutil.copy(os.environ['DISPOSITION'], f'{H}/.config/foyer/disposition.json')

# BIBELOTS=1 : bibelots posés, séries suivies, notes et bibelots perso d'exemple
# (BIBELOTS=vide : rien sur le bureau)
bib = os.environ.get('BIBELOTS', 'vide')
os.makedirs(f'{H}/.local/state/foyer', exist_ok=True)
for f in (f'{H}/.local/state/foyer/bibelots.json', f'{H}/.local/state/foyer/chapitres.json', f'{H}/.config/foyer/chapitres.json', f'{H}/.config/foyer/notes.txt'):
    if os.path.exists(f):
        os.remove(f)
json.dump({'grille': None, 'places': []}, open(f'{H}/.config/foyer/bibelots.json', 'w'))
if bib != 'vide':
    SM, U2 = 'https://www.scan-manga.com/1/Serie.html', 'https://autre.example/manga/k'
    def chap(cle, serie, n, **k):
        return dict({'id': f'{cle}-{n}', 'cle': cle, 'serie': serie, 'num': n, 'chapitre': f'Chapitre {n}', 'url': 'https://x.example/', 'source': SM, 'site': 'Scan-Manga', 'vu': 1, 'lu': 0}, **k)
    def etat(nom, lu, nums, src=SM, site='Scan-Manga'):
        return {'nom': nom, 'lu': lu, 'max': nums[0] if nums else None, 'liste': [{'num': n, 'chapitre': f'Chapitre {n}', 'url': 'https://x/', 'source': src, 'site': site} for n in nums], 'sources': {}}
    e = {'kingdom': etat('Kingdom', 898, [899, 898], U2, 'autre.example'), 'onepiece': etat('One Piece', 1202, [1202, 1201], site='Manga Plus'),
         'infinitemage': etat('Infinite Mage', 197, [199, 198, 197]), 'murimlogin': etat('Murim Login', None, [240])}
    e['kingdom']['sources'] = {SM: {'vu': 1, 'erreur': '', 'dernier': 898}, U2: {'vu': 1, 'erreur': '', 'dernier': 899}}
    json.dump({'actif': True, 'notifier': True, 'series': [{'nom': 'Infinite Mage', 'sources': [SM]}, {'nom': 'Kingdom', 'sources': [SM, U2]}, {'nom': 'One Piece', 'sources': [SM]},
               {'nom': 'Murim Login', 'sources': []}, {'nom': "Swordmaster's Youngest Son", 'sources': []}]}, open(f'{H}/.config/foyer/chapitres.json', 'w'))
    json.dump({'version': 3, 'series': e, 'verifie': 1798480000, 'trouvees': 1, 'erreur': '', 'introuvables': ['swordmastersyoungestson'],
               'sorties': [chap('kingdom', 'Kingdom', 899), chap('infinitemage', 'Infinite Mage', 199, ancien=True), chap('infinitemage', 'Infinite Mage', 198, ancien=True), chap('onepiece', 'One Piece', 1202, lu=9)],
               'historique': [chap('kingdom', 'Kingdom', n, lu=1798400000 - 604800 * i) for i, n in enumerate((898, 897, 896))]}, open(f'{H}/.local/state/foyer/chapitres.json', 'w'))
    open(f'{H}/.config/foyer/notes.txt', 'w').write('Photocopies TP\n✓ Rendre les clés\nPain\n')
    os.makedirs(os.path.join(B, 'conf', 'bibelots', 'compteur'), exist_ok=True)
    sys.path.insert(0, f'{R}/tests')
    q = open(f'{R}/bin/foyer-bibelots').read().split("QML = \'\'\'")[1].split("\'\'\'")[0].replace('@NOM@', 'Compteur')
    open(os.path.join(B, 'conf', 'bibelots', 'compteur', 'Bibelot.qml'), 'w').write(q)
    p = lambda i, nom, aff, cmd, **k: dict({'id': i, 'nom': nom, 'description': '', 'taille': [4, 3], 'mini': [3, 2], 'maxi': [12, 10], 'code': True, 'autorise': True, 'source': '', 'affichage': aff, 'texte': '', 'commande': cmd, 'clic': '', 'toutes': 60, 'dossier': '/tmp'}, **k)
    json.dump({'bibelots': [p('vacances', 'Vacances', 'valeur', 'echo 187; echo jours'), p('disque', 'Disque', 'jauge', 'echo 71; echo disque', taille=[5, 3]),
                            p('compteur', 'Compteur', 'valeur', '', source=os.path.join(B, 'conf', 'bibelots', 'compteur', 'Bibelot.qml'), taille=[4, 4]),
                            p('partage', 'Partagé', 'valeur', '', autorise=False)]}, open(f'{H}/.local/state/foyer/bibelots.json', 'w'))
    if bib != 'aucun':
        json.dump({'grille': [37, 20], 'places': json.loads(os.environ['PLACES']) if os.environ.get('PLACES') else [dict(zip(('id', 'x', 'y', 'l', 'h'), t)) for t in (
            ('piles', 0, 0, 6, 5), ('ephemeride', 7, 0, 7, 4), ('carnet', 15, 0, 6, 5), ('chapitres', 22, 0, 7, 7), ('horloge', 30, 0, 6, 3),
            ('vacances', 0, 6, 4, 3), ('disque', 5, 6, 5, 3), ('compteur', 11, 6, 4, 4), ('partage', 16, 6, 4, 3))]}, open(f'{H}/.config/foyer/bibelots.json', 'w'))

# AMBIANCE=defaults/ambiances/<id> : ses éléments QML chargés comme sur le bureau
# (copiés à côté des types de Foyer, liste dans l'état de l'ambiance active).
os.makedirs(f'{H}/.local/state/foyer/ambiance', exist_ok=True)
elements = []
if os.environ.get('AMBIANCE'):
    src = os.path.join(R, os.environ['AMBIANCE'], 'elements')
    dst = os.path.join(B, 'conf', 'ambiance', 'banc')
    os.makedirs(dst, exist_ok=True)
    for f in sorted(os.listdir(src)) if os.path.isdir(src) else []:
        t = open(os.path.join(src, f)).read()
        if f.endswith('.qml'):
            t = re.sub(r'^\s*Wlr(Layershell|KeyboardFocus)?\.[^\n]*$', '', t, flags=re.M)
        open(os.path.join(dst, f), 'w').write(t)
        if f.endswith('.qml'):
            elements.append(os.path.join(dst, f))
json.dump({'id': 'banc', 'elements': elements, 'sons': []}, open(f'{H}/.local/state/foyer/ambiance/actif.json', 'w'))

os.environ['QML_XHR_ALLOW_FILE_READ'] = '1'
app = QGuiApplication([sys.argv[0], H] + os.environ.get('ECRAN', '1366x768').split('x'))
eng = QQmlApplicationEngine()
eng.addImportPath(STUBS)
erreurs = []
eng.warnings.connect(lambda ws: [erreurs.append(w.toString()) or print('AVERT', w.toString()) for w in ws])
# Les composants chargés à la main (shell.qml : creer()) signalent leurs erreurs par
# console.warn : on les compte aussi.
from PySide6.QtCore import qInstallMessageHandler
def _messages(mode, ctx, msg):
    print('qml:', msg)
    if 'erreur dans' in msg or 'impossible de créer' in msg:
        erreurs.append('Error ' + msg)
qInstallMessageHandler(_messages)
eng.load(QUrl.fromLocalFile(os.path.join(B, 'conf', 'shell.qml')))
racine = eng.rootObjects()[0]

def fenetre(nom):
    if nom == 'racine':
        return racine
    o = racine.property(nom)
    if o is None:           # fenêtre chargée par fichier : son type (RangerBureau…)
        o = next((w for w in QGuiApplication.topLevelWindows() if w.isVisible() and w.metaObject().className().startswith(nom + '_')), None)
    return o

def trouver(fen, nom):
    """Objet visuel par objectName (parcours des enfants visuels : findChild ne
    voit pas les éléments placés dans un Layout par une propriété par défaut)."""
    pile = [fenetre(fen).contentItem()]
    while pile:
        it = pile.pop()
        try:
            if it.objectName() == nom:
                return it
            pile.extend(it.childItems())
        except RuntimeError:
            pass
    return None

def cap(o, nom):
    img = o.grabWindow()
    chemin = os.path.join(B, f'cap-{nom}.png')
    img.save(chemin)
    print('capture', chemin)

etapes = []
def plus_tard(ms, f):
    etapes.append((ms, f))

t = 900
for sc in scenarios:
    if sc == 'accueil':
        plus_tard(t, lambda: fenetre('hub').setProperty('ouvert', True)); t += 1300
        plus_tard(t, lambda: cap(fenetre('hub'), 'accueil')); t += 200
    elif sc.startswith('js:'):
        code = sc[3:]
        def run(code=code):
            fenetre('hub').setProperty('ouvert', True)
            QObject  # noqa
            eng.evaluate  # noqa
        plus_tard(t, run); t += 200
    elif sc.startswith('vue:'):
        v = sc[4:]
        plus_tard(t, lambda v=v: (fenetre('hub').setProperty('ouvert', True), fenetre('hub').setProperty('vue', v))); t += 1300
        plus_tard(t, lambda v=v: cap(fenetre('hub'), 'vue-' + v)); t += 200
    elif sc.startswith('appel:'):
        # appel:objet.methode[:arg]
        _, cible, *arg = sc.split(':')
        obj, meth = cible.split('.')
        def run(obj=obj, meth=meth, arg=arg):
            from PySide6.QtCore import QMetaObject, Q_ARG, Qt
            o = fenetre(obj)
            if arg:
                QMetaObject.invokeMethod(o, meth, Qt.DirectConnection, Q_ARG('QVariant', arg[0]))
            else:
                QMetaObject.invokeMethod(o, meth, Qt.DirectConnection)
        plus_tard(t, run); t += 1300
    elif sc.startswith('lire:'):
        # lire:fenetre.prop, ou lire:fenetre/objectName.prop (objet nommé dans la fenêtre)
        obj, prop = sc[5:].rsplit('.', 1)
        def lire(obj=obj, prop=prop):
            if '/' in obj:
                from PySide6.QtCore import QObject as QO
                fen, nomobj = obj.split('/')
                o = fenetre(fen).contentItem().findChild(QO, nomobj) or trouver(fen, nomobj)
                print('LIRE', nomobj + '.' + prop, o.property(prop) if o is not None else 'INTROUVABLE')
            else:
                print('LIRE', prop, fenetre(obj).property(prop))
        plus_tard(t, lire); t += 100
    elif sc.startswith('cap:'):
        obj, nom = sc[4:].split('=')
        plus_tard(t, lambda obj=obj, nom=nom: cap(fenetre(obj), nom)); t += 200
    elif sc.startswith('obj:'):
        # obj:fenetre/objectName.prop=json
        cible, val = sc[4:].split('=', 1)
        fen, reste = cible.split('/')
        nomobj, prop = reste.split('.')
        def run(fen=fen, nomobj=nomobj, prop=prop, val=val):
            from PySide6.QtCore import QObject as QO
            o = fenetre(fen).contentItem().findChild(QO, nomobj) or trouver(fen, nomobj)
            if o is None:
                print('INTROUVABLE', nomobj)
            else:
                o.setProperty(prop, json.loads(val))
        plus_tard(t, run); t += 700
    elif sc.startswith('appelobj:'):
        # appelobj:fenetre/objectName.methode
        fen, reste = sc[9:].split('/')
        nomobj, meth = reste.split('.')
        def run(fen=fen, nomobj=nomobj, meth=meth):
            from PySide6.QtCore import QObject as QO, QMetaObject, Qt
            o = fenetre(fen).contentItem().findChild(QO, nomobj)
            QMetaObject.invokeMethod(o, meth, Qt.DirectConnection)
        plus_tard(t, run); t += 900
    elif sc.startswith('touche:'):
        # touche:Down, touche:Return, touche:Shift+Right… (clavier simulé dans le hub)
        # touche:fonds/Right : dans une autre fenêtre que le hub
        def appuyer(nom=sc[7:]):
            from PySide6.QtTest import QTest
            from PySide6.QtCore import Qt
            fen, _, nom = nom.rpartition('/')
            *mods, cle = nom.split('+')
            m = Qt.KeyboardModifier.NoModifier
            for x in mods:
                m |= getattr(Qt.KeyboardModifier, x + 'Modifier')
            f = fenetre(fen or 'hub')
            QTest.keyClick(f, getattr(Qt.Key, 'Key_' + cle), m)
        plus_tard(t, appuyer); t += 250
    elif sc == 'bureau':
        # Tous les bibelots posés, à leur place, dans une seule image : cap-bureau.png
        def bureau():
            from PySide6.QtGui import QImage, QPainter, QColor
            ec = [int(x) for x in os.environ.get('ECRAN', '1366x768').split('x')]
            img = QImage(ec[0], ec[1], QImage.Format_ARGB32)
            img.fill(QColor(os.environ.get('FOND', '#dccabf')))
            pt = QPainter(img)
            n = 0
            for w in QGuiApplication.topLevelWindows():
                if w.isVisible() and w.contentItem().childItems() and 'VueBibelot' in w.contentItem().childItems()[0].metaObject().className():
                    v = w.contentItem().childItems()[0]
                    pt.drawImage(w.property('margeGauche'), w.property('margeHaut'), w.grabWindow().copy(0, 0, int(v.width()) + 1, int(v.height()) + 1))
                    n += 1
            pt.end()
            img.save(os.path.join(B, 'cap-bureau.png'))
            print('BIBELOTS', n)
        plus_tard(t, bureau); t += 400
    elif sc.startswith('bprop:'):
        # bprop:ranger=true — propriété du singleton Bureau
        def bprop(sc=sc[6:]):
            nom, val = sc.split('=', 1)
            racine.property('bureau').setProperty(nom, json.loads(val))
        plus_tard(t, bprop); t += 600
    elif sc.startswith('souris:'):
        # souris:Fenetre/x1,y1[/x2,y2] : clic, ou glisser d'un point à l'autre
        def souris(sc=sc[7:]):
            from PySide6.QtTest import QTest
            from PySide6.QtCore import Qt, QPoint
            nom, *pts = sc.split('/')
            f = fenetre(nom)
            pts = [QPoint(*map(int, p.split(','))) for p in pts]
            QTest.mousePress(f, Qt.LeftButton, Qt.NoModifier, pts[0])
            a, b = pts[0], pts[-1]
            for i in range(1, 11) if len(pts) > 1 else []:
                QTest.mouseMove(f, QPoint(a.x() + (b.x() - a.x()) * i // 10, a.y() + (b.y() - a.y()) * i // 10), 10)
            if not sc.endswith('/tenu'):
                QTest.mouseRelease(f, Qt.LeftButton, Qt.NoModifier, b)
        plus_tard(t, souris); t += 900
    elif sc == 'fenetres':
        # Capture de toutes les fenêtres visibles (éléments d'ambiance…) : cap-fenetre-N.png
        def toutes():
            for n, w in enumerate(w for w in QGuiApplication.topLevelWindows() if w.isVisible()):
                if hasattr(w, 'grabWindow'):
                    w.grabWindow().save(os.path.join(B, f'cap-fenetre-{n}.png'))
                    print('capture fenetre', n, w.width(), w.height(), w.metaObject().className(), [c.metaObject().className() for c in w.contentItem().childItems()][:6])
        plus_tard(t, toutes); t += 200
    elif sc.startswith('attente:'):
        t += int(sc[8:])
    elif sc.startswith('vprop:'):
        # vprop:vueX.prop=json — propriété d'une vue du hub (vueReglages, vueLogitheque…)
        cible, val = sc[6:].split('=', 1)
        v, nom = cible.split('.')
        plus_tard(t, lambda v=v, nom=nom, val=val: fenetre('hub').property(v).setProperty(nom, json.loads(val))); t += 900
    elif sc == 'audit':
        # Modules du hub : textes coupés ou sortis du cadre, icônes écrasées.
        # Imprime « AUDIT {json} » (tests/audit_hub.py s'en sert).
        def audit():
            hub = fenetre('hub')
            zone = trouver('hub', 'zoneModules')
            res = {}
            for m in (zone.childItems() if zone else []):
                cle = m.property('cle')
                if not cle or not m.isVisible() or m.height() <= 0:
                    continue
                pb = []
                W = m.width()
                def marche(it):
                    for c in it.childItems():
                        if not c.isVisible() or c.opacity() == 0:
                            continue
                        nomc = c.metaObject().className()
                        p = c.mapToItem(m, 0, 0)
                        x, w, h = p.x(), c.width(), c.height()
                        txt = c.property('text') if 'Text' in nomc and 'Input' not in nomc and 'Edit' not in nomc else None
                        if txt:
                            if c.property('truncated'):
                                pb.append(['tronqué', txt[:40]])
                            elif x + min(w, c.property('contentWidth') or w) > W + 2 or x < -2:
                                pb.append(['déborde', txt[:40], round(x), round(w), round(W)])
                            elif w < 2:
                                pb.append(['écrasé', txt[:40]])
                        if ('Image' in nomc or 'Shape' in nomc) and w * h > 0:
                            if w < 4 or h < 4:
                                pb.append(['icône écrasée', nomc, round(w), round(h)])
                            elif x + w > W + 2 or x < -2:
                                pb.append(['icône hors cadre', nomc, round(x), round(w), round(W)])
                        # Zone qui coupe son contenu exprès (texte défilant de l'écran LCD…) :
                        # ce qui dépasse n'est pas visible, on ne descend pas dedans.
                        if not c.clip():
                            marche(c)
                marche(m)
                res[cle] = {'l': round(W), 'h': round(m.height()), 'pb': pb}
            print('AUDIT', json.dumps(res, ensure_ascii=False))
        plus_tard(t, lambda: fenetre('hub').setProperty('ouvert', True)); t += 1500
        plus_tard(t, audit); t += 200
    elif sc.startswith('prop:'):
        # prop:objet.nom=valeur_json
        cible, val = sc[5:].split('=', 1)
        obj, nom = cible.split('.')
        plus_tard(t, lambda obj=obj, nom=nom, val=val: fenetre(obj).setProperty(nom, json.loads(val))); t += 900
for ms, f in etapes:
    QTimer.singleShot(ms, f)
QTimer.singleShot(t + 300, app.quit)
app.exec()
nb_erreurs = len([e for e in erreurs if 'Error' in e or 'is not' in e or 'Cannot' in e or 'non-existent' in e])
print('ERREURS', nb_erreurs)
sys.exit(1 if nb_erreurs else 0)
