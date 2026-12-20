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
1. Unit-Tests (Inventar, Geld, Produktion, Deals/Kunden, Speichern/Laden/Migration, Übersetzungen) und den festen **Smoke-Test des ganzen Loops** (`tests/test_smoke_loop.gd`).
2. Einen **End-to-End-Lauf in der echten Welt** (`-- --e2e`): aus dem Zimmer laufen, Shop-UI, Stationen, NPC läuft zum Treffpunkt, Übergabe, Upgrade, Speichern, Neuladen.
3. Einen 10-Sekunden-Weltlauf (`-- --smoke-run=10`).

Einzelne Tests: `AH_TEST=test_deals godot --headless --path . --script res://tests/run_tests.gd`

Screenshots-Tour (braucht ein Display oder `xvfb-run`): `godot --path . -- --shots=/tmp/shots`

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
| Schnellspeichern / -laden | F5 / F9 | – |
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

## Projektstruktur

Siehe `docs/ARCHITECTURE.md`. Inhalte (Items, Rezepte, Stationen, Kunden, Shop, Quests, Ränge) liegen in `data/*.json`,
Texte in `i18n/de.json` / `i18n/en.json` (Quelle: `tools/i18n_source.py`).
