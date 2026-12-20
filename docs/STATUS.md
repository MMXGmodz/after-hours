# Status

Stand: 2026-12-20 · Engine: Godot 4.8 stable · Build: `0.1.0-m1`

## M0 – Projektstart: 6/6 geprüft
| # | Abnahmekriterium | Nachweis | Ergebnis |
|---|---|---|---|
| 1 | Projekt startet, Hauptmenü + Welt laden | `-- --smoke-run=10` | ✅ |
| 2 | First-Person-Bewegung mit Kollision (aus dem Zimmer auf die Straße laufen) | E2E-Lauf | ✅ |
| 3 | Interaktion per Raycast + Prompt | E2E (NPC-Übergabe), Screenshots | ✅ |
| 4 | Eingaben Tastatur + Controller zur Laufzeit registriert | Code + E2E (Tastatur-Aktion) | ✅ (Controller nicht an Hardware getestet) |
| 5 | Debug-Overlay + Logger | F3, Screenshot-Tour | ✅ |
| 6 | Datenformate JSON + Testrunner | 29 Tests | ✅ |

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

## Letzter Testlauf
- `tools/run_tests.sh`: 29/29 Unit-/Smoke-Tests, E2E OK, Weltlauf OK.
- Visuelle Prüfung: Screenshot-Tour (Zimmer, Straße Tag/Nacht, Shop, Station, Minispiel, Handy, Pause) unter Xvfb/OpenGL gerendert.

## Bekannte Lücken / offen
- Controller und Audio auf echter Hardware nicht getestet (Container ohne Gamepad/Soundkarte).
- NPCs gehen in Luftlinie (kein Navmesh); Handy hat noch keine Karte – Ziel steht im HUD + Lichtsäule am Treffpunkt.
- Keine Musik (nur prozedurale Effekte). Grafik ist bewusst prozedurale Low-Poly-Platzhaltergeometrie.
- Bank, Mitarbeiter, Immobilienkauf, Polizei, Rivalen, Fahrzeuge: noch nicht begonnen (M2–M4).

## Nächster Schritt
M2 beginnen: NPC-Wegpunkte + Handy-Karte, dann zweite Produktfamilie mit Mischen/Varianten und Rezeptbuch.
