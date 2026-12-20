# Unbloat Privacy Policy

Last updated: December 20, 2026
App: Unbloat (dev.srinivasa.unbloat)
Developer: Srinivasa Yadav (https://srinivasa.dev)

## The Short Version

Unbloat runs 100% offline on your Mac. It collects zero data, sends zero network requests, and includes zero analytics, trackers, or advertising SDKs.

## What Stays on Your Mac

Unbloat stores only local preferences and history in:
~/Library/Application Support/Unbloat/settings.json
~/Library/Application Support/Unbloat/history.jsonl

Nothing in those files ever leaves your computer. You can delete them at any time.

## How to Verify Offline Behavior

Unbloat ships without the macOS `com.apple.security.network.client` entitlement. While the app is running, you can verify it has zero open network sockets in Terminal:

lsof -i -a -c Unbloat

## Website (unbloat.srinivasa.dev)

The Unbloat website is static HTML/CSS with no cookies and no third-party ad scripts. It is hosted on Cloudflare Pages and may use cookieless Cloudflare Web Analytics (aggregate page views, referrers, and country only) alongside standard HTTP edge logs strictly to serve pages and mitigate abuse. App downloads are tracked solely via GitHub Releases download counts.

## Changes & Contact

If this policy changes, we will update this file, the website copy at https://unbloat.srinivasa.dev/privacy.html, and the changelog. Questions can be raised via https://github.com/srinivasa-dev/unbloat/issues or https://srinivasa.dev.
