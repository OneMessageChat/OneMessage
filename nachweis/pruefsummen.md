# One Message: Prüfsummen der veröffentlichten Versionen

Jede Version der App ist eine einzige Datei, `index.html`. Ihre SHA-256-Prüfsumme steht hier
und in der App unter **Einstellungen > Sicherheitsstatus > Fingerabdruck dieser App-Version**.
Stimmen beide überein, hast du genau die veröffentlichte und vom Entwickler unterschriebene Datei.

Selbst nachrechnen: `sha256sum index.html` (Linux), `shasum -a 256 index.html` (Mac),
`certutil -hashfile index.html SHA256` (Windows). Unterschrift prüfen: `python3 signatur_pruefen.py`.

| Version | Build | SHA-256 von index.html | Veröffentlicht |
|---|---|---|---|
| 1.25 | 85 | `aaa37b099ae9a271798a30660fdeda7e10d6ec7ac3d7af0580c13adb68fcbdd8` | 12/2026 |
| 1.24 | 84 | `1ac2b57c37c984cfa56abde9238a23bf09cfea1ef2a872802c2771a3a409a00d` | 12/2026 |
| 1.23 | 83 | `2171cb385a26e3f2afee126ace127dc7b3bae239d5af4336a80f9778281fa374` | 12/2026 |
| 1.22 | 82 | `d19f7b983951e788f1dae025539461b5228da2d16291ec30a5e25cb119b225e4` | 12/2026 |
| 1.21 | 81 | `6b923fd64befe3bb7e12eb3269a8dd3fbd196af164f8ab8e0e0680ff1e671785` | 12/2026 |
| 1.20 | 80 | `b24aa0473693a47a4a47bd5b2cdc10648cceff25e19b325b39be821010152154` | 12/2026 |
| 1.19 | 79 | `95ccbb3e6e1e8bc7b5a762b90ca7ad9215811e859692f62d2369d184c8385977` | 12/2026 |
| 1.18 | 78 | `26ac251794633b295a38a8b8fa8be5b8c67340b9af7e99811d9afe9c1d5d32e5` | 12/2026 |
| 1.17 | 77 | `e47203aff061c80a5e0dd400a2c8804b48746d1eeed9ee6381229f935c34fdcf` | 12/2026 |
| 1.15 | 75 | `b7bbcf28eff7187ccdc80af7a1ba77b9382fe6fbb79831eaf561d1d405e4f071` | 12/2026 |
| 1.14.2 | 73 | `07a13d300d7a329feba78cf9796fde35d4e2081a5e701cbb1adf56232a60e136` | 12/2026 |
| 1.14.1 | 72 | `ed176da33ccf06e3d5ff005510fce4d29c460bb8e6a2393e378a1cd96a516b6c` | 12/2026 |

Ältere Versionen vor 1.14.1 sind hier nicht aufgeführt.
