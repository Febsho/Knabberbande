KNABBERBANDE
Godot 4.4.1 Standard oder neuer. Entpacken, project.godot importieren,
den ersten Import der Modelle abwarten und F5 drücken.

ZIEL
In jedem Laib steckt eine goldene Nadel. Findet sie, tragt sie zur Krümelwaage
und verputzt mindestens 32 % des Laibs (Strich im Balken oben). Danach gibt es im
Mäusebau unter "Nächster Laib" den nächsten. Wer den Laib komplett verputzt,
bekommt den Bonus "Ratzeputz".

STEUERUNG
WASD              laufen oder fahren
Leertaste         springen, am Käse halten zum Klettern
Shift             rennen
Linke Maustaste   knabbern, mit vollen Pfoten werfen
Rechte Maustaste  Riesenbiss
E                 aufheben, absetzen, Freund hochheben, Mäusebau öffnen
F                 boxen
R                 schnüffeln (zeigt Nadel und Fundstücke in der Nähe)
Q                 piepen
C                 tanzen
1-7, Mausrad      Werkzeug wählen
X                 in das Fahrzeug ein- und aussteigen
V                 Ego- oder Verfolgerkamera
H                 Hilfe
Tab, Esc          Pause, Freunde, Einstellungen

GELD UND AUSBAU
Krümel aus dem Rucksack werden an der Waage automatisch verkauft. Fundstücke wie
Knöpfe, Münzen und Würfel tragt oder werft ihr dorthin. Je weiter der Laib, desto
mehr ist sein Käse wert. Werkzeuge, Talente und Maschinen gelten für alle.
Kristalle zahlt ihr für Hüte. Maschinen knabbern von allein und zahlen direkt
in die Kasse. Mit vollen Pfoten mampft sich eine Maus durch enge Stellen selbst.

KATZE
Erst kommt eine Warnung, dann schaut sie. Versteckt euch im Käse oder im
Mäusebau, oder bleibt still stehen. Ein Treffer kostet die halbe Rucksackladung.

MITEINANDER
Eine Person hostet im Titelbild oder über Tab. Bis zu sieben weitere treten mit
deren IP-Adresse bei. Im Heimnetz reicht die lokale Adresse. Über das Internet muss
UDP-Port 27844 am Router des Hosts freigegeben sein oder ein VPN laufen.
Alle müssen dieselbe Spielversion verwenden. Einen Sprachchat gibt es nicht.

SPIELSTAND
Der Host speichert automatisch alle 30 Sekunden und beim Beenden in
user://knabberbande.save, Einstellungen liegen in user://optionen.cfg.
Spielstände früherer Versionen (user://kaese.save) passen nicht zu den neuen
Regeln. Sie werden weder geladen noch verändert.

PROJEKT
Main.gd      Spielregeln, Netzwerk (der Host entscheidet), Spielstand
Cheese.gd    verformbarer Käse, Formen und Laibliste
Player.gd    Steuerung, Bewegung, Kamera      MouseRig.gd  Mausanimation
Loot.gd      Nadel, Fundstücke, Bomben        Cat.gd       Katze
Hud.gd       Anzeige im Spiel                 Shop.gd      Titel, Bau, Pause, Bilanz
Fx.gd        Partikel und Texte               Sfx.gd       erzeugte Geräusche
Icons.gd     Symbole aus den Modellen         Pantry.gd    Speisekammer
Factory.gd   lädt die Blender-Modelle         Tests.gd     automatische Tests
