# RecoveryConnect

**What:** Static site of recovery and reentry resources across Maine. Free to use, always.
**Repo:** whysice-studio/recovery-connect (main; work arrives on claude/* branches via PRs)
**Hosting:** Netlify, publish from repo root; only build step is node scripts/version.mjs
**Status:** Live. Open Door redesign shipped 2026-12-10.

## Key decisions (from CHANGELOG.md)
- Privacy: DM Sans self-hosted, icons inlined, no Google Fonts or CDN calls, so no third party learns who visits
- Pocket Packet uses sessionStorage only, because visitors use shared phones and library computers
- Follows system light/dark until the user picks; previously always dark
- Service worker cache v3 precaches font and icons under assets/icons

## Open items
- Companion-site links (Maine DOC Research Platform, More from Whysice) paused since PR #30 until those sites are updated
- Unused mockups: directions A, B, C, Aurora variants still in mockups/

## Links
- PR #32: productivity setup (this system)
- PR #29: Open Door applied to live site
- PR #30: companion links paused
- PR #31: og-image.png added
