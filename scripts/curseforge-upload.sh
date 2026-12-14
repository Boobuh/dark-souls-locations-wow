#!/usr/bin/env bash
# Upload dist ZIP to an existing CurseForge WoW project (Boobuh).
# Requires: CF_API_TOKEN, CF_PROJECT_ID
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${CF_VERSION:-1.1.0}"
ZIP="${CF_ZIP:-$ROOT/dist/DarkSoulsLocations-${VERSION}.zip}"
TOKEN="${CF_API_TOKEN:?Set CF_API_TOKEN from https://authors.curseforge.com/account/api-tokens}"
PROJECT_ID="${CF_PROJECT_ID:?Set CF_PROJECT_ID from the project URL}"

if [[ ! -f "$ZIP" ]]; then
  echo "Missing ZIP: $ZIP" >&2
  exit 1
fi

echo "Resolving CurseForge game versions…"
VERSIONS="$(curl -fsS -H "X-Api-Token: $TOKEN" https://wow.curseforge.com/api/game/versions)"

# Match Forever + current Blizzard flavors by version name patterns.
GAME_IDS="$(echo "$VERSIONS" | jq -c '
  [
    .[]
    | select(
        (.name == "1.60.1")
        or (.name | test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))
        or ((.name | ascii_downcase) | test("forever|retail|midnight|classic|cataclysm|cata|mists|pandaria|mop|anniversary|titan|era|vanilla|wrath|burning|tbc"))
      )
    | .id
  ] | unique
')"

# Prefer precise current patch names when present; fall back to broad match above.
PRECISE_IDS="$(echo "$VERSIONS" | jq -c '
  [
    .[]
    | select(
        .name == "1.60.1"
        or .name == "12.1.7"
        or .name == "5.5.4"
        or .name == "4.4.2"
        or .name == "2.5.6"
        or .name == "3.80.2"
        or .name == "1.15.9"
        or ((.name | ascii_downcase) | contains("forever"))
      )
    | .id
  ] | unique
')"

if [[ "$PRECISE_IDS" != "[]" && "$PRECISE_IDS" != "null" ]]; then
  GAME_IDS="$PRECISE_IDS"
fi

if [[ "$GAME_IDS" == "[]" || "$GAME_IDS" == "null" ]]; then
  echo "Could not resolve game version IDs. Tag them manually in the Files UI after upload." >&2
  GAME_IDS='[]'
else
  echo "$VERSIONS" | jq -r --argjson ids "$GAME_IDS" '
    .[] | select(.id as $i | $ids | index($i)) | "  id=\(.id) name=\(.name)"
  ' || true
fi

METADATA="$(jq -nc \
  --arg cl "$(cat "$ROOT/CHANGELOG.md")" \
  --arg dn "Dark Souls Locations ${VERSION}" \
  --argjson gv "$GAME_IDS" \
  '{changelog:$cl, changelogType:"markdown", displayName:$dn, releaseType:"release", gameVersions:$gv}')"

echo "Uploading $(basename "$ZIP") → project $PROJECT_ID (gameVersions=$GAME_IDS)"
curl -fsS -X POST "https://wow.curseforge.com/api/projects/${PROJECT_ID}/upload-file" \
  -H "X-Api-Token: $TOKEN" \
  -F "metadata=$METADATA" \
  -F "file=@${ZIP}"
echo
echo "Done. Check moderation status in the author dashboard."
