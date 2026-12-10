#!/usr/bin/env bash
###############################################################################
# deploy-skill.sh — Reusable "deploy this portfolio to its own GitHub repo +
# GitHub Pages" skill.
#
# Usage:
#   ./deploy-skill.sh                    # uses folder name as repo name
#   ./deploy-skill.sh <repo-name>        # override repo name
#   ./deploy-skill.sh <user> <repo>      # override owner + repo
#
# Requirements:
#   - gh CLI authenticated (gh auth login)
#   - git
###############################################################################
set -euo pipefail

cd "$(dirname "$0")"

FOLDER_NAME="$(basename "$PWD")"

OWNER="${1:-aadupale-cpu}"
REPO="${2:-$FOLDER_NAME}"

echo "==> Skill: deploying $PWD to github.com/$OWNER/$REPO"

# --- 1. git init / commit --------------------------------------------------
if [ ! -d .git ]; then
  git init
  git config user.email "deploy@skill.local" 2>/dev/null || true
  git config user.name "deploy-skill" 2>/dev/null || true
fi
git add -A
git commit -m "deploy: $(date +%Y-%m-%dT%H:%M:%S%z)" 2>/dev/null || true
git branch -M main

# --- 2. create repo on GitHub (idempotent) -------------------------------
if ! gh repo view "$OWNER/$REPO" >/dev/null 2>&1; then
  echo "==> creating repo $OWNER/$REPO"
  gh repo create "$OWNER/$REPO" --public --source=. --remote=origin --push
else
  echo "==> repo $OWNER/$REPO already exists"
  if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "https://github.com/$OWNER/$REPO.git"
  fi
  git push -u origin main 2>/dev/null || git push origin main
fi

# --- 3. enable GitHub Pages (branch source) -------------------------------
echo "==> enabling GitHub Pages (serves index.html from main)"
gh api -X POST /repos/"$OWNER"/"$REPO"/pages \
  -H "Accept: application/vnd.github+json" \
  -d '{"source":{"source_type":"branch","branch":"main","path":"/"}}' 2>/dev/null \
  || echo "   (Pages may already be enabled — continuing)"

echo "==> done: https://$OWNER.github.io/$REPO/"
