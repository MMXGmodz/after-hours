# Roadmap

Fortschritt wird nur als **geprüfte Anzahl x/y Abnahmekriterien pro Meilenstein** angegeben (siehe `STATUS.md`).

## M0 – Projektstart ✅
Godot 4.8 Projekt, Testszene (Block „Lantern Row“), First-Person-Bewegung, Interaktion, Eingaben (Tastatur + Controller zur Laufzeit), Debug-Overlay, Logger, Datenformate, Testrunner.

## M1 – 10–15-Minuten-Demo ✅ (Windows-Lauf auf echter Hardware offen)
Ein Block, ein Zimmer, ein Shop, eine Produktfamilie (Lumen), zwei Stationen (Mischkessel, Abfüllbank), drei Kunden, Lieferaufträge mit Zeitfenster.
Start → Einkauf → Herstellung (Minispiel, Qualität) → Verpackung (Phiole, Etikett) → Verkauf (Angebot/Gegenangebot/Übergabe) → Gewinn → Upgrade → Speichern → Neu laden.

## M2 – Tiefe des Kernloops (12/13, dritte Produktfamilie offen)
- NPC-Tagesabläufe mit Wegpunkten statt Luftlinie (Wegpunkt-Graph statt Navmesh).
- Handy: Karte mit Markern, Rezeptbuch, Shop-App (Bestellung mit Lieferung).
- Zweite und dritte Produktfamilie (z. B. „Pulse“-Chips mit Lötstation, „Haze“-Kerzen mit Gießform) mit eigenen Stationen und Wartezeiten.
- Mischen mit Additiven → entdeckbare Varianten mit Effekt-Tags; Kunden mit Effekt-Vorlieben.
- Lieferant mit Vorbestellung + Dead-Drop-Abholpunkt.
- Akquise: Empfehlungen ab Vertrauen, Reklamationen mit Teilrückerstattung. (Ruf pro Viertel → umgesetzt in M3.)
- Balancing-Tabellen + automatisierter Wirtschafts-Simulator (Bot spielt 10 Tage, Kennzahlen).

## M3 – Expansion & Automatisierung (9/9, siehe STATUS „Inhaltswelle“, „Scheunen-Welle“, „M3-Rest“)
- Immobilien mieten/kaufen (Garage, Lagerhalle, Ladenlokal), freies Platzieren von Geräten/Möbeln. ✅ (Bau-Modus, M3-Rest)
- Mitarbeiter: Produktion, Transport, Reinigung; Löhne, Schichten, Stationszuweisung, Ein-/Ausgabelager, Routen, Prioritäten, Fehleranzeigen. ✅ (Rollen Produktion/Transport/Reinigung, M3-Rest)
- Provisionshändler mit eigenem Bestand und Kundenzuordnung. ✅ (Dealer Nico/Sasha, Scheunen-Welle)
- Bankkonto, Tarnbetriebe (abstrakt), Buchhaltung mit Gewinnübersicht.
- Zweites Viertel mit Ruf pro Viertel, Skateboard, erstes Fahrzeug. ✅ (Saltwick, M3-Rest)

## M4 – Gegenspieler & Polish
- „Curfew Wardens“: Hitze-Stufen, Kontrollen, Verfolgungen, Konsequenzen (Beschlagnahme, Geldstrafe – kein Save-Verlust).
- Rivalen-Crew „Static Choir“: Gebietseinfluss, Ereignisse, Konflikte; stilisierter Nahkampf mit Rückzug/Alternativen. (Nahkampf ✅ in der Stadt-Welle)
- Endgame-Management, Aktivitäten (Arcade, Einrichtung, Kleidung ✅), Barrierefreiheit (Farbmodi, Untertitel, Halten/Umschalten), Performance (viele NPCs), Musik.

- Waffenschein, zwei Waffenläden, Schießen, Schwarzmarkt, Laptop, GULLBOX, Körperkontrolle. ✅ (Waffen-Welle)

## M5 – Koop & Release
Host + Gast, danach bis 4 Spieler; Host-Autorität über Geld/Inventar/Welt/Zeit; Reconnect; getrennte Inventare; Tests für Doppelkäufe und gleichzeitigen Stationszugriff. Saves unter Last, Release-Build, Abgleich mit der Feature-Matrix.

## M6 – Eigene Erweiterungen (einzeln aktivierbar, eine nach der anderen)
1. Dynamische Stadtökonomie mit Engpässen.
2. Rivalisierende Gruppen mit Beziehungen.
3. Eigene Betriebe.
4. Datenbasierter Mod-/Content-Editor.
