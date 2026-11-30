# itsaplan-nag-remover

Hides the "Upgrade to Pro" button in the sidebar of a self-hosted [It's a Plan](https://github.com/croffasia/itsaplan) install. It survives upgrades with no manual step.

## How it works

`hide-pro.sh` replaces the entrypoint of the `web` container. On every start it:

1. Appends this rule to every CSS file under `/app/apps/web/.next/static`:
   ```css
   a[href^="https://itsaplan.dev/pro"][href*="utm_campaign=sidebar"]{display:none!important}
   ```
   A `/* hide-pro-patch */` marker keeps it idempotent.
2. Hands off to the image's own `docker-entrypoint.sh` with the original command (`node apps/web/server.js`).

Because the patch runs at container start, a new image (new `VERSION`) is patched before Next.js serves its first request. Nothing in the image is rebuilt.

## Install (agent instructions)

Run these on the Docker host, in the directory holding It's a Plan's `docker-compose.yml`:

1. Copy `hide-pro.sh` and `docker-compose.override.yml` from this repo into that directory. If a `docker-compose.override.yml` already exists, merge the `web:` block into it instead of overwriting.
2. `chmod +x hide-pro.sh`
3. `docker compose up -d --force-recreate web`
4. Verify: find the CSS chunk the login page loads and check its tail.
   ```sh
   CSS=$(curl -s http://127.0.0.1:${WEB_PORT:-3001}/login | grep -oE '/_next/static/[^"]+\.css' | head -1)
   curl -s "http://127.0.0.1:${WEB_PORT:-3001}${CSS}" | tail -c 200
   ```
   The output must end with the `hide-pro-patch` marker and the rule.

## Upgrading It's a Plan

Nothing extra. Bump `VERSION` in `.env`, then `docker compose pull && docker compose up -d` as usual. The override file stays in place and Compose merges it automatically.

## Gotchas

- **CDN cache.** Next.js serves `/_next/static/*` as `immutable` for a year. If a CDN (e.g. Cloudflare) cached a CSS chunk *before* the patch was installed, purge that one URL once. Browsers that loaded the chunk before the patch also hold it as `immutable`, so even a hard refresh may keep the stale copy: clear the site's cached files in each such browser, or check in a private window. Future releases have new chunk hashes, so they are cached already patched.
- **Upstream changes.** If the button reappears after an upgrade, upstream changed the link. Inspect the button, update the selector in `RULE` inside `hide-pro.sh`, and recreate `web`. Changing `RULE` alone doesn't repatch files that already carry the marker, but recreating the container starts from a clean image, so it does.
- **Entrypoint/command drift.** The script assumes the image's entrypoint is `docker-entrypoint.sh` and its default command is `node apps/web/server.js`. If `web` fails to start after an upgrade, check `docker image inspect ghcr.io/croffasia/itsaplan-web:<VERSION>` for `Entrypoint`/`Cmd` and update `hide-pro.sh` and the override to match.
- The path `/app/apps/web/.next/static` is the image's Next.js output directory. If upstream moves it, `find` matches nothing and the button shows again; update the path.

## Uninstall

Delete `docker-compose.override.yml` (or its `web:` block) and `hide-pro.sh`, then `docker compose up -d --force-recreate web`.
