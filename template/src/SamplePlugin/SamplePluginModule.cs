using Shortpad.Contracts.Models;
using Shortpad.Contracts.Plugins;

[assembly: PluginManifest("com.example.sampleplugin", "SamplePlugin", "1.0.0", "Template Author",
    "A Shortpad plugin", 10, PluginTarget.Platforms)]

namespace SamplePlugin;

public sealed class SamplePluginModule : IPluginModule, IPluginContextMenu, IPluginInitialization
{
    private IPluginHostContext? context;

    // Keep these values in sync with the assembly manifest.
    public string Id => "com.example.sampleplugin";
    public string Name => "SamplePlugin";
    public Version Version => new(1, 0, 0);
    public string Author => "Template Author";
    public string Description => "A Shortpad plugin";
    public byte[] IconData => [];
    public bool HasContextMenu => true;
    public int MinHostApiVersion => 10;

    public Task InitializeAsync(IPluginHostContext host)
    {
        context = host;
        return Task.CompletedTask;
    }

    public Task ActivateAsync(IPluginHostContext host)
    {
        context = host;
        host.ShowToast("SamplePlugin 已启动", ToastType.Success);
        return Task.CompletedTask;
    }

    public Task DeactivateAsync()
    {
        context = null;
        return Task.CompletedTask;
    }

    public IReadOnlyList<PluginMenuItem> GetMenuItems() =>
        [new("hello", "发送问候")];

    public Task InvokeMenuItemAsync(string itemId)
    {
        if (itemId == "hello")
            context?.ShowToast("你好！", ToastType.Common);
        return Task.CompletedTask;
    }
}
