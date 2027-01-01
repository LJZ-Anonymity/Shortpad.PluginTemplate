param([Parameter(Mandatory = $true)][string] $Plugin,
      [Parameter(Mandatory = $true)][string] $Contracts)

$ErrorActionPreference = 'Stop'
[System.Reflection.Assembly]::LoadFrom($Contracts) | Out-Null
$assembly = [System.Reflection.Assembly]::LoadFrom($Plugin)
$manifest = @($assembly.GetCustomAttributesData() | Where-Object {
    $_.AttributeType.FullName -eq 'Shortpad.Contracts.Plugins.PluginManifestAttribute'
})
if ($manifest.Count -ne 1 -or $manifest[0].ConstructorArguments.Count -ne 7) { throw 'Invalid manifest.' }
$manifest[0].ConstructorArguments[6].Value
