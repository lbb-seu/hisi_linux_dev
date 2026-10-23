# GPU quantization environment

Verified on 2026-09-17 in Docker container `haisi_sdk_gpu`.
All Python quantization packages, CUDA components, Graphviz and CANN/ATC are
installed under `/opt/miniforge3/envs/haisi-quant`.

## Enter

```bash
docker exec -it haisi_sdk_gpu bash
source /opt/miniforge3/etc/profile.d/conda.sh
conda activate haisi-quant
python -m pip check
atc --version
```

Activation sets CUDA_HOME, DDK_PATH, NPU_HOST_LIB and LD_LIBRARY_PATH.
The environment's bin/atc links to its private CANN installation.
Deactivation restores the previous environment. System Python has no torch;
ARM GCC 10.3.0 remains available outside this environment.

## Versions

| Component | Version |
|---|---|
| Python | 3.10.12, required exactly by AMCT |
| PyTorch / torchvision | 2.1.0+cu121 / 0.16.0+cu121 |
| CUDA nvcc / cudart | 12.2.91 / 12.2.53 |
| AMCT PyTorch | hotwheels_amct_pytorch 1.4.17+cu122 |
| CANN | 6.10.t06spc020b025, bundled in SVP_NNN_PC_V5.0.2.5 |
| ONNX / ONNX Runtime | 1.12.0 / 1.12.1 (CPU runtime) |
| NumPy / protobuf | 1.26.2 / 3.19.0 |
| Graphviz / Ninja | 9.0.0 / 1.11.1.4 |

The vendor GPU Dockerfile specifies cu121 PyTorch with CUDA 12.2 and cu122 AMCT.
Only the necessary CUDA compiler/runtime development components were installed;
this is not the full CUDA toolkit with profilers and static libraries.
ONNX Runtime is for CPU-side ONNX checks; AMCT uses PyTorch for GPU calibration.
Container OS support packages include libarchive-tools and cmake with their
dependencies. No host driver changes were needed.

## Installation inputs

Large downloads MUST use `http://127.0.0.1:7891`. The container uses host
networking. Conda has persistent proxy settings; environment activation sets
HTTP_PROXY/HTTPS_PROXY and lowercase equivalents. Do not fall back to direct
downloads if the proxy fails.

- Python pins: `requirements.txt`; install PyTorch first from
  `https://download.pytorch.org/whl/cu121` using this environment's Python.
- CUDA conda packages: `cuda-nvcc=12.2.91`, `cuda-cudart-dev=12.2.53`,
  `cuda-cccl=12.2.53`, channel `nvidia/label/cuda-12.2.0`.
- Graphviz: `graphviz=9.0.0` from conda-forge, keeping `python=3.10.12`.
- Vendor files: `/opt/haisi-svp-packages/SVP_NNN_PC_V5.0.2.5/` in the container.
- CANN installer: `--devel --quiet --install-path=$CONDA_PREFIX/Ascend`.
- AMCT: install the SDK's py310 tarball using `python -m pip install
  --no-build-isolation -c /home/workspace/quantization/requirements.txt ...`.
  Building the extension requires the already installed PyTorch and host C++ compiler.

Exact installed package manifests are in `results/pip-freeze.txt` and
`results/conda-explicit.txt`. These manifests do not include the vendor CANN
installation or environment variables; requirements.txt alone does not recreate
the entire setup. The earlier `haisi-sdk-base:20260917` snapshot predates this setup.

## Verification

Run inside the activated environment, using a new output directory for each run:

```bash
mkdir -p /home/workspace/quantization/results/manual-check
cd /home/workspace/quantization/results/manual-check
python /home/workspace/quantization/smoke_gpu.py --output exported
cd exported
atc --model=smoke_deploy_model.onnx --framework=5 --output=smoke \
  --soc_version=Hi3516CV610 --input_format=NCHW \
  --gfpq_param_file=smoke_quant_param_record.txt
```

The ATC output argument is a prefix; ATC appends `.om` itself. Quantized ONNX
requires its matching `--gfpq_param_file`; omitting it is rejected by ATC.

Passed: pip dependency check, CUDA matrix multiplication, AMCT GPU calibration
and fake-quant inference, ONNX/quantization-parameter export, graph rendering,
and ATC compilation to Hi3516CV610 OM. Evidence is in
`results/gpu-smoke-20260917-final/` and its sibling `.log` file.
`smoke.om` SHA256: `aff1846d75a1b386479aa34155b8cd5b4885720c7c8e72fee1bf69e24b51c67c`.

This uses a small synthetic convolution network and random calibration inputs.
It verifies toolchain functionality, not YOLO accuracy, latency or board execution.
ATC is the vendor CPU compiler; its CPU log does not imply AMCT used CPU.

Resolved setup issues: ONNX1.12 rejects protobuf3.20.3, so use vendor protobuf3.19.0;
Ninja1.11.1.1 has malformed WHEEL metadata, so use1.11.1.4; AMCT graph rendering
requires the Graphviz `dot` executable in addition to Python pydot.
