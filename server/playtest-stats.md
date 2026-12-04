# Private playtest stats

When a desktop playtest build with stats starts, the game asks anyone who has yet to pick a sharing preference, including returning players with existing saves. **Share playtest usage stats** starts checked. Sharing begins when the tester selects **Share my usage statistics**. Unchecking the box changes the action to **Do not share my usage statistics**. Selecting that action or closing the prompt saves a decline. The in-game privacy policy is available from the startup prompt and the settings page. Testers can change their choice under **Settings → Playtest stats** on the title screen. A random installation ID persists through updates on the same local profile. Clearing the game data or changing profiles creates a new ID when sharing is next enabled. Turning sharing off stops collection and discards queued reports. Received data expires after 90 UTC calendar days.

## What the numbers mean

- A **launch** is a game start while sharing is on, or the game start during which the tester opts in.
- A **session** starts when someone enters gameplay after launch, or interacts with or enters gameplay after an hour without gameplay input. Active time counts foreground gameplay for up to 90 seconds after interaction, including time spent watching the city. The title screen contributes zero play time.
- **Cities created** counts successful New City saves. **Capybaras created** counts successful resident creation, including the fitting-booth path. Starter residents, loaded saves and co-op copies add no creations.
- **Peak pieces** and **peak population** are sampled highs for cities played on the profile. Pieces include placed objects and building parts, including the starter layout. The studio backlot and live guest views contribute no city size.
- **First play**, **last play**, **active days** and **play span** use UTC dates within the 90-day report window. The devices CSV has an `all` row per installation and rows per version. A 14-day gap flags inactive installations. Day-1 and day-7 retention use complete UTC observation days after first observed play on each version, and returns on newer builds count.

The client sends random installation and batch IDs, the release version, UTC day and numeric metrics. The intake accepts writes without accounts. Keep reports private and treat small-cohort comparisons as directional. IP addresses are used briefly for proxy rate limiting and omitted from the analytics database and intake access logs.

## Read reports

```bash
ssh root@rebelrum.com.au 'podman exec capybara-playtest python /app/playtest_stats.py --db /data/usage.sqlite3 report devices' > devices.csv
ssh root@rebelrum.com.au 'podman exec capybara-playtest python /app/playtest_stats.py --db /data/usage.sqlite3 report versions' > versions.csv
ssh root@rebelrum.com.au 'podman exec capybara-playtest python /app/playtest_stats.py --db /data/usage.sqlite3 report daily' > daily.csv
```

## Host and build

The [container recipe](playtest-stats.Dockerfile) works with Docker and Podman. The VPS runs it using [Podman Quadlet](deploy/capybara-playtest.container), a private SQLite volume and a loopback port. From the `server/` directory:

```bash
podman build -t localhost/capybara-playtest:1 -f playtest-stats.Dockerfile .
```

Create the data directory with owner 10001:10001 and mode 0700. Install the [rate limit](deploy/capybara-playtest-limit.conf) in Nginx's HTTP context and include the [intake location](deploy/capybara-playtest-location.inc) in the HTTPS virtual host. To move the intake to `stats.capybaracity.com`, point its DNS at the VPS, issue its TLS certificate, include the location in its HTTPS virtual host, and update the build variable. Keep the original route online while older testers update.

The standalone Linux and Windows presets enable the prompt and Settings entry. Local exports report version `0.0.0`. The desktop release workflow stamps the release tag as the game version and takes the endpoint from the repository variable `CAPY_PLAYTEST_STATS_URL`. Clear that variable to leave collection out of future workflow builds. The editor and storefront exports have collection off. To preview the prompt, export a standalone desktop build and launch it with a fresh local profile.
