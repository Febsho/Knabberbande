KNABBERBANDE • Desktop-Browser mit WebGL 2
Node.js 22 oder neuer installieren. ZIP entpacken und im entpackten Ordner
node server.mjs
ausführen. Im Browser http://localhost:3000 öffnen.
Die nötigen Bibliotheken sind enthalten. Bei Bedarf mit npm install neu installieren.

Im selben WLAN öffnen Freunde http://LAN-IP-DES-HOSTS:3000 und geben
oben rechts den sechsstelligen Raumcode ein. localhost gilt nur am Host.
Für Internet-Koop diesen Node-Server mit persistentem Ordner saves/ auf einem
erreichbaren Host mit HTTPS und WebSocket-Unterstützung betreiben.
Der Port folgt PORT (Standard 3000). Für vertraute Gruppen gedacht.
Alle mit Code können gemeinsame Krümel und Punkte ausgeben.
Bei leerem Raum pausiert der Abbau. Spielstände liegen in saves/CODE.json.

WASD laufen, Maus ziehen zum Drehen, Leertaste halten nahe am Käse.
Bei schrumpfendem Laib nachrücken. B öffnet die Werkstatt, T den Talentbaum.
Je 3 Punkte im vorigen Talent schalten das nächste frei. F signalisiert Freunden
deine Position. Neue Maschinen ab Schicht 21, 41, 61 und 81.
node sim.mjs berechnet die ungefähre Spielzeit für verschiedene Gruppengrößen.
