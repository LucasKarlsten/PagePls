#!/usr/bin/env bash
set -euo pipefail

[[ "$PROJECT_ID" =~ ^[1-9][0-9]*$ ]] || { echo "Invalid CurseForge project ID"; exit 1; }
: "${CF_TOKEN:?Set the CURSEFORGE_API_TOKEN repository secret}"
manifest=$(unzip -p PagePls.zip PagePls/PagePls.toc)
version=$(sed -n 's/^## Version: //p' <<< "$manifest")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
interfaces=$(sed -n 's/^## Interface: //p' <<< "$manifest")
IFS=, read -ra builds <<< "$interfaces"
games=()
for build in "${builds[@]}"; do
    build=${build// /}
    [[ "$build" =~ ^[1-9][0-9]{4,5}$ ]]
    games+=("$((build / 10000)).$((build / 100 % 100)).$((build % 100))")
done
(( ${#games[@]} > 0 ))
api=https://wow.curseforge.com/api
request() {
    curl --silent --show-error --fail --max-time 90 --header "X-Api-Token: $CF_TOKEN" "$@"
}
versions=$(request "$api/game/versions")
ids=$(jq -ce --args '
    . as $versions | $ARGS.positional | map(. as $game |
      [$versions[] | select(.name == $game) | .id] |
      if length == 1 and (.[0] | type) == "number" then .[0]
      else error("Expected one CurseForge game version matching " + $game) end)
' "${games[@]}" <<< "$versions")
if [[ "${1:-}" == "--check" ]]; then
    echo "Resolved WoW ${games[*]} to CurseForge versions $ids. No upload requested."
    exit 0
fi
metadata=$(jq -cn --argjson ids "$ids" --arg version "$version" '{
    gameVersions: $ids, releaseType: "release", displayName: ("PagePls v" + $version),
    changelogType: "markdown",
    changelog: ("[PagePls v" + $version + "](https://github.com/LucasKarlsten/PagePls/releases/tag/v" + $version + ")")
}')
echo "Submitting PagePls $version for WoW ${games[*]}"
request --form-string "metadata=$metadata" --form "file=@PagePls.zip;filename=PagePls-$version.zip;type=application/zip" \
    "$api/projects/$PROJECT_ID/upload-file" | jq -er '.id | numbers | "Submitted CurseForge file \(.)"'
