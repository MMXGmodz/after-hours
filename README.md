# AFTER HOURS

Eigenständiges First-Person-Crime- und Management-Spiel (Godot 4.8, GDScript mit Typen).
**Port Vesper** hat eine Sperrstunden-Verordnung: Nach 22 Uhr ist jedes Licht verboten. Du stellst
**Lumen** her – eine fiktive, verbotene Leuchttinte für Wandbilder, Klubs und Pier-Partys – und baust
aus einem Zimmer hinter dem Waschsalon ein Netzwerk auf. Alle Produkte und Prozesse sind frei erfunden und abstrakt.

Aktueller Stand: **M1 (spielbarer Kernloop)**. Siehe `docs/STATUS.md`.

## Starten

Voraussetzung: [Godot 4.8](https://godotengine.org/download) (Standard-Build, kein .NET).

```bash
godot --path .            # Spiel starten
godot -e --path .         # Im Editor öffnen
```

Windows-Build (fertige Datei): `build/windows/AfterHours.exe` – einzelne Datei, Daten sind eingebettet.

## Exportieren

Exportvorlagen 4.8 installieren (Editor → Editor → Exportvorlagen verwalten), dann:

```bash
godot --headless --path . --export-release "Windows Desktop" build/windows/AfterHours.exe
godot --headless --path . --export-release "Linux" build/linux/AfterHours.x86_64
```

## Tests

```bash
GODOT=/pfad/zu/godot tools/run_tests.sh
```

Das führt aus:
1. Unit-Tests (Inventar, Geld, Produktion, Deals/Kunden, Varianten, Lieferant, Navigation, Speichern/Laden/Migration, Übersetzungen), den festen **Smoke-Test des ganzen Loops** (`tests/test_smoke_loop.gd`) und den **Balancing-Bot**, der 10 Spieltage spielt (`tests/test_economy_bot.gd`, Tabelle mit `AH_VERBOSE=1`).
2. Einen **End-to-End-Lauf in der echten Welt** (`-- --e2e`): aus dem Zimmer laufen, Shop-UI, Stationen, NPC läuft zum Treffpunkt, Übergabe, Upgrade, Lötplatz kaufen, alle Handy-Tabs, Bestellung bei Vex bis ins Abholfach, NPC folgt seinem Stundenplan, Speichern, Neuladen.
3. Einen 10-Sekunden-Weltlauf (`-- --smoke-run=10`).

Einzelne Tests: `AH_TEST=test_deals godot --headless --path . --script res://tests/run_tests.gd`

Screenshots-Tour (braucht ein Display oder `xvfb-run`): `godot --path . -- --shots=/tmp/shots`
Nur die Menüs (Shop, Inventar, Station, Kontakte): `godot --path . -- --ui-shots=/tmp/ui-shots`
Inhaltswelle (Werkhalle, Hash-Linie, Bank, Tasche, Personal, Pier Motors, Fahrzeuge): `godot --path . -- --content-shots=/tmp/content-shots`
Straßenleben (Vapes, Gruppen, Partys, Deal-Fenster, Fahndung): `godot --path . -- --street-shots=/tmp/street-shots`
M3-Rest (Bau-Modus, Möbel, Schmutz, Personal-Rollen, Saltwick, Ruf): `godot --path . -- --m3-shots=/tmp/m3-shots` (Ordner muss existieren)
Scheunen-Welle (Scheune, Ernte, Mix, Dealer, Gratisprobe, Südstraße, 3. Person, Kontrollpunkt, Transporter, Verpackung, Bank): `godot --path . -- --barn-shots=/tmp/barn-shots`

Casino (am Ostende von Saltwick), Geldautomaten, Karte, Figuren: `godot --path . -- --casino-shots=/tmp/casino-shots` (Ordner muss existieren)

Polizei: `-- --police-shots=DIR` · Drehtisch und Brick-Presse: `-- --roll-shots=DIR` · Tabletten-Designer: `-- --pill-shots=DIR` (Ordner muss existieren)
Waffenläden, Schwarzmarkt, Laptop, Auspacken, Bau-Vorschau: `-- --guns-shots=DIR` (Umgebung `AH_PART=a|b|c` für einen Teil) · Große Stadt, Wetter, Karte: `-- --city-shots=DIR` · Läden, Autohaus, Waffen, Straßenleben: `-- --town-shots=DIR` (Ordner muss existieren)
Anbau, Möbel, Motel/Bungalow/Lagerhalle/Villa: `-- --home-shots=DIR` (Umgebung `AH_PART=a|b|c|d` für einen Teil, Ordner muss existieren)
Alle Kunden-Figuren nebeneinander: `godot --path . res://tools/char_shots.tscn -- --out=/tmp/chars` (Ordner muss existieren)

## Steuerung

| Aktion | Tastatur/Maus | Controller (Xbox-Layout) |
|---|---|---|
| Bewegen / Umsehen | WASD / Maus | linker / rechter Stick |
| Springen | Leertaste | A |
| Sprinten / Ducken | Shift / Strg | L3 / R3 |
| Interagieren | E | X |
| Handy | Tab | Back/View |
| Pause | Esc | Start/Menu |
| Hotbar | 1–9, Mausrad | LB / RB |
| Tasche / Inventar | I | Y |
| Schießen / Zielen / Nachladen (Waffe in der Hand) | Linksklick / rechte Maustaste / R | RT / LT / Steuerkreuz links |
| Fahrzeug auf/ab, Auto aussteigen | F | B |
| Kamera 1./3. Person | V | Steuerkreuz hoch |
| Bau-Modus (E aufheben/abstellen, R drehen, X einlagern, Q verkaufen, T Möbelkatalog) | B | Steuerkreuz runter |
| Auto: Gas/Bremse, Lenken | W/S, A/D | linker Stick |
| Schnellspeichern / -laden | F5 / F9 | – |
| Taschenlampe (wenn du eine dabei hast) | L | – |
| Gerät in der Hand benutzen (Gießkanne, Samen, Müllgreifer, Bombe …) | Linksklick | RT |
| Debug-Overlay (F6 +1 h, F7 +100 $) | F3 | – |

Menüs: Maus oder Steuerkreuz/A. Tastatur-Belegung ist in den Optionen änderbar.
Hinweis: Die Controller-Belegung ist implementiert, aber noch nicht an echter Hardware getestet.

## Kurzer Testablauf (10–15 Minuten)

1. Neues Spiel → du stehst im Zimmer (Kessel, Abfüllbank, Regal, Bett). Handy (Tab) zeigt Maras Nachrichten.
2. Über die Straße zu **Kessler Supply** (grünes Schild), am Tresen E: 2 Glühsporen, 1 Trägerharz, 4 Phiolen kaufen.
3. Zurück, **Mischkessel** (E): Zutaten anklicken → Eingang, „Starten“, im Rühr-Minispiel 3× im leuchtenden Feld stoppen. Nach 60 Spielminuten (1 Minute echt) „Alles einsammeln“.
4. **Abfüllbank**: Rohes Lumen + Phiolen hinein, Rezept wählen, starten, einsammeln.
5. Handy → Deals: Ottos Angebot annehmen oder kontern. Zum Marker an der Hintertür von **THE HUM** gehen, Otto ansprechen → Geld.
6. Weitere Kunden (Juno, später Sable) melden sich. Qualität, Preis und Zeitfenster abwägen.
7. Bei Ruf „Laterne“ und 280 $ den **Profi-Mischkessel** kaufen – er steht danach im Zimmer.
8. Esc → Speichern → Hauptmenü → Profil fortsetzen: alles ist wie vorher.

### Weiter mit M2 (ca. 20 Minuten)
9. Handy → **Karte**: zeigt dich (Pfeil), vereinbarte Treffpunkte (Ring) und Kontakte unterwegs. Kunden haben jetzt Tagesabläufe (Juno geht z. B. morgens zu Kessler, abends in den Kanalpark).
10. Bei Kessler einen Zusatz kaufen (z. B. Nachtbeere). Im Kessel 2 Rohes Lumen + 1 Zusatz → „Lumen mit Zusatz veredeln“. Das Ergebnis trägt einen Effekt; **Rezeptbuch** im Handy zeigt ihn. Flackern + Violett reagieren zu Aurora.
11. **Lötplatz** bei Kessler kaufen (erscheint im Zimmer rechts vorne). Platine + Kupferdraht löten, an der Abfüllbank mit Chip-Gehäuse zu Pulse-Chips machen. Wren kauft nur Pulse.
12. Ab Ruf „Laterne“: Handy → **Lieferant** (Vex), Warenkorb füllen, bestellen. Nach ca. 2 Spielstunden liegt alles im **Abholfach** neben dem Waschsalon.
13. Unzufriedene Kunden reklamieren: im Deals-Tab erstatten oder ignorieren (kostet Vertrauen). Zufriedene Stammkunden empfehlen dich weiter (Pike, Ines).

## Projektstruktur

Siehe `docs/ARCHITECTURE.md`. Inhalte (Items, Rezepte, Stationen, Kunden, Shop, Quests, Ränge, Effekte, Orte) liegen in `data/*.json`,
Texte in `i18n/de.json` / `i18n/en.json` (Quelle: `tools/i18n_source.py`).
