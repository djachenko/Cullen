#!/usr/bin/env bash
set -euo pipefail

output_dir=${1:?Usage: build-altstore-ipa.sh OUTPUT_DIR}
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$output_dir"
output_dir=$(cd "$output_dir" && pwd)
build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT

# A distribution build starts with an empty catalogue. Local photo sets can
# contain private data and must never be copied into an IPA accidentally.
mkdir "$build_dir/empty-photosets"
xcodebuild archive \
  -project "$root/Cullen.xcodeproj" \
  -scheme Cullen_release \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$build_dir/Cullen.xcarchive" \
  -derivedDataPath "$build_dir/DerivedData" \
  "CULLEN_JSON_SOURCE=$build_dir/empty-photosets" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO

apps=("$build_dir/Cullen.xcarchive/Products/Applications/"*.app)
if [[ ${#apps[@]} -ne 1 || ! -d ${apps[0]} ]]; then
  echo 'Expected exactly one app in the Xcode archive.' >&2
  exit 1
fi

mkdir "$build_dir/Payload"
ditto "${apps[0]}" "$build_dir/Payload/${apps[0]##*/}"
ditto -c -k --keepParent "$build_dir/Payload" "$output_dir/Cullen.ipa"
python3 "$root/scripts/altstore_metadata.py" "$output_dir/Cullen.ipa" "$output_dir/altstore.json" --entitlements "$root/scripts/altstore-entitlements.json"
