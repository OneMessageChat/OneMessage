# One Message: Prüfsummen der veröffentlichten Versionen

Jede Version der App ist eine einzige Datei, `index.html`. Ihre SHA-256-Prüfsumme steht hier
und in der App unter **Einstellungen > Sicherheitsstatus > Fingerabdruck dieser App-Version**.
Stimmen beide überein, hast du genau die veröffentlichte und vom Entwickler unterschriebene Datei.

Selbst nachrechnen: `sha256sum index.html` (Linux), `shasum -a 256 index.html` (Mac),
`certutil -hashfile index.html SHA256` (Windows). Unterschrift prüfen: `python3 signatur_pruefen.py`.

| Version | Build | SHA-256 von index.html | Veröffentlicht |
|---|---|---|---|
| 1.14.3 | 74 | `b8eed0180845ec4afaefb9a840d0e058698ddac0a4eb0e3a4299d83802f53535` | 12/2026 |
| 1.14.2 | 73 | `07a13d300d7a329feba78cf9796fde35d4e2081a5e701cbb1adf56232a60e136` | 12/2026 |
| 1.14.1 | 72 | `ed176da33ccf06e3d5ff005510fce4d29c460bb8e6a2393e378a1cd96a516b6c` | 12/2026 |

Ältere Versionen vor 1.14.1 sind hier nicht aufgeführt.
