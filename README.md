<div align="center">
<h1>仓颉工具链 Windows 安装包</h1>
</div>

<p align="center">
<img alt="版本" src="https://img.shields.io/badge/release-v0.53.18-brightgreen" style="display: inline-block;" />
<img alt="仓颉版本" src="https://img.shields.io/badge/cjc-v0.53.18-brightgreen" style="display: inline-block;" />
<img alt="平台" src="https://img.shields.io/badge/platform-Windows-blue" style="display: inline-block;" />
<img alt="许可证" src="https://img.shields.io/badge/license-MIT-green" style="display: inline-block;" />
<img alt="状态" src="https://img.shields.io/badge/state-稳定-brightgreen" style="display: inline-block;" />
</p>

## 介绍

本项目为华为仓颉编程语言工具链提供 Windows 平台的安装解决方案，包括 MSI 安装包制作和 WinGet 包管理器支持。

仓颉是华为开发的新一代编程语言，专为 HarmonyOS 生态系统设计，具有现代语言特性和高性能运行时。本项目旨在简化仓颉工具链在 Windows 系统上的安装和管理过程。

### 项目特性

- **自动化 MSI 安装包制作** - 使用 WiX Toolset 自动构建 MSI 安装程序
- **环境变量自动配置** - 安装时自动设置 CANGJIE_HOME 和 PATH 环境变量
- **WinGet 包管理器支持** - 提供标准的 WinGet 清单文件，支持命令行安装
- **一键部署脚本** - 提供 PowerShell 脚本实现自动化构建流程
- **版本管理** - 支持多版本并存和版本升级

### 项目计划

- **v0.53.18** - 当前版本，支持仓颉 v0.53.18 工具链
- **后续版本** - 跟进仓颉官方版本更新，持续维护 WinGet 清单

## 项目架构

本项目包含两个核心组件：MSI 安装包制作工具和 WinGet 包清单文件。

```
项目架构图：
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   用户安装      │───▶│   WinGet 清单   │───▶│   MSI 安装包    │
│                 │    │                 │    │                 │
│ winget install  │    │   YAML 配置     │    │  自动环境配置   │
│ cangjie         │    │   版本管理      │    │  工具链部署     │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

### 源码目录

```shell
.
├── README.md                    # 项目整体介绍
├── LICENSE                      # MIT 开源协议
├── CHANGELOG.md                 # 版本更新记录
├── README.OpenSource            # 开源组件声明
├── calculate_hash.ps1           # 文件哈希计算脚本
├── manifests/                   # WinGet 包清单目录
│   └── c/Cangjie/CangjieInstaller/
│       └── 0.53.18/            # 版本特定清单文件
│           ├── Cangjie.CangjieInstaller.yaml
│           ├── Cangjie.CangjieInstaller.installer.yaml
│           └── Cangjie.CangjieInstaller.locale.en-US.yaml
└── msi/                        # MSI 安装包制作目录
    ├── README.md               # MSI 构建说明
    ├── build.ps1               # 自动化构建脚本
    ├── CangjieInstaller.template.wxs  # WiX 模板文件
    └── temp/                   # 临时构建文件
```

### 核心功能说明

- **MSI 安装包** - 基于 WiX Toolset 的标准 Windows 安装程序
- **环境配置** - 自动设置必要的环境变量和系统路径
- **WinGet 集成** - 标准的包管理器清单，支持版本管理和依赖解析

## 使用说明

### 系统要求

- Windows 10 或更高版本
- PowerShell 5.1 或更高版本
- （构建需要）WiX Toolset v3.11 或更高版本

### 通过 WinGet 安装（推荐）

```powershell
# 搜索仓颉安装包
winget search cangjie

# 安装仓颉工具链
winget install Cangjie.CangjieInstaller

# 查看安装信息
winget show Cangjie.CangjieInstaller
```

### 手动构建 MSI 安装包

1. 克隆此仓库：
```powershell
git clone https://gitcode.com/geexcode/winget4cj.git
cd winget4cj
```

2. 进入 MSI 构建目录：
```powershell
cd msi
```

3. 运行构建脚本：
```powershell
.\build.ps1 # 可预配置仓颉工具链 ZIP 压缩包下载地址(参考脚本中`$url`变量)
```

构建脚本将：
- 自动下载仓颉工具链压缩包
- 解压并准备安装文件
- 使用 WiX 生成 MSI 安装程序

### 验证安装

安装完成后，打开新的命令提示符或 PowerShell 窗口：

```powershell
# 验证仓颉编译器安装
cjc -v

# 查看环境变量
echo $env:CANGJIE_HOME
echo $env:PATH
```

## 约束与限制

- **系统要求**：winget仅支持 Windows 10 及以上版本, msi安装不受限制
- **权限要求**：安装需要管理员权限（用于设置系统环境变量

## 开源协议

[MIT License](./LICENSE)

本项目采用 MIT 开源协议，允许自由使用、修改和分发，详见 LICENSE 文件。

## 参与贡献

欢迎为此项目做出贡献！你可以通过以下方式参与：

- 🐛 **提交 Bug 报告** - 发现问题请创建 Issue
- 💡 **提出功能建议** - 有想法请告诉我们
- 🔧 **提交代码修复** - Fork 项目并提交 Pull Request
- 📖 **完善文档** - 帮助改进文档和示例
- 🧪 **测试验证** - 在不同环境下测试安装包

### 贡献指南

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add some amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 创建 Pull Request

## 联系方式

如有问题或建议，请通过以下方式联系：

- 创建 [GitHub Issue](https://gitcode.com/geexcode/winget4cj/issues)
- 发送邮件至项目维护者

---

*本项目旨在为仓颉编程语言生态做出贡献，让更多开发者能够便捷地在 Windows 平台上使用仓颉进行开发。*
