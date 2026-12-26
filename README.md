# Knabberbande

Ein Käse. Acht Mäuse. Eine sehr große Katze. Grabt euch gemeinsam durch riesige Laibe, findet die goldene Nadel und macht die Speisekammer leer.

![Titelbild](Galerie/Friendslop/Titel.png)

## So läuft eine Runde

1. **Graben.** Der Käse ist komplett verformbar. Jeder Biss hinterlässt ein echtes Loch, jeder Tunnel bleibt.
2. **Abliefern.** Ist der Rucksack voll, geht es zurück zur Krümelwaage. Das Geld gehört der ganzen Bande.
3. **Aufrüsten.** Im Mäusebau gibt es 6 Handwerkzeuge, 5 Fahrzeuge, 6 Talente, 5 Maschinentypen und 12 Hüte.
4. **Nadel finden.** Irgendwo im Laib steckt die goldene Nadel. Schnüffeln mit **R** verrät, wie nah ihr seid. Tragt sie zur Waage und verputzt mindestens 32 % des Laibs, dann wartet der nächste.

Dabei schaut regelmäßig die Katze vorbei. Wer sich bewegt und nicht im Käse steckt, bekommt die Pfote ab und verliert die halbe Beute. Freunde lassen sich boxen, hochheben und werfen, notfalls mit dem Mausekatapult.

| | |
| --- | --- |
| ![Tunnel graben](Galerie/Friendslop/Tunnel.png) | ![Die Katze](Galerie/Friendslop/Katze.png) |
| ![Freunde werfen](Galerie/Friendslop/Freunde.png) | ![Mäusebau](Galerie/Friendslop/Maeusebau.png) |

Sechs Laibe mit eigener Form, vom [Roten Racker](Galerie/Friendslop/Laib.png) über den [Blauschimmel-Turm](Galerie/Friendslop/Laib5.png) bis zum [Gouda-Giganten](Galerie/Friendslop/Laib6.png). Danach geht es mit immer wertvolleren gereiften Laiben endlos weiter.

## Start in Godot

1. Dieses Repository klonen oder als ZIP entpacken.
2. In Godot 4.7.2 (getestet) oder Godot ab 4.4.1 die Datei `GodotGame/project.godot` importieren.
3. Den Import der Modelle abwarten und F5 drücken.

Im Titelbild oder über **Tab** kann eine Person hosten. Weitere Mäuse treten per IP über UDP-Port 27844 bei. Die [Spielanleitung](GodotGame/README.txt) erklärt Steuerung, Fortschritt, Spielstände und Netzwerk.

## Blender-Modelle

![Schichtbeginn in Blender](Galerie/Schicht.png)

[Spielstart](Galerie/HUD/Start.png) · [Bohrkart in Blender](Galerie/Studio.png)

[Blender-Datei und Exportanleitung](Blender) · [Mäuse](Galerie/Maeuse.png) · [Fahrzeuge](Galerie/Fahrzeuge.png) · [Werkzeuge](Galerie/Werkzeugdetails.png) · [Automaten](Galerie/Maschinen.png)

## Projektinhalte

- [GodotGame](GodotGame) enthält die aktuelle Version samt GDScript, Szenen, Modellen und Audio.
- [Galerie](Galerie) enthält die [aktuellen Bilder](Galerie/Friendslop) und Ansichten früherer Versionen, darunter [Werkzeuge](Galerie/Werkzeugdetails.png), [Maschinen](Galerie/Maschinen.png) und den [früheren Talentatlas](Galerie/Gesamtansicht.png).
- [Audio](Audio) enthält Musik und Knabbergeräusch als WAV-Originale.
- [Browser](Browser) enthält den früheren Prototyp. Im Verzeichnis Browser mit Node.js 22 `npm ci` und `npm start` ausführen. Die Browserversion hat einen eigenen Server und eigene Spielstände.
- [Studio](Studio) enthält die Test- und Bildskripte. Unter Linux erzeugt `bash Studio/render.sh` die Spielszenen unter `Studio/Renders`.

Die Schrift [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) liegt als statische Variante mit [OFL-Lizenz](GodotGame/Fonts/OFL.txt) bei.

## Tests

`bash Studio/tests.sh` startet nach dem Import vier Läufe parallel mit eigenen Spielständen.

- `rules` prüft Käsegeometrie, Käufe, Beute, Katze, Bomben und Spielstände.
- `run` lässt einen blinden Testspieler zwei Laibe durchspielen.
- `server` und `client` verbinden zwei echte Instanzen und vergleichen am Ende deren Käse.

Einzeln geht es mit `godot --headless --fixed-fps 60 --script res://Tests.gd -- rules`.
