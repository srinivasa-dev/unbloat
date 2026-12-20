# Hosting the Website (`unbloat.srinivasa.dev`)

The `site/` folder is pure static HTML, CSS, and SVG with zero build step and zero trackers.

## Option 1: Cloudflare Workers Static Assets (Recommended)

`wrangler.jsonc` at the repo root is already configured to serve `./site` directly:

1. Connect `https://github.com/srinivasa-dev/unbloat` in Cloudflare **Workers & Pages**.
2. Leave **Build command** empty and **Deploy command** as `npx wrangler deploy`.
3. Click **Deploy**.
4. Under **Settings -> Domains & Routes**, add custom domain `unbloat.srinivasa.dev`.
5. Enable **Web Analytics** in the Cloudflare dashboard (free, unlimited, cookieless).
6. Track desktop app installs via built-in **GitHub Releases download counts** (linked by the Shields.io badge in `README.md`) while keeping `Unbloat.app` 100% offline.

*(If using classic **Cloudflare Pages** instead, set Build command empty and Build output directory to `site`.)*

## Option 2: GitHub Pages

1. Push the repository to `https://github.com/srinivasa-dev/unbloat`.
2. Deploy `site/` via GitHub Actions Pages or copy it to the `gh-pages` branch.
3. Add a `CNAME` record for `unbloat.srinivasa.dev` pointing to `srinivasa-dev.github.io`. (`site/CNAME` is already included.)

## Pages Included

- `site/index.html` — Landing page + "Why is your macOS System Data always so high?" (supports System, Light, and Slate Dark)
- `site/privacy.html` — Privacy Policy
- `site/terms.html` — Terms & Conditions
- `site/disclaimer.html` — Disclaimer & Liability Notice
