# Architektur

## Grundprinzip
Die **gesamte Simulation** ist reine Logik ohne Nodes (`scripts/core`, `RefCounted`). Die 3D-Welt und die UI
lesen den Zustand und rufen **Kommandos** auf. Dadurch:
- laufen Tests headless und deterministisch (Seed + gespeicherter RNG-Zustand),
- gibt es genau eine Autorität für Geld, Inventar, Welt und Zeit → später der **Koop-Host** (M5). Gäste schicken dann dieselben Kommandos per RPC; Ergebnisse (`{"ok", "err"}`) gehen zurück.

```
scripts/
  core/            Simulation (kein Node, testbar)
    game_session   Zustand + Kommandos: buy, buy_equipment, station_start, collect_output,
                   transfer, accept/counter/decline/deliver, sleep, Quests, Ränge, Miete,
                   place_order (Lieferant → Abholfach), refund/ignore_complaint,
                   customer_place (Stundenplan → Ort), Entdeckungen, Dealer (hire/assign/collect),
                   Gratisproben, Safe, Müll/Recycling, Mix-Namen, harvest_part,
                   Personal-Rollen (Transport/Reinigung), Möbel, Platzierungen, Ruf pro Viertel
    police         Fahndung 0–6, Sperrstunde, Kontrollpunkt (search_vehicle), Festnahme
    inventory      Slot-Container; Stapel nach id+Qualität+Variante; erhaltende Transfers
    effects        Varianten = sortierte Effekt-Tags („aurora+crisp“), Reaktionen, Wertfaktor
    station        Produktionsstation mit getrenntem Eingang/Ausgang und Job; blockiert statt zu verlieren; Schmutz
    layout         Räume (Rechteck + Türstreifen), Raster, Grundflächen, fits() für den Bau-Modus (ohne Nodes testbar)
    wallet         Bargeld/Bank + Ledger mit Kategorien
    game_clock     Spielzeit (1 s = 1 Spielminute), Stunden/Tage, Zeitbereiche über Mitternacht
    deal, customer Deal-Zustände (angeboten/angenommen/erledigt/verpasst/abgelehnt/abgelaufen), Kundenzustand
    save_system    Profile, atomares Schreiben, .bak-Fallback, Versionsmigration
    casino         Regeln und Quoten für Automat, Karten, Roulette (reine Logik)
    pill_design    Tabletten-Entwurf als Item-ID („pill.…“), daraus Item und Rezept; DataDB registriert sie zur Laufzeit
    data_db        lädt data/*.json
    loc            Texte aus i18n/<lang>.json, Platzhalter {name}
    log            Logger + Ringpuffer für das Debug-Overlay
  world/           3D: World (baut den Block prozedural), Player, Interactable, CustomerNPC, Passerby,
                   NavGraph (Wegpunkte aus data/places.json, AStar3D, ohne Szene testbar), Walker, Geo-Helfer,
                   SouthSide (Südstraße, Tankstelle, Müll, Dealer-Treffpunkte), Barn (Scheune, Ernte),
                   StreetLife (Gruppen, Partys, Wardens, Kontrollpunkt), Character (Figuren + Effekte),
                   Saltwick (2. Viertel), Placement (Bau-Modus, Registry verschiebbarer Nodes, Möbel-Katalog),
                   FurnitureModels (Möbel-Geometrie), CharMesh (Figuren-Meshes, zwischengespeichert),
                   CasinoBuilding (Casino mit Tischen), CasinoArt (Walzen-Symbole als erzeugte Texturen)
                   Uniform (Kleidung), PoliceCar, PoliceStation (Revier mit Zelle), SmokeModels (Drehtisch, Rauchwaren)
  ui/              HUD, Handy (inkl. Kontaktnetz), Shop mit Warenkorb, Station + Vorschau + Rühr-Minispiel,
                   Container, CasinoPanel, StirMinigame/PressMinigame (Rezeptfeld `minigame`), Pause, Optionen, Debug; IconFactory rendert Item-Symbole aus world/item_models.gd
  game.gd          Autoload „Game“: DB, laufende Session, Einstellungen, Profil
  main.gd          Hauptmenü, Weltstart, CI-Modi (--e2e, --smoke-run, --shots)
data/              Inhalte als JSON (neue Produkte/Kunden/Quests ohne Code)
i18n/              de.json, en.json (generiert aus tools/i18n_source.py)
tests/             Testrunner + Tests
```

## Datenfluss pro Frame
`World._process` → `GameSession.update(delta)` → `GameClock` feuert `minute_passed` → Stationen ticken, Kunden
fragen an (in ihren Aktivzeiten), Deals laufen ab, Quests werden geprüft, 07:00 Miete/Notfall-Gefallen.
UI-Panels hören auf Signale (`changed`, `deals_changed`, `message_received`, `toast`).

## Invarianten (getestet)
- Inventarbewegungen erhalten die Gesamtmenge (500 zufällige Transfers im Test).
- Stationen verbrauchen Eingänge beim Start; volle Ausgänge blockieren den Job, nichts geht verloren.
- Bargeld wird nie negativ; Ledger-Summe = Bargeld.
- Speichern → Laden → Weiterspielen ergibt denselben Zustand wie ohne Speichern.

## Speicherformat
`user://profiles/<profil>/main.json` mit `{"version": 3, "saved_at", "game": {...}}`. Vor jedem Schreiben wird die
alte Datei zu `main.json.bak`. Beim Laden: Hauptdatei, sonst Backup. `SaveSystem.migrate` hebt alte Versionen
schrittweise an (v1→v2 und v2→v3 sind implementiert und getestet). Autosave: täglich 07:00, beim Schlafen, beim Verlassen.

## Inhalte erweitern
- Neues Item: Eintrag in `data/items.json` + Textschlüssel in `tools/i18n_source.py`.
- Neues Rezept: `data/recipes.json` mit `station_kind`, `inputs`, `outputs`, `minutes`, optional `quality_from`/`minigame`.
- Neuer Kunde: `data/customers.json` (Schwelle, Preisanker, Budget, Mengen, Vertrauen, Aktivzeiten, Treffpunkt, Freischaltung).
- Neuer Ort: `data/places.json` (Position, optional `via`-Wegpunkte durch Türen); `test_nav` prüft Erreichbarkeit.
- Neuer Effekt/Reaktion: `data/effects.json`; Zusatz-Item mit `"category": "additive", "effect": "<id>"`.
- Der Test `test_i18n` schlägt fehl, wenn ein Text in DE oder EN fehlt.

## Geplante Erweiterungspunkte
- Mehrere Immobilien: `stations`/`storages` sind bereits nach UID adressiert; Immobilie = Gruppe von UIDs (M3).
- Mitarbeiter: arbeiten über dieselben Kommandos (`transfer`, `station_start`, `collect_output`) wie der Spieler (M3).
- Koop: Session bleibt auf dem Host; Kommandos werden serialisiert; Gast-Inventare als eigene `Inventory`-Instanzen (M5).

## Große Stadt, Läden, Nahkampf
- **Regeln (ohne Szene testbar, `scripts/core`)**: `CityPlan` (Straßen, Grundstücke), `Weather`, `Wardrobe`, `PawnShop`, `Fleet`, `Combat`, `Finds`. Alle hängen an `GameSession` und werden mit gespeichert.
- **Welt (`scripts/world`)**: `City` + `Batch` (viele gleiche Teile als MultiMesh je Kachel), `Greenery`, `SkyWeather`, `TownShops` (muss vor `City.finish()` gebaut werden), `FleetView`, `Traffic`, `StreetEvents`, `Graffiti`.
- **Nahkampf**: `Melee` findet Treffer und zeigt die Waffe, `Brawler` hängt als Kind an einer getroffenen Person und übernimmt ihre Bewegung, solange `Brawler.busy(person)` gilt. Zahlen stehen in `Combat.FOES` und `data/items.json`.

## Waffen, Märkte, Laptop
- **Regeln (`scripts/core`)**: `Guns` (Schein, Läden, Magazin, Folgen eines Schusses), `BlackMarket` (Ware je Nacht aus dem Spielstand-Seed), `MailOrder` (Pakete und Möbel-Lager), `Market` (eigene Preisliste, Sucht), `BodySearch`; `Finds` kennt Wohnmobil und geheime Orte. Alle werden mit gespeichert.
- **Welt**: `ShadyPlaces` erweitert `TownShops` (gleiche Bau-Reihenfolge: vor `City.finish()`), `Gunplay` schießt über Strahlen und nutzt für Getroffene denselben `Brawler` wie `Melee`.
- **Oberfläche**: `PhonePanel.setup(true)` ist der Laptop. Eine neue App braucht einen Eintrag in `APPS`, ein Symbol in `AppIcon` und einen Zweig in `_refresh_app()`.
