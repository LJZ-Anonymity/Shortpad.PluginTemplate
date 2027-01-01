# Shortpad 插件模板

独立的 .NET 模板仓库，面向 .NET 10 和 Shortpad 插件协议 11。默认生成不依赖 Windows 的插件，附带可选菜单和静态清单。

## 使用

在仓库根目录运行 PowerShell 7。需要 .NET 10 SDK。

```powershell
dotnet new install ./template
dotnet new shortpad-plugin -n MyPlugin --pluginId com.example.myplugin --pluginAuthor "Your Name" -o ./artifacts/MyPlugin
dotnet build ./artifacts/MyPlugin/src/MyPlugin/MyPlugin.csproj -c Release
```

生成目录包含 `src/MyPlugin` 和 `sdk/Shortpad.Contracts`。将构建输出中的插件 DLL 放入 Shortpad 的 Plugins 目录，再通过主程序添加插件动作。宿主提供自己的 Shortpad.Contracts 程序集，部署时无需复制模板 SDK DLL。

默认目标为 `net10.0`。需要 WPF 或 Windows 专用 API 时，显式选择 Windows 模式。

```powershell
dotnet new shortpad-plugin -n MyWindowsPlugin --platform windows --pluginId com.example.mywindowsplugin -o ./artifacts/MyWindowsPlugin
```

Windows 模式使用 `net10.0-windows10.0.17763.0` 并启用 WPF。跨平台代码应避免直接使用 WPF、Win32 和固定 Windows 路径，平台专属实现可放在独立项目中。

当前 Shortpad 主程序和插件宿主仍依赖 Windows。便携模板已经过现有 Windows 宿主验证，Linux 和 macOS 的宿主运行及分发需等待 Shortpad 对应平台实现。

更新插件名称、描述、版本时，同时更新程序集上的 `PluginManifest` 和模块属性。Id 应保持稳定且在两个位置一致。可删除 `IPluginContextMenu` 实现，并将 `HasContextMenu` 改为 false。菜单显示需要主程序支持对应的宿主命令。

清单第七个参数声明支持的平台。模板根据 `PluginPlatform` 自动选择 `portable` 或 `windows`。自定义实现也可使用 `windows,linux` 等逗号分隔组合。发布市场索引时，`platforms` 必须与清单一致，`minHostApi` 至少为 10。六参数旧清单按 Windows 处理，跨平台插件需要补充声明并重新发布。

预发布版本可在清单中写完整版本，例如 `1.2.0-beta.1`。模块的 `Version` 属性使用对应数字版本 `1.2.0`，市场以清单的完整版本区分预发布与正式版。

菜单和命名子动作需要宿主上下文时，实现 `IPluginInitialization`，并在 `InitializeAsync` 中保存上下文。该方法不能触发默认动作。使用此接口时，将清单和模块的最低宿主 API 版本设为 7。命名子动作可通过 `IPluginActions` 声明。

只需执行一次的插件可实现 `IPluginTransientActivation`，并将清单和模块的最低宿主 API 版本设为 11。`ActivateAsync` 必须等待工作和资源清理完成，宿主随后可退出。需要常驻或后台持续运行的插件不要实现此接口。示例默认保持常驻行为。

## SDK

SDK 是从 Shortpad 的插件契约源文件复制的轻量编译快照。它使用相同的程序集名称和版本，包含插件作者所需的接口和类型。插件运行时由 Shortpad 提供完整契约程序集。源码许可见 `template/sdk/LICENSE`。

在与 Shortpad 源码相邻的目录中同步和检查快照。

```powershell
./scripts/Sync-Sdk.ps1 -ShortpadRoot ../Shortpad
./scripts/Sync-Sdk.ps1 -ShortpadRoot ../Shortpad -Check
```

目前官方契约项目仍以 Windows 为目标。可用 Windows 模式引用官方项目检查源代码兼容性。

```powershell
dotnet build ./template/src/SamplePlugin/SamplePlugin.csproj -c Release "-p:PluginPlatform=Windows" "-p:ShortpadContractsProject=$((Resolve-Path ../Shortpad/Shortpad.Contracts/Shortpad.Contracts.csproj).Path)"
```

模板仅包含插件开发所需的公共类型。使用额外契约类型时，请引用官方项目或同步并扩展快照。Shortpad 的验证宿主对外部程序集依赖及本机调用有额外限制。

## 验证

```powershell
./scripts/Test-Template.ps1
```

测试使用独立的模板缓存，生成带自定义参数的项目并编译，同时检查 Windows 模式的目标框架和 WPF 设置。需要 .NET 10 SDK。宿主测试和官方项目编译目前需要 Windows。

如需验证与实际宿主的二进制兼容性，可运行 `./scripts/Test-Host.ps1 -ShortpadRoot ../Shortpad`。此测试构建独立宿主，通过命名管道检查元数据、激活和菜单调用。

卸载模板可运行 `dotnet new uninstall ./template`。
