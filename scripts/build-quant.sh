#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
rev=$(git rev-parse HEAD)
input=/home/seu1/haisi-private-backups/quant-materials-20261024
sha=$(sha256sum "$input/quant-materials.lock.json" | cut -d' ' -f1)
docker build --platform linux/amd64 --network=none --target quant \
  --build-context private_inputs=/home/seu1/haisi-private-backups/step5-build-inputs \
  --build-context quant_inputs="$input" \
  --build-arg SOURCE_REVISION="$rev" --build-arg QUANT_SOURCE_REVISION="$rev" --build-arg INPUTS_SHA256="$(sha256sum installers.yaml | cut -d' ' -f1)" \
  --build-arg QUANT_INPUTS_SHA256="$sha" \
  -t local/hisi-dev:quant-step6 .
printf 'quant_inputs_sha256=%s\n' "$sha"
