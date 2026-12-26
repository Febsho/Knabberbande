# Knabberbande

Bis zu acht Mäuse bauen zusammen einen riesigen Käse ab. Im Mäusebau tauscht ihr Krümel gegen Werkzeuge, Fahrzeuge und Maschinen. Mit **T** verbessert ihr dort sechs gemeinsame Talente in je fünf Stufen.

![Zu Fuß mit Spitzhacke](Galerie/HUD/ZuFuss.png)

## Zwischen den Regalen

Ein Laib mit 120 Einheiten Durchmesser liegt auf dem karierten Tuch. Knabbert euch durch 100 Schichten, sucht die drei Kerne jeder Schicht und bringt Haselnüsse aus den fünf Außenposten zurück zum Mäusebau. Die 30 Nusshaufen wachsen alle drei Minuten nach.

Mit **WASD** lauft ihr frei durch das Käselager. **Q** wechselt zwischen Zähnen und Handwerkzeugen. Fahrzeuge sind optional. Wählt im Bau ein Fahrzeug und steigt mit **X** ein oder aus. Beim Aussteigen habt ihr euer letztes Werkzeug wieder in der Hand.

Mit **V** wechselt ihr zu Fuß die Perspektive. **M** öffnet die Karte, **H** zeigt die Steuerung und **Tab** öffnet das Freundemenü.

[Mäusebau](Galerie/HUD/Bau.png) · [Riesenlaib](Galerie/HUD/Abbau.png) · [Karte](Galerie/HUD/Map.png) · [Werkstatt](Galerie/HUD/Werkstatt.png) · [Talente](Galerie/HUD/Talente.png)

## Start in Godot

1. Dieses Repository klonen oder als ZIP entpacken.
2. In Godot 4.7.2 (getestet) oder Godot ab 4.4.1 die Datei `GodotGame/project.godot` importieren.
3. Den Import der Modelle abwarten und F5 drücken.

Über **Tab → Freunde** kann eine Person hosten. Weitere Mäuse treten per IP über UDP-Port 27844 bei. Die [Spielanleitung](GodotGame/README.txt) erklärt Steuerung, Fortschritt, Spielstände und Netzwerk.

## Blender-Modelle

![Schichtbeginn in Blender](Galerie/Schicht.png)

[Spielstart](Galerie/HUD/Start.png) · [Bohrkart in Blender](Galerie/Studio.png)

[Blender-Datei und Exportanleitung](Blender) · [Mäuse](Galerie/Maeuse.png) · [Fahrzeuge](Galerie/Fahrzeuge.png) · [Werkzeuge](Galerie/Werkzeugdetails.png) · [Automaten](Galerie/Maschinen.png)

## Projektinhalte

- [GodotGame](GodotGame) enthält die aktuelle Version samt GDScript, Szenen, Modellen und Audio.
- [Galerie](Galerie) enthält die [aktuellen Bilder](Galerie/HUD) und frühere Ansichten aus Godot, darunter [Werkzeuge](Galerie/Werkzeugdetails.png), [Maschinen](Galerie/Maschinen.png) und den [früheren Talentatlas](Galerie/Gesamtansicht.png).
- [Audio](Audio) enthält Musik und Knabbergeräusch als WAV-Originale.
- [Browser](Browser) enthält den früheren Prototyp. Im Verzeichnis Browser mit Node.js 22 `npm ci` und `npm start` ausführen. Die Browserversion hat einen eigenen Server und eigene Spielstände.
- [Studio](Studio) enthält das Skript für die Modellansichten. Unter Linux erzeugt `bash Studio/render.sh` mit Godot in einer Arbeitskopie die Bilder unter `Studio/Renders`.

Die Schrift [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) liegt als statische Variante mit [OFL-Lizenz](GodotGame/Fonts/OFL.txt) bei.

## Tests

Im importierten Godot-Projekt startet `godot --headless --script res://Tests.gd` die Tests mit einem separaten Spielstand.
