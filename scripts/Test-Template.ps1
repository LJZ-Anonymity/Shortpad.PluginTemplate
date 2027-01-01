$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$artifacts = Join-Path $root 'artifacts'
$work = Join-Path $artifacts ('test-' + [Guid]::NewGuid().ToString('N'))
[System.IO.Directory]::CreateDirectory($work) | Out-Null
try {
    $hive = Join-Path $work 'hive'
    $project = Join-Path $work 'generated'
    & dotnet new install (Join-Path $root 'template') --debug:custom-hive $hive
    if ($LASTEXITCODE -ne 0) { throw 'Template installation failed.' }
    & dotnet new shortpad-plugin -n TestPlugin --pluginId com.example.testplugin --pluginAuthor 'Test Author' -o $project --debug:custom-hive $hive
    if ($LASTEXITCODE -ne 0) { throw 'Template generation failed.' }
    $source = Get-Content -LiteralPath (Join-Path $project 'src/TestPlugin/TestPluginModule.cs') -Raw
    if (!$source.Contains('com.example.testplugin') -or !$source.Contains('Test Author') -or
        $source.Contains('com.example.sampleplugin')) { throw 'Template substitution failed.' }
    $portableProject = Join-Path $project 'src/TestPlugin/TestPlugin.csproj'
    $framework = & dotnet msbuild $portableProject -getProperty:TargetFramework
    if ($LASTEXITCODE -ne 0 -or $framework.Trim() -ne 'net10.0') { throw 'Portable framework mismatch.' }
    & dotnet build $portableProject -c Release "-p:NuGetAudit=false"
    if ($LASTEXITCODE -ne 0) { throw 'Generated plugin build failed.' }
    $checkPlatform = Join-Path $PSScriptRoot 'Get-ManifestPlatform.ps1'
    function Assert-ManifestPlatform($base, $name, $framework, $expected) {
        $dll = Join-Path $base "src/$name/bin/Release/$framework/$name.dll"
        $sdk = Join-Path $base 'sdk/Shortpad.Contracts/bin/Release/net10.0/Shortpad.Contracts.dll'
        $actual = & pwsh -NoProfile -File $checkPlatform -Plugin $dll -Contracts $sdk
        if ($LASTEXITCODE -ne 0 -or $actual.Trim() -ne $expected) { throw "Manifest platform mismatch: $name" }
    }
    Assert-ManifestPlatform $project 'TestPlugin' 'net10.0' 'portable'
    $windows = Join-Path $work 'windows'
    & dotnet new shortpad-plugin -n WindowsPlugin --platform windows -o $windows --debug:custom-hive $hive
    if ($LASTEXITCODE -ne 0) { throw 'Windows template generation failed.' }
    $windowsProject = Join-Path $windows 'src/WindowsPlugin/WindowsPlugin.csproj'
    $framework = & dotnet msbuild $windowsProject -getProperty:TargetFramework
    if ($LASTEXITCODE -ne 0 -or $framework.Trim() -ne 'net10.0-windows10.0.17763.0') {
        throw 'Windows framework mismatch.'
    }
    $wpf = & dotnet msbuild $windowsProject -getProperty:UseWPF
    if ($LASTEXITCODE -ne 0 -or $wpf.Trim() -ne 'true') { throw 'Windows WPF setting mismatch.' }
    & dotnet build $windowsProject -c Release "-p:PluginPlatform=portable" "-p:NuGetAudit=false"
    if ($LASTEXITCODE -ne 0) { throw 'Windows template portable override failed.' }
    Assert-ManifestPlatform $windows 'WindowsPlugin' 'net10.0' 'portable'
    if ($IsWindows) {
        & dotnet build $windowsProject -c Release "-p:NuGetAudit=false"
        if ($LASTEXITCODE -ne 0) { throw 'Windows plugin build failed.' }
        Assert-ManifestPlatform $windows 'WindowsPlugin' 'net10.0-windows10.0.17763.0' 'windows'
        & dotnet build $portableProject -c Release "-p:PluginPlatform=Windows" "-p:NuGetAudit=false"
        if ($LASTEXITCODE -ne 0) { throw 'Portable template Windows override failed.' }
        Assert-ManifestPlatform $project 'TestPlugin' 'net10.0-windows10.0.17763.0' 'windows'
    }
} finally {
    $resolved = (Resolve-Path -LiteralPath $work).Path
    if ([System.IO.Path]::GetDirectoryName($resolved) -ne $artifacts -or
        [System.IO.Path]::GetFileName($resolved) -notmatch '^test-[0-9a-f]{32}$') {
        throw 'Unexpected test directory.'
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
