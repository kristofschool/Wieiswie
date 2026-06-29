# 🏆 WK Bracket — Live

**▶️ Live website:** https://raw.githack.com/kristofschool/Wieiswie/main/WorldCupBracket/index.html

Een interactieve, cirkelvormige weergave van het FIFA WK-knockoutschema (naar de
poster met de 32 landen rond de wereldbeker) die zijn informatie **live via
internet actualiseert**.

> De link hierboven serveert dit bestand via een CDN (githack) als echte
> webpagina, zodat de live data-ophaal werkt. Wil je liever een `github.io`-URL?
> Zet dan eenmalig **Settings → Pages → Source: GitHub Actions** aan; daarna
> kan een deploy-workflow automatisch publiceren.

![schema](preview.png)

## Wat het doet

- **Radiaal knockoutschema** (Ronde van 32 → Achtste → Kwart → Halve → Finale →
  Kampioen in het midden) met landenvlaggen, in de stijl van de originele poster.
- **Live updates via internet**: haalt wedstrijden, scores en uitslagen op bij de
  gratis [TheSportsDB](https://www.thesportsdb.com)-API (FIFA World Cup, league
  `4429`).
- **Winnaars schuiven automatisch door**: zodra een wedstrijd is afgelopen,
  verschijnt de winnaar in de volgende ronde en lichten de verbindingslijnen
  goudkleurig op.
- **Live-indicatoren**: lopende wedstrijden krijgen een rode stip; de kop toont
  hoeveel wedstrijden live zijn en wanneer er voor het laatst is bijgewerkt.
- **Automatisch verversen**: tik op **Live aan** om elke 60 seconden te
  verversen, of op **↻** om handmatig te verversen.
- **Detailpaneel**: tik op een land voor al zijn wedstrijden, of op de **beker**
  in het midden voor alle live/komende/recente wedstrijden.
- **Werkt altijd**: zonder internet valt de app netjes terug op het ingebouwde
  seed-schema.

## Gebruiken

Eén zelfstandig bestand — geen build, geen dependencies.

```bash
open WorldCupBracket/index.html        # macOS
# of dubbelklik index.html in een browser
```

> ℹ️ Voor live data moet de pagina vanuit een browser mét internettoegang
> draaien. Een lokaal `file://`-pad werkt, maar het hosten via **GitHub Pages**
> (zet het in de repo-settings aan, map `/WorldCupBracket`) geeft een nette URL
> die je op je telefoon kunt openen.

## Technisch

- Eén `index.html`: HTML + CSS + vanilla JavaScript, geen frameworks.
- Het schema is met SVG radiaal opgebouwd; rondes liggen op afnemende stralen.
- Live data wordt op landnaam gekoppeld aan het schema (met normalisatie voor
  varianten zoals *Ivory Coast / Côte d'Ivoire*, *USA / United States*).
- Vlaggen zijn Unicode-emoji op basis van een ISO-landcodetabel (geen externe
  afbeeldingen nodig).
- Databron en seizoen zijn boven in het script instelbaar
  (`LEAGUE_ID`, `SEASONS`).

## Aanpassen

- **Andere matchups in het seed-schema**: pas de lijst `SEED_R32` aan
  (opeenvolgende paren vormen één wedstrijd).
- **Ander toernooi/seizoen**: wijzig `LEAGUE_ID` en `SEASONS`.
- **Verversingsinterval**: zie `setInterval(...)` in `setAuto()`.
