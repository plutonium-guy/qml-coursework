#!/usr/bin/env bash
# =====================================================================
#  publish.sh — one-shot GitHub Pages publish using the gh CLI
#
#  Prereqs (Mac):
#    brew install gh           # install GitHub CLI
#    gh auth login             # one-time browser login
#
#  Usage:
#    cd "/Volumes/T7 Shield/bits_quantum/gh-pages"
#    chmod +x publish.sh        # first time only
#    ./publish.sh [REPO_NAME]   # default REPO_NAME = qml-coursework
# =====================================================================

set -euo pipefail

REPO_NAME="${1:-qml-coursework}"
VISIBILITY="${VISIBILITY:-public}"   # set VISIBILITY=private to make it private

# Sanity checks ----------------------------------------------------------
command -v gh  >/dev/null 2>&1 || { echo "❌ gh not installed. Run: brew install gh"; exit 1; }
command -v git >/dev/null 2>&1 || { echo "❌ git not installed."; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "❌ gh not authenticated. Run: gh auth login"; exit 1; }

[ -d ".git" ] || { echo "❌ Not inside the gh-pages git repo (no .git folder)."; exit 1; }

GH_USER="$(gh api user --jq .login)"
echo "→ Publishing as $GH_USER as a $VISIBILITY repo named $REPO_NAME"

# 1. Create the remote repo (no-op if it already exists) -----------------
if gh repo view "$GH_USER/$REPO_NAME" >/dev/null 2>&1; then
  echo "✓ Repo $GH_USER/$REPO_NAME already exists — skipping create."
else
  gh repo create "$REPO_NAME" \
    --"$VISIBILITY" \
    --description "QML coursework site — BITS Pilani AIMLZG545" \
    --disable-issues=false \
    --disable-wiki=true \
    -y
  echo "✓ Created $GH_USER/$REPO_NAME"
fi

# 2. Wire up the remote and push ----------------------------------------
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "https://github.com/$GH_USER/$REPO_NAME.git"
else
  git remote add origin "https://github.com/$GH_USER/$REPO_NAME.git"
fi

# Make sure we're on main and push
git branch -M main
git push -u origin main
echo "✓ Pushed to https://github.com/$GH_USER/$REPO_NAME"

# 3. Enable GitHub Pages from main / root via REST API -------------------
# (The Pages API is the only programmatic way to flip this switch.)
echo "→ Enabling GitHub Pages (branch: main, path: /)"
gh api -X POST "repos/$GH_USER/$REPO_NAME/pages" \
  -H "Accept: application/vnd.github+json" \
  -f "source[branch]=main" \
  -f "source[path]=/" \
  >/dev/null 2>&1 || \
gh api -X PUT "repos/$GH_USER/$REPO_NAME/pages" \
  -H "Accept: application/vnd.github+json" \
  -f "source[branch]=main" \
  -f "source[path]=/" \
  >/dev/null 2>&1 || true

# 4. Print the live URL --------------------------------------------------
SITE_URL="https://$GH_USER.github.io/$REPO_NAME/"
echo ""
echo "========================================================================"
echo "  ✓ Done. Your site will be live in ~30 seconds at:"
echo "    $SITE_URL"
echo "========================================================================"
echo ""
echo "If the URL 404s for a minute, that's GitHub's Pages build catching up."
echo "Check build status: gh api repos/$GH_USER/$REPO_NAME/pages/builds/latest"
