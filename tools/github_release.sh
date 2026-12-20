#!/bin/zsh
# Publish a new Cat Chaos Cleanup release to GitHub.
# Usage: tools/github_release.sh <tag> <apk_path> [notes_file]
# Example: tools/github_release.sh v0.2.0 release/CatChaosCleanup-M0.apk docs/releases/v0.2.0.md
set -e
REPO="kevinwithay/cat-chaos-cleanup"
TAG="${1:?usage: github_release.sh <tag> <apk_path> [notes_file]}"
APK="${2:?usage: github_release.sh <tag> <apk_path> [notes_file]}"
NOTES="${3:-}"
if [ ! -f "$APK" ]; then echo "APK not found: $APK" >&2; exit 1; fi
if [ -z "$NOTES" ]; then
  NOTES=$(mktemp)
  cat > "$NOTES" <<EOF
Cat Chaos Cleanup $TAG

- Built from $(git rev-parse --short HEAD 2>/dev/null || echo "working tree")
- Android arm64-v8a portrait release APK (sideload / beta)
- In-app update check picks this release up automatically when $TAG is newer than the installed version.
EOF
fi
gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1 && {
  echo "Release $TAG already exists; uploading/replacing the APK asset."
  gh release upload "$TAG" "$APK" --repo "$REPO" --clobber
} || {
  gh release create "$TAG" "$APK" --repo "$REPO" --title "Cat Chaos Cleanup $TAG" --notes-file "$NOTES"
}
echo "Published $TAG to https://github.com/$REPO/releases/tag/$TAG"
