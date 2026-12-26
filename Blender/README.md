# Modellwerkstatt

Öffne [Knabberbande.blend](Knabberbande.blend) in Blender 4.3 oder neuer. Im Outliner liegt jedes der 77 Modelle in einer eigenen Collection. Wähle ein Objekt aus und drücke die Kommataste auf dem Ziffernblock, um es zu fokussieren. Im Edit Mode wählst du mit L unter dem Mauszeiger zusammenhängende Geometrie aus.

| Collection | Inhalt |
| --- | --- |
| Mouse0–7, Hat1–12 | Acht Anzugfarben und zwölf Hüte. Augen, Pupillen, Brauen, Ohren, Zähne, Pfoten, Füße und sechs Schwanzglieder sind einzeln beweglich. |
| Cat, Paw | Katzenkopf und Katzenpfote |
| Hopper, Trap, Cushion, Heap, Bomb | Krümelwaage, Mausekatapult, Nadelkissen, Krümelhaufen und Chilibombe |
| Needle, Duck, Sock, Button, Coin, Marble, Thimble, Spoon, Tooth, Dice, Gem | Goldene Nadel und Fundstücke |
| Tool1–6, Hand, Glove, Pack | Handwerkzeuge, Pfote, Handschuh und Rucksack |
| Kart0–4, Bot0–4 | Fünf Fahrzeuge und fünf Maschinen |
| Cheese, Core0–2, Ore, Landmark1–5, Panel, Gate | Modelle früherer Versionen, im aktuellen Spiel nicht verwendet |
| Hub, Beacon, Rock | Mäusebau, Laternen und Krümel |
| Shelf0–2, Lamp, Barrel | Vorratsregale, Hängelampe und Käsefass |

## Änderungen ins Spiel übernehmen

Speichere die Datei und führe vom Projektstamm aus beispielsweise diesen Befehl aus, um nur Maus und Bohrkart zu ersetzen.

```sh
blender -b Blender/Knabberbande.blend --python-exit-code 1 -P Blender/export.py -- Mouse0 Kart0
```

Ohne das abschließende `-- Mouse0 Kart0` exportiert das Skript alle Collections nach `GodotGame/Models`. Es zieht für den Export die Position des jeweiligen Hull-Objekts ab. Lass dessen Ursprung und die Namen der beweglichen Objekte unverändert. Godot animiert die Teile über ihre lokalen Drehpunkte in MouseRig.gd, Cat.gd und Pantry.gd. In der Blender-Datei sind keine Animationsclips gespeichert.

## Studiobild und Neuaufbau

```sh
blender -b Blender/Knabberbande.blend -P Blender/render.py
```

Die Maus mit Spitzhacke erscheint in Galerie/Schicht.png. Mit dem Zusatz `-- --kart` entsteht Galerie/Studio.png mit dem Bohrkart. Die Studiolichter und die Kamera werden nur zum Rendern angelegt.

**Achtung** – `blender -b -P Blender/build.py` erzeugt die komplette Bibliothek aus dem Python-Entwurf neu und überschreibt die Blend-Datei und die GLBs samt manuellen Änderungen.
