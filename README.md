# Knabberbande

Bis zu acht Mäuse bauen zusammen einen riesigen Käse ab. Im Hauptdock tauscht ihr Krümel gegen Werkzeuge, Fahrzeuge und Maschinen. Mit **T** verbessert ihr dort sechs gemeinsame Talente in je fünf Stufen.

![Krater 07](Galerie/Krater07/Landing.png)

## Krater 07

Erkundet einen 640 Meter breiten Mondkrater. An fünf Außenposten gibt es 30 Erzvorkommen. Bringt bis zu sechs Proben zum Hauptdock zurück, um euch Maschinen und Werkzeuge zu leisten.

Mit **V** wechselt ihr zu Fuß die Perspektive. **M** öffnet die Karte, **H** zeigt die Steuerung und **Tab** öffnet das Koop-Menü.

[Westdock](Galerie/Krater07/Mine.png) · [Karte](Galerie/Krater07/Map.png) · [Werkstatt](Galerie/Krater07/Store.png) · [Talente](Galerie/Krater07/Talente.png)

## Start in Godot

1. Dieses Repository klonen oder als ZIP entpacken.
2. In Godot 4.4.1 oder neuer die Datei `GodotGame/project.godot` importieren.
3. Den Import der Modelle abwarten und F5 drücken.

Über **Bande** kann eine Person hosten. Weitere Mäuse treten per IP über UDP-Port 27844 bei. Die [Spielanleitung](GodotGame/README.txt) erklärt Steuerung, Fortschritt, Spielstände und Netzwerk.

## Projektinhalte

- [GodotGame](GodotGame) enthält die aktuelle Version samt GDScript, Szenen, Modellen und Audio.
- [Galerie](Galerie) enthält die [aktuellen Bilder](Galerie/Krater07) und frühere Ansichten aus Godot, darunter [Werkzeuge](Galerie/Werkzeugdetails.png), [Maschinen](Galerie/Maschinen.png) und den [früheren Talentatlas](Galerie/Gesamtansicht.png).
- [Audio](Audio) enthält Musik und Knabbergeräusch als WAV-Originale.
- [Browser](Browser) enthält den früheren Prototyp. Im Verzeichnis Browser mit Node.js 22 `npm ci` und `npm start` ausführen. Die Browserversion hat einen eigenen Server und eigene Spielstände.
- [Studio](Studio) enthält das Skript für die Modellansichten. Unter Linux erzeugt `bash Studio/render.sh` mit Godot in einer Arbeitskopie die Bilder unter `Studio/Renders`.

## Tests

Im importierten Godot-Projekt startet `godot --headless --script res://Tests.gd` die Tests mit einem separaten Spielstand.
