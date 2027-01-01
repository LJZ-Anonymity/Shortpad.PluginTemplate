namespace Shortpad.Contracts.Plugins;

/// <summary>可选的程序集元数据，无需加载插件代码即可读取。</summary>
[AttributeUsage(AttributeTargets.Assembly, AllowMultiple = false)]
public sealed class PluginManifestAttribute(
    string id, string name, string version, string author, string description, int minHostApiVersion) : Attribute
{
    public string Id { get; } = id;
    public string Name { get; } = name;
    public string Version { get; } = version;
    public string Author { get; } = author;
    public string Description { get; } = description;
    public int MinHostApiVersion { get; } = minHostApiVersion;
    /// <summary>逗号分隔的平台声明。旧清单默认为 Windows。</summary>
    public string Platforms { get; } = "windows";

    public PluginManifestAttribute(string id, string name, string version, string author, string description,
        int minHostApiVersion, string platforms) : this(id, name, version, author, description, minHostApiVersion)
    {
        Platforms = platforms;
    }
}
