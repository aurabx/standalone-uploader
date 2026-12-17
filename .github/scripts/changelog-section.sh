#!/usr/bin/env bash
# Print the body of the "## [<version>]" section of a Keep a Changelog file,
# without its heading. Used by publish.yml as the GitHub Release body.
#
# Usage: changelog-section.sh <version> [changelog-path]
# Exits 1 if the section is missing or has no non-blank content.
set -euo pipefail

version="${1:?usage: changelog-section.sh <version> [changelog-path]}"
changelog="${2:-CHANGELOG.md}"

body="$(awk -v heading="## [${version}]" '
  /^## \[/ {
    if (found) exit
    if (index($0, heading) == 1) { found = 1; next }
  }
  found { print }
' "$changelog")"

if [[ -z "${body//[[:space:]]/}" ]]; then
  echo "error: no non-empty '## [${version}]' section in ${changelog}" >&2
  exit 1
fi

printf '%s\n' "$body"
