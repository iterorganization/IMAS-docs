#!/usr/bin/env bash
# Download the open Zenodo datasets used by executed pages into $IMAS_DOCS_DATA
# (default: _data/ at the repo root). Pages copy them from there instead of downloading
# them at every build: Zenodo rate-limits CI runners (HTTP 429).
# Files already present are skipped; Zenodo record files never change.
# Usage: scripts/fetch_data.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dest="${IMAS_DOCS_DATA:-$root/_data}"
urls=(
    https://zenodo.org/records/17062700/files/iter_scenario_53298_seq1_DD4.nc
    https://zenodo.org/records/17113713/files/iter_md_wall_116000_5.nc
)

mkdir -p "$dest"
for url in "${urls[@]}"; do
    file="$dest/$(basename "$url")"
    if [[ -s "$file" ]]; then
        echo "Already present: $file"
        continue
    fi
    # curl honours Retry-After on HTTP 429
    curl -fsSL --retry 5 --retry-delay 10 --retry-all-errors -o "$file.part" "$url"
    mv "$file.part" "$file"
    echo "Downloaded $url"
done
