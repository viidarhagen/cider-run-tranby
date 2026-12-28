# Cider Run: Tranby

Et humoristisk sparkesykkelspill i nettleseren. Du leverer eplecider rundt Tranby i Lier og kaster råtne epler på naboer, kontrollører, vepser, Juicegjengen fra Drammen og gåsa Gunnar. N..stjerne, HjerteE.. og D..Sofie deler ut ekstra råtne epler.

Spillet fungerer på mobil (Chrome på Android, Safari på iOS) og på PC.

## Kjør lokalt

```powershell
powershell -ExecutionPolicy Bypass -File serve.ps1
```

Åpne så http://localhost:8080/.

## Filer

- `index.html` – hele spillet (HTML, CSS og JavaScript)
- `map.json` – kartdata for Tranby, laget fra OpenStreetMap
- `img/` – tegnede portretter av hjelperne (SVG)
- `osm/build.ps1` – lager `map.json` fra en Overpass-nedlasting (`osm/raw.json`)
- `serve.ps1` – enkel lokal webserver

## Kartdata

Kartdata © [OpenStreetMap-bidragsytere](https://www.openstreetmap.org/copyright), lisensiert under ODbL.

## Publisering

Spillet publiseres automatisk på GitHub Pages hver gang `main` oppdateres (`.github/workflows/pages.yml`).
Pull requester godkjennes automatisk ved hver endring (`.github/workflows/auto-approve.yml`).
