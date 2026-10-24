#!/usr/bin/env bash
set -euo pipefail
ENV=/opt/conda/envs/haisi-quant
"$ENV/bin/python" - <<'PY'
import json, torch, numpy, onnx, yaml
print(json.dumps({'torch':torch.__version__,'numpy':numpy.__version__,'onnx':onnx.__version__,'cuda_available':torch.cuda.is_available(),'cuda':torch.version.cuda},sort_keys=True))
assert torch.__version__.startswith('2.1.0')
assert torch.version.cuda == '12.1'
import hotwheels.amct_pytorch
print('AMCT import: PASS')
PY
for p in /opt/quant/cann-atc /opt/quant/cann-toolkit /opt/quant/cann-acllib; do test -d "$p"; done
atc=/opt/quant/cann-atc/atc/bin/atc
test -x "$atc"
"$atc" --version 2>&1 | head -3
sha256sum /opt/hisi/quant-data/*
