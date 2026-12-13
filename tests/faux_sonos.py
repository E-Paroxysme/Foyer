"""Fausse enceinte Sonos (UPnP/SOAP) pour les tests de bin/foyer-sonos."""
import re
import threading
from html import escape
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class FauxSonos:
    def __init__(self, nom="Salon", joue=True, titre="Bohemian Rhapsody", source="http://192.0.2.10:8080/flux"):
        self.etat = {"volume": 30, "muet": False, "joue": joue, "titre": titre, "source": source}
        self.nom = nom
        self.appels = []
        faux = self

        class Gestion(BaseHTTPRequestHandler):
            def log_message(self, *_a):
                pass

            def do_POST(self):
                corps = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
                action = self.headers.get("SOAPACTION", "").strip('"').split("#")[-1]
                faux.appels.append(action)
                valeurs = dict(re.findall(r"<(\w+)>([^<]*)</\1>", corps))
                rep = faux.repondre(action, valeurs)
                xml = ('<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>'
                       f'<u:{action}Response xmlns:u="{self.headers.get("SOAPACTION").strip(chr(34)).split("#")[0]}">'
                       + "".join(f"<{k}>{escape(str(v))}</{k}>" for k, v in rep.items())
                       + f"</u:{action}Response></s:Body></s:Envelope>").encode()
                self.send_response(200)
                self.send_header("Content-Type", "text/xml")
                self.send_header("Content-Length", str(len(xml)))
                self.end_headers()
                self.wfile.write(xml)

        self.serveur = ThreadingHTTPServer(("127.0.0.1", 0), Gestion)
        self.hote = f"127.0.0.1:{self.serveur.server_address[1]}"
        threading.Thread(target=self.serveur.serve_forever, daemon=True).start()

    def repondre(self, action, v):
        e = self.etat
        if action == "GetZoneGroupState":
            etat = (f'<ZoneGroupState><ZoneGroups><ZoneGroup Coordinator="RINCON_1" ID="RINCON_1:1">'
                    f'<ZoneGroupMember UUID="RINCON_1" Location="http://{self.hote}/xml/device_description.xml" ZoneName="{self.nom}"/>'
                    f'<ZoneGroupMember UUID="RINCON_2" Location="http://127.0.0.2:1400/xml/device_description.xml" ZoneName="Sub" Invisible="1"/>'
                    f'</ZoneGroup></ZoneGroups></ZoneGroupState>')
            return {"ZoneGroupState": etat}
        if action == "GetTransportInfo":
            return {"CurrentTransportState": "PLAYING" if e["joue"] else "STOPPED"}
        if action == "GetPositionInfo":
            meta = f'<DIDL-Lite><item><dc:title>{escape(e["titre"])}</dc:title></item></DIDL-Lite>'
            return {"TrackURI": e["source"], "TrackMetaData": meta}
        if action == "GetGroupVolume":
            return {"CurrentVolume": e["volume"]}
        if action == "GetGroupMute":
            return {"CurrentMute": int(e["muet"])}
        if action == "SetRelativeGroupVolume":
            e["volume"] = max(0, min(100, e["volume"] + int(v["Adjustment"])))
            return {"NewVolume": e["volume"]}
        if action == "SetGroupVolume":
            e["volume"] = int(v["DesiredVolume"])
            return {}
        if action == "SetGroupMute":
            e["muet"] = v["DesiredMute"] == "1"
            return {}
        return {}

    def fermer(self):
        self.serveur.shutdown()
