# AFTER HOURS: Übergabe für KI-Agenten

Lies diese Datei zuerst, egal welches Werkzeug du bist. Sie sagt dir, wo der neueste Code liegt, wer gerade woran arbeitet und wie ihr euch nicht in die Quere kommt.

**Kurz:** Eigenständiges 3D-First-Person-Crime- und Managementspiel in Godot 4.8 (GDScript mit Typen), Windows zuerst. Der Besitzer ist Leon. Antworte auf Deutsch, kurz und ohne Fachsprache.

## 1. Zuerst: den neuesten Stand holen

**`main` ist veraltet.** Dort liegt nur die erste Demo (M1). Die Arbeit steckt in aufeinander aufbauenden Pull Requests, der neueste Branch enthält alle früheren.

```bash
git fetch origin --prune
# Branches nach Commits vor main, der neueste Stand steht oben
for b in $(git for-each-ref --format='%(refname:short)' refs/remotes/origin/claude refs/remotes/origin/main); do
  echo "$(git rev-list --count origin/main..$b) $b"; done | sort -rn | head -5
# Offene Pull Requests: Nummer, Branch, Basis, Titel
gh api 'repos/mmxgmodz/after-hours/pulls?state=open&per_page=100' \
  --jq '.[] | "#\(.number) \(.head.ref) -> \(.base.ref) | \(.title)"'
```

1. Nimm den obersten Branch, dessen PR **nicht** mit `[In Arbeit]` beginnt. Steht überall 0, ist alles gemergt und `main` ist aktuell.
2. Erstelle deinen Branch davon: `git switch -c <dein-branch> origin/<neuester-branch>`
3. Hole diese Datei dazu, falls sie dort fehlt: `git merge origin/main`
4. Lies auf dem neuen Branch `docs/STATUS.md` (was ist drin, was ist ungetestet) und `docs/ARCHITECTURE.md` (wie der Code aufgebaut ist).

## 2. Stand vom 24.12.2026

Das ist eine Momentaufnahme. Wenn die Befehle oben etwas anderes zeigen, gelten die Befehle.

**Neuester fertiger Stand:** PR #12, Branch `claude/project-thread-o741qn`. Am 24.12. geprüft: 190 Einzeltests, 136 Effekt-Looks, kompletter Spieldurchlauf und Weltlauf sind OK.

| PR | Branch | Inhalt |
|---|---|---|
| #1 | `claude/m2-depth` | Tagesabläufe, Handy-Karte, Lieferant |
| #2 | `claude/visual-pass` | Cartoon-Look |
| #3 | `claude/ui-pass` | Shop mit Warenkorb, Item-Symbole, Kontakte |
| #4 | `claude/content-wave` | Hash-Linie, Werkhalle, Bank, Personal, Fahrzeuge |
| #5 | `claude/vapes-police` | Vapes, Polizei, Gruppen, Partys, Deal-Fenster |
| #6 | `claude/barn-wave` | Scheune, neue Produkte, Dealer |
| #7 | `claude/m3-rest` | Bau-Modus, Saltwick, Casino, Revier, Tabletten |
| #8 | `claude/big-city` | Große Stadt, Wetter, Läden, Autos, Nahkampf |
| #9 | `claude/guns-laptop` | Waffenläden, Schwarzmarkt, Laptop, Pakete |
| #10 | `claude/project-thread-qszmo9` | Grafik, Figuren, 3D-Porträts |
| #11 | `claude/project-thread-iesg2b` | 28 Waren, Weed-Laden, Shisha-Lounge, Immobilien |
| #12 | `claude/project-thread-o741qn` | 75 Mix-Effekte |

**Gerade in Arbeit, nicht anfassen oder doppelt bauen:** Grow-Ausrüstung (Zelt, Erde, Samen, Lampen, Sprinkler), neue Stationen und Zutaten, Möbel, Lager und Deko, BMX, Taschenlampe, Pumpgun, Bombe, dazu Motel, Bungalow, Lagerhalle und Villa. Der Branch war am 24.12. um 02:05 UTC noch nicht auf GitHub. Warte auf diesen PR, bevor du an denselben Themen baust, und setze danach darauf auf.

**Offen:**
- Der Windows-Build lief noch nie nachweislich auf einem echten Windows-PC. Bildrate auf einer Grafikkarte, Ton und Controller sind ebenfalls ungetestet.
- Nächster Meilenstein ist M4: Rivalen, Endgame, Barrierefreiheit, Musik (`docs/ROADMAP.md`). Danach kommt Koop (M5).
- Was Schedule I noch hat und wir nicht, steht nummeriert in [dieser Liste](https://claude.ai/artifact/6kML1WqJrTQMK1HAWQSd9N) (nur mit Leons Zugang lesbar). Leon hat daraus noch nichts ausgewählt. Bau nichts davon ohne seine Auswahl.

## 3. Regeln, damit sich niemand in die Quere kommt

1. **Vor dem Start prüfen:** Lies die offenen PRs. Steht dein Thema dort unter `[In Arbeit]`, bau es nicht noch einmal, sondern sag Leon Bescheid.
2. **Sofort anmelden:** Mach nach dem ersten kleinen Commit einen Draft-PR auf. Titel: `[In Arbeit] <Thema>`. In den Text gehören das Ziel und die Dateien oder Systeme, die du änderst. Dieser PR ist deine Anmeldung, eine zweite Liste gibt es nicht.
3. **Ein Agent, ein Branch:** Push nie auf den Branch eines anderen. Kein Force-Push, kein Rebase und kein Schließen fremder PRs.
4. **Basis des PRs** ist der Branch, von dem du gestartet bist, nicht `main`. Sonst zeigt der PR auch alle älteren Änderungen.
5. **Nur Leon entscheidet über Merges.** Gemergt wird von unten nach oben, also #1 zuerst.
6. **Oft pushen.** Arbeit, die nur lokal liegt, sieht kein anderer Agent, und sie geht mit dem Container verloren.
7. **Wenn die Basis weiterläuft:** `git merge origin/<basis>` in deinen Branch, danach alle Tests.
8. **Zum Abschluss:** Tests grün, `docs/STATUS.md` und Abschnitt 2 hier aktualisiert, `[In Arbeit]` aus dem Titel entfernt. Schreib in den PR, was geprüft ist und was nicht.

**Diese Dateien ändert fast jeder.** Halte Änderungen dort klein, sortiere nichts um und formatiere nichts neu:

- `tools/i18n_source.py`, `i18n/de.json`, `i18n/en.json`
- `scripts/core/game_session.gd`, `scripts/core/data_db.gd`
- `scripts/world/world.gd`, `scripts/world/character.gd`, `scripts/world/item_models.gd`
- `scripts/main.gd`, `scripts/ui/phone_panel.gd`, `scripts/ui/ui_root.gd`
- `data/items.json`, `data/customers.json`, `data/stations.json`, `data/shop.json`

Neue Systeme gehören in eigene Dateien, die dort nur kurz eingehängt werden. Bei Konflikten in `i18n/*.json` löst du nur `tools/i18n_source.py` und erzeugst die JSON-Dateien neu.

## 4. Starten und testen

Alle Befehle gelten auf dem neuesten Branch, nicht auf `main`.

```bash
# Godot 4.8 holen (Linux)
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip Godot_v4.8-stable_linux.x86_64.zip -d ~/godot
export GODOT=~/godot/Godot_v4.8-stable_linux.x86_64

tools/run_tests.sh                          # alles, etwa 1,5 Minuten
AH_TEST=test_deals "$GODOT" --headless --path . --script res://tests/run_tests.gd   # nur ein Teil
"$GODOT" --path .                           # Spiel starten
```

- Nach einer neuen `class_name` oder in einer frischen Kopie zuerst `"$GODOT" --headless --path . --import` ausführen. `run_tests.sh` macht das selbst.
- Laufen mehrere Testläufe gleichzeitig, braucht jeder ein eigenes `XDG_DATA_HOME`. Sonst teilen sie sich die Spielstände.
- Den Spieldurchlauf (`-- --e2e`) nicht neben dem Rendern von Bildern starten. Unter Last kann der Paket-Schritt scheitern.
- Windows-Export und alle Bilder-Touren stehen in `README.md`. `build/` ist nicht im Git.
- Zum Rendern ohne Grafikkarte muss `VK_ICD_FILENAMES` auf eine vorhandene Datei zeigen und im Log `Vulkan` und `Forward+` stehen. Sonst nimmt Godot still OpenGL, und die Bilder sehen falsch aus.

## 5. So ist der Code gebaut

- `scripts/core/`: alle Spielregeln, ohne Nodes, headless testbar. Geld, Inventar und Zeit ändern sich nur hier, über Kommandos von `GameSession`. Das ist die Grundlage für den späteren Koop.
- `scripts/world/`: die 3D-Welt, fast alles per Code erzeugt.
- `scripts/ui/`: Menüs, Handy, Laptop.
- `data/*.json`: Items, Rezepte, Kunden, Läden, Effekte. Neue Inhalte zuerst hier versuchen, nicht im Code.
- `tests/test_*.gd`: Jede Methode `test_*` läuft automatisch mit. Neue Regeln brauchen einen Test.

**Fallen, die schon Zeit gekostet haben:**

- Texte nie in `i18n/*.json` ändern. Trage sie in `tools/i18n_source.py` auf Deutsch und Englisch ein und führe `python3 tools/i18n_source.py` aus.
- Zahlen aus JSON kommen als `float` an. Vor einem Vergleich mit `in` in `int` umwandeln.
- Unit-Tests laufen mit `--script` und kennen das Autoload `Game` nicht. Der Testlauf hängt dann. Nimm dafür eine Szene wie `tools/effect_shots.tscn`.
- Neue gespeicherte Felder brauchen einen Standardwert, damit alte Spielstände laden. Ändert sich das Format, `SaveSystem.VERSION` erhöhen und die Migration samt Test ergänzen.
- `TownShops` und `ShadyPlaces` müssen vor `City.finish()` gebaut werden.
- Die Spielfigur kann keine Stufen steigen. Lege eine unsichtbare Rampe darüber.

## 6. Was Leon festgelegt hat

- **Kein Klon:** Systeme und Abläufe dürfen sich an Schedule I orientieren. Karten, Figuren, Texte und Assets sind eigene. Seine Screenshots sind Stilvorlagen, nichts daraus kopieren.
- **Herstellung bleibt abstrakt:** Station plus Zutaten, keine echten Verfahren oder Anleitungen. Echte Produktnamen sind erlaubt.
- **Optik:** Es soll wie ein fertiges Spiel aussehen. Alle Profilbilder sind 3D-Köpfe, nie 2D-Zeichnungen.
- **Stapel:** höchstens 50 Stück pro Fach.
- **Ehrlich berichten:** Was nicht gelaufen ist, heißt „nicht getestet“. Fortschritt nur als geprüfte Anzahl x/y, keine erfundenen Prozentwerte.
- **Lieferung:** Nach jeder größeren Änderung bekommt Leon einen Windows-Build als Zip und Bilder aus dem Spiel.
