# One Message: Nachweis App

Geprüfte Datei: index.html, SHA-256 b7bbcf28eff7187ccdc80af7a1ba77b9382fe6fbb79831eaf561d1d405e4f071

Zeit: 2026-12-16 01:14  
Ergebnis: 29 von 29 bestanden

| Nr | Aussage | Ergebnis |
|---|---|---|
| N1.1 | Die sichtbaren IDs gehen nie an den Server (nur abgeleitete 64-stellige Codes) | bestanden |
| N1.2 | Der Server speichert pro Nutzer nur einen 64-stelligen Code statt der ID | bestanden |
| N2.1 | Ein Fremder kann genau eine Text-Nachricht schicken | bestanden |
| N2.2 | Eine zweite Nachricht an einen ungeprüften Kontakt wird nicht verschickt | bestanden |
| N3.1 | Tauscht der Server beim ersten Kontakt einen Schlüssel aus, schlägt die Prüfung fehl (kein Grün) | bestanden |
| N3.2 | Ohne bestandene Prüfung bleibt das Schreiben gesperrt (nach der ersten Nachricht) | bestanden |
| N4.1 | Mit dem echten Code (QR beim Treffen) sind beide Seiten geprüft | bestanden |
| N4.2 | Nachrichten kommen beim Empfänger lesbar an | bestanden |
| N4.3 | Der Nachrichtentext geht nie im Klartext über das Netz (alle Anfragen mitgeschnitten) | bestanden |
| N4.4 | Alle Umschläge haben feste Größen; kurze und lange Nachricht sind gleich groß | bestanden |
| N4.5 | Umschläge nennen den Absender nicht (weder ID noch Server-Code von A im Umschlag) | bestanden |
| N4.6 | Auf dem Server liegt nichts im Klartext (Briefkasten-Tabelle durchsucht) | bestanden |
| N5.1 | Tauscht der Server später den Schlüssel eines geprüften Kontakts, benutzt die App weiter den alten | bestanden |
| N5.2 | Passt der Schlüssel nicht mehr zur Prüfung, sperrt die App das Schreiben (simuliert) | bestanden |
| N6.1 | Selbstlöschende Nachricht verschwindet nach der Zeit auf beiden Handys | bestanden |
| N6.2 | Einmal-Foto: Der Absender behält das Bild nicht | bestanden |
| N6.3 | Einmal-Foto: Nach dem Ansehen ist das Bild auch beim Empfänger gelöscht | bestanden |
| N7.1 | Nachrichten liegen auf dem Handy nicht im Klartext (Speicher und Datenbank durchsucht) | bestanden |
| N7.2 | Das Passwort liegt nirgends auf dem Handy | bestanden |
| N7.3 | Unverschlüsselt sind nur Felder für Sperrbildschirm und Aussehen, alles andere im Tresor | bestanden |
| N7.4 | Kein privater Schlüssel im Klartext auf dem Handy (kein JWK-Feld d) | bestanden |
| N7.5 | Passwort-Schlüssel mit Argon2id (64 MiB, 3 Durchgänge) | bestanden |
| N8.1 | Die App meldet sich mit Einmal-Codes an, jeder Code nur einmal | bestanden |
| N8.2 | Auf dem Server ist für alle Nutzer die Einmal-Code-Kette eingerichtet | bestanden |
| N9.1 | Die App hat während des ganzen Tests keine andere Adresse kontaktiert (kein Tracking, keine Werbung) | bestanden |
| N9.2 | Die Sicherheitsregel der Seite (CSP) blockiert Verbindungen zu fremden Adressen | bestanden |
| N10.1 | Mit falschem Passwort bleibt die App gesperrt | bestanden |
| N10.2 | Der Notfall-Code löscht alles auf dem Handy (Speicher und Nachrichten-Datenbank) | bestanden |
| N0.1 | Keine Programmfehler im Browser während des Tests | bestanden |

Hinweise (keine Prüfung):

- Kontakt-IDs stehen lesbar in der Nachrichten-Datenbank des Handys: ja (bekannte Grenze)
