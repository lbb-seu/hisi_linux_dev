#!/bin/bash
set -euo pipefail
context=${1:?Usage: scripts/build.sh PRIVATE_INPUT_CONTEXT [IMAGE_TAG]}
tag=${2:-local/hisi-dev:build-candidate}
cd "$(dirname "$0")/.."
if [[ -n $(git status --porcelain --untracked-files=normal) ]]; then
 echo 'Commit the reviewed build inputs first so the image source revision is exact.' >&2
 exit 1
fi
revision=$(git rev-parse HEAD)
inputs=$(sha256sum installers.yaml | cut -d' ' -f1)
docker build --platform linux/amd64 --network=none --target build \
 --build-context "private_inputs=$context" \
 --build-arg "SOURCE_REVISION=$revision" --build-arg "INPUTS_SHA256=$inputs" \
 -t "$tag" .
