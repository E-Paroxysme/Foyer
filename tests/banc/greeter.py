#!/usr/bin/env python3
"""Banc d'essai de l'écran de connexion (defaults/greeter/shell.qml) avec un greetd
factice : un mauvais mot de passe est refusé, le bon lance la session avec la
commande attendue (« uwsm start hyprland-uwsm.desktop », directement : un
lancement via sh -c renvoyait à l'écran de connexion le 30/11/2026).
Usage : greeter.py  (code de sortie 0 si tout va bien)"""
import json, os, sys
from PySide6.QtCore import QTimer, QUrl, QObject
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow

ICI = os.path.dirname(os.path.abspath(__file__))
R = os.path.abspath(os.path.join(ICI, '..', '..'))
os.environ['QML_XHR_ALLOW_FILE_READ'] = '1'
app = QGuiApplication(sys.argv[:1])
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(ICI, 'stubs'))
journal, erreurs = [], []
eng.warnings.connect(lambda ws: [erreurs.append(w.toString()) for w in ws])
from PySide6.QtCore import qInstallMessageHandler
qInstallMessageHandler(lambda mode, ctx, msg: journal.append(msg))
# Comme une fois installé (/usr/share/foyer/greeter) : shell.qml avec Allumage.qml et le logo
import shutil, tempfile
dossier = tempfile.mkdtemp(prefix='banc-greeter-')
shutil.copy(os.path.join(R, 'defaults/greeter/shell.qml'), dossier)
for f in ('Allumage.qml', 'logo-demarrage.png'):
    shutil.copy(os.path.join(R, 'defaults/quickshell/foyer', f), dossier)
eng.load(QUrl.fromLocalFile(os.path.join(dossier, 'shell.qml')))
if not eng.rootObjects():
    print('ÉCHEC : écran de connexion non chargé', erreurs); sys.exit(1)
r = eng.rootObjects()[0]

def champ():
    """Le champ du mot de passe, cherché dans l'arbre visuel des fenêtres."""
    def chercher(item):
        for k in item.childItems():
            if k.objectName() == 'champ':
                return k
            t = chercher(k)
            if t is not None:
                return t
        return None
    for w in QGuiApplication.topLevelWindows():
        if isinstance(w, QQuickWindow):
            c = chercher(w.contentItem())
            if c is not None:
                return c
    return None

def essai(mdp):
    c = champ()
    if c is None:
        journal.append('PAS DE CHAMP')
        return
    c.setProperty('text', mdp)
    r.setProperty('occupe', False)
    from PySide6.QtCore import QMetaObject
    QMetaObject.invokeMethod(r, 'connecter')

r.setProperty('utilisateur', 'alex')
QTimer.singleShot(400, lambda: essai('faux'))
QTimer.singleShot(900, lambda: essai('bon'))
QTimer.singleShot(1500, app.quit)
app.exec()

ok = True
def verifier(cond, texte):
    global ok
    print(('ok   ' if cond else 'ÉCHEC ') + texte)
    ok = ok and cond
vraies = [e for e in erreurs if 'Error' in e or 'is not' in e or 'Cannot' in e or 'non-existent' in e]
verifier(not vraies, 'aucune erreur QML' + ('' if not vraies else ' : ' + vraies[0]))
verifier('PAS DE CHAMP' not in journal, 'champ du mot de passe trouvé (objectName « champ »)')
verifier('REPONSE mauvaise' in journal, 'mauvais mot de passe transmis puis refusé')
verifier(r.property('message') != '' , 'un message est affiché')
lancements = [l for l in journal if l.startswith('LAUNCH ')]
verifier(len(lancements) == 1, 'la session est lancée une fois avec le bon mot de passe')
if lancements:
    cmd = json.loads(lancements[0][7:])
    verifier(cmd[:2] == ['uwsm', 'start'], 'lancement direct par uwsm (pas via sh -c) : ' + ' '.join(cmd))
    envs = [json.loads(l[4:]) for l in journal if l.startswith('ENV ')]
    verifier(envs and all('=' in e and ' ' not in e for e in envs[0]), "variables d'environnement au format CLÉ=valeur : " + str(envs[:1]))
sys.exit(0 if ok else 1)
