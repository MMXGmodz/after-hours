# AFTER HOURS – Feature-Matrix

Referenz: Systemtiefe von *Schedule I* (TVGS, Early Access). Wir übernehmen **keine** Namen, Orte, Figuren, Assets oder Produkte, sondern bauen eigene Gegenstücke auf Systemebene.

## Quellen (geprüft am 2026-12-20)

| Kürzel | Quelle |
|---|---|
| S1 | Offizielle Steam-Seite, „About This Game“: https://store.steampowered.com/app/3164500/Schedule_I/ |
| S2 | PC Gamer, „Rival Cartel update … live“ (25.08.2025): https://www.pcgamer.com/games/sim/schedule-1s-rival-cartel-update-solves-its-biggest-problem-and-the-beta-is-available-now |
| S3 | PC Gamer via Yahoo, Patch 5 Notes (01.04.2025): https://tech.yahoo.com/articles/schedule-1-just-got-5th-154333513.html |
| S4 | Gameranx, Community-Abstimmung zum nächsten Update (01.09.2025): https://gameranx.com/updates/id/550533/article/schedule-i-devs-puts-next-update-features-to-a-vote/ |
| S5 | PCGamesN, erstes Update mit neuen Shops (Pfandhaus): https://www.pcgamesn.com/schedule-1/update-pawn-shop |
| AUF | Anforderung aus dem Projektauftrag (kein Referenzbeleg nötig) |

**Statuswerte Referenz:** `live` = durch Quelle als ausgeliefert belegt · `beta` = nur Beta-Branch belegt · `geplant` = angekündigt/abgestimmt, nicht ausgeliefert · `unverifiziert` = plausibel, aber in keiner geprüften Quelle belegt (Details werden nicht erfunden).

**Unser Status:** `offen` · `in Arbeit` · `M1-fertig` (spielbar + getestet) · `teilweise` (Fundament steht, Umfang fehlt).

## A. Welt

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Zusammenhängende Stadt | S1 („Hyland Point“) | live | Port Vesper, Start-Block „Lantern Row“ | M1/M3 | Alle Orte des Blocks ohne Ladebildschirm erreichbar | teilweise (1 Block) |
| Begehbare Innenräume | S1 (Properties) | live | Zimmer über dem Waschsalon, Laden „Kessler Supply“ | M1 | Spieler betritt Zimmer und Laden | M1-fertig |
| Tag/Nacht, Uhrzeit, Kalender | AUF | unverifiziert | `GameClock`: 1 s = 1 Spielminute, Wochentage, Lichtzyklus | M1 | Uhr läuft, Licht wechselt, Tag springt nach 24 h | M1-fertig |
| Geschäftszeiten | AUF | unverifiziert | Shop 07–22 Uhr, Kunden mit Aktivzeiten | M1 | Kauf außerhalb Öffnungszeit abgelehnt | M1-fertig |
| NPC-Tagesabläufe | S3 (NPC-Pathfinding-Fixes) | live | Kunden wechseln Zuhause ↔ Treffpunkt nach Plan | M2 | NPC an Ort X zu Zeit Y | erledigt (M2: Stundenplan + Wegpunkte, `test_nav`, E2E) |
| Navigation, Karte, Marker | S3 (Fahrzeuge auf Karte) | live | Weltmarker für aktive Deals; Handy-Karte | M2 | Marker zeigt Treffpunkt | erledigt (Weltmarker + Handy-Karte) |
| Zu Fuß / Skateboard / Fahrzeuge | S1 („walk, skate or drive“) | live | Laufen + Sprint, Skateboard, E-Scooter, Auto mit Kofferraum (Pier Motors) | M3 | Fahrzeug fährt, parkt, wird gespeichert | erledigt (Test test_vehicles; Fahrgefühl nicht auf Hardware getestet) |

## B. Spieler & Bedienung

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| First-Person-Bewegung | S1 | live | `Player` (CharacterBody3D), Sprint, Ducken | M0 | Bewegen, Springen, Kollision | M1-fertig |
| Interaktion | S1 | live | Raycast + `Interactable`, Kontext-Prompt | M0 | Prompt erscheint, E löst aus | M1-fertig |
| Hotbar + stapelbares Inventar | unverifiziert | unverifiziert | 9 Slots, Stapel nach Item+Qualität; Symbole mit Menge, Stufe und Wirkungs-Punkten | M1 | Unit-Tests Inventar | M1-fertig (Symbole: Bedien-Pass) |
| Geld (Bar/Bank) | AUF | unverifiziert | `Wallet` mit Bargeld, Konto, Ledger | M1/M3 | Unit-Tests Geld | erledigt (ATM, Einzahllimit, Kartenzahlung) |
| Kleidung/Anpassung | unverifiziert | unverifiziert | Kleidungsladen, Farbe/Outfit | M4 | Outfit gespeichert | offen |
| Tastatur/Maus + Controller | AUF | – | Laufzeit-Input-Map, Joypad-Achsen | M0 | Beide Geräte steuern Spieler und Menüs | teilweise (Tastatur getestet, Controller nicht an Hardware getestet) |
| Pausenmenü, Optionen | AUF | – | Pause, Speichern, Laden, Optionen (Sprache, Lautstärke, Maus/Pad, FOV, UI-Skalierung, Vollbild) | M1/M4 | Optionen persistent | teilweise |
| Tastenbelegung, Barrierefreiheit | AUF | – | Rebinding (Tastatur, gespeichert), UI-Skalierung; Farbmodi/Untertitel folgen | M4 | Rebind überlebt Neustart | teilweise (nicht automatisiert getestet) |

## C. Produktion

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Mehrere Produktfamilien mit eigenen Stationen | S1 („each one with its own production process“), S4 (neue Familie abgestimmt) | live / geplant | Familie 1 „Lumen“ (fiktive Leuchttinte); weitere in M2 | M1/M2 | Jede Familie hat eigene Stationskette | teilweise (2 Familien: Lumen, Pulse) |
| Chargen, Mengen, Wartezeiten | S1 | live (Details unverifiziert) | Rezepte mit Batchgröße, Kapazität, Dauer | M1 | Unit-Test Produktion | M1-fertig |
| Qualität | unverifiziert | unverifiziert | 0–100, Stufen Trüb/Klar/Hell/Strahlend | M1 | Qualität beeinflusst Preis/Vertrauen | M1-fertig |
| Interaktive Stationsarbeit | unverifiziert | unverifiziert | Rühr-Minispiel am Mischkessel (Timing) | M1 | Minispiel-Score ändert Qualität | M1-fertig |
| Mischen mit entdeckbaren Varianten, Rezeptbuch | S1 („special recipes … variants“) | live | Additive → Varianten mit Effekt-Tags, Rezeptbuch im Handy | M2 | Neue Variante wird entdeckt + gespeichert | erledigt (`test_m2_variants`, `test_save`) |
| Verpackung & Labels | unverifiziert | unverifiziert | Abfüllbank: Phiole; mit Label = „Marken-Phiole“ | M1 | Rezept verbraucht Label | M1-fertig |
| Lagerung, Weitertransport | S1 (Lieferketten) | live | Regale als Container; Transfer ohne Verlust | M1/M3 | Erhaltungstest Transfer | M1-fertig |

## D. Handel

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Shops | S5 (neue Shops) | live | Kessler Supply (Zutaten + Geräte); Symbol-Raster mit Kategorien und Warenkorb | M1 | Kauf zieht Geld ab, legt Ware ins Inventar; Warenkorb alles-oder-nichts | M1-fertig (Raster + Warenkorb: Bedien-Pass, `test_shop_cart`) |
| Lieferanten, Bestellungen, Abholpunkte | S1 („work with suppliers“) | live (Details unverifiziert) | Lieferant mit Vorbestellung + Dead-Drop | M2 | Bestellung kommt nach Frist an | erledigt (Vex + Abholfach, `test_m2_trade`, E2E) |
| Individuelle Kunden (Vorlieben, Vertrauen, Budget, Nachfrage) | S1 („satisfy your customers“) | live (Details unverifiziert) | 3 Kunden mit Qualitätsschwelle, Budget, Preisanker, Vertrauen | M1 | Unit-Test Kunden/Deals | M1-fertig |
| Akquise, Stammkunden, Ruf | unverifiziert | unverifiziert | Empfehlungen ab Vertrauen ≥ X, Ruf pro Viertel | M2 | Neuer Kunde nach Empfehlung | teilweise (Empfehlungen ja, Ruf pro Viertel → M3) |
| Angebote / Gegenangebote | unverifiziert | unverifiziert | Kunde bietet, Spieler kann +10/+20 % kontern | M1 | Konter-Wahrscheinlichkeit deterministisch testbar | M1-fertig |
| Lieferzeitfenster, verpasste Deals, Reklamationen | unverifiziert | unverifiziert | Fenster mit Ablauf; verpasst = Vertrauensverlust; schlechte Qualität = Beschwerde | M1 | Unit-Test verpasster Deal | M1-fertig |
| Provisionshändler mit Bestand + Kunden | S1 („hire dealers“) | live | Vertriebler mit eigenem Lager, Provision, Kundenzuordnung | M3 | Händler verkauft offline | offen |

## E. Immobilien & Unternehmen

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Immobilien mieten/kaufen | S1 („purchase new properties“) | live | Zimmer (Miete/Tag), weitere Objekte | M3 | Kauf schaltet Ort frei | teilweise (Zimmer + Werkhalle zur Miete) |
| Upgrades, Geräte platzieren | unverifiziert | unverifiziert | M1: Geräte-Upgrade auf festem Platz; M3: freies Platzieren | M1/M3 | Upgrade ersetzt Station, bleibt nach Laden | M1-fertig (fester Platz) |
| Legitime Geschäfte (Geldwäsche abstrakt) | unverifiziert | unverifiziert | Tarnbetriebe als abstrakte Wirtschaft | M3 | Umsatz → Konto | offen |
| Bargeld/Bank, Buchhaltung, Ausgaben, Gewinnübersicht | AUF | – | Ledger mit Kategorien, Finanz-App | M1/M3 | Ledger-Summe = Kontostand | teilweise |

## F. Personal & Automatisierung

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Mitarbeiter einstellen | S1 („hire employees“), S3 (Botaniker-Automatik) | live | Rollen Produktion/Transport/Reinigung | M3 | Mitarbeiter führt Rezept aus | teilweise (Produktion: 3 Mitarbeiter, Lohn; Transport/Reinigung offen) |
| Fahrer für Transport | S4 | geplant (Abstimmung) | Transport-Rolle mit Routen | M3 | Route bewegt Ware A→B verlustfrei | offen |
| Ein-/Ausgabelager, Routen, Engpässe, Fehlermeldungen | S1 („fully automated … chain“) | live (Details unverifiziert) | Stations-I/O-Container sind schon getrennt (Fundament) | M3 | Fehlermeldung bei leerem Input | teilweise (I/O-Fundament) |

## G. Progression

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Einführungsquests | unverifiziert | unverifiziert | Tutorial-Kette mit Kontakt „Mara“ | M1 | Kette ist durchspielbar | M1-fertig |
| Story/Nebenaufträge | S2 (neue Quests) | live | Datengetriebene Quests | M2 | Quest aus JSON läuft | erledigt (Haupt- + Nebenaufträge) |
| XP/Ränge, Freischaltungen | unverifiziert | unverifiziert | XP pro Deal, Ränge schalten Shop-Artikel frei | M1/M2 | Rang-Up schaltet Artikel frei | teilweise |
| Keine Sackgasse | AUF | – | Notfall-Gefallen von Mara bei Pleite | M1 | Test: pleite → Gefallen | M1-fertig |

## H. Gegenspieler

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Polizei, abgestufte Aufmerksamkeit, Verfolgung | S1 („increasing law enforcement“) | live | „Curfew Wardens“, Hitze-Stufen, Kontrollen | M4 | Hitze steigt/fällt, Kontrolle löst aus | teilweise (Fahndung 0–6, Polizisten, Streifenwagen, Festnahme; test_police) |
| Rivalen, Gebietseinfluss | S1, S2 (Rivalen-Familie, Graffiti-Einfluss, Überfälle) | live | Rivalen-Crew „Static Choir“, Einfluss pro Viertel | M4 | Einfluss ändert Preise | offen |
| Kampf | S1 (Fäuste, Nahkampf, Schusswaffen) | live | Stilisierter Nahkampf, Rückzug, Alternativen (Bestechung/Flucht) | M4 | Trefferpunkte, K.O. ohne Save-Verlust | offen |

## I. UI & Atmosphäre

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| In-Game-Handy | S2 (Handy-Nachrichten) | live | Apps: Nachrichten/Deals, Kontakte, Aufträge, Finanzen; später Karte, Shop, Personal | M1/M2 | Deal per Handy annehmen | teilweise (M2: Karte, Rezeptbuch, Lieferant, Reklamationen; Personal-Tab) |
| Freizeitaktivitäten (z. B. Casino-Spiele) | S3 (Blackjack) | live | Eigene Aktivitäten (z. B. Arcade) | M4 | Aktivität spielbar | offen |
| Sound, Musik, visuelle Identität | AUF | – | Prozedurale SFX; Neon-Nacht-Stil | M1/M4 | Sound bei Kauf/Verkauf | teilweise (SFX) |

## J. Technisches Fundament

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Profile, Autosave, Backup, Migration | AUF | – | `SaveSystem` JSON, `.bak`, `version` + Migrationskette | M1 | Unit-Test Speichern/Laden/Migration | M1-fertig |
| Datenformate für Inhalte | AUF | – | `data/*.json` für Items, Rezepte, Stationen, Kunden, Shop, Quests | M0 | Neuer Artikel nur per JSON | M1-fertig |
| Logging, Debug-Overlay | AUF | – | `Log`, F3-Overlay, Debug-Kommandos | M0 | Overlay zeigt FPS/Zeit/Geld | M1-fertig |
| Reproduzierbare Testwelten | AUF | – | Seeded RNG pro Session | M0 | Gleicher Seed → gleiche Deals | M1-fertig |
| Performance viele NPCs | AUF | – | später MultiMesh/LOD | M4 | 100 NPCs ≥ 60 FPS | offen |

## K. Koop

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Koop-Multiplayer | S1 („co-op multiplayer“), S3 (MP-Ladefixes) | live | Host-autoritativ; Logik bereits als reine Kommandos (`GameSession`) gekapselt | M5 | Doppelkauf, gleichzeitige Station | offen |

## L. Scheunen-Welle (Leons Screenshots 22.12.)

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Großer Produktionsort | Screenshots (Scheune) | live | Scheune mit Beeten, Gestellen, Labor, Reaktor, Presse, Mix-Station, Regalen, Safe | M3 | `test_barn_rank_and_furnish` | fertig |
| Pilze / Kokain / Meth | Leon | live | Abstrakte Ketten, Brick-Presse | M3 | `test_mushroom_chain`, `test_cocaine_chain_and_brick`, `test_meth_chain` | fertig |
| Ernte per Klick | Screenshot (2/8) | live | 8 Pilzgruppen pro Beet | M3 | Screenshot `b_05` | fertig (nur visuell geprüft) |
| Mix-Entdeckung mit Namen | Screenshots | live | „Neuer Mix entdeckt“, Würfel-Name, Marktwert | M3 | `test_mix_station_reaction_and_name` | fertig |
| Sichtbare Kunden-Effekte | Screenshots | live | Glühen, Rauch, Flammen, Funken, Zyklop, Schrumpfen, Zombie, Regenbogen/Kosmos | M3 | `test_every_new_effect_has_visuals` | fertig |
| Dealer-Verwaltung | Screenshots | live | Nico/Sasha, Handy-Tab, Gespräch, Kasse, Anteil | M3 | `test_dealer_sells_and_keeps_cut`, `test_dealer_customer_limit` | fertig |
| Deal-Banner mit Zufriedenheit | Screenshots | live | Banner + Porträt-Ring + Kompass | M3 | `test_satisfaction_percent` | fertig |
| Kunden per Gratisprobe | Screenshots | live | Fremde, Probe-Fenster mit Chance | M3 | `test_free_sample_wins_customer` | fertig |
| Sperrstunde, Kontrollpunkt | Screenshots | live | 21–5 Uhr, Fahrzeugkontrolle | M3 | `test_curfew_heat`, `test_checkpoint_search` | fertig |
| Müll & Recycling | Screenshot | live | Müll aufheben, Pfandautomat | M3 | `test_litter_and_recycling` | fertig |
| 3. Person + Board-Spuren | Screenshot | live | Taste V, Spurband | M3 | Screenshot `b_18` | fertig (nur visuell geprüft) |
| Kunde setzt sich nach Effekt hin | Screenshot | live | Nach krassem Mix (≥2 Effekte oder Reaktion) geht der Kunde zur nächsten freien Parkbank und sitzt ~35 s | M3 | `test_strong_mix_detection`, Screenshot `b_23` | fertig (Sitzen nur visuell geprüft) |
| Transporter mit Regalen | Screenshot (lila Van) | live | Transporter „Mule“ (3200 $, ab Rang 3, braucht Auto): 32 Laderaum-Plätze, offene Hecktüren, Regale zeigen die Ware | M3 | `test_van_needs_car_and_grows_trunk`, Screenshot `b_20` | fertig |
| Verpackungsstation | Screenshot | live | Verpackungstisch in der Scheune: 5 Einheiten + 5 Tütchen → +8 Qualität | M3 | `test_packaging_station_adds_quality`, Screenshot `b_21`/`b_22` | fertig |

## M. M3-Rest

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Freies Platzieren | S1 (Basisbau) | live | Bau-Modus B: aufheben/drehen/abstellen, Raster 0,25 m, Tür frei, keine Überschneidung, gespeichert | M3 | `test_layout_rules`, `test_placement_and_furniture_survive_save`, Screenshots `m_01`/`m_02`/`m_13` | fertig |
| Möbel | S1 (Deko) | live | Katalog mit 7 Möbeln, Metallregal als Lager, Verkauf zum halben Preis | M3 | `test_furniture_buy_sell_and_storage` | fertig |
| Transport-Personal | S1 (Handlanger) | live | Rolle Transport: Quelle (Lager oder Fertigware) → Ziellager, 20 Einheiten / 15 Min | M3 | `test_transport_worker_moves_goods`, `test_transport_collects_station_outputs` | fertig (Laufwege nicht animiert) |
| Schmutz & Reinigung | S1 (Reinigung) | live | 6 %/Job, −1 Qualität pro 10 %, Putzen-Knopf, Rolle Reinigung | M3 | `test_grime_costs_quality_and_cleaner_fixes_it` | fertig |
| Zweites Viertel | S1 (Gebiete) | live | Saltwick: Kanal, Brücke, Fischmarkt, Containerlager, Kai, 3 Kunden | M3 | Screenshots `m_08`–`m_11` | fertig (nur visuell geprüft) |
| Ruf pro Viertel | S1 (Gebietsfreischaltung) | live | Ruf 0–100 je Viertel, Stufen, Preisfaktor, Freischaltung „rep:viertel:N“ | M3 | `test_reputation_per_district`, `test_missed_deal_costs_standing` | fertig |

## N. Figuren, Casino, Geldautomaten

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Figuren-Stil | Screenshots | live | Eigene, im Code erzeugte Figuren im gleichen Cartoon-Stil | M3 | `tools/char_shots.tscn`, Screenshot `c_13` | fertig (nur visuell geprüft) |
| Spielautomaten | Screenshots | live | „Hafenglück“, 3 Walzen, 6 eigene Symbole, bis ×500 | M3 | `test_casino.gd`, Screenshots `c_06`/`c_07` | fertig |
| Kartenspiel | Screenshots | live | „Vier Laternen“, 4 Stufen, bis ×11 | M3 | `test_casino.gd`, Screenshot `c_08` | fertig |
| Roulette | Leons Wunsch | – | Eine Null, Farbe/Gerade/Dutzend/Zahl | M3 | `test_casino.gd`, Screenshot `c_09` | fertig |
| Geldautomaten in der Stadt | Screenshots | live | 9 Standorte, auf der Karte | M3 | Screenshots `c_10`/`c_11` | fertig (nur visuell geprüft) |

## O. Polizei, Rauchwaren, Bricks

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Uniformen, Polizeiauto | Leons Wunsch | – | 4 Uniform-Arten, Streifenwagen mit Blaulicht und Sirene | M3 | Screenshots `p_02`–`p_06` | fertig (nur visuell geprüft) |
| Polizeirevier | Leons Wunsch | – | Begehbar, Zelle nach Festnahme, Bußgeld am Schalter | M3 | `test_desk_fine`, `test_release_pass`, E2E | fertig |
| Bricks pressen | Leons Wunsch | – | Hebel-Minispiel, sichtbare Bricks | M3 | `test_press_bonus_on_brick`, Screenshots `r_05`–`r_09` | fertig |
| Joints, Zigaretten, Kokaretten | Leons Wunsch | – | Drehtisch mit Handarbeit, neue Käufer | M3 | `test_rolling.gd`, Screenshots `r_01`–`r_04` | fertig |

## P. Tabletten

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| MDMA, Ecstasy, 2C-B, Ketamin | Leons Wunsch | – | Eigene Ketten, 2 neue Kunden | M3 | `test_pills.gd` | fertig |
| Eigene Tabletten | Leons Wunsch | – | Designer (Form, Farbe, Muster, Prägung, Inhalt, Effekt, Name), Presse, Bekanntheit | M3 | `test_pills.gd`, Screenshots `t_01`–`t_08` | fertig |

## Q. Große Stadt, Läden, Nahkampf

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Größere Karte, Vegetation | Leons Wunsch | – | Eigene Stadt aus `data/city.json`, Karte mit Zoom | M3 | `test_city.gd`, Tour `--city-shots` | fertig |
| Tag, Nacht, Wetter | Leons Wunsch | – | 5 Wetterlagen mit Spielwirkung | M3 | `test_weather.gd` | fertig |
| Klamottenladen | Leons Wunsch | – | 36 Teile, Vorschau, Stil und Tarnung | M3 | `test_town_shops.gd`, Tour `--town-shots` | fertig |
| Pfandhaus | Leons Wunsch | – | Verkauf, Pfandscheine, Gebrauchtware | M3 | `test_town_shops.gd` | fertig |
| Autohaus | Leons Wunsch | – | 9 Modelle, Kauf und Leasing | M3 | `test_town_shops.gd`, E2E | fertig |
| Nahkampf | Leons Wunsch | – | 8 Waffen, Gegenwehr, K. o. im Comicstil | M3 | E2E `_e2e_melee` | fertig |
| Verkehr und Straßenereignisse | Leons Wunsch | – | 11 Autos, 4 Ereignisse, Fundsachen, Graffiti | M3 | E2E `_e2e_town` | fertig |

## R. Waffen, Schwarzmarkt, Laptop, Bestellungen

| System | Quelle | Ref-Status | Unser Gegenstück | Prio | Abnahmetest | Status |
|---|---|---|---|---|---|---|
| Waffenschein, Waffenladen | Leons Wunsch | – | Holloway Arms mit Schießstand, Schein im Revier | M4 | `test_guns_market.gd`, E2E `_e2e_guns` | fertig |
| Illegaler Waffenladen, Schwarzmarkt | Leons Wunsch | – | Der Kiel, Nachtmarkt hinter dem Kai | M4 | `test_guns_market.gd`, E2E | fertig |
| Laptop und Bestell-App | Leons Wunsch | – | 15 Apps, GULLBOX mit Paketen | M4 | `test_guns_market.gd`, E2E | fertig |
| Stapel höchstens 50 | Leons Wunsch | – | Alle Gegenstände | M4 | `test_stack_limit` | fertig |
| Bau-Vorschau, Raster, Pfeil | Leons Bilder 1–2 | gesehen | Weiße Vorschau, Kacheln, blauer Pfeil, Lager | M4 | E2E, Tour `--guns-shots` | fertig |
| Auspacken | Leons Bilder 3–4 | gesehen | Beutel, Glas, Paket | M4 | `test_unpack_goods`, Tour | fertig |
| Kontakte nach Viertel | Leons Bilder 5–6 | gesehen | Reiter, Beziehungsring, Sucht, Ansprüche | M4 | Tour | fertig |
| Produkt-App | Leons Bild 7 | gesehen | Preis, Verkauf an/aus, Favoriten | M4 | `test_asking_price_and_listing` | fertig |
| Handy-Startbildschirm | Leons Bild 8 | gesehen | Hochkant mit 12 Apps | M4 | E2E, Tour | fertig |
| Körperkontrolle | Leons Bild 9 | gesehen | Fach für Fach, eines verstecken | M4 | `test_pat_down`, E2E | fertig |
| Sechs Skateboards | Leons Bild 10 | gesehen | Nummerierte Liste, eines gratis im Skatepark | M4 | `test_six_boards` | fertig |
| Wohnmobil mit UV-Gestell | Leons Bild 11 | gesehen | Begehbar, Fundsachen alle 4 Tage | M4 | `test_camper_board_and_tips`, E2E | fertig |

## Bewusste Abweichungen

- Waffen tragen eigene Fantasienamen, keine echten Marken. Getroffene gehen comichaft K. o., niemand stirbt.

- Pilze, Kokain und Meth tragen echte Namen (Leons Wunsch), werden aber wie alles andere abstrakt hergestellt (Station + Zutaten). Der „Farbwechsel“-Effekt färbt Figuren in Fantasiefarben (Regenbogen, Kosmos-Violett), nicht in andere Hautfarben.
- Lumen und Pulse sind **fiktiv**. Die Hash-Linie trägt auf Leons Wunsch echte Produktnamen (Drysift, Frozen, Static, WPFF, Hash, Wax, La Mousse, THC-Liquid), ebenso Vapes/Liquids mit Aromen. Die Herstellung bleibt überall abstrakt (Station + Zutaten → Charge), ohne reale Verfahren, Mengen oder Temperaturen.
- Eigene Stadt, Figuren, Texte und prozedurale Low-Poly-Optik; keine Assets aus der Referenz.
