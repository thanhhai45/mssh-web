# mssh-web

The website for [mssh](https://github.com/thanhhai45/mssh): Ruby on Rails 8.1, PostgreSQL,
Tailwind CSS 4 and daisyUI 5, with its own page-view and download tracking.

| Page | Path | What it does |
|---|---|---|
| Home | `/` | Product, the two-minute video tour, a tabbed tour, connection kinds, FAQ |
| Releases | `/releases` | Current version per OS, files, install guides per OS, checking a download, release notes |
| Features | `/features` | One section per feature, 1–5 real screenshots each, with a gallery |
| Security | `/security` | Vault, app lock, host keys, AWS credentials, limits |
| Donate | `/donate` | VietQR code, bank details, link to the code |
| Feedback | `/feedback` | Rating, category, message, up to 5 screenshots (Active Storage); published feedback below the form |
| Admin | `/admin` | Releases-page and download stats, Features-page section stats, feedback inbox, release editor |

## Run it locally

Needs Ruby 3.4.13, PostgreSQL 14+ running, and Node (only to install daisyUI for the CSS build).

```bash
bundle install
npm install
bin/rails db:prepare     # creates the databases, migrates, loads releases + demo analytics
bin/dev                  # http://localhost:3000
```

`db:seed` loads a starting set of releases from `db/seeds/releases.json` and, in development
only, two months of made-up visits and downloads so the dashboard has something to show. Skip
the demo data with `DEMO_ANALYTICS=0 bin/rails db:seed`, or clear it:

```bash
bin/rails runner 'SectionView.delete_all; PageView.delete_all; DownloadClick.delete_all'
```

### Admin

`/admin` uses HTTP basic auth from `ADMIN_USER` and `ADMIN_PASSWORD`. In development and test
it falls back to `admin` / `mssh-admin`; anywhere else it refuses to open until both are set.

### Showing feedback on the site

The home page (newest 6) and `/feedback` (newest 30) show feedback only when the sender ticked “You may
show this on the mssh website” **and** you chose **Show on the site** in **Admin → Feedback**. The email
and screenshots are never shown.

## Tracking

No third-party scripts, no IP addresses. A visitor gets a random id in a signed cookie.

- **Page views** — `TracksVisits#track_page_view`, server-side, skipping bots and headless browsers.
  Turbo prefetch is off so hovering a link does not count as a visit.
- **Downloads** — every download button links to `/download/:id`, which records OS, version, file and
  the page it came from, then redirects to the file on GitHub. Works without JavaScript.
- **Sections** — `section_tracker_controller.js` watches every `[data-track-section]` and sends
  time-on-screen per section, the deepest section and the last one seen to `POST /t` with
  `sendBeacon`. The admin Features page turns this into reach, average time and “stopped here”.

Numbers are computed in `app/models/analytics.rb`.

## Releases

New mssh releases show up by themselves. Every day at 03:15 UTC, and once after each deploy,
`bin/rails releases:sync` reads the public GitHub API and adds new releases (not drafts or
pre-releases) and refreshes the ones already on the site. Do not edit code for a new version.

- **Notes** are cleaned by `app/models/release_notes.rb`: sections such as “Which file” and “Checking
  the download”, and checksum commands, are left out. Other text is kept as written on GitHub.
- **Hide a release** in **Admin → Manage releases** with “Shown on the site”; the sync keeps that.
  Edit notes on GitHub, not in the admin: the next sync copies them again.
- **Do not wait for the next day:** `make sync-releases` (production) or `bin/rails releases:sync` (local).
- **Where it runs:** a second container, the `cron` role in `config/deploy.yml`, with the schedule in
  `config/crontab`. Its log: `make kamal ARGS="app logs -r cron"`.

Each OS shows the newest published release that has a file for it, by version number — so macOS
can be on 2.0.0 while Linux and Windows stay on 1.0.0.

## Screenshots

`app/assets/images/features/<feature>/` holds real screenshots of the mssh 2.x frontend, running
in a headless browser against a fake Wails bridge with made-up data
(`script/screenshots/mock-wails.js`). To take them again after the app changes:

```bash
cd script/screenshots && npm install
./serve.sh &                 # mssh's frontend + the fake bridge on :5192 (mssh expected at ../mssh)
node capture-v2.mjs          # all scenes, or `node capture-v2.mjs docker` for one
```

PNG copies for the video go to `tmp/shots/`.

## The video

`public/videos/mssh-tour.mp4` (2:00, 1080p) and `mssh-tour.en.vtt` are built from
`script/video/`:

- `narration.json` — the script, scene by scene, alternating a male and a female neural voice
  (Microsoft `en-US-AndrewNeural` and `en-US-AvaNeural`, through `edge-tts`).
- `build_audio.py` — synthesises each line, lays them on one timeline, normalises loudness, and
  writes subtitle cues from the word timings.
- `scene.html` + `render.mjs` — draws every frame from the screenshots, burns in the subtitles,
  and checks on every frame that nothing leaves a 64 px safe area.

```bash
python3 -m venv .venv && .venv/bin/pip install edge-tts imageio-ffmpeg
.venv/bin/python script/video/build_audio.py tmp/video
FFMPEG=$(.venv/bin/python -c 'import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())') \
  node script/video/render.mjs tmp/video public/videos/mssh-tour.mp4
cp tmp/video/subtitles.vtt public/videos/mssh-tour.en.vtt
```

To use a different video on the home page, replace those two files.

## Deploy

Kamal 2 puts the app and a PostgreSQL 16 container on one server, behind kamal-proxy with a
Let's Encrypt certificate. Your machine only needs Docker: `bin/kamal` runs Kamal from its official
image and loads `.env.deploy` first.

1. A server (Ubuntu) you can SSH into with a key, and a domain whose A record points at it.
2. `cp .env.deploy.example .env.deploy` and fill it in: host, domain, registry login,
   `POSTGRES_PASSWORD`, `ADMIN_USER` and `ADMIN_PASSWORD`.
3. Keep `config/master.key`: it is not in git, and Kamal sends it as `RAILS_MASTER_KEY`.
4. First time: `make deploy-setup` (installs Docker on the server, starts PostgreSQL, deploys).
   After that: `make deploy`.

`make console`, `make logs` and `make kamal ARGS="app details"` reach the running app. The first boot
creates the database and loads the releases from `db/seeds/releases.json`. Feedback screenshots are
kept in the `mssh_web_storage` volume. Production uses one database, an in-memory cache and in-process
jobs, and Thruster serves in front of Puma.

Without a domain yet, set `proxy.ssl: false` and remove `proxy.host` in `config/deploy.yml`, and add
`ASSUME_SSL: false` and `FORCE_SSL: false` under `env.clear`.
