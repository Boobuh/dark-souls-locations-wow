#!/usr/bin/env bash
# Upload dist ZIP to an existing CurseForge WoW project (Boobuh).
# Requires: CF_API_TOKEN, CF_PROJECT_ID
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ZIP="${CF_ZIP:-$ROOT/dist/DarkSoulsLocations-1.0.0.zip}"
TOKEN="${CF_API_TOKEN:?Set CF_API_TOKEN from https://authors.curseforge.com/account/api-tokens}"
PROJECT_ID="${CF_PROJECT_ID:?Set CF_PROJECT_ID from the project URL}"

if [[ ! -f "$ZIP" ]]; then
  echo "Missing ZIP: $ZIP" >&2
  exit 1
fi

echo "Resolving CurseForge game versions…"
VERSIONS="$(curl -fsS -H "X-Api-Token: $TOKEN" https://wow.curseforge.com/api/game/versions)"
echo "$VERSIONS" | jq -r '.[] | select((.name|ascii_downcase|contains("forever")) or (.name|startswith("1.60"))) | "  id=\(.id) name=\(.name)"' || true

GAME_IDS="$(echo "$VERSIONS" | jq -c '[.[] | select(.name=="1.60.1" or (.name|ascii_downcase|contains("forever"))) | .id] | unique')"
if [[ "$GAME_IDS" == "[]" || "$GAME_IDS" == "null" ]]; then
  echo "Could not resolve Forever / 1.60.1 game version IDs. Tag them manually in the Files UI after upload." >&2
  GAME_IDS='[]'
fi

METADATA="$(jq -nc \
  --arg cl "$(cat "$ROOT/CHANGELOG.md")" \
  --arg dn "Dark Souls Locations 1.0.0" \
  --argjson gv "$GAME_IDS" \
  '{changelog:$cl, changelogType:"markdown", displayName:$dn, releaseType:"release", gameVersions:$gv}')"

echo "Uploading $(basename "$ZIP") → project $PROJECT_ID (gameVersions=$GAME_IDS)"
curl -fsS -X POST "https://wow.curseforge.com/api/projects/${PROJECT_ID}/upload-file" \
  -H "X-Api-Token: $TOKEN" \
  -F "metadata=$METADATA" \
  -F "file=@${ZIP}"
echo
echo "Done. Check moderation status in the author dashboard."
