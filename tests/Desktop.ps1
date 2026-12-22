$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Path "$PSScriptRoot\..\desktop\Companion.cs" -ReferencedAssemblies System.Windows.Forms,System.Drawing
$art = Join-Path $PSScriptRoot '..\web\art'
$scene = New-Object Showcase.Scene -ArgumentList $art
function Assert-Pose([string] $expected) {
    if ($scene.Pose -ne $expected) { throw "Expected $expected, got $($scene.Pose)" }
}
try {
    $scene.Act(0, 0)
    $scene.Act(2, 20)
    Assert-Pose 'berry'
    $scene.Tick(1480)
    Assert-Pose 'crumbs'
    $scene.Act(-1, 1500)
    Assert-Pose 'smile'
    $scene.Tick(3000)
    $scene.Act(1, 3000)
    Assert-Pose 'focus'
    $scene.Tick(18000)
    Assert-Pose 'curious'
    $scene.Act(1, 18001)
    Assert-Pose 'focus'
    $scene.Act(1, 18100)
    $scene.Tick(20000)
    $scene.Act(2, 20000)
    Assert-Pose 'tuck'
    $scene.Tick(21560)
    Assert-Pose 'sleep'
    $scene.Act(0, 22000)
    $scene.Tick(23560)
    Assert-Pose 'idle'
    $scene.Act(0, 24000)
    $scene.Tick(25500)
    $scene.Tick(34500)
    Assert-Pose 'idle'
    Write-Output 'Desktop transitions passed.'
} finally {
    $scene.Dispose()
}
