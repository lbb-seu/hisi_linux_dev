# CPU build 验证（2026-10-24）

本记录覆盖通用环境，产品编译及旧CPU对照见产品仓库步骤5证据。未进行量化、GPU启动、板端执行或镜像上传。

- 基础：Ubuntu22.04 amd64，计划中的 `sha256:829f6df217bcbae2b371026e81711d1a787c61b2967ad09d015063663ebafbf7`，通过daocloud镜像代理取得同一digest。
- 三个厂商原tgz按备份RAR偏移提取，使用前再次SHA256验证；原包及93个deb全部保持仓库外私有缓存。
- 所有build RUN和独立自测使用 `--network=none`。自测无轮椅源码挂载，C/C++编译及MPP `ss_mpi_sys_init` 真实动态链接通过；显式链接 `libss_mpi_sysmem` 满足原厂MPI内部依赖。ARM EABI5、softfp、Cortex-A7、VFPv4、musl interpreter、NEEDED和无RPATH检查通过。ARM程序没有在x86运行。
- SDK安装172个头文件、126个库，附适用元数据和发现的组件通知。每个SDK文件保留源子包、字节数、SHA256；AI通用库保留，产品额外传感器overlay未混入。
- 工具链宿主cc1实际ldd只需amd64的libdl/libz/libm/libc和x86-64 loader；C/C++真实编译验证无需旧环境libc6-i386。
- 与步骤5清点的旧GPU rootfs所选18项宿主包对照（不代表旧CPU实际包清单）：git从 `1:2.34.1-1ubuntu1.17` 到 `.18`；xz-utils从 `5.2.5-2ubuntu1.1` 到 `.2`；libc6-i386未安装。其余15项相同，包括CMake3.22.1、make4.3、GCC11.4。全部93个本次下载包的实际安装版本与锁一致。基础已有包由基础digest固定，不误称所有旧宿主包都相同。
- 最初两次离线安装尝试失败：apt `--no-download` 本地deb内部路径处理错误；直接 `dpkg -i` 遇到Python包Pre-Depends顺序。最终改为apt本地文件安装、由Docker网络隔离保证断网，依赖闭包通过。

初始候选测得 Docker content size约282MB，存储总占用约1.09GB；`docker history`显示Ubuntu约87.7MB、宿主工具层约435MB、工具链/SDK层约282MB。内容压缩大小、展开层大小和本地存储总占用不是同一个指标，不能相加或声称是registry测量。工具链目录逻辑大小253,765,082字节，SDK目录21,282,634字节。最终带完整source revision标签的镜像身份、准确分层和配置检查由产品侧environment evidence保存。

许可缺口仍保持：找到的组件许可证不能代表完整SDK/编译器分发授权。镜像仅本地候选，不推送GHCR。本验证不证明镜像字节本身可重复构建；时间元数据仍可能影响镜像digest。产品可重复性要以同源码、同输入的两次产物比较单独验收。
