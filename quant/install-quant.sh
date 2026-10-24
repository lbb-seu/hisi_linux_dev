#!/usr/bin/env bash
set -euo pipefail
materials=${1:?materials directory}
mkdir -p /opt/micromamba/pkgs /opt/conda/envs /opt/quant
install -m 0755 "$materials/tools/micromamba" /usr/local/bin/micromamba
cp -a "$materials/conda-pkgs/." /opt/micromamba/pkgs/
export MAMBA_ROOT_PREFIX=/opt/micromamba
micromamba create --yes --offline --prefix /opt/conda/envs/haisi-quant --file "$materials/conda-explicit.txt"
grep -v 'hotwheels_amct_pytorch' "$materials/pip-requirements.lock" > /tmp/pip-core.lock
/opt/conda/envs/haisi-quant/bin/python -m pip install --no-index --no-deps --require-hashes -r /tmp/pip-core.lock
grep 'hotwheels_amct_pytorch' "$materials/pip-requirements.lock" > /tmp/pip-amct.lock
/opt/conda/envs/haisi-quant/bin/python -m pip install --no-index --no-deps --no-build-isolation --require-hashes -r /tmp/pip-amct.lock
mkdir -p /tmp/quant-installers
cp "$materials/installers"/*.run /tmp/quant-installers/
chmod 0755 /tmp/quant-installers/*.run
"/tmp/quant-installers/Ascend-atc-6.10.T06.020.B025-linux.x86_64.run" --quiet --run --install-path=/opt/quant/cann-atc
"/tmp/quant-installers/Ascend-toolkit-6.10.T06.020.B025-ubuntu18.04.x86_64.run" --quiet --accept --run --install-path=/opt/quant/cann-toolkit
"/tmp/quant-installers/Ascend-acllib-6.10.T06.020.B025-ubuntu18.04.x86_64.run" --quiet --accept --run --install-path=/opt/quant/cann-acllib
mkdir -p /opt/hisi/quant-data
chmod 0755 /opt/hisi/quant-data
cp -a "$materials/model-data/." /opt/hisi/quant-data/
chmod 0755 /opt/hisi/quant-data
chmod 0644 /opt/hisi/quant-data/*
find /opt/quant -type f \( -name atc -o -name npu-smi \) -printf '%p\n' | sort > /opt/hisi/quant/atc-paths.txt
/opt/conda/envs/haisi-quant/bin/python - <<'PY'
import json, pathlib, subprocess
p=pathlib.Path('/opt/hisi/quant/versions.json')
rows={}
for name,cmd in {'python':['/opt/conda/envs/haisi-quant/bin/python','--version'],'pip':['/opt/conda/envs/haisi-quant/bin/python','-m','pip','--version']}.items():
 rows[name]=subprocess.check_output(cmd,text=True,stderr=subprocess.STDOUT).strip()
try:
 import torch; rows['torch']=torch.__version__
except Exception as e: rows['torch_error']=repr(e)
try:
 import onnx; rows['onnx']=onnx.__version__
except Exception as e: rows['onnx_error']=repr(e)
try:
 import hotwheels.amct_pytorch; rows['amct']='imported'
except Exception as e: rows['amct_error']=repr(e)
p.write_text(json.dumps(rows,indent=2)+'\n')
PY
