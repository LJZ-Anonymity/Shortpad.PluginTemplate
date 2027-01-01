// 此文件原样复制，由编译参数决定平台。
internal static class PluginTarget
{
#if SHORTPAD_WINDOWS
    public const string Platforms = "windows";
#else
    public const string Platforms = "portable";
#endif
}
