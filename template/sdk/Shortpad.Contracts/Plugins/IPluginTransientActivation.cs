namespace Shortpad.Contracts.Plugins;

/// <summary>默认激活完成后可释放宿主。ActivateAsync 必须等待全部工作和清理完成。</summary>
public interface IPluginTransientActivation { }
