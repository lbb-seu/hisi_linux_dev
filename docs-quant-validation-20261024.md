# quant target 实施与新旧 AMCT/ATC 对照（2026-10-24）

## 固定身份

| 项目 | 值 |
|---|---|
| quant 源码提交 | `97faadf53678a98646d2d5325df49b5590e63b93` |
| quant 镜像 | `ghcr.io/lbb-seu/hisi_linux_dev@sha256:f3ba6f27f095f867cd56589d8bfa383c7e254c4f28f6d168db2d570b8e3dea02` |
| 平台 manifest | `sha256:b88ff3c13b0f5db0c4068a00201edc8914d0af71f83cf3cde1ff5b6dea1724ac` |
| config digest | `sha256:8a0e8fc6a754bc872fae4a5ae64c8c1be0ef0c27122533cdc7da3901babd7c353ef` |
| quant 输入 lock | `5099607b601598902ff0914fb18a8e894da679f5645caf6515362374989e54aa` |
| 材料 OCI 包 | `ghcr.io/lbb-seu/hisi_linux_dev_quant_materials@sha256:fdbd3447ac8136db49ef9fee739fcecb6da730603f478bbb55268312a0e88e2c` |

镜像压缩/存储检查：`docker history` 中 quant 安装层约 6.18 GB，整镜像本地存储约 10.5 GB；quant 安装层低于 GHCR 单层 10 GB 上限。推送 quant tag 耗时 351 秒，远端 digest 与本地一致。

## 输入锁定

- Conda explicit lock 来自旧 `haisi-quant` 环境，包含 CUDA 12.2.53/12.2.91、Python 3.10.12 及依赖包；包文件和 lock 一起放在私有输入区。
- PyTorch `2.1.0+cu121`、torchvision `0.16.0+cu121`、Triton `2.1.0` 使用本地 wheel，并记录 SHA256。Triton wheel 是从旧环境已安装包重打的 wheel，内容来源和重打方式保留在材料清单。
- AMCT `1.4.17+cu122` 使用旧环境保存的安装包；CANN/ATC 使用 `6.10.T06.020.B025` 的 ATC、toolkit、acllib 安装包。
- FSMN 模型、配置、FunASR 源码、参考输入、校准和验证特征来自旧环境，按同一份文件清单锁定。
- Docker build 使用 `--network=none`，没有复制旧 GPU rootfs；只通过 named context 读取私有输入。

## 环境自测

静态普通容器自测通过：

```text
Python: 3.10.12
torch: 2.1.0+cu121
CUDA runtime reported by torch: 12.1
numpy: 1.26.2
onnx: 1.12.0
AMCT import: PASS
ATC Mapper: 2505091908183f12087(CPU)
```

seu1 上使用 `--gpus all` 运行时自测通过：

```text
NVIDIA GeForce RTX 4070 Laptop GPU
Driver 580.178.04
torch.cuda.is_available() = True
AMCT GPU import = PASS
```

CANN ACL 安装日志提示本机没有 Ascend 驱动/固件；这是目标板运行环境的独立前提，不影响 ATC 工具安装，也没有在本机尝试安装 Ascend 驱动。

## 新旧量化对照

旧环境：原电脑 `haisi_sdk_gpu`，只在容器内新建的 `/tmp/quant-run-old` 工作目录运行。旧 `/home/workspace` 没有写入。新环境：seu1 quant 镜像，产品阶段目录只读挂载，`--network=none`。

两边使用同一个 FSMN 模型、同一份 17 个校准窗口和 14 个验证窗口，命令均为：

```bash
python quantize_probe.py --conv --features features --output out
atc --model=fsmn_deploy_model.onnx --framework=5 \
  --output=fsmn_old --soc_version=Hi3516CV610 \
  --input_format=NCHW --gfpq_param_file=fsmn_quant_param_record.txt
```

结果：

| 产物/指标 | 旧/新比较 |
|---|---|
| `float.onnx` | SHA256 完全一致：`c65c6dd479646f9e6277e17338bb2b5eb070a44155827fe556f5b8773ec758ca` |
| `fsmn_deploy_model.onnx` | SHA256 完全一致：`d7ab0138f97e9364bee6a7e5906980b30b888bc5a6be4d6e3f8c27a30da1bf81` |
| `fsmn_quant_param_record.txt` | SHA256 完全一致：`42ff51963e603f1f2d4e9c0261c8dbfffe6435dd6f39b9ca4f563f4f57dba92b` |
| ATC `fsmn_old.om` | 两边大小 912616 字节、SHA256 完全一致：`488714c7d957bf093cc7eee1fd49b84e1a6dee5b0b64abee98662a278d6bb6c3` |
| 参数量/输出形状 | 均为 756133、`[1,2599,67,1]` |
| 14 个验证窗口 | frame agreement、logits RMSE 完全一致 |
| Conv 等价性最大绝对误差 | 旧 `0.0015869140625`，新 `0.00213623046875`；两边均通过脚本的 `rtol=1e-4, atol=0.002` 断言，GPU 浮点差异保留记录 |

ATC 输出名固定为 `fsmn_old` 后，旧/新 `.om` 逐字节一致；此前用 `fsmn_old` 和 `fsmn_new` 两个不同输出名产生的 3 字节差异来自输出名元数据。

旧容器当前已停止。没有烧录、部署相机或在板上运行模型。量化产物仅作工具链对照，不能宣称识别准确率、NPU 延迟或板端运行通过。
