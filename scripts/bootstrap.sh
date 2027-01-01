#!/usr/bin/env bash
# One-time setup for a repository created from the Git workflow template.
# Applies the GitHub side of GIT_SOURCE_OF_TRUTH section 3, then opens the
# first pull request so the new repo starts under its own rules.
#
#   bash scripts/bootstrap.sh --holder "Samantha Clayton (Whysice)" --codeowner @whysice
#   bash scripts/bootstrap.sh --holder "..." --codeowner @whysice --solo
#   bash scripts/bootstrap.sh --holder "..." --codeowner @whysice --dry-run
#
# --solo   One-person repo. GitHub never lets an author approve their own pull
#          request, so "1 approval, no bypass" would lock a solo owner out of
#          merging anything. Solo mode keeps every other rule (pull request
#          required, checks required and up to date, linear history, no force
#          push, no deletion) and sets required approvals to 0.
# --dry-run  Print the GitHub API calls instead of making them; edit nothing.
#
# Needs: gh (logged in with repo admin rights), git 2.37+, a clean clone on main.

set -euo pipefail

holder=""
codeowner=""
solo=false
dry=false
while [ $# -gt 0 ]; do
  case "$1" in
    --holder) holder="${2:-}"; shift 2 ;;
    --codeowner) codeowner="${2:-}"; shift 2 ;;
    --solo) solo=true; shift ;;
    --dry-run) dry=true; shift ;;
    *) echo "bootstrap: unknown argument $1" >&2; exit 1 ;;
  esac
done

die()  { echo "bootstrap: $1" >&2; exit 1; }
note() { echo "bootstrap: $1"; }
run()  { if $dry; then printf 'DRY RUN:'; printf ' %q' "$@"; echo; else "$@"; fi; }

[ -n "$holder" ] || die "--holder is required (the copyright holder for LICENSE)"
case "$codeowner" in @*) ;; *) die "--codeowner must be a GitHub @username or @org/team" ;; esac

command -v gh >/dev/null || die "gh is not installed (https://cli.github.com)"
gh auth status >/dev/null 2>&1 || die "gh is not logged in. Run: gh auth login"
repo_root=$(git rev-parse --show-toplevel 2>/dev/null) || die "run this inside the cloned repository"
cd "$repo_root"
[ -z "$(git status --porcelain)" ] || die "working tree is not clean"
[ "$(git branch --show-current)" = "main" ] || die "run this from main"

repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)
default_branch=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)
[ "$default_branch" = "main" ] || die "default branch is $default_branch. Rename it to main in the repository settings first."
visibility=$(gh repo view --json visibility -q .visibility)
note "repository $repo ($visibility)"

warnings=()

# Rulesets are accepted but not enforced on private repos on GitHub Free, so
# check the plan up front instead of trusting the API's answer.
if [ "$visibility" = "PRIVATE" ]; then
  owner=${repo%%/*}
  if [ "$owner" = "$(gh api user --jq .login)" ]; then
    plan=$(gh api user --jq '.plan.name // "unknown"' 2>/dev/null || echo unknown)
  else
    plan=$(gh api "orgs/$owner" --jq '.plan.name // "unknown"' 2>/dev/null || echo unknown)
  fi
  note "owner plan: $plan"
  case "$plan" in
    free) warnings+=("$repo is private on the GitHub Free plan. The ruleset will be saved but not enforced, so nothing blocks a direct push to main. Options: make the repo public, move to a paid plan, or accept CI and hooks as the only guard.") ;;
    unknown) warnings+=("Could not read the plan for $owner. If it is GitHub Free, the ruleset on this private repo is not enforced.") ;;
  esac
fi

# 1. Labels used by CI.
run gh label create no-user-facing-change --repo "$repo" --force \
  --color ededed --description "Pull request changes nothing users see; no CHANGELOG entry needed"

# 2. Merge settings: squash only, PR title as the squash subject, branch commit
#    messages as the body so Co-authored-by trailers survive (sections 10.5,
#    11.4). Edit that body to a section 5 message when merging.
run gh api -X PATCH "repos/$repo" --silent \
  -F allow_squash_merge=true \
  -F allow_merge_commit=false \
  -F allow_rebase_merge=false \
  -F delete_branch_on_merge=true \
  -f squash_merge_commit_title=PR_TITLE \
  -f squash_merge_commit_message=COMMIT_MESSAGES

# 3. Ruleset protecting the default branch.
# Code owner review stays off: with one owner in CODEOWNERS, that owner's own
# pull requests could never be approved. CODEOWNERS still auto-requests review.
if $solo; then approvals=0; else approvals=1; fi
codeowner_review=false
ruleset_json=$(cat <<JSON
{
  "name": "main-protection",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [],
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "required_linear_history" },
    { "type": "pull_request",
      "parameters": {
        "required_approving_review_count": $approvals,
        "dismiss_stale_reviews_on_push": true,
        "require_code_owner_review": $codeowner_review,
        "require_last_push_approval": false,
        "required_review_thread_resolution": true
      } },
    { "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": true,
        "required_status_checks": [
          { "context": "build-test" },
          { "context": "changelog" },
          { "context": "pr-title" },
          { "context": "secret-scan" }
        ]
      } }
  ]
}
JSON
)

if $dry; then
  note "DRY RUN: would create or update ruleset main-protection on $repo with:"
  echo "$ruleset_json"
else
  existing=$(gh api "repos/$repo/rulesets" --jq '.[] | select(.name=="main-protection") | .id' 2>/dev/null || true)
  if [ -n "$existing" ]; then method=PUT; path="repos/$repo/rulesets/$existing"; else method=POST; path="repos/$repo/rulesets"; fi
  if out=$(printf '%s' "$ruleset_json" | gh api -X "$method" "$path" --input - 2>&1); then
    note "ruleset main-protection applied ($method)"
  else
    if grep -iE 'upgrade|not available|403' <<<"$out" >/dev/null; then
      warnings+=("GitHub refused the ruleset: $out")
    else
      warnings+=("Ruleset call failed: $out")
    fi
  fi
fi

# 4. Fill placeholders on a branch and open the first pull request.
branch="chore/bootstrap-repository"
year=$(date +%Y)
project=$(basename "$repo")
esc() { printf '%s' "$1" | sed 's/[&/\]/\\&/g'; }

run git switch -c "$branch"
committed=true
if ! $dry; then
  fill() { [ -f "$1" ] || return 0; sed -i.bak -e "$2" "$1" && rm -f "$1.bak" && git add "$1"; }
  fill LICENSE "s/__YEAR__/$year/;s/__COPYRIGHT_HOLDER__/$(esc "$holder")/"
  fill .github/CODEOWNERS "s/__CODEOWNER__/$(esc "$codeowner")/g"
  fill README.md "s/__PROJECT_NAME__/$(esc "$project")/g"
  [ -f LICENSE ] || warnings+=("No LICENSE file. Decide and commit one before any outside contributor pushes (section 3).")
  if git diff --cached --quiet; then
    committed=false
    note "no placeholders left to fill; skipping the first pull request"
    git switch -q main && git branch -q -d "$branch"
  else
    git commit -q -m "Fill in project placeholders" -m "Sets the LICENSE holder and year, the CODEOWNERS owner, and the
project name in the README. No behavior change."
  fi
fi
if $committed; then
run git push -u origin "$branch"
run gh pr create --repo "$repo" --base main --head "$branch" \
  --title "Fill in project placeholders" \
  --label no-user-facing-change \
  --body "## What and why
Fills the template placeholders: LICENSE holder and year, CODEOWNERS owner, README project name.

## How it was tested
Ran scripts/bootstrap.sh; CI on this pull request is the first run of the required checks.

## Changelog
no user-facing change"
fi

# 5. Local conveniences for this clone.
run git config commit.template .gitmessage
if command -v lefthook >/dev/null; then
  run lefthook install
else
  warnings+=("lefthook is not installed, so local hooks are off. Install it (brew install lefthook, or npm install --save-dev lefthook) and run: lefthook install")
fi

[ -f CLAUDE.md ] || warnings+=("No CLAUDE.md at the repo root. Copy the agent rules from the pro git project (claude/CLAUDE.md) into the template repo once so every new repo inherits them.")

echo
if $committed; then note "done. Review and merge the pull request above once its checks are green."; else note "done."; fi
if $solo; then note "solo mode: you can merge your own pull request once checks pass."; fi
for w in "${warnings[@]+"${warnings[@]}"}"; do echo "WARNING: $w" >&2; done
