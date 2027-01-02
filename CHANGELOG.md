# Changelog

New entries go under Unreleased, in [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format. Versioning: [Semantic Versioning](https://semver.org/spec/v2.0.0.html); the current version is in `VERSION`. The dated entries under 0.1.0 predate this format and are kept as written.

## [Unreleased]

### Added

- A data lint, `node scripts/lint-data.mjs`, that CI runs on every pull request: it parses the page's inline script and provider JSON, and fails on a phone number or name present in both data stores, a need or section that does not exist, a pocket packet item that does not resolve, an address town that no county list knows, or a listing with no way to contact it. The data errors the page has today are listed in `scripts/lint-data.known.txt` so they can be fixed one branch at a time; a fix removes its line.
- The Git workflow standard for this repository: GIT_SOURCE_OF_TRUTH.md, CLAUDE.md, a README, CI checks (build-test, changelog, pr-title, secret-scan), release automation, commit hooks, CODEOWNERS, and pull request and issue templates.

### Changed

- The license file is now named LICENSE so GitHub recognizes it. The text is unchanged.
- Repository housekeeping files are no longer reachable as pages on the live site.
- The mockups/, research/, memory/ and verification/ folders, TASKS.md and dashboard.html now answer 404 on the live site, so reference material and working notes cannot leak from the published root.

### Removed

- The local agent settings file is no longer tracked.

### Fixed

- Every statement of how listings were checked now says the same thing: compiled from public sources in February 2026 and not yet verified by phone. The About page, footer and printed packets used to claim listings were checked by phone while the home page and Counseling & treatment said they were not; the data and the 2026-12-30 entry support the second.
- Offline: a request for a page asset that was never cached now gets a clear "Offline" answer from the service worker instead of an unexplained network error.

## [0.1.0] - 2026-12-30

Baseline: the site as it stood when this repository adopted the Git workflow standard. The dated entries below are its history.

## 2026-12-30: One flat list of fourteen needs (information architecture, steps 2 to 7)

Built from memory/projects/recoveryconnect-ia-plan.md. Steps 1 and 8, the tree tests with real participants, are not code; the kit for them is in research/tree-test-kit.md. Every label below is a candidate until that test says otherwise.

1. Browse everything no longer has the three middle tabs (Immediate needs, Stabilize & rebuild, Wellness & information). It is one list of fourteen needs, most urgent first, in plain words, with the program or clinical name on the line under: Need help now, Addiction medication & Narcan (was MAT & Naloxone), Counseling & treatment (was MaineCare Treatment Finder), Someone to talk to (was Mental Health), Food and ID & documents (Basic Needs, split in two), Shelter & housing, Rides (was Transportation), Benefits & heating help, Legal help & clearing your record, Jobs & training, Coming home (was Reentry Support), Jail & prison programs (was County Jails & Facilities), Wellness. By county sits under the list. The stage names (Right now, Pre-Release and so on) are unchanged; the plan rates those renames low confidence.
2. Every listing is now stored once and tagged with the needs it meets, the stage rows it belongs to, where it covers (a county from its address, statewide, or unverified when the listing does not say; the county picker uses this to put local places first), how to contact it, flags (MaineCare, same day, free, sliding fee, 24/7; a MaineCare badge shows when nothing more urgent does), extra search words, the last verified date (February 2026) and a source field that is empty until the phone verification fills it. A category page is simply every listing tagged with that need. The two copies of 988 and the Peer Support Warmline that lived under Mental Health are gone; the one record each shows under both Need help now and Someone to talk to. The flags and coverage were derived from each listing's own text, not confirmed by calling.
3. Counseling & treatment holds the 42 MaineCare providers plus the counseling listings from the old Mental Health page. Someone to talk to holds the warmline, NAMI Maine, 988 and the nine peer-support and recovery community centers from the provider list. Addiction medication & Narcan also shows the 15 providers that prescribe. Jail & prison programs now includes MDOC Behavioral Health and the Maine DOC Reentry Team as "inside" sections. Food also shows the SNAP and EBT listings from Benefits.
4. Every category page is a front door: its own address (?view=food, ?view=talk and so on; the old ?view=basic, ?view=mental and ?view=providers addresses still open the page that replaced them), the crisis line at the top, a Where county picker that keeps you on the page and puts that county first, and an "Also look at" row of related needs at the bottom.
5. Search now knows what people type. "Food stamps", "suboxone", "lawyer", "lonely", "birth certificate" and similar words point to the matching needs above the results, and every listing, providers included, is searched. When nothing matches, the page says so and offers 211 Maine and Need help now.
6. MDOC Data & Reports has moved out of the list of needs into a footer column, About the data, so researcher material stays apart from help. The "Helping someone?" button has left the header; Who it's for is in the search bar and the footer.
7. The service worker cache is now v4 so phones with the site installed pick up the new page.

## 2026-12-10: Share preview image

1. Links to the site shared on Facebook, LinkedIn, X, Slack, iMessage and similar now show a preview image: the RecoveryConnect name, "Recovery and reentry resources across Maine. Free to use, always." and the Maine county map. The page already pointed to og-image.png, but the file was missing, so shares showed no image.

## 2026-12-10: Companion-site links paused

1. Links to the Maine DOC Research Platform and "More from Whysice" are off the site until those sites are updated. They were in the footer, the © line, the About page and the bottom of the MDOC Data & Reports and County Jails & Facilities pages. The "Built by Whysice" and © credits are still there, as plain text with no link.
2. The design mockup in mockups/ no longer links to the Maine DOC Research Platform either.

## 2026-12-10: Open Door redesign

1. The home page is now the Open Door layout. The map landing and the slide-in home panel are gone; you land straight on the help. A red strip at the very top always shows 988, SAMHSA (1-800-662-4357) and Never Use Alone (1-800-484-3731), and a red Call 988 button sits in the header on every page.
2. The five stages (Right now, Pre-Release, Just Released, Building Forward, I had a setback) are tabs in the sticky header. Picking one swaps the rows of resources below and gives the page its own link (?view=stage_now and so on), so Back and shared links still work. Right now is the default.
3. One search bar does three things. Where opens a Maine map and a county list, and puts places in that county first. What you need searches every resource as you type, and the results show above the rows. Who it's for switches helper mode, which rewrites the stage descriptions and packet wording in the third person for someone helping a friend or client.
4. Each resource leads with what you need to act: the phone number in large type, or the email, the town, or the website when there is no number. Category pages show every resource in full, with no collapsed sections, and a row of jump links when a page has three or more sections. Call, Website and Directions, Was this helpful?, Share and the verified date are all still on every card.
5. My Pocket Packet: the bookmark on any resource saves it to a one-page list you can print (?view=packet_mine). It is kept in this browser tab only (sessionStorage) and is cleared when the tab is closed, because many people use this site on shared phones, library computers or a case manager's laptop, and a saved list of treatment or reentry services should not be left behind for the next person. The ready-made Pocket Packets for each stage are still there.
6. The site follows your phone or computer's light or dark setting until you pick one with the theme button; your pick is remembered. Before this, it always opened dark.
7. On phones the search folds into one button that opens a full-screen sheet, the stages scroll as chips, and a bar at the bottom holds Explore, Packet and Call 988.
8. The DM Sans font is now served from this site instead of Google Fonts, and the icons are built into the page instead of loaded from a third-party script. Loading the page no longer asks Google's font servers or a script CDN for anything, so those companies do not learn who is visiting a confidential recovery site, and the page, icons and font now work offline.
9. The service worker cache is now v3. It precaches the font and the home-screen icon at its new address (assets/icons), which fixes offline install: the old cache list pointed at an icon that had moved, so the offline copy could not be saved. The app's theme color is now white to match the light page.

## 2026-11-01: Motion layer

1. The Call, Website and Directions buttons on every resource card lift 5px on hover and keyboard focus. Their icons sit before the label, so the icons stay put instead of nudging right.
2. No scroll reveals: the landing page is a single screen (title, map, footer strip), and the panels are built in the browser after load. Crisis lines and resource cards appear at once, without waiting on an animation.
3. whysice-motion.css and whysice-motion.js, shared with the other Whysice sites, are linked after the page stylesheet with the script deferred, and the service worker precaches both (cache v2). With reduced motion on, nothing moves.
