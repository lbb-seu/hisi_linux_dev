# 海思通用开发环境

本仓库提供单一 Dockerfile 的 `build` target：Ubuntu 22.04 amd64、GCC 10.3.0/musl 1.2.3 ARM 工具链，以及 SDK/AIComponent 1.0.2.1 的通用头和库。`quant` target 已实现并通过旧GPU/新镜像 AMCT→ONNX→ATC 对照；量化镜像与输入均保持私有，板端运行仍另行验收。

`installers.yaml` 使用 JSON 语法（有效 YAML），固定三个原始安装包的版本、SHA256、来源和安装边界。基础镜像固定 digest；`locks/apt-packages.json` 和 `locks/apt-debs.sha256` 固定全部新增/升级包的实际版本与 93 个 .deb 内容。基础镜像内已有包由镜像 digest 固定。缓存保存在仓库外，不把备份或用户目录作为构建上下文。

## 构建

先将三份私有原始 tgz 放在 `<materials-root>/<sha256>/<filename>`，将全部锁定 .deb 放入独立缓存目录。需要 BuildKit 支持命名上下文。准备输入时再次验证每一个文件，并仅复制白名单材料到新目录：

```sh
python3 scripts/prepare-inputs.py \
  --materials-root /private/materials \
  --deb-cache /private/apt/debs \
  --output /private/hisi-inputs
bash scripts/build.sh /private/hisi-inputs local/hisi-dev:build-candidate
```

构建前必须提交已审核源码，脚本将完整 Git revision 和 installers 清单 SHA 写入镜像 label。构建全部 RUN 使用 `--network=none`，apt 仅从已校验的本地 .deb 安装。首次解析/取得 apt 材料在临时容器内完成；不在宿主安装包，不配置宿主代理。必要网络代理只用于输入获取，不能写入 Dockerfile ENV 或最终镜像。

基础镜像使用镜像代理地址 `docker.m.daocloud.io/library/ubuntu` 取得与计划一致的 Ubuntu 内容 digest。若镜像代理不可用，可先从有权使用的源获得同一 digest；不能改为浮动 tag。仓库不提供厂商材料下载地址或分发授权。完整厂商分发条款仍待补齐，原始材料及镜像保持私有，不自动推送。

## 使用与自测

工具链路径为 `/opt/linux/x86-arm/arm-v01c02-linux-musleabi-gcc`，bin 已加入 PATH。SDK 为 `/opt/hisi/sdk/1.0.2.1/{include,lib}`，附元数据、发现的组件许可及逐文件 `manifest.json`。编译器整包及 runtime 库按厂商安装逻辑解压，不执行会修改 `/etc/profile` 的安装器。工具链 readme/release 历史日期差异原样保留。

```sh
docker run --rm --network=none --user "$(id -u):$(id -g)" \
  -v "$PWD/selftest-output:/out" local/hisi-dev:build-candidate \
  bash /opt/hisi/tests/toolchain/run.sh /out
```

先创建可写的 `selftest-output` 目录。自测独立于任何轮椅源码，显式指定 Cortex-A7 / NEON-VFPv4 / softfp，编译 C、C++ 和真实 `ss_mpi_sys_init` MPP 符号链接；检查 ARM EABI5、VFPv4、musl interpreter、NEEDED、动态符号和无 RPATH。ARM 文件只进行静态检查，不在 x86 容器运行，不能替代板端验收。

产品传感器 overlay、业务、libhv、ubus、s6、kaldi、RTSP 及产品 sysroot 留在产品仓库/私有输入中。SDK 原厂头不能被产品修改覆盖；产品可将自己 overlay 的 include 目录置于原厂 include 之前。

原始迁移逐文件来源保留在 [SOURCE.json](SOURCE.json)。[旧量化记录](docs/legacy-quantization.md) 和旧 pip 约束只是历史参考，不是当前 build target 的安装步骤或验收证据。环境实测见 [CPU build 验证](docs/cpu-build-validation.md)。

量化实现和新旧对照见 [quant 验证](docs-quant-validation-20261024.md)。
