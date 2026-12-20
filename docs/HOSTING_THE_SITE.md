# Hosting the Website (`unbloat.srinivasa.dev`)

The `site/` folder is pure static HTML, CSS, and SVG with zero build step and zero trackers.

## Option 1: Cloudflare Pages (Recommended)

1. Connect `https://github.com/srinivasa-dev/unbloat` in Cloudflare Pages.
2. Set **Build command** to empty and **Build output directory** to `site`.
3. Add custom domain `unbloat.srinivasa.dev` (Cloudflare configures DNS + TLS automatically).
4. Enable **Web Analytics** in the Cloudflare Pages dashboard (free, unlimited, cookieless — Cloudflare auto-injects its lightweight beacon with zero code changes needed).
5. Track desktop app installs using built-in **GitHub Releases download counts** (surfaced automatically by the Shields.io badge in `README.md`) while keeping `Unbloat.app` 100% offline.

## Option 2: GitHub Pages

1. Push the repository to `https://github.com/srinivasa-dev/unbloat`.
2. Deploy `site/` via GitHub Actions Pages or copy it to the `gh-pages` branch.
3. Add a `CNAME` record for `unbloat.srinivasa.dev` pointing to `srinivasa-dev.github.io`. (`site/CNAME` is already included.)

## Pages Included

- `site/index.html` — Landing page + "Why is your macOS System Data always so high?" (supports System, Light, and Slate Dark)
- `site/privacy.html` — Privacy Policy
- `site/terms.html` — Terms & Conditions
- `site/disclaimer.html` — Disclaimer & Liability Notice
