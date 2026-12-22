# Isolated portfolio launcher. No live pet state, mutex, bridge or file inbox.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Path "$PSScriptRoot\Companion.cs" -ReferencedAssemblies System.Windows.Forms,System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$window = New-Object Showcase.Companion -ArgumentList (Join-Path $PSScriptRoot '..\web\art')
try {
    [System.Windows.Forms.Application]::Run($window)
} finally {
    $window.Dispose()
}
