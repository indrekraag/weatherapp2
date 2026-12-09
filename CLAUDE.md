# Madise Ilmaradar

Personal PWA weather screen for our country house in Madise, western Estonia (58.81627°N, 23.74447°E). One self-contained HTML file served by GitHub Pages, installable to iPhone/Android home screens as a fullscreen web app.

- **Repo:** https://github.com/indrekraag/weatherapp2
- **Live (since 2026-12-07):** the owner's VPS, `https://ilm.indrekraag.ee/<secret>/` — the full address is in the untracked file `.phone-url` (gitignored; never write the secret path into a tracked file or a commit message). Files in `/var/www/ilm/phone/`, deployed with `sh server/deploy-phone.sh`.
- **Old address, still up during the switch:** https://indrekraag.github.io/weatherapp2/ (GitHub Pages, updated by `git push`). Phones installed from it keep using it until the icon is removed and re-added from the new address.
- **Local folder:** `/Users/indrekraag/wa2/`

This file is the project bible. **Read it in full at the start of every session before doing anything else.** It auto-loads in Claude Code when you work in this folder. Update it whenever something non-obvious changes.

---

## Session start procedure

1. Read this entire file
2. `git status` to check working tree
3. `git pull` to fetch latest from GitHub
4. Summarize **Current state** (bottom of file) back to me so I can confirm or correct
5. Ask what we're working on before changing anything

## Session end procedure

1. `git status` to review what changed
2. Update the **Recent changes** and **TODO** sections of this file if anything material happened
3. Stage, commit, push:
   ```
   git add -A
   git commit -m "<descriptive message>"
   git push
   ```
4. Confirm the push succeeded before closing

---

## What the app shows

All in Estonian. Since v3.0.0 (2026-09-30) the app is **five full-screen pages swiped sideways**, with a tab bar at the bottom (native scroll-snap pager, `main#pager` > `section.page`; the app opens on Nüüd, returns there after > 10 min in the background, `#hash` per page). No page scrolls vertically on 360/390/430-wide phones; short phones (iPhone SE) fall back to scrolling inside a page.

1. **Nüüd** (`#p-nuud`) — clock + date, freshness chip ('uuendatud 3 min', amber when old), the warning state (calm day: small '✓ hoiatusi pole' chip; active: full-width bar with time window, '+N', official yellow/orange/red; unknown: '? Hoiatused teadmata'); the hero temperature + condition + today's hi/lo; the **verdict line** ('Kuiv kuni pühapäeva ööni · tuul nõrk · öösel +10°'); 3 main tiles (Tuul + direction + gusts, Sadu next 2 h, Öösel/Öökülm) and a compact row (rõhk + trend, niiskus, nähtavus, UV); the three stations (Kurevere with road state, Lääne-Nigula, Haapsalu, each with age tags); the **next 12 h** grid (temp bars + 'tundub' line, rain %, wind per hour; tap an hour).
2. **Radar** (`#p-radar`) — Leaflet map filling the page (satellite / MAP), sun and moon arcs + wind arrow overlay, legend, presets 10 km / 80 km / EE inside the map. **One-finger drag is off until 'Liiguta'** (so page swipes never pan the map); 'Valmis', leaving the page or 60 s idle snaps it back to Madise. Plays only while this page is shown. Play/scrubber/status + Satelliit ↗ / Pilvisus ↗ at the bottom.
3. **24 h** (`#p-24h`) — readout panel for the tapped hour ('Praegu' by default), temperature bars + 'tundub kui' line, rain row (% / mm toggle; always shows its bars), wind with gust whiskers and arrows, one shared hour axis, a midnight divider with 'homme'.
4. **Nädal** (`#p-nadal`) — the 7 days as rows (weekday + date, icon, rain mm and %, a min–max range bar on a weekly scale, wind); tap a row → the **day sheet** (bottom sheet, swipe between days; Android Back closes it). Päike and Kuu below.
5. **Hind** (`#p-hind`) — electricity price chart (3 past hours + everything ahead, 'Odavaim 3 h' line, the cheap night (☾) and day (☀) blocks outlined and tagged, today/tomorrow min–max, midnight divider, value tags, negatives below zero); Õietolm + Virmalised as one line each while quiet, expanding when something happens; **Andmed**: per-source ages, '↻ Uuenda kõik', two-tap '⟲ Tühjenda vahemälu' (refuses offline), build stamp.

**Rain rule (owner, 2026-09-30):** "real rain" = an hour with ≥ 0.3 mm/h or ≥ 50 % probability. One shared outlook (`rainOutlook`/`isRealRainSlot`) feeds the verdict line, the 'Sadu:' countdown and the 24 h header, so they can't disagree. `RAIN_MIN_MM = 0.5` still governs icons and the 7-day amounts.
**Colours:** figures are neutral, blue ≤ 0°, warm ≥ 25° (`tempTone`); temperature BARS keep the TEMP_STOPS ramp (blue → green → amber → red); amber is not used for good news. **No bigger fonts** than before the redesign (owner's rule — check before any change).

## Data sources

All endpoints listed below are confirmed CORS-open from `indrekraag.github.io` **unless noted otherwise**.

- **Open-Meteo** `api.open-meteo.com/v1/forecast?…&models=ecmwf_ifs` — ECMWF IFS model output (~9 km grid). Current + hourly + daily + 7-day forecast.
- **Open-Meteo Air Quality** `air-quality-api.open-meteo.com/v1/air-quality` — pollen
- **NOAA SWPC** (aurora / space weather):
  - `services.swpc.noaa.gov/products/noaa-planetary-k-index-forecast.json` — 3-day Kp forecast (`{time_tag, kp, observed, noaa_scale}` array; `observed` is `"observed"` or `"predicted"`)
  - `services.swpc.noaa.gov/json/ovation_aurora_latest.json` — Ovation aurora visibility model (lat/lng grid of probabilities)
  - `services.swpc.noaa.gov/products/summary/solar-wind-mag-field.json` — solar wind IMF summary (`[{bt, bz_gsm, time_tag}]`; Bz is what we read). The old `products/solar-wind/mag-1-day.json` returns 404 (found 2026-09-29; the card had shown a placeholder '−1.2' as live).
  - NOTE: NOAA changed the planetary-k-index JSON shape from array-of-arrays to array-of-objects (see `renderAurora` / `renderKpForecast`).
- **Estonian Transport Administration (tarktee.transpordiamet.ee) — ArcGIS REST**:
  - `tarktee.transpordiamet.ee/tarktee/rest/services/`**`tram/`**`road_weather_stations/MapServer/0/query?where=site_name='Kurevere'&outFields=*&f=json` — Kurevere road weather station (air_temp, road_temp, road_status, road_status_aggregate, grip_factor, precipitation_type/intensity, wind_speed/dir, air_humidity, visibility, measurement_time)
  - **NB 1 — the `tram/` folder is mandatory.** The identically-named service at the *root* (`/rest/services/road_weather_stations/…`) is a **frozen 2026-06-04 snapshot that still answers HTTP 200**. On the day tarktee moved host it also stopped updating every root-level ArcGIS service — all 116 weather stations, the road cameras, the traffic detectors, all stuck at `2026-06-04T18:00Z`. The live layers live under `tram/`, which is what tarktee.ee's own map calls. Found 2026-09-18 after the chip had shown a 105-day-old temperature for months. CORS is open on the tram path too (verified in-browser, not just curl).
  - **NB 2 — always check `measurement_time`.** A 200 is not evidence of live data here, and neither is the fact that *we* just fetched. `renderKurevere()` dims the chip and appends an age tag past 6 h (`STATION_STALE_AFTER_MIN`). This is the **only** guard in this build — unlike wa1 there is no bridge to catch it server-side.
  - **NB 3:** tarktee migrated `mnt.ee → transpordiamet.ee` (~2026-06-04). The old host 301-redirects, but its redirect response carries **no CORS headers**, so an in-browser cross-origin fetch to the old URL breaks. Always use the new canonical host directly.
  - Other DATEX endpoints under `/api/v1/datex/…` require auth (cookie-based) and have **no CORS** — only the ArcGIS REST endpoints are open.
- **EMHI (Estonian Weather Service)** `ilmateenistus.ee/ilma_andmed/xml/observations.php` — **CORS-closed, Cloudflare-bot-protected**. Bridged: since 2026-12-07 by a cron job on the VPS (every 10 min, scripts in the wa1 repo, `~/wa1/server/README.md`) writing `/var/www/ilm/data/emhi.json` + `nps.json`, served to the page as `data/…` next to it; on github.io still by the GitHub Actions bridge (see Architecture below). Has 152 stations including Lääne-Nigula (WMO 26124), Haapsalu (26123), and many more.
- **MeteoAlarm** `feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-estonia` — Pan-European warning aggregator, CAP/ATOM format. **CORS-closed** — same GH Actions bridge. (Tip: Accept header must be `*/*` — strict `application/atom+xml` returns 406.)
- **Elering** `dashboard.elering.ee/api/nps/price?start=…&end=…` — Nord Pool day-ahead electricity spot price, EE bidding zone (`data.ee[]`, €/MWh **ex-VAT**, now 15-min resolution). Free, no key. **CORS-closed** → same GH Actions bridge (`scripts/fetch_nps.py` → `data/nps.json`). The PWA converts to snt/kWh incl VAT client-side. (elektrikell.ee resells the same data via its own private `gridio.energy` backend — not usable directly.)
- **Local astronomy** — sun rise/set + altitude/azimuth via Meeus simplified algorithm; moon ecliptic position via leading-term Brown lunar theory; moonrise/set by iterating 10-min altitude crossings.

If you ever want raw EMHI station readings without going through our bridge, you can run `python3 scripts/fetch_emhi.py` locally — it writes `data/emhi.json` (gitignored).

## Architecture

```
~/wa2/
├── index.html                          # single-file PWA (CSS + JS inline)
├── manifest.json                       # PWA install metadata
├── sw.js                               # service worker: network-first, page only (since 2026-09-30)
├── icons/
│   ├── generate_icons.py               # PIL script — regenerates all icon sizes
│   └── *.png                           # 180 / 192 / 512 + 512-maskable + 16/32 favicons
├── scripts/
│   └── fetch_emhi.py                   # CORS bridge: fetches EMHI + MeteoAlarm,
│                                       # writes data/emhi.json with stations + warnings
├── server/
│   └── deploy-phone.sh                 # copies the app to the VPS (see Deployment)
├── screenshots.py                      # Playwright multi-viewport screenshotter
├── .github/workflows/emhi.yml          # cron */15 + workflow_dispatch + push trigger;
│                                       # runs fetch_emhi.py; force-pushes emhi.json to
│                                       # 'data' orphan branch (single rolling commit)
├── .gitignore                          # excludes .venv, shots/, data/, backup files
└── CLAUDE.md                           # this file
```

**Data flow:**

1. Service worker (registered on https only): **network-first for the page itself**, cached copy only when offline; never touches API/data/tiles (those are cached in localStorage instead). Until 2026-09-30 no worker was registered at all — the May redesign had dropped the registration.
2. On page load, `hydrateFromCache()` reads each `wx.*` key from localStorage and renders immediately — app shows last-known data even offline.
3. Then `fetch*` functions run in parallel:
   - `fetchWeatherAndForecast()` → Open-Meteo
   - `fetchPollen()` → Open-Meteo air quality
   - `fetchKpForecast()` / `fetchOvation()` / `fetchSolarWind()` → NOAA SWPC
   - `fetchKurevere()` → tarktee ArcGIS REST (road weather station)
   - `fetchLaaneNigula()` → `fetchBundle()` picks the source by host: on `*.indrekraag.ee` (the VPS, `ON_OWN_SERVER`) **only** `data/emhi.json` next to the page, never GitHub; on `*.github.io` (`ON_GH_PAGES`) only `raw.githubusercontent.com/indrekraag/weatherapp2/data/emhi.json`; anywhere else (local dev) `data/emhi.json` if < 90 min old, else the raw URL. `fetchNps()` the same with `nps.json`. Single fetch populates **three** UI areas via the same payload: Lääne-Nigula station, Haapsalu station, and the meteo warning row.
4. Every successful response is saved via `saveCache(key, data)` with a 6 h TTL.
5. setInterval re-fetches each source on its own cadence (see Conventions).

**Why the EMHI/MeteoAlarm bridge:** Both endpoints are CORS-closed and Cloudflare-bot-protected, so free public CORS proxies (corsproxy.io, allorigins.win) get blocked. Instead, the GH Actions workflow runs every 15 min in GitHub's data centers, fetches the XML, parses it into compact JSON, and **force-pushes a single rolling commit** to a `data` orphan branch in this same repo. The PWA reads from `raw.githubusercontent.com/indrekraag/weatherapp2/data/emhi.json` — raw.githubusercontent.com sends `Access-Control-Allow-Origin: *`, so it works from any browser origin. Main branch stays clean (no data commits).

## Conventions

- **Language:** Estonian throughout
- **Location label:** "Madise" (was "Keravere" before the 2026-05-18 rebrand)
- **Coordinates:** 58.81627, 23.74447 — hardcoded in `CONFIG.lat`, `CONFIG.lng` (index.html)
- **Style:** vanilla JS, XMLHttpRequest (not fetch), no dependencies, no framework
- **Refresh cadence (intervals):**
  - Open-Meteo weather: 5 min
  - Open-Meteo pollen: 1 h
  - NOAA Kp forecast: 30 min
  - NOAA Ovation + solar wind: 5 min
  - Tarktee Kurevere: 5 min
  - EMHI Lääne-Nigula + Haapsalu + warnings (one fetch): 5 min (CDN cache TTL ~5 min)
  - Sun times: 30 min (recompute)
  - Moon phase + rise/set: 1 h
  - Sun countdown DOM tick: 1 s
  - Full page reload: 60 min, only after a successful HEAD check (never offline — an offline reload used to land on the browser's error page)
- **Data age:** the hero bar's second line reads `ilm HH:MM` (amber with `X t vana` past 45 min; hero dimmed past 2 h); EMHI chips carry an age tag past 90 min and dim past 6 h; Kurevere likewise; an undated reading counts as old
- **Storage keys** are prefixed `wa2.` (STORE_PREFIX, one-time migration from `wx.*`): wa1 and wa2 share the indrekraag.github.io origin — and on the VPS the ilm.indrekraag.ee origin — and used to overwrite each other's caches; ⟲ now clears only wa2's own keys, caches (`wa2-shell-*`) and worker (scope = its own folder). The `wx.*` → `wa2.*` migration runs **only on github.io**: on the VPS any bare `wx.*` key is the kiosk's. (wa1's own ⟲ still deletes every cache and worker on the origin, wa2's included — harmless, wa2 re-registers on the next load; only matters in a browser that opened both.)
- **Pair-card alignment:** Päike and Kuu share `.card-hero` class so their first data row (Tõus) lines up across both cards
- **Pair-card alignment:** Õietolm and Virmalised share the icon-as-left-rail row layout for consistency
- **No sideways scrolling inside a page** (it would fight the pager): the 7-day is a vertical list, charts read a value on TAP (no drag), the map is locked until 'Liiguta', the radar scrubber has touch-action:none.

## Local development

```bash
cd ~/wa2
python3 -m http.server 8123          # serves on localhost:8123
```

- **Mac Chrome:** `http://localhost:8123` → DevTools → Application tab for SW/manifest/cache debugging
- **iPhone over hotspot:** when the Mac is on iPhone Personal Hotspot, the phone reaches the Mac at `http://172.20.10.8:8123` (check current LAN IP with `ipconfig getifaddr en0`)
- **Safari Responsive Design Mode:** Develop menu → Enter Responsive Design Mode (⌃⌥⌘R). iPhone 15 Pro Max viewport is **430 × 932**. Note: safe-area-insets aren't simulated, so the phone view in standalone mode looks slightly different.

### Multi-size screenshot pipeline (Playwright)

```bash
source .venv/bin/activate                    # one-time, then reuse the venv
python3 screenshots.py                       # all device sizes
python3 screenshots.py android-small pixel7  # subset
```

Devices defined in `screenshots.py`:

| Name | Size | Notes |
|---|---|---|
| `android-small` | 360 × 800 | Small Android floor |
| `pixel7` | 393 × 851 | Pixel 7 / iPhone 14 |
| `iphone14-plus` | 430 × 932 | iPhone 15 Pro Max / S22 Ultra |
| `fold-folded` | 320 × 800 | Z Fold folded (rare; accept some truncation) |
| `fold-unfolded` | 717 × 921 | Galaxy Fold unfolded |
| `ipad-mini` | 768 × 1024 | iPad mini portrait |

Outputs to `shots/` (gitignored).

### Manually regenerate `data/emhi.json` locally

```bash
python3 scripts/fetch_emhi.py
```

Writes a fresh snapshot to `data/emhi.json` (gitignored on main). The PWA's `fetchLaaneNigula` tries this same-origin file first before falling back to the production raw URL — handy for offline iteration on the warning row UI.

### Regenerate icons

```bash
cd icons
python3 generate_icons.py
```

Writes all 7 PNGs (180, 192, 512, 512-maskable, 16, 32, apple-touch-icon=180). Edit the MADISE wordmark or colors inside the script.

## Deployment

**VPS (the live address, since 2026-12-07):**

```bash
sh server/deploy-phone.sh
```

Copies `index.html`, `sw.js`, `manifest.json` and the six icons the page and manifest load (`apple-touch-icon`, `favicon-16/32`, `icon-192`, `icon-512`, `icon-512-maskable`) to `root@77.42.127.225:/var/www/ilm/phone/`, root-owned, files 644 / dirs 755, then prints the build stamp, the HTTP status of the address in `.phone-url` and the version it serves. nginx (set up outside this repo) serves that folder at `<secret>/` and `/var/www/ilm/data/` at `<secret>/data/`, `Cache-Control: no-cache`, `Referrer-Policy: no-referrer`; everything outside the secret path is 404. If the page starts loading a new local file, add it to the script. The iPad kiosk (wa1) is on the same origin under its own secret path — see Conventions › Storage keys.

**GitHub Pages (old address, until it is switched off):** push to `main` → served automatically. Propagation usually <1 min.

```bash
git add -A
git commit -m "..."
git push
```

The GitHub Actions workflow (`.github/workflows/emhi.yml`) has these triggers:
- `schedule: */15 * * * *` — *nominally* every 15 min, but GitHub throttles
  it to roughly every 3–5 h in practice (measured 2026-09-26). Don't rely on it.
- `workflow_dispatch` — manually trigger from the Actions tab, **and what
  actually keeps the data fresh:** the Hetzner VPS calls it every 15 min
  (see Recent changes 2026-09-29)
- `push: paths: [scripts/fetch_emhi.py, .github/workflows/emhi.yml]` — auto-runs when script or workflow itself changes

It force-pushes to the `data` branch. The data branch is **never merged** back to main — it lives independently as a single rolling commit.

**Build stamp:** `APP_VERSION` + `APP_BUILT` at the top of the main script, shown small in the hero bar. **Bump both on every deploy of `index.html`** — patch for a fix, minor for a feature, major for a redesign; `APP_BUILT` = `DD.MM HH:MM` Tallinn time of the deploy. It is the only way to see on the phone which build it is running. Bump `SHELL_CACHE` in `sw.js` only when `sw.js` itself changes.

Since 2026-09-30 the worker is network-first, so a push shows up on the next open — no more remove-and-re-add. The "⟲" button (two taps: the first shows "Kinnita?") still clears wa2's localStorage, caches and worker in place.

**Undo points (git tags):** `pre-redesign` = v2.0.0 (audit fixes, the old single long page). Roll back the redesign with `git checkout pre-redesign -- index.html && git commit -m "Undo the redesign" && git push`. `pre-audit-fixes` = wa2 before the 2026-09-29/30 audit work. Roll back with `git checkout pre-audit-fixes -- index.html sw.js manifest.json && git commit -m "Undo audit fixes" && git push` (the network-first worker then serves the old page on the next open).

## What NOT to do

- Don't introduce a build step or framework — this stays single-file vanilla HTML/JS
- Don't commit `.venv/`, `shots/`, `data/`, `.DS_Store`, `__pycache__/`, or `index_backup_pre_pwa.html`
- Don't use modern-only JS APIs without checking iOS Safari support — the user's iPhone is the primary device
- Don't break the offline cache — if you refactor fetch logic, keep `saveCache` + `hydrateFromCache` working
- Don't write to a DOM ID that doesn't exist (`byId('x').textContent = …` throws on null and **halts subsequent JS**). When deleting an HTML row, search the JS for `byId('that-id')` and remove the writes too. Hot tip: there's a Python one-liner near the bottom of this file that lists all orphan references.
- Don't auto-push without updating "Recent changes" if anything material happened
- Don't add the `Accept: application/atom+xml` header when fetching MeteoAlarm — it returns 406. Use `Accept: */*`.

### Orphan-ID checker (paste into terminal when debugging "JS died")

```bash
python3 -c "
import re
html = open('index.html').read()
refs = set(re.findall(r\"byId\(['\\\"]([a-zA-Z0-9-]+)['\\\"]\)\", html))
ids = set(re.findall(r' id=\"([a-zA-Z0-9-]+)\"', html))
print('orphans:', sorted(refs - ids))"
```

---

## Current state

**2026-12-09:** v3.2.0 — the price chart marks a cheap night block and a cheap day block (ported from the kiosk's v1.7.0, plus a 15 % threshold). Committed, **not yet deployed or pushed**.

**2026-12-07:** v3.1.0 — also served from the VPS at a private address (see the top of this file). GitHub Pages still serves the same build for phones that have not re-installed yet.

**2026-09-30:** v3.0.0 — the five-page swipe redesign is live on top of the v2.0.0 audit fixes (see What the app shows and Recent changes). Everything below this paragraph describes the pre-redesign history.

**Status:** `index.html` is now a fully-external redesign (`redesign_90`, `6a67369`) replacing the prior in-repo Preset 11 build. The visual system, CSS architecture, and likely much of the JS has been rewritten by Indrek outside this repo (filename pattern `~/Downloads/madise-redesign{N}.html` or `~/Downloads/madise-redesign_{N}.html` — both numbering styles in use). As of 2026-05-31 the JS render layer **has** been read/edited (icon + rain-threshold work, see below) — confirmed the file is a fully functional app (~4150 lines, single main `<script>` block). Key render fns: `currentSkyText`, `weatherCodeToSVG`, `skyIconSVG`, `renderPrecipTypes`, `renderDaily`. `renderHourly` is an **empty stub** ("hourly-strip removed — now bar charts in forecast-card"), so the hourly weather-symbol surface is the 3-hourly **precip-type row** (`renderPrecipTypes`). **2026-05-31/06-01:** added a tappable **7-day → day-detail bottom sheet** (`openDaySheet`/`_buildDayPanel`/`_hourSliceForDay`/`_wireSparkTap`, `WX_LAST` global) — see Recent changes — plus precip-aware icons (`skyIconSVG` + `RAIN_MIN_MM`) and the Erik Flowers glyph set. HEAD `fb0fc0e`. The old CSS-class conventions (`.wx-cond-line`, `.wx-meta`, `.card-hero`, `--label-col`) are stale; the CSS layer is still un-audited. The prior in-repo build is preserved at `indexvana.html` on remote (created via the GitHub web UI as a backup before the swap to `redesign3`). Live: https://indrekraag.github.io/weatherapp2/

A local `python3 -m http.server 8123` runs persistently in `~/wa2/` for phone preview — when on regular WiFi the iPhone reaches the Mac at `http://192.168.1.209:8123` (Mac LAN IP), not the hotspot-only `172.20.10.8`.

## Recent changes (2026-12-09 — cheap night and day blocks on the price chart, v3.2.0)

Ported from the iPad kiosk (wa1 v1.7.0, `bf0f849`), fitted to this build's
own price chart (`renderNps`):

- **Night block** = the cheapest 3 consecutive whole hours wholly inside
  23:00–07:00 (may cross midnight); **day block** = the same inside
  07:00–23:00. All three hours still to come (not the hour under way),
  numeric, contiguous; the earlier on a tie; none if no such block is left
  (`cheapestPriceBlock`, `priceBlockKind`, `priceBlocks`).
- **15 % threshold** (`PRICE_BLOCK_MIN_SAVING = 0.15`): a block is marked only
  if its mean ≤ chart mean − 15 % × |chart mean|, the chart mean being every
  hour on the chart with a numeric price, past ones included
  (`priceChartMean`, `priceBlockWorthIt`). Flat days mark nothing.
- Each marked block: a **green outline** (`.price-cheap`) round its bars, a
  green **tag above them** with an inline-SVG crescent moon or sun and the
  hours (`☾ 02–05`, `☀ 13–16`; `priceBlockIcon`, `cheapBlockText` — the end
  hour from epoch time, so DST nights read right), and the **hour labels
  under it green and bold** (`.price-axis > span.cheap`; only labels already
  shown). A phone bar is narrower than the tag, so a tag often rises over the
  block's taller neighbours; a thin green **stem** (`.price-stem`) then ties
  it to its outline.
- `PRICE_BLOCK_MODE = 'both' | 'any'` ('any': one block, the cheapest
  anywhere, no icon if it straddles 07 or 23).
- **The green band behind the cheapest 3 h is gone** (it would double-mark);
  the 'Odavaim 3 h: … · keskm. …' line over the chart stays as it was.
- **Tags no longer overlap:** the kiosk's `tagBar` placement with a `placed`
  list — block tags first, then the priciest hour ahead (coral; kept), then
  the hour now; each tries centred / reaching right / reaching left, inside
  the chart, and is dropped only if all three collide. Back-to-back blocks
  (04–07 + 07–10) are two boxes, their tags reaching outwards. Before, the
  now-tag was simply dropped whenever it touched the peak tag.
- Checked: ES5 parse of both scripts (acorn); 12 scripted unit checks of the
  block picking + threshold (no test harness in this repo); headless
  Chromium at 390 × 844 and 360 × 800 for four cases (both blocks,
  back-to-back, flat, one left): no tag overlaps, nothing outside the card,
  card and chart heights unchanged, no new console errors.

## Recent changes (2026-12-07 — served from the VPS, v3.1.0)

- The app now also lives at `https://ilm.indrekraag.ee/<secret>/` (address in
  `.phone-url`, gitignored), deployed by the new `server/deploy-phone.sh`.
  It reads `data/emhi.json` and `data/nps.json` next to the page — written
  every 10 min by the VPS cron (`~/wa1/server/README.md`) — and makes no
  request to github.io or raw.githubusercontent.com (`ON_OWN_SERVER` in
  `fetchBundle`). Kurevere is unchanged: fetched from tarktee in the browser.
- `migrateStorage` runs only on github.io, so on the shared VPS origin it can
  never move the kiosk's `wx.*` keys into wa2's.
- `manifest.json` and `sw.js` needed no change: `start_url`, `scope` and icon
  paths were already relative, and the worker registers `sw.js` relative to
  the page (scope = `<secret>/`).
- Verified in Chromium at 390 × 844 (Europe/Tallinn): five pages render,
  feeds 3 min old, 0 failed requests, 0 console errors, 0 GitHub requests,
  worker scope `…/<secret>/`, manifest + 6 icons 200, offline reload shows
  the app; a planted `wx.weather` key survives wa2's load.
- **To switch a phone:** remove the old Madise icon, open the new address in
  Safari (iPhone) / Chrome (Android), Share → Add to Home Screen (iPhone) or
  ⋮ → Add to Home screen / Install app (Android). Cached data does not carry
  over (new origin); it refills on the first open.
- **Before GitHub Pages / the `emhi.yml` workflow are switched off:** every
  phone must be re-installed from the new address — the old icon would show
  the browser's error page, and with the workflow off its EMHI/price data
  stops. A private repo also makes raw.githubusercontent.com return 404.

## Recent changes (2026-09-30e — no double-tap zoom, v3.0.3)

- **Double-tap zoom off** (owner's request): `touch-action: manipulation` on
  `*` (zero specificity, so the scrubber's `none` and Leaflet's own rules
  still win), and the map's `doubleClickZoom: false` whether locked or
  not. Pinch zoom on the map stays.
- The `.top-cap` fade is 8 px (`--top-fade`) and every page starts 2 px below
  it — in v3.0.2 the fade overlapped the top of the Nüüd header row, which
  still looked slightly blurred on the owner's phone.

## Recent changes (2026-09-30d — no iOS 26 blur over the header, v3.0.2)

v3.0.1's status-bar change did not show on the owner's phone: iOS keeps
the launch settings from when the icon was added, so **the icon has to be
removed and added again** for the bottom band to go (WebKit bug 301108:
with black-translucent, iOS 26 sizes the web view one status bar short).
The top blur is separate and independent of the status-bar style: iOS 26's
Liquid Glass "scroll edge effect", a progressive blur ~38–40 pt deep over
the top of an installed web app. WebKit skips it when a fixed box with a
flat background covers the top edge (≥ ~10 px tall, ≥ 90 % wide), so
`.top-cap` is exactly that: fixed, full width, `env(safe-area-inset-top)
+ 12px` tall, `#0a0a0c`, with a 10 px fade below. Pages (and `#p-nuud`)
start at `--sat + --top-cap + …`. **Keep `.top-cap` opaque and full-width.**
References: github.com/amir20/dozzle/pull/5222 (the blur and why the
status-bar style doesn't help), github.com/bosskantaponguttarawichien-boop/MindSpace/pull/21
(opaque status bar + re-adding the icon for the bottom edge).

## Recent changes (2026-09-30c — status bar "black", v3.0.1)

On the owner's iPhone (440 × 956 pt, iOS 26) the installed app had a
62-pt black band under the tab bar and a blurred first row. Cause: with
`apple-mobile-web-app-status-bar-style` = `black-translucent`, iOS laid the
app out as if the status bar took space (viewport 894 pt) but drew it from
the top of the screen, and blurred content under its status-bar edge
effect (reaching ~100 pt down). Now `black`: the app starts below a solid
black status bar, its height is the screen's, `env(safe-area-inset-top)` is
0. **Don't switch back to black-translucent.** If an installed icon keeps
the old behaviour, remove it from the home screen and add it again (iOS
may keep the launch settings from install time).
**Confirmed on the owner's iPhone (2026-09-30, v3.0.3):** after removing
and re-adding the icon the bottom band was gone and, with `.top-cap`, the
top blur too — both fixed.

## Recent changes (2026-09-30b — five-page swipe redesign, v3.0.0)

The owner asked for the phone app as full-screen pages swiped sideways
instead of one long vertical page, with options to review first. Three
working prototypes were built on live data and judged (A one question per
page, B three dense pages, C by task); the owner chose the judge's hybrid —
C's Nüüd, Nädal and Hind pages with A's Radar and 24 h pages — in the order
Nüüd · Radar · 24 h · Nädal · Hind (review page: claude.ai artifact
"Madise Swipe Layouts"). See **What the app shows** for the result. Built
on branch `redesign` in 25 commits (merged fast-forward), verified by two
independent passes (function/data and design/fit/gestures); ten findings
fixed. After trying it on the phone the owner had two changes: the
temperature bars had gone grey (a neutral colour for 0–25° from the colour
pass) — the colour ramp is back; and the 24 h rain row folded away on dry
days — it now always shows its bars.

Checked only in desktop Chrome with simulated touch; the swipe feel was
tried by the owner on the iPhone over the LAN preview. Undo tag:
`pre-redesign`.

## Recent changes (2026-09-30 — design review + audit fixes, v2.0.0)

An Impeccable critique + audit of this app (19/40, 8/20), with rendered
measurements at 360/390/430 px and forced states, every finding verified by
a second agent (111 findings, 0 refuted). Snapshot:
`.impeccable/critique/` (gitignored). The owner then chose the fixes below
(shipped now) and a **horizontal-paging redesign** (built next, see TODO).
Undo tag: `pre-audit-fixes`.

- **P0 — warnings were not fetched at app open**: for the first 5 min of
  every session the bar said "✓ Hoiatused puuduvad", even during a live
  warning. Now fetched at launch and cached. The bar sorts in-effect before
  upcoming, then by level; shows the time window and "+N"; uses official
  yellow/orange/red; says "Hoiatused teadmata · andmed HH:MM" when the bundle
  is old, missing or `warnings_ok: false`. The always-CORS-blocked direct
  hoiatus.php path is gone. The app's own storm banner is styled and its
  logic fixed (thunder / ≥4 mm/h / gusts ≥15 m/s each register; an hour
  underway is "praegu").
- **Wrong data fixed** (ports of the wa1 kiosk fixes): sun times were dated
  a day early 23 Sep–21 Mar (Päike countdown stuck at "−0t 00m", no sun on
  the map, night wording by day); current rain was a 15-min sum shown as
  mm/h (4× low); the rain countdown and hourly rain bars were an hour late
  (hourly values describe the PRECEDING hour); pressure always said
  "↗ stabiilne" (now a real 3 h tendency, "—" before 03:00); a sun icon at
  night; Öökülm after midnight showed the next night; "Nähtavus" always said
  "selge" (now from EMHI's observed visibility/fog when fresh, else the
  model); UV null showed "0"; "Täiskuu: Täna" for four days; the Kuu card
  and the map disagreed on moonset; Bz a permanent "−1.2" (dead NOAA URL);
  the day sheet's charts labelled the wrong hours.
- **No invented values:** every mock number in the markup is now "—";
  Open-Meteo payloads are validated before they replace the cache; a null
  station value shows "—" instead of keeping the old one under a fresh age.
- **Honest ages:** see Conventions → Data age. Kurevere shows road state
  (tarktee's words: kuiv / niiske / märg / jäine …).
- **Radar:** one layer per frame (no 429 storms), honest status, a legend
  generated from the real colour scheme, a keyless MAP base (CARTO served an
  "API KEY REQUIRED" watermark), Leaflet with SRI.
- **Price card:** negatives below zero, DST-safe current hour, non-numeric
  prices treated as missing, midnight divider, cheapest tag.
- **PWA:** network-first worker registered again, the real manifest.json
  (Android could not install from the data: manifest), `<title>` "Madise
  Ilmaradar", build stamp, two-tap ⟲, `wa2.` storage prefix.

Deliberately kept: `RAIN_MIN_MM = 0.5` for icons and the 7-day (owner,
2026-05-31).

## Recent changes (2026-09-29 — the bridge now runs on a real 15-min clock)

**The `*/15` cron was a fiction.** GitHub throttles scheduled workflows on
free accounts: the EMHI + electricity-price bridge actually ran every
~3–5 h (e.g. 25.09 05:37 → 10:32 → 15:32 → 19:32 UTC). Station readings
were routinely 3 h old, and tomorrow's electricity prices appeared in
`nps.json` at 14:53 / 18:18 / 18:32 on three days running although Elering
publishes ~14:00. Nothing on screen said so. Found by the wa1 design audit
(2026-09-26); applies equally here because both builds read this repo's
`data` branch.

**Fix — an external timer on the Hetzner VPS** (`root@77.42.127.225`, the
same box as Modcranebuilder):

- `/opt/wa-dispatch/dispatch.sh`, run by root's crontab `*/15 * * * *`,
  POSTs `workflow_dispatch` for **this repo's `emhi.yml`** and for
  wa1's `kurevere.yml` (indrekraag/weatherapp). GitHub runs dispatched
  workflows promptly. Verified 2026-09-29 08:28 UTC: both 204, both runs
  green within seconds.
- Auth: a **fine-grained GitHub token** (Actions: read and write, only
  `weatherapp` + `weatherapp2`) in `/opt/wa-dispatch/token` (chmod 600).
  The owner created it and wrote it to the VPS directly; it has never been
  in a repo or a chat. **When the token expires the timer silently
  stops** and the data falls back to GitHub's slow schedule — regenerate
  it and overwrite the file. Without the file the script is a no-op.
- Log: `/var/log/wa-dispatch.log`, one line per run
  (`kurevere=204 emhi+nps=204`), trimmed to 500 lines. A 401 there means
  the token expired or was revoked.
- The `schedule:` trigger stays as a fallback. Overlapping runs are safe:
  the workflow's `concurrency: group: emhi-fetch` queues them, and each run
  force-pushes one rolling commit to `data`.

To stop it: `ssh root@77.42.127.225 'crontab -l | grep -v wa-dispatch | crontab -'`.

**Same day — `warnings_ok` in `emhi.json`.** `fetch_warnings()` used to
turn any MeteoAlarm fetch/parse failure into `warnings: []` under a fresh
`fetched_at`, which is indistinguishable from "no warnings". It now returns
`None` on failure and the bundle carries `"warnings_ok": false` (with
`warnings: []`), `true` otherwise. Both apps honour it (this one since
2026-09-30): "Hoiatused teadmata" instead of a green all-clear.
Found by the Codex audit of wa1 (wa1 HANDOFF, 2026-09-29).

## Recent changes (2026-09-18b — forecast-icon audit, ported from wa1)

An audit of the iPad build's card logic against 194 days of actuals
(ERA5, Madise, Mar–Sep 2026) found three problems; all three existed here
too, and are now ported.

- **7-day icon now decides from the AMOUNT.** Open-Meteo's daily
  weathercode is the *maximum* hourly code, so one drizzle hour painted
  all 24. This build already softened that with
  `skyIconSVG(code, sum) + RAIN_MIN_MM` — which did most of the work:
  measured, the raw code gives 38 false alarms in 194 days and the
  `RAIN_MIN_MM` rule gives 13. So the new `dailyPrecipIcon()` is **not**
  the 38→12 headline it was on wa1 (here it is 13→12). What it actually
  buys:
  - **a real fallback.** `skyIconSVG` always dropped to `WX_SVG.cloudy`,
    drawing overcast on **11 days that were genuinely clear**.
    `dominantSkyCode()` uses the mode of the day's daylight cloud codes.
  - **winter safety.** Thunder and **freezing rain are never suppressed**
    at any amount, and snow gets a lower bar (0.3 mm water ≈ 3 mm snow).
    The Mar–Sep sample has no freezing-rain days, so this gap was
    invisible in the numbers — it is a winter problem, and it also
    applied to the hourly row.
  - `skyIconSVG()` is **unchanged in meaning** and still used by the
    hourly row, the hero and the day sheet, where the amount is per-hour
    and the daily rule would be wrong. Its one fix: it no longer hides
    freezing rain below `RAIN_MIN_MM`.
  - `&daily=` now also requests `precipitation_hours` (feeds the rule) and
    `precipitation_probability_max` (not rendered — see TODO).
- **Probability colour ramp rebuilt — this one matters more here than on
  the iPad.** `rainBarColor` borrowed the mm stops via
  `[0,1,3,12,30,55,100]`: a **10%** chance was painted the same violet as
  **2 mm/h of real rain**, **30%** came out heavy-5mm purple, **50%** read
  as very-heavy-10mm. wa1 forces mm/h and hides the legend, but **this
  build defaults to `tõenäosus` and shows the legend**, so that was the
  default rain view. Replaced with `RAIN_STOPS_PROB` (0/20/40/60/80/100),
  topping out at purple-red rather than the 20 mm/h extreme red.
  `RAIN_LEGEND_PROB` is now **generated from that array**, so it cannot
  drift again — the hand-written one had, by two to three tiers.
- **Öökülm reads the night ahead.** Was `daily.temperature_2m_min[0]` —
  today's min, already past after ~09:00. Read at 14:00 across 193 days:
  off by ≥2 °C on **33%** of days, frost colour band **wrong on 11%**, and
  erring optimistic — 17 April showed **+4.8 °C green "safe" for a night
  that reached +0.1 °C**. New `tonightMinTemp(hourly)` takes the minimum
  over **now → 09:00 tomorrow**, returning null (→ daily fallback) rather
  than inventing a number.

**Still open from that audit** (found, measured, not fixed — they apply to
both builds): the UV tile can render a fabricated `0` because
`models=ecmwf_ifs` returns null UV and `round1(null)` is `0`; the
`Nähtavus` sub-label is hardcoded `selge`; the hero icon always uses the
daytime variant because `is_day` is not in the `current=` request; the
heavy-rain alert needs `code ∈ {65,67,82}` **and** `> 3 mm/h`, which
essentially never co-occur; the pressure-trend default reads `↗ stabiilne`
(rising arrow, "stable" text). See wa1's `HANDOFF.md` for the full list
with evidence.

## Recent changes (2026-09-18 — Kurevere was showing a 105-day-old reading)

**The chip had been displaying `2026-06-04T18:00Z` since June.** Not an
outage: tarktee's root-level ArcGIS services stopped updating that day and
kept answering HTTP 200 with that one frozen reading. June's fix followed
the host move onto the same dead layer, so it fixed the hop and not the
data. Nothing in the app could tell the difference — a plausible
temperature that simply never changed.

- **Fix:** `fetchKurevere()` URL → the **`tram/`** folder
  (`/rest/services/tram/road_weather_stations/MapServer/0/query`), which is
  what tarktee.ee's own map calls. Verified in-browser from this build:
  live reading, 14 min old, CORS fine. See the Data sources note.
- **Guard:** `renderKurevere()` now reads `measurement_time` and calls the
  new `markStationStale('kv', ageMin)` past `STATION_STALE_AFTER_MIN` (6 h)
  — the chip dims, the temperature greys out and an amber age tag
  (`106 p vana`) is appended. This also catches a stale `wx.kurevere`
  localStorage rehydrate after the phone has been asleep or offline.
  `markStationStale` **appends its own `.station-age` element** rather than
  rewriting `.station-sub`, which would destroy the `#kv-wind` /
  `#kv-precip` spans `renderStation()` writes into.
- **New fields** available on the tram layer and worth showing on a phone
  in winter: `road_status` (DRY / MOIST / WET / ICE / SNOW),
  `road_status_aggregate`, `grip_factor`. Not rendered yet.
- **Sibling:** `wa1` (the iPad kiosk) got the same endpoint fix plus a
  server-side staleness gate in its GH Actions bridge — a frozen feed is
  published with `stale: true` and fails the run on purpose. wa2 has no
  bridge for Kurevere, so the client-side check above is the whole defence.
- **Lesson:** a 200 proves nothing, and a fresh fetch timestamp only proves
  that *we* ran. Only the upstream's own measurement timestamp is evidence
  of live data. Worth applying to any feed this app republishes or caches.

## Recent changes (2026-06-22 — electricity price card)

New **"Elektri hind"** card at the bottom of the dashboard (under the
radar) showing Nord Pool day-ahead spot price for the EE zone.

- **Bridge:** `scripts/fetch_nps.py` pulls Elering, averages the 15-min
  points into hourly UTC buckets, writes `data/nps.json`
  (`{vat_pct, prices:[{ts, eur_mwh}]}`, €/MWh ex-VAT). Folded into the
  EMHI workflow (`emhi.yml`) — renamed step ids `fetch`/`nps`, push gated
  on `fetch.wrote || nps.wrote`, and the push now **seeds from the
  existing data branch** and overlays only the freshly-written files so a
  soft-fail on one feed keeps the other's last-good (a plain force-push of
  a fresh orphan branch would have dropped it).
- **Card:** `fetchNps()` (local `data/nps.json` then the raw GitHub copy,
  like EMHI) → `renderNps()`. Custom gridded chart (NOT renderSpark): a
  left **Y-axis scale + horizontal gridlines** (`#price-grid`), flex
  **bars** (`#price-spark`) color-tiered by `priceBarColor`/`PRICE_STOPS`
  (green → orange@10 → red@18 → purple@50, snt/kWh incl VAT), an hour
  label under each bar (`#price-axis`), `Odavaim`/`Kalleim` of the
  upcoming hours, and a "Hetkel:" current price. Window is **rolling: 3 h
  past (dimmed) → all available upcoming hours** (today, +tomorrow once
  Nord Pool publishes ~15:00 EET); missing future hours stop the chart
  (no fabricated bars). `priceSnt()` = €/MWh ÷ 10 × (1+vat/100); VAT from
  the feed's `vat_pct` (24). Refetch 15 min; hydrated from `wx.nps` cache.
- Unit shown as **`s/kWh`**. Verified: Playwright render, 0 console errors.
- **Done since:** the card was mirrored to the iPad kiosk (`wa1`,
  commit `2aaacaa`), reading this same `nps.json`. The iPad version then
  gained **value tags on the peak + current-hour bars** (`wa1` `e0298e5`)
  — NOT yet on this mobile build.
- **TODO/next:** mirror the iPad's peak/current-hour **value tags** back to
  this mobile card (keep the two in sync); optional "cheapest upcoming
  window" finder; optional today/tomorrow toggle; price-card height tuning.
- Live & self-updating: `data/nps.json` confirmed published to the data
  branch by the cron (push-triggered run on `c191d48`).

## Recent changes (2026-06-22 — Kurevere fix + radar widget upgrade)

App-layer session. Backup of the pre-radar `index.html` saved locally as
`index_backup_pre_radar_20260622.html` (now gitignored via a new
`index_backup_*.html` pattern in `.gitignore`).

- **Kurevere fetch fixed.** `fetchKurevere()` URL → `tarktee.transpordiamet.ee`
  (was `mnt.ee`, which now 301-redirects without CORS headers on the redirect,
  breaking the in-browser fetch). See the updated tarktee note under Data
  sources. The sibling `wa1` (iPad kiosk) cron got the same domain fix.
- **7-day strip titles.** Today shows `TÄNA` (no date); the other six show the
  date only, `DD/MM` (weekday abbreviations dropped), centered
  (`renderDaily`, `.day-name { text-align:center }`).
- **Radar widget upgraded to match the iPad kiosk (wa1)**, fitted into the
  existing 260 px radar box. New self-contained module after the radar script
  (`RX` state + `initRadarExtras`):
  - **Esri World Imagery satellite** base layer + in-map **MAP / SAT** toggle
    (`rxBaseMap`, defaults to SAT — "same map style" as the iPad).
  - **Zoom presets** 2km / 10km / 80km / EE (`rxZoom`); **default view = EE**
    (zoom 7). `radarShowFrame` now caps `maxNativeZoom:7` so the tighter
    presets don't request non-existent RainViewer tiles.
  - **Precip colour legend** (top-right) + **auto-play** with a `userPaused`
    guard (mirrors wa1).
  - **SVG overlay** drawn inside the map div (`drawOverlay`): full-day **sun
    arc** (past solid amber / future dashed, glowing current-sun disc +
    altitude°, rise/set glyphs + times), **moon arc** (gray, same radius as
    the sun): draws the current — or, when the moon is down, the next
    upcoming — above-horizon pass, with rise/set glyphs + times from the
    real `findMoonRiseSet()` crossings (NOT the sampling-window edges, which
    sit at the same clock time 24 h apart and produced a bogus duplicate
    "rise == set" label), plus a glowing disc + altitude° while the moon is
    actually up. **wind arrow** pointing AT Madise from upwind + a drifting
    `wind-particle` stream + speed/gust label.
  - **Anti-overlap** (`placeText`): every value label is nudged radially
    outward until it clears already-placed labels (priority wind → sun →
    moon), so sun & moon values never stack when their bearings coincide.
  - Wired in: `renderWeather` → `updateWindOverlay(dir,wind,gust)`;
    `fetchSunTimes` → `updateSunOverlays()`. Reuses the existing
    `solarPosition` / `moonPosition` / `findMoonRiseSet` astronomy.
  - **Not ported:** the OWM "PILV" cloud button (needs an API key; hidden on
    the iPad too) and `syncRadarToForecast` (iPad-landscape-only; the phone
    box stays a fixed 260 px).
- **Wind-stripe fixes (post-port):** the drifting `wind-particle` stream was
  (1) invisible — `#wind-particle-overlay` was z-index 399, BELOW Leaflet's
  `.leaflet-map-pane` (z-index 400 via its transform), so tiles covered it
  (raised to 410 / arcs 420); (2) flowing 90° off — SVG `rotate(θ)` measures
  from EAST so a compass azimuth needs `rotate(θ−90)` (verified drift bearing
  matches wind to 0.0°); (3) sized for the iPad — only 1 of 24 fit the phone
  map, so the field is now scaled to the map diagonal (`--wind-travel` + even
  spread), denser (24) + brighter. Sun arc bumped to 0.276 / moon 0.256 so the
  rings don't overlap.
- **Moon arc** brightened (alpha 0.88, width 2.6, `6 4` dashes) so it reads
  clearly against satellite tiles — matched on the iPad build.
- Verified: both inline scripts `node --check` OK; orphan-ID check clean;
  Playwright render at 393×932 shows the satellite map + sun/moon/wind overlay
  with **0 console errors**; label min-spacing ≥ 39 px (no overlap); wind
  drift bearing 0.0° error across 6 directions.

## Recent changes (2026-06-08 — EMHI cron hardening, no more failure emails)

Ops-layer session, **no app/UI changes**. Hardened the EMHI GitHub Actions
bridge so a transient EMHI/Cloudflare outage stops emailing a
workflow-failure alert:

- `scripts/fetch_emhi.py` retries the fetch **3× with backoff (5 s, 15 s)** —
  each attempt must clear HTTP fetch + XML parse (catches Cloudflare HTML
  challenge pages) + a station-present check. If all attempts fail it writes
  **no file**, sets the Actions step output `wrote=false`, and **exits 0**
  (no email). Warnings are fetched **once**, only after EMHI succeeds, so
  retries don't hammer MeteoAlarm. New helpers: `fetch_snapshot_with_retries`,
  `set_action_output`; `build_snapshot` gained a `warnings=` param.
- `.github/workflows/emhi.yml` gates the push step on
  `steps.fetch.outputs.wrote == 'true'`, so a soft failure leaves the `data`
  branch's last-good `emhi.json` untouched (no stale commit). `cat` guarded.
- Node 20 deprecation cleared: `actions/checkout@v4 → v5`,
  `actions/setup-python@v5 → v6` (Node 24).
- Verified: live run writes valid JSON (both stations) + `wrote=true`/exit 0;
  simulated outage → 3 retries → `wrote=false`/no file/exit 0; `py_compile`
  + YAML valid.

**Sibling-repo note (the real culprit):** the cron actually emailing was
**not** this one — it was the **`weatherapp` repo (wa1, the iPad kiosk)**'s
`kurevere.yml` bridge, which had the identical single-shot weakness and got
the same hardening in the same session (see wa1's `HANDOFF.md`). Reminder of
the split: **wa1 bridges Kurevere server-side** because the kiosk iPad can't
reach tarktee directly (TLS profile); **wa2 fetches Kurevere directly in the
browser** (`index.html` `fetchKurevere()`, tarktee is CORS-open) and needs no
bridge. So there is intentionally no `fetch_kurevere.py` in this repo.

**Open follow-up (parked):** a transient MeteoAlarm outage makes
`fetch_warnings()` return `[]`, so an active CAP warning could briefly vanish
for one ~15-min cycle. Cheap mitigation = give `fetch_warnings()` the same
retry; fuller fix = preserve last-known warnings across an outage.

## Recent changes (2026-05-31 — 7-day tap → day-detail bottom sheet)

Tap any day in the **7 päeva** strip → a glass **bottom sheet** opens showing that day's 24 h; **swipe left/right** to move between days without closing (native scroll-snap carousel, one panel per day). Built entirely in JS (no body-HTML edits), appended to `<body>` on first open.

- Per-day panel: header (weekday + `D. kuu`, e.g. "Teisipäev · 3. juuni"; day 0 = "Täna", day 1 = "Homme"), summary row (hi/lo, total precip, max wind, sunrise·sunset via `calcSunTimes`), then three `renderSpark` sparklines (temp / precip mm·h⁻¹ / wind, the last with direction arrows) + a **3-hourly condition-icon row** using the precip-aware `skyIconSVG`.
- **No extra network** — every value is sliced from the already-fetched hourly arrays (`forecast_days=8`), matched to the day by `hourly.time[k].slice(0,10) === daily.time[di]`. The full payload is stashed in a new global `WX_LAST` (set at the top of `renderWeather`).
- New helpers: `openDaySheet(di)` / `closeDaySheet()` / `_buildDayPanel` / `_hourSliceForDay` / `_daySheetEnsure` / `_wireDaySheet`; arrays `ET_DAY_FULL`, `ET_MONTHS`. Day tiles got `data-di` + `cursor:pointer`; a single delegated click listener on `#daily-strip` (guarded by `strip.__sheetWired`) opens the sheet. Close via backdrop tap, ✕ button, Esc, or swipe-down on the grip.
- `renderSpark` reads `el.clientWidth`, so sparklines are drawn in a double-`requestAnimationFrame` **after** the sheet is visible (else width 0 → no bars). All `.daysheet*` CSS is appended before the last `</style>`.
- Verified (Playwright, real data): 7 panels, 24 bars per sparkline, 8 icons, correct ET date header, tiles tappable, **0 console errors**; `node --check` both inline scripts OK; orphan-ID check clean.

### Three follow-up fixes (same day, after live phone testing)

1. **Sadu row → rain-probability %, not mm/h** (`7fcfc42`). A light-rain day (e.g. Friday 0.6 mm spread over 24 h ≈ 0.05 mm/h) made every precip bar collapse to the 10 % floor with near-invisible 0.2-alpha colour, so the popup looked empty even though the day tile said "0.6 mm". Switched the sheet's Sadu sparkline to hourly `precipitation_probability` (matches the main Sadu card's default; mm/h fallback when prob absent). mm total stays in the summary line; label is now `Sadu — tõenäosus %`. `_hourSliceForDay` gained a `prob` array.
2. **Invisible sparklines fixed** (`313030b`). The bars rendered into a bare `.dsheet-spark` (only position/height/width), so the `<span>` bars had no flex sizing and collapsed to zero width — **all three** charts were blank, not just precip. Fix: add the existing `.metric-spark` class alongside `.dsheet-spark` (gives `display:flex` + `.metric-spark>span` bar styling); `.dsheet-spark` keeps the taller 54 px height. **Lesson: `renderSpark` only populates bar heights — the container must be `.metric-spark` (or carry its flex + `>span` rules) or nothing shows.**
3. **Tap a bar → that hour's value** (`fb0fc0e`). Mobile has no hover tooltip, so per-hour figures were unreachable. New `_wireSparkTap(cid, data, hours, fmt, readoutId)`: tapping a bar highlights it (`.metric-spark>span.sel`) and writes `HH:MM · value` into a `.dsheet-val` readout in that row's label (e.g. `14:00 · 23°`, `14:00 · 42%`, `14:00 · 6 m/s`). Precip readout follows the row's mode. The slice now also carries an `hour[]` of `HH:MM` labels. Verified live: single-select per row, re-tap updates, 0 console errors.

## Recent changes (2026-05-31 — precip-aware icons + Erik Flowers glyph swap)

First real in-repo edit to the redesign_90 JS. Two intertwined changes to the weather-symbol logic:

- **No rain glyph when there's effectively no rain.** Open-Meteo's WMO `weathercode` flags "drizzle/rain" even for a 0.1 mm trace, so the 7-day strip painted a raindrop on dry days. New unified picker `skyIconSVG(code, precipAmt, isDay)` with `var RAIN_MIN_MM = 0.5;` — a precip code (51 drizzle … 86 snow-showers) with `< 0.5 mm` returns the cloud glyph instead; thunderstorms (≥95) always show. Threshold chosen with Indrek. Wired into all three weather-symbol surfaces: **Hetkeilm hero**, the **3-hourly precip-type row** (`renderPrecipTypes` gained a `precipArr` param, fed `next24Mm`), and the **7-day strip**. Also: `currentSkyText`'s "Nõrk sadu" cutoff moved `0.1 → RAIN_MIN_MM` so phrase and icon agree, and the 7-day rain figure now reads `—` (dry) below 0.5 mm (was `< 0.1`).
- **Icon set → Erik Flowers "Weather Icons"** (SIL OFL 1.1, github.com/erikflowers/weather-icons). Replaced each `WX_SVG` condition glyph (keys preserved: `clearDay clearNight partlyCloudy cloudy fog drizzle rain snow thunder`) with the official single-path SVG, viewBox `0 0 30 30`, tinted inline (sun amber `#f5b942`, thunder violet, rest cool greys/blues). Embedded inline — no webfont, stays single-file & offline. The `sunrise` key was left as the old gradient art (not a condition icon).
- **Gotcha logged:** Erik Flowers' raw SVG `d=""` path data contains **literal newlines** — embedding verbatim into a single-quoted JS string breaks it (`SyntaxError: Invalid or unexpected token`). Collapse whitespace (`re.sub(r'\s+',' ',d)`) before embedding. Verified after: `node --check` on both inline scripts OK, 16/16 logic unit-tests pass, orphan-ID check clean, icons render (Playwright).

## Recent changes (2026-05-21 → 2026-05-24 — redesign_86 / _90 iteration cycle)

Two more drop-ins from `~/Downloads/` on top of the small in-repo touch-ups (`600baea`, `023b9fc`, `59e5b77` — three "Update index.html" web-UI edits between this session and the prior one):

- `54bfdcd` — `madise-redesign_86.html` drop-in (+4 −3 lines vs upstream once rebased; size 301 KB)
- `6a67369` — `madise-redesign_90.html` drop-in (+30 −7 lines vs `_86`; size 302 KB) — current HEAD

Naming note: Indrek's Downloads now uses `madise-redesign_{N}.html` (with underscore) — not the same numbering line as the earlier `madise-redesign{N}.html` (no underscore) commits like `004f02a` redesign86 / `5961a29` redesign87. Treat the underscored vs non-underscored series as independent counters.

Workflow nit: when deploying, `git pull --rebase` first inside `~/wa2/` — there have been several upstream `Update index.html` web-UI edits between drop-ins, and skipping the pull risks a divergent push. The local Python http.server stayed running across sessions; no need to restart it for each drop-in.

## Recent changes (2026-05-19 → 2026-05-20 — external redesign drop-in session)

This session was a long iteration loop where Indrek produced ~80+ redesign builds outside the repo (`madise-redesign{N}.html` and `madise-v1.0.html` in `~/Downloads/`) and I deployed each one to the local Python `http.server` on port 8123 for live phone review over hotspot (`http://172.20.10.8:8123`). Only a few of those builds were committed to git:

- `04ee68f` — first redesign drop (redesign5)
- `b230ca1` — redesign13
- `004f02a` — redesign86 (rebased over `2f8f831` `Update fetch_emhi.py` from the PC)
- `5961a29` — redesign87 (current `HEAD`)

In between, the rest of the iterations (redesign6 through redesign85, v1.0, etc.) were local-only via `cp ~/Downloads/madise-redesign{N}.html ~/wa2/index.html`. Indrek hard-refreshed the iPhone tab each time to bust the SW cache.

Merge note: while Indrek was iterating, the GitHub web UI was also used to rename old/new files (`8631c7d` "Rename madise-redesign3.html to index.html", `67acf9e` "Rename index.html to indexvana.html", `444baee` "Add files via upload"). One merge conflict was resolved in `264303e` by keeping our local redesign5 over the remote's redesign3. From `004f02a` onward I switched to `git pull --rebase` before every push to avoid further conflicts.

### What the redesign actually changed

I have **not** read through the new `index.html` line by line. From file sizes (54 KB → ~407 KB peak → ~215 KB v1.0 → ~135 KB current) the new build is materially larger than the prior in-repo build (97 KB), which suggests inline SVG / icon work + significant CSS rewriting. **Before doing any future edits to the page, re-read `index.html` from scratch — the older sections of this CLAUDE.md (architecture, conventions, what NOT to do) may still hold for the data/PWA/build layer, but the rendering / CSS layer should be treated as a clean slate until verified.**

### What's still trustworthy in this CLAUDE.md

These sections describe the data + ops layer, which the redesign did not touch:

- "Data sources" — Open-Meteo / NOAA SWPC / tarktee / EMHI endpoints are still the same
- "Architecture" — single-file PWA, sw.js, manifest.json, GitHub-Actions EMHI bridge → `data` orphan branch, same `raw.githubusercontent.com` read path
- "Local development" — `python3 -m http.server 8123` workflow, Playwright screenshot pipeline
- "Deployment" — push main → GitHub Pages
- "What NOT to do" — gitignore, fetch headers, orphan-ID checker tip

These should be re-verified against the new `index.html`:

- "Conventions" subsections referencing specific CSS classes (`--label-col`, `.card-hero`, `.wx-meta`, etc.) — likely stale
- The whole "Recent changes (2026-05-18 — visual design pass)" section below — describes pre-redesign CSS that's been replaced
- The 2026-05-19 icon-position fix (the `.wx-cond-line` margin-top hack) — no longer applies; that selector may not even exist in the new build

## Recent changes (2026-05-18 — PWA + multi-station + warnings session)

This was a long single-day session that built up the project from the bare-bones original to its current state. Listing in roughly the order things were added:

### Initial PWA migration
- **Rebrand:** Keravere → Madise (title, manifest, label, CONFIG.label, icon wordmark)
- **Title:** "Madise Ilmaradar" (was "Ilmaradar – Keravere")
- **Manifest:** `manifest.json` (name, theme color, standalone display, three icon sizes incl. maskable)
- **Service worker:** `sw.js` — stale-while-revalidate on app shell, network-only on weather APIs, fonts cached opportunistically
- **Offline caching:** every successful API response saved to `localStorage` with 6 h TTL; `hydrateFromCache()` renders cached data immediately on load
- **Refactor:** all fetch functions split into `render*` + `fetch*` pairs to support cache hydration without code duplication
- **Icons:** PNGs at 180/192/512 + 512 maskable + 16/32 favicons; design is "MADISE" wordmark in accent blue with pulse-dot prefix on dark navy. Generator: `icons/generate_icons.py`. Icon is **static** — iOS PWAs cannot redraw home-screen icons.
- **Meta tags:** `apple-touch-icon`, `apple-mobile-web-app-title=Madise`, `application-name=Madise`, `theme-color=#060d14`, `mobile-web-app-capable=yes`
- **Backup:** `index_backup_pre_pwa.html` (local-only rollback copy)

### Tooling
- Playwright installed in `.venv/`; `screenshots.py` captures full-page renders at 6 device widths
- `.gitignore` for `.DS_Store`, `.venv/`, `shots/`, `__pycache__/`, `index_backup_pre_pwa.html`, `data/`

### Layout iteration
- 2-col cards (Päike / Kuu / Õietolm / Virmalised) use icon-as-left-rail CSS grid: icon spans full row height, label + value stack to its right
- Label font in 2-col cards reduced to 12 px / 0.5 px letter-spacing + `white-space:nowrap` so "JÄRGMINE TÄISKUU" fits one line at 360 px+
- Tuul row tightened: "puhangud" → "puh", trailing redundant m/s removed, gap 5→4 px, label min-width 104→88 px, `flex-wrap` safety net
- Wind direction arrow bumped to 28 px and coloured `--cold`
- "Täiskuu" → "Järgmine täiskuu"
- "Muru" → "Hein"
- "UV indeks" → "UV"
- "Sademed algavad" → "Võimaliku saju alguseni"
- Loojanguni countdown: dropped seconds (was `7t 05m 14s`, now `7t 05m`)

### Topbar
- Soft refresh (↻) and hard refresh (⟲) buttons moved from topbar-main to topbar-sub (the "uuendatud" row), right-aligned
- Hard refresh: clears all `wx.*` from localStorage, evicts the SW cache, reloads

### Aurora card redesign
- Old "Kp praegu / Tõenäosus / Uuendus" replaced with **24h max Kp** (with G-scale tier), **Tõenäosus** (Ovation probability % at Madise), **Bz** (solar wind, colored by direction), **72h** (24-cell mini bar chart of next 3 days, colored by Kp / G-scale)
- New endpoints: `noaa-planetary-k-index-forecast.json`, `ovation_aurora_latest.json`, `solar-wind/mag-1-day.json`
- NOAA changed the planetary-k-index JSON shape from array-of-arrays to array-of-objects — fixed parser

### Kurevere subsection in Hetkeilm card
- Reverse-engineered the tarktee.mnt.ee ArcGIS REST endpoint to find Kurevere road weather station (~6 km from Madise)
- Renders inline sub-block in Hetkeilm card showing real ground-truth temp · precip · wind ↑ from the road station (vs Open-Meteo's model output)

### EMHI bridge (Lääne-Nigula + Haapsalu)
- Investigated CORS situation on EMHI XML — closed, Cloudflare-bot-protected
- Built GitHub Actions bridge: `scripts/fetch_emhi.py` runs every 15 min, fetches `ilma_andmed/xml/observations.php`, parses out targeted WMO stations (26124 Lääne-Nigula + 26123 Haapsalu), writes JSON, force-pushes to a `data` orphan branch
- PWA reads from `raw.githubusercontent.com` (CORS-open) with same-origin `data/emhi.json` fallback for local dev
- Three station sub-blocks now stacked in Hetkeilm card (Kurevere, Lääne-Nigula, Haapsalu), each with their own source label (`tarktee` / `EMHI`)
- UV index hero now sourced from EMHI Haapsalu when available (real station measurement overrides Open-Meteo's often-zero forecast)

### Päike + Kuu card redesign (shared `.card-hero`)
- Both cards now have an identical `.card-hero` block at the top → first data row (Tõus) aligns horizontally between them
- Päike hero: sun **disc** (pure CSS, no emoji rays) with warm glow during day, switches to 🌙 crescent moon with cool blue glow when sun below horizon
- Kuu hero: moon phase emoji + phase name + illumination %
- Päike data rows: Tõus / Loojang / Loojanguni (dropped Valgust, Eilsest)
- Kuu data rows: Tõus / Loojang / Järgmine täiskuu (dropped Järgmine noorkuu)
- Each rise/set row shows azimuth in degrees inline: `TÕUS 04:48 48°` (no compass label, just the number — fits on one line for both 2-digit and 3-digit azimuths)
- Added solar/lunar astronomy: Meeus simplified for sun, leading-term Brown for moon, full atan2 azimuth formula with cos(δ) factor (the simpler `tan(δ)` version is wrong for high latitudes — gave SE instead of NE for Estonian sunrise)
- Moonrise/moonset computed by 10-min iteration on altitude zero-crossings

### Meteo warning row
- MeteoAlarm Estonia ATOM/CAP feed parsed in `fetch_emhi.py` (filters to Lääne county)
- Slim row above Hetkeilm: muted "Hoiatusi pole" when empty, severity-coloured `⚡ Äike · homme 21:00–07:00` when active. Event names translated to Estonian.

### Forecast strip alignment
- Tunniti + 7 päeva strips now use `flex: 0 0 calc((100% - 24px) / 4)` on each tile → exactly 4 tiles fit per viewport regardless of width
- Slim 4 px scrollbars at the bottom of each strip
- Scroll-snap so tiles snap into place

### Bug fixes
- The `byId('day-change').textContent = …` line was still referencing a row we deleted earlier in the session — it threw on null and halted all subsequent JS, leaving the page showing only the client-side-computed sun/moon panels. Removed the orphan reference. Added the orphan-ID checker recipe above.

## Recent changes (2026-05-18 — visual design pass)

Long iterative session on the look and feel after the data build-out was stable. Highlights (see `progress.md` for the full list with file/line context):

### Liquid Glass aesthetic
- Card + button bezels: chamfered look via layered inset `box-shadow` (top-left highlight, bottom-right shadow, faint halo). Saved over many "Preset N" comment blocks in the CSS during iteration.
- Card surface lowered to `rgba(10,18,28,0.82)` (`--surface`) so the body's multi-layer background (radial cyan/teal blobs + vertical-stripe gradient sweep) shows through subtly. Blobs live in body's `background:` with `background-attachment: fixed` (the earlier `body::before` pseudo-element approach was invisible behind opaque card bgs).
- RADAR / SAT mini-buttons mirror the card material with their own chamfered bevel.

### Hetkeilm hero layout
- Big temp on the left; condition **icon stacked above** condition text on the right, both right-aligned, text uppercased (`LAUSPILVES`, `NÕRK SADU` etc.) at 14 px / 1 px letter-spacing so it matches the row label vocabulary.
- Tundub / Kastepunkt now sit in a 2-col CSS grid (`.wx-meta`) directly under the big temp.
- "Tundub nagu" → "Tundub". Päikesetõusuni colour now matches Järgmine täiskuu (no warm rise/set tint).

### Shared label column (`--label-col: 105px`)
The Hetkeilm card has three vertical contexts that all line up at x=105:
1. `.wx-meta` → grid `var(--label-col) auto` with column-gap 0 → Tundub / Kastepunkt values
2. `.row-label` → `min-width: var(--label-col)` → TUUL / SADU / ÕHURÕHK / NIISKUS / UV / NÄHTAVUS / ÖÖKÜLM values
3. `.wx-station-row` → grid `var(--label-col) auto` → alt-loc wind value lands at x=105 (rain follows)

### Alt-location stations (Kurevere / Lääne-Nigula / Haapsalu)
- Title alone on line 1 (e.g. `KUREVERE`). Line 2 is a 2-col grid: `temp-cell` in col 1 (temp stays at x=0 like before), `wind-rain-cell` in col 2 starting at x=105.
- Wind / rain order swapped earlier (wind before rain) and both promoted to `val.sm` (17 px) to match Tundub/Kastepunkt vocabulary.
- `renderStation()` was stripping the `sm` class on the temp element during data update — fixed.

### Inline SVG weather icons (replaced emoji)
- New `WX_ICONS` library at the top of the JS section. Eight conditions: `sun`, `moon`, `cloud`, `partly-day`, `partly-night`, `rain`, `light-rain` (light-rain falls back to `rain` at night).
- Style: filled silhouettes with a translucent top-to-bottom gradient (white → cool blue for clouds; warm yellow for sun; cool tone for moon), a faint white bezel stroke (~0.7 px), and a radial highlight overlay to fake the light source on glass. Shared `<defs>` block (`cl-grad`, `sun-grad`, `moon-grad`, `cl-shine`, `sun-shine`, `drop-grad`).
- Cloud silhouette is a Lucide-derived clean two-bump path scaled into a 64×64 viewBox (`CLOUD_PATH` + smaller `CLOUD_PATH_SM` for combined "partly" / "light-rain" variants).
- Container `.wx-cond-icon-big` is 48×48 with `drop-shadow(0 2px 3px rgba(0,0,0,0.5))` plus a soft cyan outer glow — the same material vocabulary as the chamfered card / button bevels.
- `currentSkyText` now returns `{ text, icon: 'sun' | 'moon' | ... }`; the renderer does `byId('wx-cond-icon').innerHTML = WX_ICONS[sky.icon]`.

### Row spacing
- `.row` margin-bottom dropped 15 → 4 px to match the `row-gap: 4px` in `.wx-meta`. Added `line-height: 1` on `.row` so the inherited 1.2 line-height stops eating the difference.

### Font consistency pass
- All Hetkeilm data values are `val.sm` (17 px). All row labels and meta labels are 14 px uppercase 1 px-letter-spaced.
- 2-col cards: Päike Tõus/Loojang dropped from `val.sm` → `val.xs` so they match the Kuu values.
- Row icons globally hidden (`.row-icon { display: none }`) — the inline SVG aesthetic replaces them.

## TODO / open questions

- [x] **Horizontal-paging redesign (chosen and shipped 2026-09-30, v3.0.0):** five full-screen pages swiped sideways with a bottom tab bar — Nüüd · Radar · 24 h · Nädal · Hind. Nüüd/Nädal/Hind from prototype C, Radar and 24 h from prototype A (review page: claude.ai artifact "Madise Swipe Layouts"). Plus the chosen upgrades: verdict line, freshness chip, 3-tile hero, road chip, warnings with time window, cleaner 24 h card, better 7-day list, price upgrades, quiet seasonal cards, semantic colours + one icon family, honest empty states. **No bigger fonts.** Rain for "Kuiv kuni …" = only real rain (≥ 0.3 mm/h or ≥ 50 %), one shared function with the countdown.
- [x] Render road state on the Kurevere chip (2026-09-30; `grip_factor` doesn't exist on the tram layer)
- [x] Age check on the EMHI chips (2026-09-30)
- [ ] Verify the new home-screen icon on the actual iPhone after re-installing as a web app
- [ ] Re-install the home-screen icon on every phone from the VPS address (2026-12-07), then switch off GitHub Pages, the `emhi.yml` workflow and the VPS cron that dispatches it, and make the repo private
- [ ] Smoke-test on a real Android device (Indrek has Android users)
- [ ] Decide whether to add the iOS Badging API (`navigator.setAppBadge(temp)`) for a small numeric badge on the home-screen icon — discussed and parked
- [ ] Decide whether a native iOS widget (Capacitor + WidgetKit) is worth pursuing for a true live-temperature widget — parked, big complexity jump
- [ ] Consider switching XMLHttpRequest → `fetch()` for cleaner async code (not urgent)
- [ ] Consider adding *current* sun altitude + azimuth (changes minute-by-minute) — right now we only show azimuth at fixed rise/set times
- [ ] Consider adding neighbouring counties (Hiiu / Saare / Pärnu / Harju) to the warning filter — currently Lääne only

## Recent changes (2026-05-19 — flat-glass + centering experiment)

Short follow-up session after the bevel commit. Two outcomes:

### Preset 11 — flat diffused glass (committed `b63f611`)
- Replaced the chamfered-bevel `.card` / `.topbar` styling with a flatter
  treatment: kept `backdrop-filter: blur(24px) saturate(140%)`, the SVG
  noise grain, a faint top-down highlight, a hairline white border, and
  a single soft outer drop shadow. Removed: inset bevel halos, sharp 1
  px black bottom/right edges, diagonal 135° sweep, radial inner cyan
  glow, bottom-right corner shadow concentration.
- Bevel state preserved as **Preset 10** in the design-presets comment
  for rollback (commit `d55c211` covers the old bevel verbatim).

### Bug fix — nested `/* */` in Preset 10 comment (same commit)
- The first save of Preset 10 contained `border: 1px solid var(--border); /* cyan-ish edge */` *inside* an outer `/* */` CSS comment block.
  CSS comments don't nest — the inner `*/` closed the outer comment,
  turning the rest of the preset description into invalid CSS. The CSS
  parser dropped the `html, body { color: var(--text) }` rule (and
  probably several more around it), so all page text fell back to the
  browser-default **black**.
- Lesson: **never put `/* */` inside another `/* */`** in the design
  preset comments. Use `//` (which has no meaning in CSS but is fine
  as part of comment text) for inline annotations when needed.

### Centering experiment (reverted, not committed)
- Tried pulling `.wx-temp-big` out of the hero flex row and making it a
  full-width centered block above the row (with meta + cond on the row
  below). User judged it doesn't fit — reverted to the left-aligned
  temp + meta layout from the previous commit. Working tree clean.

## In progress / mid-task

- Nothing in progress. Working tree is clean as of session end. The two
  open material-design questions left over:
  - Is the page reading too **cyan/blue saturated**? Border, card title,
    `cold` colour, accent buttons, body blobs are all cyan/teal. A
    candidate experiment is muting the cyan vars (`--accent`, `--cold`,
    `--border`) toward neutral-white so colour is reserved for meaningful
    signal only (the warm/cold temp gradient).
  - Is the **mono+sans split** between values (`ui-monospace`) and
    labels (`system-ui`) reading as "data-terminal"? An experiment is
    using `system-ui` everywhere with `font-variant-numeric: tabular-nums`
    for column alignment.
- Open visual nits noted in earlier session log (`progress.md`):
  - Cloud silhouette could be redrawn with a smoother 3-bump path.
  - The cond-icon-over-text block doesn't enforce "text bottom = big
    temp bottom" anymore — items naturally stack at the top of
    `.wx-hero-right`.
  - RADAR / SAT buttons still abs-positioned to bottom-right of
    `.wx-hero-right` — verify alignment after each row-spacing change.
  - Icon-vs-buttons collision fixed 2026-05-19 by lifting `.wx-cond-line`
    with `margin-top: -28px`. If the condition string ever wraps to 4+
    lines on a very narrow viewport, the bottom of the text could still
    reach the buttons — re-verify if you add a longer Estonian condition
    string.
