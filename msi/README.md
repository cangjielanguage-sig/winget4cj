# 仓颉工具链安装程序

此项目用于创建仓颉工具链的 MSI 安装程序。

## 系统要求

- Windows 10 或更高版本
- WiX Toolset (v3.11 或更高版本) 已安装并添加到 PATH 环境变量
- PowerShell 5.1 或更高版本

## 构建安装程序

1. 克隆此仓库
2. 运行构建脚本：
   ```powershell
   .\build.ps1 // 需要预配置仓颉工具链 ZIP 压缩包下载地址(参考脚本中`$url`变量)
   ```
3. 脚本将执行以下操作：
   - 下载仓颉工具链 ZIP 压缩包
   - 解压缩包内容
   - 构建 MSI 安装程序

## 安装后配置

安装完成后，系统将自动配置以下内容：
- 仓颉文件安装到 `Program Files(x86)\Cangjie` 目录
- 设置 `CANGJIE_HOME` 环境变量
- 更新 `PATH` 环境变量，包含仓颉二进制文件目录

## 重要说明

- 此安装程序会设置系统环境变量，因此需要管理员权限
- 安装完成后，可能需要重启命令提示符窗口才能看到更新的环境变量
- 要验证安装是否成功，请打开命令提示符并运行 `cjc -v`

## 文件说明

- `build.ps1` - 自动化构建脚本
- `CangjieInstaller.template.wxs` - WiX 安装程序模板文件
- `temp/` - 临时构建文件目录，包含下载的仓颉工具链文件

## 故障排除

如果构建或安装过程中遇到问题：

1. **确保 WiX Toolset 已正确安装**
   ```powershell
   candle.exe -?
   light.exe -?
   ```

2. **检查 PowerShell 执行策略**
   ```powershell
   Get-ExecutionPolicy
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

3. **以管理员身份运行 PowerShell**
   - 右键点击 PowerShell 图标
   - 选择"以管理员身份运行"

4. **检查网络连接**
   - 确保能够访问仓颉工具链下载地址
   - 如有代理设置，请配置相应的网络代理
