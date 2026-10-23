# 海思通用开发环境

当前处于步骤1：从原haisi仓库复制通用环境说明、版本约束和小型自测，逐文件来源见[SOURCE.json](SOURCE.json)。完整旧业务历史保留在wheelchair产品仓库中。

目标是一个Dockerfile提供build和quant两个target；本阶段尚未创建Dockerfile、重建工具环境或发布镜像。不能把此仓库当前状态当作可直接构建的环境。

- 通用工具链、厂商SDK/MPP和量化工具由本仓库维护。
- libhv、ubus等产品依赖由产品仓库维护，不放入这里。
- [旧量化记录](docs/legacy-quantization.md)保存原机器路径和当时代理，属于历史，不可直接当作新机器初始化脚本。
- [旧版本约束](locks/requirements-legacy.txt)不包含全部系统包、厂商安装器及Conda状态；后续补installers.yaml和完整锁定输入。
- tests/toolchain包含ARM C/C++基础样例；MPP链接自测待补。tests/quantization包含合成小模型，尚未在新镜像运行，不代表产品精度验收。

命令行、环境构建和自测入口将在对应环境步骤实现。只提供一份通用构建定义，产品按digest引用镜像。
