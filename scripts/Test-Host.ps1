param(
    [Parameter(Mandatory = $true)]
    [string] $ShortpadRoot
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$hostProject = (Resolve-Path (Join-Path $ShortpadRoot 'Shortpad.PluginHost/Shortpad.PluginHost.csproj')).Path
$work = Join-Path (Join-Path $root 'artifacts') ('host-test-' + [Guid]::NewGuid().ToString('N'))
[System.IO.Directory]::CreateDirectory($work) | Out-Null
$process = $null
$pipe = $null
try {
    & dotnet build $hostProject --artifacts-path (Join-Path $work 'host-build') -c Release "-p:NuGetAudit=false" -m:1
    if ($LASTEXITCODE -ne 0) { throw 'Host build failed.' }
    & dotnet build (Join-Path $root 'template/src/SamplePlugin/SamplePlugin.csproj') --artifacts-path (Join-Path $work 'plugin-build') -c Release "-p:NuGetAudit=false" -m:1
    if ($LASTEXITCODE -ne 0) { throw 'Plugin build failed.' }
    $hostExe = Join-Path $work 'host-build/bin/Shortpad.PluginHost/release/Shortpad.PluginHost.exe'
    $plugin = Join-Path $work 'plugin-build/bin/SamplePlugin/release/SamplePlugin.dll'
    $pluginRoot = Split-Path -Parent $plugin
    $data = Join-Path $work 'data'
    [System.IO.Directory]::CreateDirectory($data) | Out-Null
    $pipeName = 'Shortpad-plugin-template-' + [Guid]::NewGuid().ToString('N')
    $start = [System.Diagnostics.ProcessStartInfo]::new($hostExe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $hash = (Get-FileHash -LiteralPath $plugin -Algorithm SHA256).Hash
    foreach ($arg in @($plugin, $pipeName, $pluginRoot, $data, '--verified-sha256', $hash, 'com.example.sampleplugin')) {
        $start.ArgumentList.Add($arg)
    }
    $process = [System.Diagnostics.Process]::Start($start)
    $pipe = [System.IO.Pipes.NamedPipeClientStream]::new('.', $pipeName, [System.IO.Pipes.PipeDirection]::InOut)
    $pipe.Connect(15000)
    $reader = [System.IO.StreamReader]::new($pipe)
    $writer = [System.IO.StreamWriter]::new($pipe, [System.Text.UTF8Encoding]::new($false))
    $writer.AutoFlush = $true
    $events = [System.Collections.Generic.List[object]]::new()
    function Send-HostCommand($type, $payload = $null) {
        $id = [Guid]::NewGuid().ToString('N')
        $request = @{ RequestId = $id; Kind = 0; Type = $type; Payload = $payload } | ConvertTo-Json -Compress
        $writer.WriteLine($request)
        while ($true) {
            $read = $reader.ReadLineAsync()
            if (!$read.Wait(15000)) { throw 'Host response timed out.' }
            if ($null -eq $read.Result) { throw 'Host disconnected.' }
            $response = $read.Result | ConvertFrom-Json
            if ($response.Kind -eq 2) { $events.Add($response); continue }
            if ($response.RequestId -ne $id) { throw 'Unexpected response ID.' }
            return $response.Payload
        }
    }
    $metadata = Send-HostCommand 'metadata'
    if (!$metadata.Ok -or $metadata.Metadata.Id -ne 'com.example.sampleplugin') { throw 'Metadata mismatch.' }
    $items = Send-HostCommand 'menu-items'
    if (!$items.Ok -or $items.MenuItems[0].Id -ne 'hello') { throw 'Menu mismatch.' }
    if (!(Send-HostCommand 'menu-invoke' 'hello').Ok) { throw 'Menu invocation failed.' }
    if (!($events | Where-Object { $_.Type -eq 'toast' -and $_.Payload.Message -eq '你好！' })) {
        throw 'Menu did not receive the host context before activation.'
    }
    if (!(Send-HostCommand 'activate').Ok) { throw 'Activation failed.' }
    if (!(Send-HostCommand 'deactivate').Ok -or !(Send-HostCommand 'shutdown').Ok) { throw 'Shutdown failed.' }
    if (!$process.WaitForExit(15000) -or $process.ExitCode -ne 0) { throw 'Host did not exit cleanly.' }
    Write-Host 'Verified host compatibility passed.'
} finally {
    if ($pipe) { $pipe.Dispose() }
    if ($process) {
        if (!$process.HasExited) { $process.Kill($true); $process.WaitForExit() }
        $process.Dispose()
    }
    $resolved = (Resolve-Path -LiteralPath $work).Path
    if ([System.IO.Path]::GetDirectoryName($resolved) -ne (Join-Path $root 'artifacts') -or
        [System.IO.Path]::GetFileName($resolved) -notmatch '^host-test-[0-9a-f]{32}$') {
        throw 'Unexpected test directory.'
    }
    [System.IO.Directory]::Delete($resolved, $true)
}
