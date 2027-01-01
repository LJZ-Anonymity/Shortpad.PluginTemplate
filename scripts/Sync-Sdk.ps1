param(
    [Parameter(Mandatory = $true)]
    [string] $ShortpadRoot,
    [switch] $Check
)

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath (Join-Path $ShortpadRoot 'Shortpad.Contracts')).Path
$destination = Join-Path $PSScriptRoot '../template/sdk/Shortpad.Contracts'
$files = @(
    'Plugins/IPluginModule.cs',
    'Plugins/IPluginHostContext.cs',
    'Plugins/IPluginContextMenu.cs',
    'Plugins/IPluginActions.cs',
    'Plugins/IPluginInitialization.cs',
    'Plugins/IPluginTransientActivation.cs',
    'Plugins/PluginManifestAttribute.cs',
    'Models/ToastType.cs'
)
foreach ($file in $files) {
    $from = Join-Path $source $file
    $to = Join-Path $destination $file
    if ($Check) {
        if (!(Test-Path -LiteralPath $to) -or
            [System.IO.File]::ReadAllText($from).Replace("`r`n", "`n") -cne
            [System.IO.File]::ReadAllText($to).Replace("`r`n", "`n")) {
            throw "SDK snapshot differs: $file"
        }
    } else {
        [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($to)) | Out-Null
        Copy-Item -LiteralPath $from -Destination $to -Force
    }
}
