# Shortpad 插件模板

独立的 .NET 模板仓库，面向 Windows、.NET 10 和 Shortpad 插件协议 5。附带可编译的插件、可选菜单和静态清单。

## 使用

在仓库根目录运行 PowerShell 7。需要 Windows 和 .NET 10 SDK。

```powershell
dotnet new install ./template
dotnet new shortpad-plugin -n MyPlugin --pluginId com.example.myplugin --pluginAuthor "Your Name" -o ./artifacts/MyPlugin
dotnet build ./artifacts/MyPlugin/src/MyPlugin/MyPlugin.csproj -c Release
```

生成目录包含 `src/MyPlugin` 和 `sdk/Shortpad.Contracts`。将构建输出中的插件 DLL 放入 Shortpad 的 Plugins 目录，再通过主程序添加插件动作。宿主提供自己的 Shortpad.Contracts 程序集，部署时无需复制模板 SDK DLL。

更新插件名称、描述、版本时，同时更新程序集上的 `PluginManifest` 和模块属性。Id 应保持稳定且在两个位置一致。可删除 `IPluginContextMenu` 实现，并将 `HasContextMenu` 改为 false。菜单显示需要主程序支持对应的宿主命令。

## SDK

SDK 是从 Shortpad 的插件契约源文件复制的轻量编译快照。它使用相同的程序集名称和版本，包含插件作者所需的接口和类型。插件运行时由 Shortpad 提供完整契约程序集。源码许可见 `template/sdk/LICENSE`。

在与 Shortpad 源码相邻的目录中同步和检查快照。

```powershell
./scripts/Sync-Sdk.ps1 -ShortpadRoot ../Shortpad
./scripts/Sync-Sdk.ps1 -ShortpadRoot ../Shortpad -Check
```

也可以用官方项目编译模板，检查源代码兼容性。

```powershell
dotnet build ./template/src/SamplePlugin/SamplePlugin.csproj -c Release "-p:ShortpadContractsProject=$((Resolve-Path ../Shortpad/Shortpad.Contracts/Shortpad.Contracts.csproj).Path)"
```

模板仅包含插件开发所需的公共类型。使用额外契约类型时，请引用官方项目或同步并扩展快照。Shortpad 的验证宿主对外部程序集依赖及本机调用有额外限制。

## 验证

```powershell
./scripts/Test-Template.ps1
```

测试使用独立的模板缓存，生成带自定义参数的项目并编译。需要 .NET 10 SDK 和 Windows Desktop targeting pack。

如需验证与实际宿主的二进制兼容性，可运行 `./scripts/Test-Host.ps1 -ShortpadRoot ../Shortpad`。此测试构建独立宿主，通过命名管道检查元数据、激活和菜单调用。

卸载模板可运行 `dotnet new uninstall ./template`。
