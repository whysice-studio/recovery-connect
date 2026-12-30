# RecoveryConnect information architecture plan

**Author:** Samantha R Clayton, 2026-12-30
**Goal:** A stressed person reaches the right category on the first try, from any page, using only the words on screen. Restructure the browse layer and set a tree test that can prove it wrong.
**Status:** Plan written, nothing built. Step 1 (baseline test) not started.

## Diagnosis (simulated tree test, expert prediction, not participant data)
12 tasks: 7 pass, 3 at risk, 2 likely fail (MaineCare counselor, jail programs). Causes, in weight order:
1. Middle tabs (Immediate needs / Stabilize & rebuild / Wellness & information) force an urgency guess
2. Treatment split across Mental Health (5) and MaineCare Treatment Finder (42)
3. Wellness & information is a junk drawer
4. Labels hide contents: Basic Needs hides IDs, MAT is clinical, Helping someone? is an audience switch in a stage row

## Seven rules (lower number wins)
1. Crisis bar one tap away, unchanged. 2. One flat list of 14 needs, no tabs. 3. Stage route and need route land on the same category pages. 4. Listing stored once, shown by tags. 5. Spoken-word labels; program and clinical names on the line under. 6. Every category page is a front door with its own address, crisis bar, county filter. 7. Researcher material apart from help-seeker material.

## Proposed 14 needs (urgency order)
Need help now · Addiction medication & Narcan · Counseling & treatment · Someone to talk to · Food · ID & documents · Shelter & housing · Rides · Benefits & heating help · Legal help & clearing your record · Jobs & training · Coming home · Jail & prison programs · Wellness

Outside the list: stage route (top row), By county (filter + entry), Who it's for (moves into search), About the data (MDOC Data & Reports to footer).

## Label changes (candidates until tested)
MAT & Naloxone → Addiction medication & Narcan · Mental Health → Someone to talk to · MaineCare Treatment Finder → Counseling & treatment · Basic Needs → Food + ID & documents · Transportation → Rides · Reentry Support → Coming home · Pre-Release → Getting out soon · Just Released → Just got out · Building Forward → Getting stable. (Stage renames are low confidence.)

## Data model per listing
needs[], stages[], coverage (statewide or counties), contact method, flags (MaineCare, same-day, free/sliding), search words, last verified date + source.

## Validation
8 to 10 participants from the real audience, text-only tree, same 12 tasks on both trees, counterbalanced. Crisis and medication tasks: at most one miss. Others: clear majority and new beats current. Both predicted failures flip to passing. Relabel before restructuring.

## Build order
1. Baseline test on current tree · 2. Tag the data · 3. Rename (baseline-supported labels only) · 4. Flatten · 5. Split Basic Needs, merge treatment, move MDOC data, move Helping someone? · 6. Front doors per category · 7. Search synonyms + no-results fallback · 8. Retest and compare

## Known unknowns
Arrival paths, search terms, phone share; what Helping someone? does; contents of the 5 Mental Health listings; who the main reader is.

## Outside the plan
Stale listings. Last full verification February 2026. Call list: verification/call-list-2026-12-30.md (118 distinct numbers, 30 listings with no number).
