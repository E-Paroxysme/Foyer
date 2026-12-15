// Géré par Foyer. Réglages › Système. Les données et les actions sont dans
// Reglages.qml (propriété « reglages ») ; ce fichier ne fait que l'affichage.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "Disposition.js" as Disposition
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "Icones.js" as Icones

ColumnLayout {
    required property var reglages
    spacing: 10
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: "Foyer " + (reglages.etat.foyer ? reglages.etat.foyer.version : ""); color: Theme.texte; font.family: Theme.police; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: Langue.t("Mises à jour avec instantané Btrfs avant chaque changement"); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
            }
            Bouton { texte: Langue.t("Version précédente"); onClic: reglages.terminal("Foyer", ["foyer", "rollback"]) }
            Bouton {
                texte: reglages.pastille && reglages.pastille.majDispo > 0 ? Langue.t("Mettre à jour (") + reglages.pastille.majDispo + ")" : Langue.t("Mettre à jour")
                plein: true
                onClic: { if (reglages.pastille) reglages.pastille.mettreAJour(); reglages.fermer(); }
            }
        }
    }
    Carte {
        id: carteDisque
        Layout.fillWidth: true
        readonly property var d: reglages.stockage || reglages.etat.disque || { utilise: 0, total: 1 }
        RowLayout {
            Layout.fillWidth: true
            Text { text: Langue.t("Espace disque"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; Layout.fillWidth: true }
            Text { text: reglages.octets(carteDisque.d.utilise) + Langue.t(" sur ") + reglages.octets(carteDisque.d.total); color: Theme.discret; font.family: Theme.police; font.pixelSize: 13 }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 8
            radius: 4
            color: Theme.voile(0.12)
            Rectangle { width: parent.width * Math.min(1, carteDisque.d.utilise / Math.max(1, carteDisque.d.total)); height: 8; radius: 4; color: Theme.accent }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 6
            visible: !!reglages.stockage
            Repeater {
                model: reglages.stockage ? reglages.stockage.dossiers.filter(x => x.taille > 50e6).slice(0, 5).concat(reglages.stockage.caches > 100e6 ? [{ nom: Langue.t("Caches"), taille: reglages.stockage.caches }] : []) : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: texteDossier.implicitWidth + 18
                    implicitHeight: 24
                    radius: 12
                    color: Theme.voile(0.07)
                    Text {
                        id: texteDossier
                        anchors.centerIn: parent
                        text: parent.modelData.nom + " · " + reglages.octets(parent.modelData.taille)
                        color: Theme.texte; font.family: Theme.police; font.pixelSize: 12
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                Layout.fillWidth: true
                text: reglages.stockage ? reglages.octets(reglages.stockage.libre) + Langue.t(" libres") : ""
                color: reglages.stockage && reglages.stockage.libre < 6e9 ? Theme.accentTexte : Theme.discret
                font.family: Theme.police; font.pixelSize: 12
            }
            Bouton {
                texte: Langue.t("Libérer de la place")
                onClic: reglages.agir(["nettoyer"], () => { reglages.message = Langue.t("Caches vidés."); reglages.lireStockage(); }, () => reglages.message = Langue.t("Nettoyage interrompu."))
            }
            Bouton {
                texte: Langue.t("Analyser")
                onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "baobab"]); reglages.fermer(); }
            }
        }
    }
    Etiquette { texte: Langue.t("Sauvegarde et téléphone"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: Langue.t("Sauvegarde de tes fichiers"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text { Layout.fillWidth: true; text: Langue.t("Sur une clé ou un disque USB, chiffrée, automatique (Déjà Dup). Les instantanés ne protègent pas d'une panne du disque."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
            }
            Bouton { texte: Langue.t("Ouvrir"); onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "deja-dup"]); reglages.fermer(); } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: Langue.t("Téléphone (KDE Connect)"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 14 }
                Text { Layout.fillWidth: true; text: Langue.t("Fichiers, notifications et presse-papiers avec ton Android (appli KDE Connect), sur le même Wi-Fi."); color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; wrapMode: Text.Wrap }
            }
            Bouton { texte: Langue.t("Associer"); onClic: { Quickshell.execDetached([Foyer.lanceur, "--", "kdeconnect-app"]); reglages.fermer(); } }
        }
    }
    Carte {
        Layout.fillWidth: true
        LigneInter {
            titre: Langue.t("Date et heure automatiques")
            aide: Langue.t("Fuseau : ") + (reglages.etat.heure ? reglages.etat.heure.fuseau : "")
            actif: reglages.etat.heure ? reglages.etat.heure.auto : true
            onBascule: v => reglages.agir(["heure", v ? 1 : 0], () => reglages.lireEtat())
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: 10
        columnSpacing: 10
        Repeater {
            model: {
                const p = reglages.etat.pc || {};
                return [[Langue.t("Ordinateur"), ((p.fabricant || "") + " " + (p.modele || "")).trim() || "—"], [Langue.t("Processeur"), p.processeur || "—"],
                        [Langue.t("Mémoire"), reglages.octets(p.memoire)], [Langue.t("Graphismes"), Theme.eco ? Langue.t("Profil économe") : Langue.t("Profil normal")], [Langue.t("Noyau Linux"), p.noyau || "—"]];
            }
            delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 58
                radius: 14
                color: Theme.voile(0.045)
                Column {
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 28
                    spacing: 2
                    Text { text: parent.parent.modelData[0]; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12 }
                    Text { width: parent.width; text: parent.parent.modelData[1]; color: Theme.texte; font.family: Theme.police; font.pixelSize: 14; elide: Text.ElideRight }
                }
            }
        }
    }
    // Ouverture de session : écran de connexion, directe, console
    Etiquette { texte: Langue.t("Ouverture de session"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Component.onCompleted: reglages.lireSession()
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [["graphique", Langue.t("Écran de connexion")], ["directe", Langue.t("Directe")], ["console", Langue.t("Console")]]
                delegate: Bouton {
                    required property var modelData
                    texte: modelData[1]
                    plein: (reglages.session.connexion || "graphique") === modelData[0]
                    actif: modelData[0] !== "directe" || reglages.session.chiffre === true
                    onClic: if ((reglages.session.connexion || "graphique") !== modelData[0])
                        reglages.terminalGarde(Langue.t("Ouverture de session"), ["foyer", "connexion", modelData[0]])
                }
            }
            Item { Layout.fillWidth: true }
        }
        Text {
            Layout.fillWidth: true
            text: ({
                graphique: Langue.t("Écran de connexion : nom et mot de passe à chaque démarrage."),
                directe: Langue.t("Directe : la session s'ouvre après la phrase de passe du disque, sans second mot de passe. L'écran de verrouillage protège ensuite la session."),
                console: Langue.t("Console : connexion en mode texte, pour dépanner. La session graphique se lance à la main.")
            })[reglages.session.connexion || "graphique"] + (reglages.session.chiffre === false ? Langue.t(" « Directe » n'est possible qu'avec un disque chiffré.") : "")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Text {
            Layout.fillWidth: true
            text: Langue.t("Le changement demande ton mot de passe et prend effet au prochain démarrage.")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
    }
    // Filet de sécurité du démarrage (modules/85-secours.sh)
    Etiquette { texte: Langue.t("Démarrage de secours"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Ligne {
            titre: Langue.t("Image du dernier démarrage réussi")
            valeur: reglages.session.secoursDemarre ? Langue.t("⚠ démarré dessus : l'image normale n'a pas démarré")
                  : (reglages.session.secoursGarde ? Langue.t("gardée le ") + new Date(reglages.session.secoursGarde * 1000).toLocaleDateString(Qt.locale(Langue.locale), "d MMM yyyy")
                  : (reglages.session.secoursActif ? Langue.t("pas encore gardée") : Langue.t("pas en place")))
        }
        Text {
            Layout.fillWidth: true
            text: reglages.session.secoursDemarre
                  ? Langue.t("Lance « Vérifier le système » : il indique comment réparer l'image normale.")
                  : Langue.t("Si une mise à jour empêche de démarrer, le menu de démarrage s'affiche tout seul et propose « Foyer — dernier démarrage réussi ».")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
    }
    // Entretien du SSD : TRIM à travers le chiffrement (seulement si le disque
    // système est chiffré ; sinon il marche déjà). Dans un terminal : il faut
    // la phrase du disque.
    Carte {
        id: carteTrim
        Layout.fillWidth: true
        readonly property var trim: reglages.etat.trim || ({ chiffre: false })
        visible: trim.chiffre === true
        LigneInter {
            titre: Langue.t("Entretien du SSD (TRIM)")
            aide: Langue.t("Garde le SSD rapide et limite son usure. Aucune perte de données ni de vitesse. Contrepartie : disque en main, on voit quelles zones sont vides, pas leur contenu. Demande la phrase du disque.")
            actif: carteTrim.trim.actif === true
            onBascule: v => reglages.terminalGarde(Langue.t("Entretien du SSD"), ["foyer", "trim", v ? "oui" : "non"])
        }
    }
    // Entretien : commandes de diagnostic, dans un terminal qui reste ouvert
    Etiquette { texte: Langue.t("Entretien"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Ligne {
            titre: Langue.t("Vérifier le système")
            valeur: Langue.t("Démarrage, connexion, services, réseau")
            bouton: Langue.t("Vérifier")
            onAction: reglages.terminalGarde(Langue.t("Vérifier le système"), ["foyer", "verifier"])
        }
        Ligne {
            titre: Langue.t("Mesurer la réactivité")
            valeur: Langue.t("Hub, applications, mémoire, démarrage")
            bouton: Langue.t("Mesurer")
            onAction: reglages.terminalGarde(Langue.t("Mesurer la réactivité"), ["foyer", "mesure"])
        }
        Ligne {
            titre: Langue.t("Redémarrer le hub")
            valeur: Langue.t("S'il est figé ou n'affiche plus quelque chose")
            bouton: Langue.t("Redémarrer")
            // Le service systemd relance le hub (la commande part du hub lui-même : elle
            // doit confier le redémarrage à systemd, pas tuer le hub puis le relancer).
            onAction: { reglages.fermer(); Quickshell.execDetached(["sh", "-c", "systemctl --user restart foyer-hub.service || systemd-run --user --quiet --collect foyer hub"]); }
        }
    }
    Etiquette { texte: Langue.t("Instantanés Btrfs"); Layout.topMargin: 6 }
    Carte {
        Layout.fillWidth: true
        Text {
            visible: !reglages.instantanes.disponible
            Layout.fillWidth: true
            text: Langue.t("Instantanés non disponibles (système de fichiers autre que Btrfs, ou accès pas encore donné : lance foyer update).")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Text {
            visible: reglages.instantanes.disponible
            Layout.fillWidth: true
            text: Langue.t("Un état du système est gardé avant et après chaque installation. Pour revenir en arrière, redémarre et choisis l'instantané dans le menu de démarrage ; pour récupérer un fichier, parcours-le.")
            color: Theme.discret; font.family: Theme.police; font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Repeater {
            model: reglages.instantanes.liste.slice(0, 8)
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Text { text: Langue.t("n° ") + modelData.numero; color: Theme.discret; font.family: Theme.police; font.pixelSize: 12; Layout.preferredWidth: 44 }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text { Layout.fillWidth: true; text: modelData.description || Langue.t("Instantané"); color: Theme.texte; font.family: Theme.police; font.pixelSize: 13; elide: Text.ElideRight }
                    Text { text: modelData.date; color: Theme.discret; font.family: Theme.police; font.pixelSize: 11 }
                }
                Bouton {
                    texte: Langue.t("Parcourir")
                    onClic: { Quickshell.execDetached(["xdg-open", "/.snapshots/" + parent.modelData.numero + "/snapshot"]); reglages.fermer(); }
                }
            }
        }
        RowLayout {
            visible: reglages.instantanes.disponible
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            Bouton { texte: Langue.t("Créer un instantané maintenant"); onClic: reglages.agir(["instantanes", "creer"], () => reglages.lireInstantanes(), Langue.t("Instantané non créé.")) }
        }
    }
    Lien {
        texte: Langue.t("Imprimantes…")
        onClic: { Qt.openUrlExternally("http://localhost:631"); reglages.fermer(); }
    }
}
