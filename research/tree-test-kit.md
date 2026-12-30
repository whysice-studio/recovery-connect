# Tree-test kit: RecoveryConnect browse layer

For steps 1 (baseline) and 8 (retest) of memory/projects/recoveryconnect-ia-plan.md. Written 2026-12-30 alongside the code for steps 2 to 7. Nothing here is participant data.

## Method (from the plan)

- 8 to 10 participants from the real audience: lived experience, family, peer staff.
- Text-only tree, no search, no descriptions beyond the label and its sub-line. Any tree-testing tool or a printed card sort works.
- Same 12 tasks on both trees, counterbalanced: half the participants see the current tree first, half the proposed tree first.
- Pass rules: crisis and medication tasks allow at most one miss across all participants. Every other task needs a clear majority correct, and the proposed tree must beat the current one. Both predicted failures (MaineCare counselor, jail programs) must flip to passing.
- Relabel before restructuring: a label the baseline already supports ships; one it does not stays a candidate.

## Tree A: current (as deployed before this change)

```
Home
  Need help now
  Immediate needs
    MAT & Naloxone
    Mental Health
    Basic Needs
    Housing
    Transportation
  Stabilize & rebuild
    Benefits & Heating
    Legal Aid & Record Relief
    Employment & Training
    Reentry Support
    MaineCare Treatment Finder
  Wellness & information
    Wellness & Holistic Recovery
    County Jails & Facilities
    MDOC Data & Reports
  Counties
  Helping someone? (header)
```

## Tree B: proposed (this change)

```
Home
  Need help now
  Addiction medication & Narcan
  Counseling & treatment
  Someone to talk to
  Food
  ID & documents
  Shelter & housing
  Rides
  Benefits & heating help
  Legal help & clearing your record
  Jobs & training
  Coming home
  Jail & prison programs
  Wellness
  By county
  Footer: About the data (MDOC Data & Reports)
```

Show each label with its sub-line (the program name) exactly as the site shows it, for both trees.

## The 12 tasks

DRAFT. The plan names only two of its 12 tasks (MaineCare counselor, jail programs). The other ten below are written to cover every need once and are placeholders until the author replaces or confirms them. Correct answers are given for both trees.

| # | Task as read to the participant | Correct in A | Correct in B | Rule |
|---|---|---|---|---|
| 1 | You are thinking about hurting yourself. Where would you go? | Need help now | Need help now | at most one miss |
| 2 | You want to start Suboxone today. Where would you look? | MAT & Naloxone | Addiction medication & Narcan | at most one miss |
| 3 | You want a free Narcan kit. | MAT & Naloxone | Addiction medication & Narcan | at most one miss |
| 4 | You have MaineCare and want to find a counselor who takes it. | MaineCare Treatment Finder | Counseling & treatment | majority; must flip |
| 5 | A friend is in the county jail and you want to know what programs are available there. | County Jails & Facilities | Jail & prison programs | majority; must flip |
| 6 | You are not in crisis but you want to talk to someone who has been through it. | Mental Health | Someone to talk to | majority |
| 7 | You need to replace your birth certificate. | Basic Needs | ID & documents | majority |
| 8 | You have no food in the house tonight. | Basic Needs | Food | majority |
| 9 | You need a ride to an appointment and have no car. | Transportation | Rides | majority |
| 10 | You want to get an old conviction sealed. | Legal Aid & Record Relief | Legal help & clearing your record | majority |
| 11 | You get out next month and want someone to help you plan. | Reentry Support | Coming home | majority |
| 12 | Your heating oil is running out and you cannot afford more. | Benefits & Heating | Benefits & heating help | majority |

Record per task: first click, final answer, success (direct, indirect, fail), time, and any words the participant said while looking. Those words feed the search synonym list.

## Scoring sheet

One row per participant and task: participant id, tree (A or B), order (first or second), task number, first click, final answer, direct success (y/n), any success (y/n), seconds, quotes.

Compare per task: direct success rate A vs B. Tasks 1 to 3 pass only with at most one miss total. Tasks 4 and 5 must pass on B. Every other task passes on B when a clear majority succeed and B is at least as good as A.

## What the result changes in the code

- A label that fails on B reverts to its old name in NEEDS (index.html, the data layer near the top of the main script) and keeps its tags; nothing else moves.
- Words participants used that are not in SYN (same place) get added.
- Stage renames (Pre-Release to Getting out soon and so on) are only tried after this round.
