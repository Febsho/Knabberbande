KNABBERBANDE  •  Hauptdock
Godot 4.4.1 Standard oder neuer. Entpacken, project.godot importieren,
den ersten Import der Modelle abwarten und F5 drücken.

KRATER 07
M öffnet die Karte, H das Handbuch, Tab die Bande und N schaltet den Ton um.
V wechselt zu Fuß zwischen Ego- und Verfolgerkamera. Im Fahrzeug folgt die
Kamera der Maus. Esc gibt den Mauszeiger frei. Ein Klick fängt ihn wieder ein.
Zum Abbau die linke Maustaste oder die Leertaste halten.

Im Krater liegen fünf Außenposten. An den gelben Erzvorkommen nimmt jede
Maus anfangs bis zu sechs Proben auf. Jedes Vorkommen kann einmal pro dreiminütigem
Zyklus geplündert werden. E auf dem Außenposten lässt euch zum Hauptdock
zurückkehren. Dort wird jede Probe automatisch für 50 Krümel mal Schichtfaktor
verkauft. Unverkaufte Proben sind nur für die aktuelle Sitzung gültig.
Der Riesenlaib im Zentrum ist das gemeinsame Hauptziel.

ERSTE RUNDE
1. Am türkisfarbenen Kern Leertaste halten. Ein Kern bringt euch Krümel,
   einen Talentpunkt und mindestens 14 Sekunden Kernturbo. Jede der 100
   Schichten enthält drei Kerne. Sie sind optional, für spätere Ausrüstung
   braucht ihr aber eine bestimmte Gesamtzahl an Funden.
2. Lauft zum Hauptdock 00. Der gelbe Pfeil zeigt die Richtung.
   Auf der runden Bodenplatte öffnet E die Ausrüstung. Die Spitzhacke kostet
   12 Krümel. Die Werkzeugwerte gelten für die gesamte Bande.
3. B öffnet die Werkstatt. Für 25 Krümel fängt das Klappergebiss an, selbst
   zu knabbern. Shift + Klick kauft so viele Stufen wie möglich. Eine Maschine
   pro Typ ist sichtbar, jede weitere Stufe erhöht die Leistung.
4. T öffnet die sechs Talente am Hauptdock. Wählt direkt eine Stufe aus.
   Ihr startet mit vier Talentpunkten (TP). Jede Schicht bringt sechs TP,
   jeder Kristallkern einen weiteren. Die fünf Stufen pro Talent kosten
   4, 12, 24, 40 und 70 TP. Ein Kauf gilt für alle. Der Host kann am Dock
   kostenlos alle Punkte neu verteilen.

   Stahlzähne    +40 Prozentpunkte Abbau von Hand und im Fahrzeug
   Fließband     +80 Prozentpunkte Maschinenleistung
   Glücksbiss    +10 Prozentpunkte Chance auf dreifachen aktiven Abbau
   Kurierdienst  +12 Prozentpunkte Tempo und ein zusätzlicher Erzplatz
   Goldrausch    +3 Sekunden beim regelmäßigen Goldrausch
   Schnellstart  2 Sekunden kürzere Abklingzeit der Spezialfähigkeit

5. Ab Schicht 3, zwei Kernen und ausreichenden Krümeln gibt es das Bohrkart.
   Mit Q wechselt ihr außerhalb der Basis durch gekaufte Ausrüstung, auch
   zwischen Fahren und Laufen. Zum Abbauen in Reichweite Leertaste halten.

STEUERUNG
WASD laufen oder fahren, Maus zum Umsehen, F hüpfen.
R schubst die nächste Maus im Umkreis, G boxt sie mit mehr Rückstoß.
Das kostet keine Lebenspunkte. Im Hauptdock herrscht Frieden.
Shift am Käse aktiviert die Spezialfähigkeit. Zähne, Butterquirl und Säge geben
kurze Kraftschübe. Spitzhacke, Hammer, Bohrer, Bohrkart und Trike lösen
direkte Treffer aus. Reibe, Sternengabel, Sauger und Plasma bringen Bonuskrümel
und Goldrausch.
Esc schließt das offene Menü.
Beim Goldsprint durch drei Tore laufen oder fahren. Die Bande hat dafür
22 Sekunden Zeit. Als Belohnung gibt es Krümel und 18 Sekunden Goldrausch.
Nach 5, 25 und 60 Kernen wechselt der Kopfschmuck. Nach Schicht 100 wartet
die Krone. Über Bande kann der Host dann eine neue Runde beginnen.

KOOP
Alle verwenden dieselbe Projektversion. Eine Person öffnet mit Tab die Bande und wählt
Spiel hosten. Die übrigen tragen in Bande die LAN-IP des Hosts ein und klicken
IP beitreten. 127.0.0.1 gilt nur auf demselben Rechner. UDP-Port 27844 muss
erreichbar sein. Für Freunde über das Internet ein gemeinsames privates VPN
oder eine geeignete Portweiterleitung nutzen. Kein Matchmaking, kein Relay.
Nur für vertraute Gruppen. Der Host speichert unter user://kaese.save.
Gäste behalten ihren Solostand. Die Maschinen arbeiten bei laufendem Spiel.
Beim ersten Laden eines Spielstands der Vorversion bleiben Schichten,
Krümel und alte Maschinen erhalten. Talentpunkte werden neu vergeben.
Beim Wechsel vom Talentatlas legt das Spiel eine Sicherung unter
user://kaese.save.atlas an. Alle verdienten Punkte stehen neu zur Verfügung.

PROJEKT
Main.tscn und Main.gd steuern Welt, Spielregeln, Menüs und ENet.
Moon.gd erzeugt Gelände und Stationen. Factory.gd erzeugt Fahrzeuge, Ausrüstung, Hüte und Kerne in Godot.
MouseMotion.gd animiert Gliedmaßen und Gesicht. Upgrades.gd zeichnet das Talentmenü.
Die Modelle und Audiodateien liegen lokal bei. Keine Node.js-Abhängigkeit.
Für einen Test nach dem Import im Projektordner ausführen
godot --headless --script res://Tests.gd
Der Test verwendet eine separate Datei namens regression-only.save.
