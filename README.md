# RecoveryConnect Maine

A free recovery and reentry resource navigator for Maine, built for people who are not comfortable with technology. It helps someone find treatment, housing, legal aid, benefits, transportation and more, starting from what they need right now.

Live site: https://recovery-connect.netlify.app

## How it is built

One static page, `index.html`, with its styles and script inline, plus `whysice-motion.css`, `whysice-motion.js`, a service worker (`sw.js`) for offline use, and a web app manifest. There is no framework, bundler or package manager.

| Path | What it holds |
|---|---|
| `index.html` | The whole site: listings, search, category pages |
| `sw.js`, `manifest.webmanifest` | Offline support and install metadata |
| `assets/` | Fonts and icons |
| `mockups/` | Earlier design directions, kept for reference |
| `research/` | The tree test kit for checking the category labels with real participants |
| `scripts/version.mjs` | Build step: writes `version.json` with the date of the last commit |

## Run it locally

```
python3 -m http.server 8080
```

Then open http://localhost:8080.

To run the same checks CI runs:

```
node scripts/version.mjs
node --check whysice-motion.js
node --check sw.js
node scripts/lint-data.mjs
```

`scripts/lint-data.mjs` checks the listing data inside `index.html`: the inline script parses, no phone number or name appears in both data stores, every need and section exists, every pocket packet item resolves, every address town is in a county list, and every listing has a way to contact it. Errors that are accepted for now are listed in `scripts/lint-data.known.txt`; remove a line there in the same pull request that fixes it, and treat a pull request that adds a line as one that needs a reason.

## How it deploys

Netlify builds from `main` with `node scripts/version.mjs` and publishes the repository root (`netlify.toml`). Repository housekeeping files are answered with a 404 on the live site.

## Contributing

This repository follows the Git workflow standard in `GIT_SOURCE_OF_TRUTH.md`; `CLAUDE.md` holds the rules for AI coding agents. In short: branch from `main`, write the `CHANGELOG.md` line first, open a pull request, and pass the four checks (build-test, changelog, pr-title, secret-scan). Nothing is committed directly to `main`.

## Owner and license

Maintained by Samantha Clayton (Whysice). Code is under the MIT License; see `LICENSE`.
