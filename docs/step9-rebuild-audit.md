# Step 9 配方重建审计（2026-10-24）

本审计记录只覆盖本地新标签，未改写 `images.lock`，未推送任何镜像，未删除容器/镜像，未访问板端。构建按 STM32 → Hisi build → Hisi quant 串行执行；GPU/大镜像阶段没有与其他构建并行。

## Worktree 与提交

| 仓库 | 独立 worktree | 分支 | 最终提交 |
|---|---|---|---|
| `st_linux_dev` | `/home/lbb/container_home/st/st_linux_dev/worktrees/step9-recipe-rebuild/st_linux_dev` | `step9-recipe-rebuild-st` | `7bdb668` |
| `hisi_linux_dev` | `/home/lbb/container_home/st/migration-step1-20261023/work/hisi_linux_dev/worktrees/step9-recipe-rebuild/hisi_linux_dev` | `step9-recipe-rebuild-hisi` | `ae09901` |
| `lunyi` | `/home/lbb/container_home/st/lunyi/worktrees/step9-recipe-rebuild/lunyi` | `step9-recipe-rebuild-lunyi` | `0ca8f55`（未修改） |

Hisi 配方提交从现有镜像层提取并核对 `Dockerfile`、安装脚本、锁定 apt/vendor 元数据、quant 安装脚本和独立自测。基础 Ubuntu 内容摘要仍为 `sha256:829f6df2…`，本机用等摘要 `ubuntu:22.04` 标签离线解析，避免镜像代理 401 和 Docker Hub 前端下载。

## 重建结果

| 目标 | 新本地标签 | 结果 | 身份 |
|---|---|---|---|
| STM32 | `local/step9-rebuild-stm32:20261024` | 成功 | `sha256:321c750057c26e0e55d6f48b0c4f182bea603bd987104235df9d9dc92bb06381` |
| Hisi build | `local/step9-rebuild-hisi:build-20261024` | 成功 | `sha256:216bab0512f55a5d4b0981a2764c69f8a1681405822ffd03a46c5cf9bfa81a68` |
| Hisi quant | `local/step9-rebuild-hisi:quant-20261024` | 未完成 | 安装阶段完成；导出层时任务被人工停止，未生成新标签 |

STM32 使用锁定 CubeMX 归档 SHA-256 `08c4cef5487cd7d36c1f1e6e0267396a4e2e17f6aace401229ed7ed0baf7841f`；构建时因锁定 Ubuntu 24.04 解包引用在本机不可用，使用本机已存在的等摘要 Ubuntu 22.04 作为解包阶段。最终阶段仍使用本机锁定 `uoohyo/stm32-cmake:1.21.0@sha256:132c9444…`。

Hisi build 使用 `step8-private-materials-r3`：93 个 `.deb` 逐项 `sha256sum -c` 通过，三份 vendor 安装包由 `install-vendor.py` 校验，安装日志显示完整编译器及 310 个 SDK/AI 文件。

Quant 使用 `quant-recovery-materials` 的 `quant-materials.lock.json` SHA-256 `5099607b601598902ff0914fb18a8e894da679f5645caf6515362374989e54aa`。Conda、pip、AMCT、ATC、Toolkit、Acllib 安装步骤均已进入 Docker RUN；导出阶段停止前没有可用镜像标签，故 quant 自测和产品量化产物比对未执行。

## 自测

- STM32：`arm-none-eabi-gcc` 14.3.1、STM32CubeProgrammer 2.22.0 检查通过。CubeMX 6.18.1 进入无头初始化，但在 `--network=none` 的只读容器中触发首次 updater/用户目录初始化并在 60 秒超时；没有网络、设备或镜像写入。该项记为“工具版本通过，CubeMX headless 自测受首次初始化阻塞”。
- Hisi build：独立 `--network=none` 容器内 ARM C/C++ 编译、真实 `ss_mpi_sys_init` MPP 链接、ARM EABI/soft-float/VFPv4/无 RPATH 静态检查全部通过。输出摘要：`hello-c ddb4447b…`、`hello-cpp b262a588…`、`mpp f4a34422…`。
- Hisi quant：未得到完整镜像，未宣称自测通过。

## 产品产物比较

本轮没有用重建镜像编译 `lunyi` 产品，也没有生成与锁定镜像产物的哈希比较。原因是 quant 镜像在导出阶段被停止，且产品锁定文件当前只包含 STM32 项；任何将未完成 quant 构建当作产品验收的结论都不成立。锁定镜像仍保留，未覆盖。
