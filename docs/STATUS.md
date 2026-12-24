# Status

Stand: 2026-12-23 · Engine: Godot 4.8 stable · Build: `0.2.0-m2`

## M0 – Projektstart: 6/6 geprüft
| # | Abnahmekriterium | Nachweis | Ergebnis |
|---|---|---|---|
| 1 | Projekt startet, Hauptmenü + Welt laden | `-- --smoke-run=10` | ✅ |
| 2 | First-Person-Bewegung mit Kollision (aus dem Zimmer auf die Straße laufen) | E2E-Lauf | ✅ |
| 3 | Interaktion per Raycast + Prompt | E2E (NPC-Übergabe), Screenshots | ✅ |
| 4 | Eingaben Tastatur + Controller zur Laufzeit registriert | Code + E2E (Tastatur-Aktion) | ✅ (Controller nicht an Hardware getestet) |
| 5 | Debug-Overlay + Logger | F3, Screenshot-Tour | ✅ |
| 6 | Datenformate JSON + Testrunner | Testrunner (aktuell 52 Tests) | ✅ |

## M1 – Kernloop-Demo: 10/11 geprüft
| # | Abnahmekriterium | Nachweis | Ergebnis |
|---|---|---|---|
| 1 | Einkauf im Shop (Öffnungszeiten, Geld, Inventarplatz) | `test_smoke_loop`, E2E über Shop-UI | ✅ |
| 2 | Herstellung am Kessel mit Charge, Wartezeit, Qualität, Minispiel | `test_production`, E2E | ✅ |
| 3 | Verpackung an der Abfüllbank (Qualität pro Einheit, Etikett-Rezept) | `test_production` | ✅ |
| 4 | 3 Kunden mit Schwelle, Budget, Vertrauen, Aktivzeiten | `test_deals` | ✅ |
| 5 | Angebot / Gegenangebot / Ablehnen / Ablauf / verpasster Deal | `test_deals` | ✅ |
| 6 | Lieferung am Treffpunkt durch Interaktion mit NPC | E2E | ✅ |
| 7 | Gewinn → Upgrade (Profi-Kessel) sichtbar im Zimmer | Smoke-Test, E2E, Screenshot | ✅ |
| 8 | Speichern/Laden inkl. Backup und Migration | `test_save`, E2E Neuladen | ✅ |
| 9 | Keine Sackgasse (Miete → Schulden, Notfall-Kit) | `test_deals` | ✅ |
| 10 | Texte DE/EN vollständig | `test_i18n` | ✅ |
| 11 | Windows-Build startet auf Windows | Export erzeugt `AfterHours.exe`; exportiertes Paket läuft E2E unter Linux | ⚠️ **auf Windows nicht getestet** |

## M2 – Tiefe des Kernloops: 12/13 geprüft
| # | Abnahmekriterium | Nachweis | Ergebnis |
|---|---|---|---|
| 1 | NPC-Tagesabläufe: Kunden folgen Stundenplan über Gehweg-Wegpunkte und Zebrastreifen | `test_nav` (alle Orte erreichbar, Straße nur am Zebrastreifen), E2E: Juno läuft um 9 Uhr zu Kessler | ✅ |
| 2 | Passanten beleben die Straße (tageszeitabhängig) | Screenshot-Tour, Weltlauf | ✅ (nur Optik, keine Logik) |
| 3 | Handy-Karte mit Spieler, Treffpunkten und Kontakten | E2E baut alle 8 Handy-Tabs, Screenshot `11_phone_map` | ✅ |
| 4 | Rezeptbuch: Zusätze, entdeckte Mischungen mit Wertfaktor | `test_m2_variants`, Screenshot `12_phone_recipes` | ✅ |
| 5 | Zweite Produktfamilie „Pulse“ mit eigener Station (Lötplatz) und Kette Löten → Tunen → Gehäuse | `test_m2_trade`, Balancing-Bot, E2E (Lötplatz erscheint im Zimmer) | ✅ |
| 6 | Zusätze → Effekt-Tags, Reaktionen (z. B. Flackern + Violett → Aurora), max. 3 Tags, Entdeckung gespeichert | `test_m2_variants`, `test_save` | ✅ |
| 7 | Kundenpräferenzen: Familie, Lieblingseffekte, Effekt-Wünsche mit Aufpreis | `test_m2_trade` | ✅ |
| 8 | Lieferant „Vex“: Vorkasse, Mindestbestellwert, Lieferung ins Abholfach am Waschsalon, wartet bei vollem Fach ohne Verlust | `test_m2_trade`, E2E über die Lieferanten-App | ✅ |
| 9 | Reklamation mit Teilrückerstattung oder Ignorieren; Empfehlungen schalten neue Kunden frei | `test_m2_trade` | ✅ |
| 10 | Haupt- und Nebenaufträge aus JSON mit Belohnungen | `test_m2_trade`, `test_smoke_loop` | ✅ |
| 11 | Balancing: Bot spielt 10 Tage, Profit, Rang ≥ 2, Pulse verkauft, Tagesgewinn in festem Band | `test_economy_bot` | ✅ |
| 12 | Speicherformat v3 mit Migration v2 → v3, Texte DE/EN vollständig | `test_save`, `test_i18n` | ✅ |
| 13 | Dritte Produktfamilie (in der Roadmap als Beispiel „Haze“ genannt) | – | ❌ offen |

## Optik-Pass (nach M2, eigener PR)
- Stilisierte Cartoon-Figuren aus Grundkörpern (`scripts/world/character.gd`): großer ovaler Kopf, Augen mit Lidern, Haare/Kappen, Kleidung; jeder Kunde mit eigenem Look in `data/customers.json`, Passanten zufällig.
- Zimmer und Shop: Holzdielen, Bretterwände, Fenster, Deckenbalken, Hängelampen mit Schatten, gefüllte Regale, Kisten, Poster, detaillierter Kessel mit Glut beim Laufen, violettes Licht am Lötplatz.
- Straße: beleuchtete Fenster an den Fassaden. Umgebungsverdeckung (SSAO), dunklerer Grundton, leicht kräftigere Farben.
- Nebenbei behoben: Station wählt automatisch das Rezept, das die eingelegten Zutaten herstellen können (vorher stand „Veredeln“ zuerst).
- Geprüft: Screenshot-Tour (18 Bilder) unter Xvfb/OpenGL. Auf echter Grafikkarte/Windows **nicht getestet** – Leistung mit SSAO und Schatten dort offen.

## Bedien-Pass (nach Optik-Pass, eigener PR)
- Item-Symbole: jedes Item und Gerät wird einmal als kleines 3D-Modell (`scripts/world/item_models.gd`) in einem unsichtbaren Viewport gerendert und zwischengespeichert (`scripts/ui/icon_factory.gd`). Ohne Grafik (headless) oder solange ein Symbol noch rendert, zeigt die UI eine farbige Kachel mit Kürzel.
- Shop als Raster mit Symbolen, Kategorie-Reitern (Alles/Zutaten/Zusätze/Verpackung/Ausrüstung), Warenkorb mit ±, Summe, „Danach“-Kasse und einem Kaufen-Knopf. Der Kauf ist „alles oder nichts“ (`GameSession.buy_cart`): fehlt Geld oder Platz, wird nichts abgebucht.
- Inventar, Lager und Hotbar zeigen Symbol, Menge, Qualitätsstufe und farbige Punkte je Wirkung; über der Hotbar steht der Name des gewählten Items.
- Station: Vorschau „Rohware + Zusatz → Ergebnis“ mit Symbolen. Noch nicht entdeckte Mischungen erscheinen als „?“, bekannte mit Wirkungen und Wertfaktor (`Station.preview`). Großer Start-Knopf.
- Handy-Kontakte als Beziehungsnetz: du in der Mitte, Kontakte drumherum, Empfehlungen weiter außen; Ring = Vertrauen, gesperrte Kontakte als „?“ mit Hinweis, wie man sie erreicht. Rechts Details (Vertrauen, aktueller Ort, Lieblingswirkungen, Statistik).
- Toasts werden ausgeblendet, solange ein Menü offen ist (sie lagen vorher über den Fenstern).
- Geprüft: 7 neue Tests (Warenkorb, Vorschau, Entdeckt-Abfrage), UI-Screenshot-Tour (`-- --ui-shots=DIR`, 7 Bilder) und die bisherige Tour (18 Bilder) unter Xvfb/OpenGL. Auf echter Grafikkarte/Windows **nicht getestet**.

## Inhaltswelle (nach Bedien-Pass, eigener PR) – M3: 5/9 geprüft
Leons Wunschliste vom 21.12. Entscheidung Leon: echte Produktnamen, Herstellung bleibt abstrakt (Station + Zutaten, keine realen Verfahren).
- Hash-Linie (Familie „haze“): Drysift, Premium Drysift, Frozen, Static (nur Profi-Sieb), WPFF, Hash, Wax, La Mousse, THC-Liquid. Qualität als Sterne 1★–6★; Kunden Dima und Noor wollen bestimmte Produkte, Deals nennen das Produkt.
- Werkhalle (Garage) zum Mieten (Kaution 350 $, 40 $/Tag) mit Siebtisch, Kältebox, Presse (Basis/Profi) und Hallenregal.
- Neue Zusätze und Effekte (Chill, Amber, Ember) plus 4 neue Reaktionen.
- Bargeld + Konto: Geldautomat, tägliches Einzahllimit (steigt mit Rang), Ausrüstung/Miete/Fahrzeuge per Karte (erst Konto, dann Bargeld).
- Mitarbeiter (Mo, Lena, Rafi): Station + Rezept + Lager zuweisen, Lohn jeden Morgen, ohne Lohn kündigen sie. Stehen sichtbar an ihrer Station.
- Taschen (+6/+12 Plätze, Taste I), Profi-Abfüllbank, Profi-Presse.
- Fahrzeuge bei **Pier Motors** am Pier: Skateboard und E-Scooter (Taste F auf/ab), Auto „Kestrel“ (ab Rang 2) zum Fahren (W/S Gas, A/D lenken, F aussteigen) mit 16-Platz-Kofferraum; Parkplatz und Kofferraum werden gespeichert.

M3-Abnahme (aus ROADMAP): ✓ Immobilie mieten (Werkhalle), ✓ Mitarbeiter mit Station/Lager/Lohn, ✓ Bankkonto, ✓ Skateboard + erstes Fahrzeug, ✓ Buchhaltung (Ledger + Finanzen-Tab). Offen: freies Platzieren von Geräten, Transport/Reinigungs-Rollen, Provisionshändler, zweites Viertel mit Ruf pro Viertel.
- Geprüft: 18 neue Tests (Hash-Linie 6, Personal 4, Fahrzeuge 4, Geld 2, Inventar 2), Inhalts-Screenshot-Tour (`-- --content-shots=DIR`, 13 Bilder) unter Xvfb/OpenGL. Fahrgefühl, Kollision des Autos mit Gebäuden und alles auf Windows/echter Grafikkarte: **nicht getestet**.

## Straßenleben-Welle (nach Inhaltswelle, eigener PR)
Leons Wünsche vom 22.12.: Vapes mit eigenen Liquids, Polizei mit 6 Stufen, Geschäftsleute/Banden/Biker/Hippies, Partys, Deal-Fenster mit Prozent-Chance (Muster aus seinen Screenshots, eigene Umsetzung).
- **Vapes & Liquids:** Liquid-Mixer im Zimmer. Liquid-Basis → Liquid, dann Aromen (Mango, Beere, Menthol, Vanille, Zitrus, Cola). 7 Geschmäcker entstehen nur durch Kombinieren (z. B. Beere + Menthol = Frostbeere, Tropical + Menthol = Tropical Ice) und werden beim Einsammeln entdeckt. Rezeptbuch zeigt „x von 13 Geschmäckern“. Vapes und THC-Vapes an der Abfüllbank; Aromen gehen nur in Liquids, Glow-Zusätze nicht. Kundin Tess.
- **Curfew Wardens:** Fahndung 0–6 als eigene Abzeichen oben in der Mitte (rot/blau blinkend, wenn du gesehen wirst), getrennt von den Qualitätssternen. Hitze durch Deals, ×3 mit Zeugen, mindestens 2 Stufen, wenn ein Warden zusieht; Geschäftsleute rufen manchmal die Polizei. Abkühlen nur außer Sicht, im Zimmer oder in der Werkhalle 5× schneller. Mehr Polizisten je Stufe, Streifenwagen ab 3, Kessler verkauft ab 3 nicht, ab 5 kauft niemand. Festnahme: Produkte auf dir (ab 4 auch Kofferraum) weg, 60 $ pro Stufe, kein Spielstandverlust.
- **Gruppen:** Geschäftsleute (tagsüber auf der Straße, zahlen viel, melden manchmal), Static Choir (Ecke mit Graffiti-Wand, abends; Revierabgabe 25 % nach einer Warnung), Iron Gulls (Biker am Pier mit Motorrädern), Hippies (Park, mögen Geschmäcker).
- **Partys:** Klubnacht im THE HUM (Fr/Sa ab 22 Uhr), Park-Rave (Sa ab 20 Uhr), Pier-Grillfest (Mi/So ab 18 Uhr). Tanzende Menge, Lichter, bessere Preise und Chancen, ein Polizist mehr. Mara schreibt morgens.
- **Deal-Fenster:** „Angebot machen“ (4 Plätze, Preis mit −100/−10/−1/+1/+10/+100, fairer Preis, farbige Erfolgschance bis höchstens 100 %) und „Deal abschließen“ für Handy-Deals (erwartete Produkte in die Plätze, „X zahlt Y $ für …“). Hover-Karte mit Name, Sternen und farbigen Effekten. Danach Sprechblase und kurzer Konsum mit Dampfwolke.
- Geprüft: 16 neue Tests (Vapes 7, Polizei/Gruppen/Partys 9), E2E nutzt jetzt das Übergabe-Fenster, Straßen-Screenshot-Tour (`-- --street-shots=DIR`, 13 Bilder). **Nicht getestet:** wie sich Verfolgungen in echter Spielzeit anfühlen (Polizisten laufen über Wegpunkte und können an Hausecken abkürzen), Windows/echte Grafikkarte.

## Scheunen-Welle (nach Straßenleben, eigener PR)
Leons Screenshots vom 22.12. (Scheune, Dealer-Verwaltung, Deal-Banner, Kunden-Effekte, Skateboard in 3. Person, Tankstelle, Sperrstunde, Mix-Station, Ernte, Recycling, Kontrollpunkt, Gratisproben) plus „Mushrooms, Kokain und Meth noch als Droge rein“. Eigene Umsetzung, Herstellung bleibt abstrakt.
- **Neue Produkte:** Pilze (Sporen + Substrat → Beet → frische Pilze → Trockengestell), Kokain (Blätter + Reagenz → Laborplatz → Paste → Trockengestell), Meth (Kristallbasis + Katalysator → Reaktor). Brick-Presse macht aus 10 Einheiten einen Ziegel (×10 Wert). Lieferant Vex ab Rang 3/4. Neue Kunden Milo, Vera, Rudi, Bea; Geschäftsleute/Biker/Hippies/Choir kaufen passende Ware.
- **Scheune** am Feldweg südlich des Parks (ab Rang 3, Kaution 1400 $, 140 $/Tag): 4 Pilzbeete mit sichtbar wachsenden Pilzen und weißer Befeuchter-Maschine, 2 Trockengestelle mit Inhalt, Laborplatz, Reaktor, Brick-Presse, Mix-Station, 3 große Regale, die zeigen, was drin liegt, Safe (Bargeld bleibt bei Festnahme). Personal kann an den Scheunen-Stationen arbeiten. Reife Beete erntet man per Klick auf 8 Pilzgruppen (Ernte x/8).
- **Mix-Station:** Produkt + Zusatz → „?“ unbekannte Mischung; beim ersten Mal „Neuer Mix entdeckt!“ mit Würfel-Name, eigenem Namen, Effekten und Marktwert. 9 neue Effekte (Leuchtend, Zombie, Zyklop, Winzig, Toxisch, Inferno, Neon, Gnom, Untotes Feuer) mit Reaktionen.
- **Sichtbare Wirkung:** Kunden leuchten, qualmen, brennen am Kopf, bekommen Funkenbögen, ein Auge, schrumpfen, werden zombiegrün oder ganz in Regenbogen-/Kosmos-Farben eingefärbt (statt Hautfarbe zu ändern).
- **Dealer:** Nico (ab Rang 2) und Sasha (ab Rang 3) anheuern, an ihrem Treffpunkt Ware geben und Einnahmen holen (Gespräch mit Antworten 1–4). Handy-Tab „Dealer“: wechseln mit < >, Kasse, Anteil, Ware, zugeteilte Kunden x/8 mit X, Kunden zuteilen. Dealer verkaufen alle paar Minuten an ihre Kunden und behalten ihren Anteil.
- **Deal-Banner** oben: „Deal abgeschlossen für …“, Zufriedenheit in %, +$, Porträt mit Beziehungsring und Kundensatz. Kompass-Leiste ganz oben.
- **Neue Kunden gewinnen:** Fremde ansprechen (Antworten 1–4), Gratisprobe-Fenster mit 4 Plätzen, Lieblingswirkungen, erwarteter Qualität und Erfolgschance; bei Erfolg „Neuer Kunde gewonnen!“.
- **Südstraße:** Straße mit Laternen, Kiefern und Strommasten, Tankstelle „Vesper Fuel“ (Shop mit Zusätzen, 24 h) mit Pfandautomat, Tattoo-Studio (geschlossen), Sperrstunden-Schilder.
- **Sperrstunde 21–5 Uhr:** Wenn ein Warden dich sieht, steigt die Fahndung langsam; Hinweis oben.
- **Kontrollpunkt** der Wardens auf der Hauptstraße (18–2 Uhr oder ab Stufe 2): Absperrung, Hütchen, Band, Beamter; mit dem Auto hält man an, der Kofferraum wird durchsucht, Ware → Festnahme.
- **Müll & Recycling:** 16 Müllteile in den Straßen (kommen täglich wieder), Pfandautomat zahlt 3 $ pro Stück.
- **3. Person (Taste V):** Kamera hinter der Figur, eigene Spielfigur sichtbar; Skateboard/E-Scooter ziehen leuchtende Spuren.
- **Transporter „Mule“** bei Pier Motors (3200 $, ab Rang 3, nur mit Auto): 32 Laderaum-Plätze statt 12, etwas langsamer. Hinten offene Türen und zwei Regale, auf denen die geladene Ware sichtbar steht.
- **Verpackungstisch** in der Scheune: Pilze, Kokain oder Meth (5) + 5 Tütchen (bei Vex) → verpackt, +8 Qualität.
- **Bank nach krassem Mix:** Hat die Ware mindestens 2 Effekte oder eine Reaktion, geht der Kunde nach dem Effekt zur nächsten freien Parkbank (6 Bänke) und setzt sich etwa 35 Sekunden hin.
- Geprüft: 17 Tests in `test_barn.gd`, Scheunen-Screenshot-Tour (`-- --barn-shots=DIR`, 23 Bilder) unter Xvfb/OpenGL. **Nicht getestet:** Windows/echte Grafikkarte, wie sich Dealer-Tempo, Kontrollpunkt, 3.-Person-Kamera und das Hinsetzen in echter Spielzeit anfühlen.

## M3-Rest (nach Scheunen-Welle, eigener PR) – M3: 9/9 geprüft
Leons „Mach weiter“: die letzten drei M3-Punkte.
- **Freies Platzieren (Taste B, Bau-Modus):** In Zimmer, Werkhalle und Scheune Stationen, Regale, Betten und Möbel anschauen und mit E aufheben, mit R drehen, wieder mit E abstellen. Ein grüner/roter Rahmen zeigt, ob der Platz passt (Raster 0,25 m, nicht in der Tür, keine Überschneidung, nur in eigenen Räumen). Positionen werden gespeichert; Inhalt und Job der Station bleiben erhalten.
- **Möbelkatalog (T im Bau-Modus):** Pflanze, Stehlampe (mit Licht), Sessel, Sofa, Lautsprecher, Metallregal (16 Plätze, eigenes Lager), Arcade-Automat; teils ab Rang 1/2. Q verkauft ein gehaltenes Möbelstück für die Hälfte (direkt nach dem Kauf voll zurück); volle Regale lassen sich nicht verkaufen.
- **Personal-Rollen:** Produktion (wie bisher), **Transport** (trägt alle 15 Min bis zu 20 Einheiten von „Fertigware aller Stationen“ oder einem Lager in ein Ziellager, Handy zeigt „getragen“) und **Reinigung**. Neuer Mitarbeiter Kai Moreau (ab Rang 2).
- **Schmutz:** Jeder fertige Job macht eine Station 6 % schmutziger; pro 10 % −1 Qualität. Braune Flecken am Boden zeigen es. „Putzen“ im Stationsfenster (10 Spielminuten) oder eine Reinigungskraft.
- **Zweites Viertel „Saltwick“** östlich über Kanal und Brücke: Hafenstraße, Fischmarkthalle mit Ständen, Containerlager mit gelbem Kran, Kai mit Boot, Lagerhaus. Neue Kunden Lyra (Fischmarkt, per Gratisprobe), Hask (ab Ruf 25), Mott (ab Ruf 50).
- **Ruf pro Viertel:** Lantern Row startet bei 20, Saltwick bei 0. Gute Deals heben ihn, verpasste Deals, ignorierte Beschwerden und Festnahmen senken ihn. Ruf ändert Preise (×0,95 bis ×1,20) und Gratisproben-Chance und schaltet Kunden frei. Handy-Karte zeigt beide Viertel mit Stufe und Preisfaktor; HUD zeigt das aktuelle Viertel.
- **Handy-Karte neu** (Leons Stil-Vorlage): Atlas-Look mit Meer, grünem Land, Kanal und Hafenbecken, grauen Straßen und Plätzen, dunklen Gebäudeflächen, Park mit Bäumen, Holzsteg. Eigene runde Symbole (aus Formen gezeichnet, keine Bilddateien) für Läden, Geldautomat, Kontrollpunkt, Immobilien (blass = nicht gemietet), Dealer (blass = nicht angeheuert), Pfandautomat; Spieler als blauer Punkt mit Pfeil; Legende unten.
- Geprüft: 8 neue Tests in `test_m3_rest.gd` (Raster-Regeln, Möbel kaufen/verkaufen/Lager, Speichern von Platzierung und Möbeln, Transport aus Lager und Stationen, Schmutz + Reinigung, Ruf pro Viertel, Ruf-Verlust bei verpasstem Deal); Wirtschafts-Bot putzt jetzt Stationen. Screenshot-Tour `-- --m3-shots=DIR` (13 Bilder) unter Xvfb/OpenGL. **Nicht getestet:** Windows/echte Grafikkarte, wie sich der Bau-Modus mit Maus in echter Spielzeit anfühlt. Transport-Personal läuft nicht sichtbar hin und her, sondern steht abwechselnd an Quelle und Ziel.

## Figuren, Casino und Geldautomaten (gleicher PR wie M3-Rest)
- **Neue Figuren** (Leons Stil-Vorlage, eigene Modelle und Charaktere): glatte Ei-Köpfe mit hervortretenden Augen, Lidern, Augenringen, dicken Brauen, Strichmund, aufgemalten Bärten, Falten, Kappen/Mützen, Haaren und schlankem Körper mit Jacke. Alles wird im Code erzeugt (`CharMesh`), keine Modelldateien. Gilt für Kunden, Passanten, Gruppen, Dealer, Wardens; Kontakt-Porträts im gleichen Look.
- **Gesichtslicht:** weiches Licht aus Blickrichtung des Spielers, das nur Figuren trifft (eigene Render-Ebene). Vorher waren Gesichter im Gegenlicht fast schwarz.
- **Casino „The Gilded Gull“** am Ostende von Saltwick, begehbar: 6 Spielautomaten „Hafenglück“, Kartentisch „Vier Laternen“ (Farbe → höher/tiefer → dazwischen/außerhalb → Kartenfarbe, vor jeder Stufe aussteigen möglich), Roulette mit einer Null, Bar und Gäste. Einsätze 10–500 $, nur Bargeld, nur Spielgeld. Alle Spiele haben einen Hausvorteil. Offene Gewinne/Kartenrunden werden beim Laden ausgezahlt.
- **9 Geldautomaten** in Lantern Row, an der Tankstelle, in Saltwick und im Casino; alle auf der Handy-Karte, Casino mit eigenem Symbol.
- Geprüft: 6 Tests in `test_casino.gd`, Screenshot-Tour `-- --casino-shots=DIR` (13 Bilder), Figuren-Übersicht `tools/char_shots.tscn` (alle Kunden). **Nicht getestet:** Windows/echte Grafikkarte, Spielgefühl in Echtzeit, zu Fuß oder mit dem Auto von Hand ins Casino gehen. Die Gäste und Croupiers im Casino sind Kulisse (keine Dialoge).

## Polizei, Drehtisch und Brick-Presse (gleicher PR wie M3-Rest)
- **Uniformen:** Streife (hellblau, Schirmmütze), Verkehr (Warnweste), Wachleitung (weißes Hemd), Einsatztrupp (Weste, Helm) ab dem 4. Beamten.
- **Polizeiauto:** eigenes Modell mit Blaulicht und Sirene; Streifenfahrt 18–2 Uhr, Verfolgung ab 3 Abzeichen, steht auch an der Kontrolle und vor dem Revier.
- **Revier** in der Lantern Row, begehbar: Anmeldung, Büro, 2 Zellen. Festnahme endet 6 Sekunden in der Zelle, danach gilt die Ausgangssperre 60 Spielminuten nicht. Bei 1–2 Abzeichen kann man am Schalter zahlen (90/180 $) und behält die Ware; ab 3 Abzeichen wird man dort festgenommen.
- **Drehtisch** (Kessler, 90 $): Zigaretten, Joints (Blüten oder Hash, Hash-Effekt bleibt), Kokaretten; Drehen von Hand bringt Qualität. Tabak, Papers, Filter bei Kessler und Tankstelle.
- **Brick-Presse:** Kokain- und Meth-Bricks werden mit dem Hebel gepresst (3 Hübe, bis +12 Qualität); Stempel und fertige Bricks sind an der Presse sichtbar.
- **Kunden:** Gruppen auf der Straße kaufen die neuen Sachen. Stammkunden fragen erst danach, wenn man sie einmal hergestellt hat. Zigaretten sind legal: keine Fahndung, werden nicht beschlagnahmt.
- Geprüft: `test_rolling.gd` (6), `test_desk_fine`, `test_release_pass`, E2E mit Festnahme und Weg durchs Revier, Touren `--police-shots` (15 Bilder) und `--roll-shots` (11 Bilder). **Nicht getestet:** Windows/echte Grafikkarte, Spielgefühl in Echtzeit, Minispiele von Hand mit Maus oder Controller.

## Tabletten und neue Stoffe (gleicher PR wie M3-Rest)
- **MDMA, Ecstasy, 2C-B, Ketamin** mit eigenen Zutaten (Glimmeröl, Nebelsalz, Prismapulver) und den vorhandenen Stationen; Herstellung abstrakt (Station + Zutaten).
- **Tablettenpresse** (850 $, Rang 3, braucht die Scheune) mit **Tabletten-Designer**: 12 Formen, 16 Farben, 5 Muster, Prägung aus 12 Vorlagen oder selbst auf 12×12 gezeichnet, Haupt- und Zweitinhalt, Zusatz mit Effekt, eigener Name. Bis zu 16 eigene Tabletten.
- **Marke:** verkaufte Stückzahl je Tablette hebt den Preis um bis zu 25 % (ab 200 Stück).
- Neue Kunden Kiki (Ecstasy) und Jonte (2C-B, Ketamin); Gruppen kaufen ebenfalls.
- Geprüft: `test_pills.gd` (5), Tour `--pill-shots` (8 Bilder). **Nicht getestet:** Windows/echte Grafikkarte, Zeichnen von Hand mit der Maus, Spielgefühl in Echtzeit.

## Große Stadt, Wetter, Läden, Autohaus, Nahkampf
- **Stadt:** 16 Straßen mit Häusern, Villen, Industrie, Hafen, Brücke zur Insel, Parks, Wald und Stränden (`data/city.json`, `CityPlan`). Handy-Karte mit Zoom und Ziehen.
- **Tag/Nacht und Wetter:** Himmel mit Sonne, Mond, Sternen und Wolken; klar, bewölkt, Nebel, Regen, Gewitter in Blöcken von 3 Spielstunden. Regen macht Straßen rutschig, Nebel und Regen verkürzen die Sicht der Wachleute, bei schlechtem Wetter sind weniger Leute draußen. Vorhersage im Handy.
- **Tide Thrift (Klamotten):** 36 Teile in 8 Plätzen, freie Wahl von Haut, Haar und Bart, Vorschau als drehbare Figur. Stil hebt die Kaufchance auf der Straße, eine Maske und ein neues Outfit senken den Fahndungsdruck.
- **Three Moons (Pfandhaus):** verkaufen, 3 Tage verpfänden und auslösen, täglich wechselnde Gebrauchtware, Waffen.
- **Vesper Autos:** 6 Autos und 3 Trucks, kaufen oder leasen (Anzahlung, Tagesrate, Abholung nach zwei offenen Raten, Freikauf), eigener Kofferraum je Fahrzeug.
- **Nahkampf:** 8 Waffen mit eigenem Schaden, Reichweite und Tempo; Linksklick oder rechter Trigger. Opfer fliehen oder wehren sich, Freunde helfen, K. o. für 45 Spielminuten, Taschen durchsuchen. Angriffe erhöhen die Fahndung, die Gang ist danach 24 Stunden wütend. Wer selbst K. o. geht, wacht 3 Stunden später zu Hause auf und verliert bis zu 20 % Bargeld (höchstens 300 $).
- **Mehr Leben:** 24 Passanten, die in deiner Nähe bleiben, 11 fahrende Autos mit Abbiegen und Bremsen, Graffiti, Straßenmusiker mit Trinkgeld, Überfälle und Schlägereien nachts, Feuerwerk, 16 Fundsachen pro Tag.
- Geprüft: `test_city.gd`, `test_weather.gd`, `test_town_shops.gd`, E2E (Treffer, Gegenwehr, K. o., Aufwachen, Verkehr bleibt auf der Straße, Leasingwagen fahren), Touren `--city-shots` und `--town-shots`. **Nicht getestet:** Windows/echte Grafikkarte, Bildrate auf echter Hardware, Spielgefühl in Echtzeit, Ton.

## Waffenläden, Schwarzmarkt, Laptop, GULLBOX
- **Stapel:** höchstens 50 Stück pro Fach, in allen Taschen und Lagern.
- **Waffenschein und Holloway Arms:** Schein am Schalter im Polizeirevier (450 $, ab Rang 1, nicht bei Fahndung). Der Laden an der Beacon Avenue verkauft nur mit Schein: 4 Waffen, 3 Sorten Munition, Schießstand mit drei Scheiben im Laden.
- **Der Kiel (illegal):** Hinterzimmer an der Quay Road, 21 bis 4 Uhr, ab Rang 2, nur Bargeld. 4 Waffen ohne Papiere. Findet ein Warden sie, sind sie weg und der Schein auch.
- **Schießen:** Magazin, Nachladen (R), Zielen (rechte Maustaste), Streuung, Zeugen und Fahndung. Getroffene gehen wie im Nahkampf comichaft K. o.
- **Schwarzmarkt:** hinter dem Kai, 22 bis 4 Uhr, manche Nächte Razzia. Restposten, Großabnehmer für Produkte, Fälscher löscht die Fahndung.
- **Handy und Laptop:** Startbildschirm mit Apps. Neu: Produkte (Preis, Verkauf an/aus, Favorit, Effekte, Suchtfaktor) und GULLBOX. Der Laptop hat 15 Apps, zusätzlich Kontoauszug, Wetter und Tiefsee (Schwarzmarkt online).
- **GULLBOX:** Möbel, Regale, Verpackung und Zubehör bestellen; das Paket steht vor der Tür und wird mit dem Messer geöffnet. Möbel liegen danach im Lager des Bau-Modus.
- **Kontakte:** Reiter je Viertel, Beziehungsring in fünf Farben, Sucht, Ansprüche, Lieblingseffekte.
- **Körperkontrolle:** bei 1 bis 2 Sternen durchsucht der Warden Fach für Fach, ein Fach lässt sich verstecken.
- **Auspacken:** Beutel, Gläser und Pakete als kleines Geschicklichkeitsspiel.
- **Bau-Modus:** weiße Vorschau, Bodenraster, blauer Richtungspfeil, Einlagern mit X. Neue Möbel, darunter UV-Lampe mit Gestell (hilft den Beeten in der Scheune).
- **Skateboards:** sechs Bretter mit eigenem Tempo und Sprung, eines liegt gratis im Skatepark. **Wohnmobil** im Wald mit Fundsachen.
- Geprüft: `test_guns_market.gd` (16 Tests), E2E `_e2e_guns` (Revier, Laden, Treffer am Schießstand, Kiel, Markt, Wohnmobil betreten, alle 15 Apps, Paket, Bau-Lager, Kontrolle), Tour `--guns-shots`. **Nicht getestet:** Windows/echte Grafikkarte, Bildrate, Ton, Controller, Spielgefühl beim Zielen in Echtzeit.

## Letzter Testlauf
- `tools/run_tests.sh` (Waffenläden, Laptop): 166/166 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- `tools/run_tests.sh` (große Stadt): 150/150 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- `tools/run_tests.sh` (Tabletten): 137/137 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- `tools/run_tests.sh` (Polizei + Drehtisch): 132/132 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- `tools/run_tests.sh` (Figuren + Casino): 124/124 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- Vorher `tools/run_tests.sh` (M3-Rest): 118/118 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- Vorher `tools/run_tests.sh` (Scheunen-Welle inkl. Transporter/Verpackung/Bank): 110/110 Unit-/Smoke-/Bot-Tests, E2E OK, 10-s-Weltlauf OK.
- Vorher: 93/93 Unit-/Smoke-/Bot-Tests (Stand Straßenleben; Inhaltswelle 77/77), E2E OK (M1- und M2-Teil), Weltlauf OK.
- Visuelle Prüfung: Screenshot-Tour mit 15 Bildern (M1 + Lötplatz, Inventar mit Varianten, Handy-Karte, Rezeptbuch, Lieferant, Aufträge, Park) unter Xvfb/OpenGL gerendert.
- Bot-Kennzahlen (Seed 4711, 10 Tage): Endkasse 3837 $, Rang 3, 65 Deals, Tagesgewinn ab Tag 5 ca. 190–590 $.

## Bekannte Lücken / offen
- Controller und Audio auf echter Hardware nicht getestet (Container ohne Gamepad/Soundkarte).
- NPCs nutzen einen Wegpunkt-Graphen (Gehwege + Zebrastreifen), kein Navmesh; sie weichen dem Spieler nicht aktiv aus.
- Der Bot findet in 10 Tagen nur 2 Mischungen; die Hauptaufgabe „3 Mischungen entdecken“ braucht gezieltes Ausprobieren.
- Keine Musik (nur prozedurale Effekte). Grafik ist bewusst prozedurale Low-Poly-Platzhaltergeometrie.
- Rivalen-Ereignisse, Immobilienkauf (nur Miete): noch nicht begonnen (M3–M4). Polizei: Grundsystem steht (siehe Straßenleben).
- Autofahren ist bewusst einfach (keine Physik-Federung; andere Autos halten sich an die Straße, haben aber keine Ampeln).

## Nächster Schritt
M4: Rivalen-Crew, Endgame, Barrierefreiheit, Musik (siehe ROADMAP).
Offen aus M1: Windows-Build auf echter Hardware starten.

## Grafik-Ausbau (2026-12-23)
- 20 eigene Oberflächen (`tools/make_textures.py` → `assets/surf`), Zuordnung in `Surf`; Stadt-Shader in `CityMats`.
- Figuren neu (`CharMesh`, `Character`), Profilbilder als 3D-Köpfe (`PortraitFactory`, `HeadView`), eigene Hand (`Character.fist`).
- Autos, Möbel, Gegenstände mit runden Kanten (`GeoMesh`), Autos mit vereinfachten Fernversionen.
- `Graphics`: Niedrig/Mittel/Hoch/Ultra plus Automatik, die unter 42 Bildern pro Sekunde eine Stufe zurückgeht.
- Bilder: `-- --look-shots=DIR` (`AH_PART` wählt Ansichten, `AH_QUALITY` 0–3, `AH_STAT=1` zählt Dreiecke), `res://tools/model_shots.tscn -- --out=DIR`. Hauptmenü-Bild = Ansicht `m_menu` als `assets/menu/street.webp`.
- 167 Tests, E2E und Weltlauf ✅. ⚠️ Bildrate auf einem echten Windows-PC mit Grafikkarte nicht gemessen.

## Neue Waren, Weed-Laden, Shisha-Lounge, Immobilien (2026-12-23)
- **Waren:** Donut, Mundspülung, Chili, Tabasco, Energydrink, drei Limos, Kaffeebohnen, Mehl, Milch, Banane, Tomate, Mais, Bohnen, Haarspray, Paracetamol, Lean, Benzin, Batterie, Motoröl, Feuerzeug, Aktivkohlefilter, Schere, Spitzhacke, drei Pre-Rolls. Marken sind Parodien. Regeln und Zahlen: `Vitals`, `data/items.json`; Herstellung bleibt abstrakt.
- **Benutzen:** Linksklick mit dem Gegenstand in der Hand oder Knopf in der Tasche (`HandUse`): Leben, Tempo, Charme, Autotuning, Rausch mit Bildeffekt.
- **Green Tide** (Weed-Laden, 9 bis 24 Uhr) und **Blue Anchor** (Shisha-Lounge: hinsetzen, ziehen, Ringe blasen; Regeln `Shisha`), beide in `LoungeShops`.
- **Immobilien:** Lagergarage 12, Westside-Garage, Loft und Haus zum Mieten oder Kaufen (`RentalPlaces`), dazu Scheune und Werkhalle zum Kaufen. Übersicht in der Handy-App (`EstatePanel`).
- **Felsen** am Ufer, die mit der Spitzhacke aufbrechen (`Boulders`).
- Geprüft: `test_goods.gd` (14 Tests), insgesamt 181 Tests, E2E mit `_e2e_goods`, Weltlauf; Tour `--goods-shots`. ⚠️ Unter Last (Rendern nebenher) kann der Paket-Schritt im E2E zeitlich kippen. Nicht getestet: Windows/echte Grafikkarte, Ton, Controller.
- Bilder rendern: `VK_ICD_FILENAMES` muss auf eine vorhandene Datei zeigen, sonst fällt Godot still auf OpenGL zurück und die Bilder sehen falsch aus.

## Anbau, Möbel, Ausrüstung, Motel, Bungalow, Lagerhalle, Villa (2026-12-24)
- **Anbau** (`Grow`, `GrowPanel`, `HomeItems`): Growzelt und Hängegestell mit Erde (drei Sorten, halten unterschiedlich lange), Samen, Wasser, Dünger, PGR und Speed Grow. Lampen, Klimaanlage, Sprinkler und Erd-Automat wirken auf alle Pflanzen in der Nähe. Bleibt bewusst abstrakt.
- **Möbel** haben eine Ebene (`layer`: Boden, flach, Wand, Decke). Der Bau-Modus zielt an Wände, der Katalog hat Reiter. Regale zeigen ihren Inhalt, Schränke haben bis zu 36 Plätze.
- **Geräte in der Hand** (`Gadgets`): Taschenlampe (L), Müllsack, Müllgreifer, Gartengeräte, Bombe und RDX.
- **Orte:** Motel, Bungalow, Lagerhalle und Villa in `RentalPlaces`, Fotos in `assets/estate`.
- **Texte** dieser Welle stehen in `tools/i18n_goods.py`; danach `tools/i18n_source.py` ausführen.
- Geprüft: `test_grow.gd` (7 Tests), insgesamt 197 Tests, E2E mit `_e2e_home`, 138 Effekt-Looks, Weltlauf; Tour `--home-shots` (`AH_PART` a bis e). ⚠️ Nicht getestet: Windows/echte Grafikkarte, Ton, Controller.
