# Build with Windows' .NET Framework compiler. No package restore or network access.
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'out'),
    [switch]$Check
)
$ErrorActionPreference = 'Stop'
$framework = if ([Environment]::Is64BitOperatingSystem) { 'Framework64' } else { 'Framework' }
$compiler = Join-Path $env:WINDIR "Microsoft.NET\$framework\v4.0.30319\csc.exe"
$engine = Join-Path $env:WINDIR 'Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation\v4.0_3.0.0.0__31bf3856ad364e35\System.Management.Automation.dll'
if (!(Test-Path -LiteralPath $compiler) -or !(Test-Path -LiteralPath $engine)) {
    throw 'Build on Windows with .NET Framework 4.8 and Windows PowerShell 5.1.'
}
$out = [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)).FullName
$target = Join-Path $out 'Pudge.exe'
$options = @('/nologo','/optimize+','/debug-','/platform:anycpu','/codepage:65001','/warnaserror+',
             '/r:System.Drawing.dll','/r:System.Windows.Forms.dll',"/r:$engine",
             "/win32icon:$PSScriptRoot\art\Pudge.ico")
if ($Check) {
    $target = Join-Path $out 'Pudge.Check.exe'
    $options += '/target:exe','/define:CHECK',"/resource:$PSScriptRoot\..\..\tests\WindowsCheck.ps1,WindowsCheck.ps1"
} else {
    $options += '/target:winexe'
}
$options += "/out:$target"
# Explicit input list keeps private settings, additional scripts and build output out.
foreach ($name in @('Config','Window','State','Napkin','Snacks','Pillow','Pet')) {
    $options += "/resource:$PSScriptRoot\$name.ps1,$name.ps1"
}
$sprites = @('spritesheet-expanded','pudge-sleep-snout-tuck-v2','pudge-pillow-nudge',
             'pudge-speech-bubble','feed-button','sleep-button','check-button',
             'pudge-snack-tray','pudge-biscuit','pudge-food-blueberry','pudge-food-matcha',
             'pudge-food-icecream','pudge-post-meal-napkin')
foreach ($food in @('biscuit','blueberry','matcha','icecream')) {
    $stem = 'pudge-post-meal-messy-mouth'
    $sprites += if ($food -eq 'biscuit') { $stem } else { "$stem-$food" }
    $sprites += "$stem-$food-a","$stem-$food-c"
}
foreach ($sprite in $sprites) { $options += "/resource:$PSScriptRoot\art\$sprite.png,$sprite.png" }
foreach ($source in @('App.cs','Native.cs','PixelUI.cs')) { $options += (Join-Path $PSScriptRoot $source) }
& $compiler @options
if ($LASTEXITCODE -ne 0) { throw 'Windows build failed.' }
if ($Check) {
    & $target
    if ($LASTEXITCODE -ne 0) { throw 'Windows interaction checks failed.' }
}
Get-FileHash -LiteralPath $target -Algorithm SHA256
