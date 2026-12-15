# One Message: Nachweis Update-Schutz

Geprüfte sw.js: SHA-256 258602c7b8e8c6db7b8bd145788d70f9f60fb53591e95fa35b3a4e48090adb4f (mit eingesetzten Test-Schlüsseln)

Ergebnis: 10 von 10 bestanden

| Nr | Aussage | Ergebnis |
|---|---|---|
| U1 | Richtig unterschriebene Version wird geladen | bestanden |
| U2 | Veränderte App mit alter Unterschrift: wird NICHT ausgeführt, Warnung erscheint | bestanden |
| U3 | Mit fremdem Schlüssel unterschrieben: wird NICHT ausgeführt | bestanden |
| U4 | Ganz ohne Unterschrift: wird NICHT ausgeführt | bestanden |
| U5 | Echtes Update (neuere Nummer, richtig unterschrieben) wird angeboten und übernommen | bestanden |
| U6 | Ältere, gültig unterschriebene Version wird abgelehnt (kein Zurückdrehen) | bestanden |
| U7 | Neues Handy, Server liefert App ohne Unterschrift: ab dem Schutz wird sie NICHT ausgeführt, Sperrseite | bestanden |
| U8 | Danach wieder richtig unterschrieben: App startet normal | bestanden |
| U9 | Gespeicherte Version gelöscht, veränderte App mit alter Unterschrift: NICHT ausgeführt, Sperrseite | bestanden |
| U10 | Wird sw.js ausgetauscht, warnt die geprüfte App sofort (bevor die veränderte App läuft) | bestanden |

Hinweise (keine Prüfung):

- Grenze: Wird auch sw.js ausgetauscht (Schlüssel entfernt), läuft eine veränderte App ab dem 2. Neuladen.
