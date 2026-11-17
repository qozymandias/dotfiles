#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -eq 0 ]; then
    echo "Usage: $0 <crate1> [crate2 ...]" >&2
    exit 1
fi

file="Cargo.toml"

# Update each crate in sequence
for crate in "$@"; do
    echo "=> Fetching latest version for $crate..."

    # Query the ocr-labs registry; `cargo search` prints `name = "version"    # description`.
    latest=$(cargo search "$crate" --registry ocr-labs | grep "^$crate = " | awk '{print $3}' | tr -d '"')

    if [ -z "$latest" ]; then
        echo "Could not find version for $crate - skipping." >&2
        continue
    fi

    echo "=> Updating $crate to $latest ..."

    # Anchored on `crate =` so `serde` does not also rewrite `serde_json`. Handles both `crate = "x"` and
    # `crate = { version = "x", ... }`.
    script="/^[[:space:]]*${crate}[[:space:]]*=/ {
        s/^([[:space:]]*${crate}[[:space:]]*=[[:space:]]*)\"[^\"]*\"/\1\"${latest}\"/
        s/(version[[:space:]]*=[[:space:]]*)\"[^\"]*\"/\1\"${latest}\"/
    }"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -E -i '' "$script" "$file"
    else
        sed -E -i "$script" "$file"
    fi

    # cargo update -p "$crate" --precise "$latest"

    # echo "=> Updated $crate to $latest"
    echo
done

# for crate in "$@"; do
#     echo "=> Fetching latest version for $crate..."
# 
#     # Query crates.io and extract latest semver tag
#     latest=$(cargo search "$crate" --registry ocr-labs | grep -w "^$crate" | awk '{print $3}' | tr -d '"')
# 
#     cargo update -p "$crate@$latest" --precise "$latest"
# 
#     echo "=> Updated $crate to $latest"
#     echo
# done
# 
# 
# # Final verification
# # echo "Running cargo check..."
# # cargo check
# 
# echo "All specified crates updated successfully."
