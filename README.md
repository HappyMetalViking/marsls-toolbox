# Marsl's WarEra Tools

Lokale Toolbox fuer WarEra-Auswertungen. Die App laeuft als Node-Server und stellt eine Browser-Oberflaeche fuer verschiedene Analysen bereit, z. B. MU-Vergleich, Ressourcenboni, Volkszaehlung, Lohnrechner, Damage-Auswertungen, Feed-Tracker und weitere Tools.

## Voraussetzungen

- Node.js 20 oder neuer
- npm
- Ein eigener WarEra API-Key

Der API-Key wird in der Oberflaeche abgefragt und im Browser gespeichert. Er gehoert nicht ins GitHub-Repository.

## Installation

```powershell
npm install
```

Optional fuer CLI-Nutzung:

```powershell
Copy-Item .env.example .env
```

In `.env` kannst du fuer CLI-Skripte einen API-Key hinterlegen:

```env
WARERA_API_KEY=dein-key
WARERA_API_URL=https://api2.warera.io/trpc
```

## Toolbox starten

```powershell
npm run ui
```

Danach im Browser oeffnen:

```text
http://127.0.0.1:4173/
```

Alternativ unter Windows:

```powershell
.\start-warera-server.ps1
```

Der Port kann optional gesetzt werden:

```powershell
$env:PORT=4174
npm run ui
```

## CLI-Beispiele

Alle Laender laden:

```powershell
npm run warera -- call country.getAllCountries '{}'
```

User laden:

```powershell
npm run warera -- call user.getUserLite '{"userId":"USER_ID"}'
```

MU-Report:

```powershell
npm run warera -- mu-report MU_ID --members --member-limit 25
```

## Discord-Bots

Dieses Repository enthaelt zusaetzlich zwei optionale, getrennte Discord-Bots:

- `discord-feed-bot`: Feed-Pings fuer Laender und Eventtypen
- `discord-mu-hh-bot`: Leben-/Hunger-Uebersicht fuer MU-Mitglieder

Jeder Bot hat eine eigene README und eigene `.env.example` Datei. Tokens und echte Konfigurationen duerfen nicht committed werden.

## Was nicht ins Repo gehoert

Die `.gitignore` schliesst lokale Runtime-Daten und sensible Dateien aus:

- `.env`, `.env.*`, `config.json`
- `data/`, `outputs/`
- Logs, CSV/XLSX-Exports, ZIPs
- lokale Codex-Metadaten und temporaere App-Bundles

Vor dem ersten Push am besten pruefen:

```powershell
git status --short
git diff --cached --stat
```

## GitHub Upload

```powershell
git init
git add .
git commit -m "Initial WarEra toolbox"
git branch -M main
git remote add origin https://github.com/DEINNAME/DEIN-REPO.git
git push -u origin main
```

Wenn bereits ein Git-Repository existiert, nur die letzten drei Befehle ab `git remote add origin ...` nutzen.
