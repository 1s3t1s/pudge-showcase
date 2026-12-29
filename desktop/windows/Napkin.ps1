# Temporary post-meal wipe-mouth interaction for the Windows pet.
# The messy face is rendered from full alternate Pudge frames, never face-attached crumb objects.
# Each mess uses the base sheet, A-style crumb clusters or a C-style
# under-snout stain, while the food palette still follows the meal animation.

$script:postMealPuffs = New-Object System.Collections.ArrayList
$script:postMealMessyActive = $false
$script:postMealPendingAnim = ""
$script:postMealCleaningCompleted = $false
$script:postMealMouthTouched = $false
$script:postMealHasBeenWiped = $false
$script:postMealMouthWipeTouches = 0
$script:postMealNapkinInsideMouth = $false
$script:postMealNapkinDragging = $false
$script:postMealNapkinHovered = $false
$script:postMealNapkinCenter = [System.Drawing.PointF]::new(244.0, 151.0)
$script:postMealNapkinSuppressDoubleClickUntil = [DateTime]::MinValue
$script:postMealInteractionQuietUntil = [DateTime]::MinValue
$script:postMealSparkleUntil = [DateTime]::MinValue
$script:postMealSuppressAnimationCleanup = $false
$script:postMealFinishTimer = $null
$script:postMealTimeoutTimer = $null
$script:postMealEffectTimer = $null
$script:postMealNapkinReleaseTimer = $null
$script:postMealFoodKind = "biscuit"
$script:postMealMessyVariant = "base"

$script:postMealMessySheetPaths = @{
    biscuit = "pudge-post-meal-messy-mouth.png"
    matcha = "pudge-post-meal-messy-mouth-matcha.png"
    blueberry = "pudge-post-meal-messy-mouth-blueberry.png"
    icecream = "pudge-post-meal-messy-mouth-icecream.png"
}
$script:postMealMessyVariantPaths = @{
    a = @{
        biscuit = "pudge-post-meal-messy-mouth-biscuit-a.png"
        matcha = "pudge-post-meal-messy-mouth-matcha-a.png"
        blueberry = "pudge-post-meal-messy-mouth-blueberry-a.png"
        icecream = "pudge-post-meal-messy-mouth-icecream-a.png"
    }
    c = @{
        biscuit = "pudge-post-meal-messy-mouth-biscuit-c.png"
        matcha = "pudge-post-meal-messy-mouth-matcha-c.png"
        blueberry = "pudge-post-meal-messy-mouth-blueberry-c.png"
        icecream = "pudge-post-meal-messy-mouth-icecream-c.png"
    }
}
$script:postMealMessySheets = @{}
foreach ($foodKind in $script:postMealMessySheetPaths.Keys) {
    $foodPath = $script:postMealMessySheetPaths[$foodKind]
    $script:postMealMessySheets[$foodKind] = [PudgeApp]::Image($foodPath)
}
$script:postMealMessyVariantSheets = @{}
foreach ($variant in $script:postMealMessyVariantPaths.Keys) {
    $script:postMealMessyVariantSheets[$variant] = @{}
    foreach ($foodKind in $script:postMealMessyVariantPaths[$variant].Keys) {
        $variantPath = $script:postMealMessyVariantPaths[$variant][$foodKind]
        $script:postMealMessyVariantSheets[$variant][$foodKind] = [PudgeApp]::Image($variantPath)
    }
}
$script:postMealMessySheetPath = $script:postMealMessySheetPaths["biscuit"]
$script:postMealNapkinPath = "pudge-post-meal-napkin.png"
$script:postMealMessySheet = $script:postMealMessySheets["biscuit"]
$script:postMealNapkinImage = [PudgeApp]::Image($script:postMealNapkinPath)
$script:postMealMessyRows = @{
    idle = 0
    noticeCenter = 1
    noticeLeft = 2
    noticeRight = 3
    noticeUp = 4
    noticeDown = 5
}
$script:postMealMessyFrameCounts = @{
    idle = 6
    noticeCenter = 8
    noticeLeft = 8
    noticeRight = 8
    noticeUp = 8
    noticeDown = 8
}
$script:postMealMouthAnchors = @{
    idle = @(@(135, 138), @(135, 139), @(134, 143), @(135, 140), @(135, 139), @(135, 140))
    noticeCenter = @(@(135, 138), @(135, 138), @(135, 142), @(135, 138), @(135, 138), @(135, 140), @(134, 141), @(135, 140))
    noticeLeft = @(@(126, 142), @(125, 141), @(123, 142), @(121, 143), @(121, 144), @(123, 143), @(126, 140), @(126, 141))
    noticeRight = @(@(156, 144), @(157, 143), @(159, 144), @(161, 145), @(161, 146), @(158, 145), @(156, 142), @(155, 143))
    noticeUp = @(@(134, 137), @(134, 134), @(135, 131), @(134, 131), @(134, 132), @(134, 135), @(134, 138), @(134, 138))
    noticeDown = @(@(135, 138), @(135, 139), @(134, 144), @(135, 140), @(135, 139), @(135, 139), @(135, 140), @(135, 139))
}

function Get-PudgePostMealRandomInt {
    param([int]$Minimum, [int]$Maximum, [System.Random]$Random = $null)
    if ($Maximum -le $Minimum) { return $Minimum }
    if ($null -ne $Random) { return $Random.Next($Minimum, $Maximum) }
    return Get-Random -Minimum $Minimum -Maximum $Maximum
}

function Test-PudgePostMealInteractionQuiet {
    param([DateTime]$Now = [DateTime]::Now)
    return (
        $script:postMealNapkinDragging -or
        $script:postMealNapkinHovered -or
        $Now -lt $script:postMealInteractionQuietUntil
    )
}

function Set-PudgePostMealFoodKind {
    param([string]$Anim)
    $kind = switch ($Anim) {
        "eatingMatcha" { "matcha"; break }
        "eatingBlueberry" { "blueberry"; break }
        "eatingIcecream" { "icecream"; break }
        default { "biscuit" }
    }
    if (-not $script:postMealMessySheets.ContainsKey($kind) -or $null -eq $script:postMealMessySheets[$kind]) { $kind = "biscuit" }
    $script:postMealFoodKind = $kind
    $script:postMealMessySheetPath = $script:postMealMessySheetPaths[$kind]
    $script:postMealMessySheet = $script:postMealMessySheets[$kind]
    $script:postMealMessyVariant = "base"
}

function Set-PudgePostMealMessyVariant {
    param([string]$Variant)
    $normalized = if ($Variant -eq "c") { "c" } else { "a" }
    $variantSheets = $script:postMealMessyVariantSheets[$normalized]
    $variantPaths = $script:postMealMessyVariantPaths[$normalized]
    if ($null -ne $variantSheets -and $null -ne $variantSheets[$script:postMealFoodKind]) {
        $script:postMealMessyVariant = $normalized
        $script:postMealMessySheetPath = $variantPaths[$script:postMealFoodKind]
        $script:postMealMessySheet = $variantSheets[$script:postMealFoodKind]
    }
}

function Get-PudgePostMealMessyFrame {
    param([string]$Name, [int]$Frame)
    if (
        -not $postMealWipeMouthEnabled -or
        -not $script:postMealMessyActive -or
        $null -eq $script:postMealMessySheet -or
        -not $script:postMealMessyRows.ContainsKey($Name)
    ) {
        return $null
    }

    $count = [int]$script:postMealMessyFrameCounts[$Name]
    $column = [Math]::Abs($Frame) % [Math]::Max(1, $count)
    $row = [int]$script:postMealMessyRows[$Name]
    return [pscustomobject]@{
        Image = $script:postMealMessySheet
        Source = [System.Drawing.Rectangle]::new($column * $cellW, $row * $cellH, $cellW, $cellH)
    }
}

function Test-PudgePostMealCircleCollision {
    param(
        [double]$CenterX, [double]$CenterY, [double]$Radius,
        [double]$TargetX, [double]$TargetY,
        [double]$TargetWidth = 0, [double]$TargetHeight = 0
    )
    $dx = $CenterX - $TargetX
    $dy = $CenterY - $TargetY
    $limit = $Radius + ([Math]::Max($TargetWidth, $TargetHeight) / 2.0)
    return (($dx * $dx) + ($dy * $dy)) -le ($limit * $limit)
}

function Get-PudgePostMealMouthPosition {
    if (-not $script:postMealMouthAnchors.ContainsKey($script:currentAnim)) {
        return [System.Drawing.PointF]::new(135.0, 128.0)
    }
    $anchors = $script:postMealMouthAnchors[$script:currentAnim]
    if ($anchors.Count -eq 0) { return [System.Drawing.PointF]::new(135.0, 128.0) }
    $anchor = $anchors[[Math]::Abs([int]$script:frame) % $anchors.Count]
    return [System.Drawing.PointF]::new([single]$anchor[0], [single]$anchor[1])
}

function ConvertTo-PudgePostMealBasePoint {
    param([System.Drawing.Point]$ClientPoint)
    $scaleX = if ($script:renderW -gt 0) { $script:renderW / [double]$cellW } else { 1.0 }
    $scaleY = if ($script:renderH -gt 0) { $script:renderH / [double]$cellH } else { 1.0 }
    return [System.Drawing.PointF]::new(
        [single]($ClientPoint.X / [Math]::Max(0.01, $scaleX)),
        [single]($ClientPoint.Y / [Math]::Max(0.01, $scaleY))
    )
}

function Get-PudgePostMealNapkinRectangle {
    param([bool]$IncludeHoverLift = $true)
    $centerY = $script:postMealNapkinCenter.Y
    if ($IncludeHoverLift -and $script:postMealNapkinHovered -and -not $script:postMealNapkinDragging) { $centerY -= 3 }
    return [System.Drawing.RectangleF]::new([single]($script:postMealNapkinCenter.X - 15), [single]($centerY - 15.5), 30.0, 31.0)
}

function Request-PudgePostMealRedraw {
    if ($null -eq (Get-Command Draw-Frame -ErrorAction SilentlyContinue)) { return }
    if ($null -eq $script:gfx -or $null -eq $script:frameBitmap) { return }
    Draw-Frame $script:currentAnim $script:frame
}

function Set-PudgePostMealNapkinCursor {
    if ($null -eq $form -or $form.IsDisposed) { return }
    if ($script:postMealNapkinDragging) { $form.Cursor = [System.Windows.Forms.Cursors]::SizeAll }
    elseif ($script:postMealNapkinHovered) { $form.Cursor = [System.Windows.Forms.Cursors]::Hand }
    else { $form.Cursor = [System.Windows.Forms.Cursors]::Default }
}

function Invoke-PudgeOptionalSoundEvent {
    param([string]$EventName)
    if ($null -eq $pudgeSoundEventHooks -or -not ($pudgeSoundEventHooks -is [System.Collections.IDictionary])) { return $false }
    if (-not $pudgeSoundEventHooks.Contains($EventName)) { return $false }
    $hook = $pudgeSoundEventHooks[$EventName]
    if (-not ($hook -is [scriptblock])) { return $false }
    & $hook $EventName
    return $true
}

function Add-PudgePostMealPuff {
    param([double]$X, [double]$Y)
    [void]$script:postMealPuffs.Add([pscustomobject]@{ X = $X; Y = $Y; ExpiresAt = [DateTime]::Now.AddMilliseconds(420) })
    if ($null -ne $script:postMealEffectTimer) { $script:postMealEffectTimer.Start() }
}

function Clear-PudgePostMealMess {
    param([string]$Reason = "clear")
    $wasNapkinDragging = $script:postMealNapkinDragging
    foreach ($timer in @($script:postMealFinishTimer, $script:postMealTimeoutTimer, $script:postMealNapkinReleaseTimer)) {
        if ($null -ne $timer) { $timer.Stop() }
    }
    $hadVisuals = $script:postMealMessyActive -or $script:postMealNapkinDragging -or $script:postMealNapkinHovered
    $script:postMealPuffs.Clear()
    $script:postMealSparkleUntil = [DateTime]::MinValue
    if ($null -ne $script:postMealEffectTimer) { $script:postMealEffectTimer.Stop() }
    $script:postMealMessyActive = $false
    $script:postMealPendingAnim = ""
    $script:postMealCleaningCompleted = $false
    $script:postMealMouthTouched = $false
    $script:postMealHasBeenWiped = $false
    $script:postMealMouthWipeTouches = 0
    $script:postMealNapkinInsideMouth = $false
    $script:postMealNapkinDragging = $false
    $script:postMealNapkinHovered = $false
    $script:postMealNapkinCenter = [System.Drawing.PointF]::new(244.0, 151.0)
    $script:postMealNapkinSuppressDoubleClickUntil = [DateTime]::MinValue
    $script:postMealInteractionQuietUntil = [DateTime]::MinValue
    Set-PudgePostMealNapkinCursor
    if ($wasNapkinDragging -and $null -ne $form -and -not $form.IsDisposed) { $form.Capture = $false }
    if ($hadVisuals) { Request-PudgePostMealRedraw }
}

function Start-PudgePostMealMessAfterEating {
    param([string]$Anim, [int]$EatingDurationMs)
    Clear-PudgePostMealMess "new_meal"
    if (-not $postMealWipeMouthEnabled) { return }
    $script:postMealPendingAnim = $Anim
    Set-PudgePostMealFoodKind $Anim
    if ($null -ne $script:postMealFinishTimer) {
        $script:postMealFinishTimer.Interval = [Math]::Max(300, $EatingDurationMs)
        $script:postMealFinishTimer.Start()
    }
}

function Complete-PudgePostMealMessAfterEating {
    param([switch]$ForceCreate, [System.Random]$Random = $null)
    if (-not $postMealWipeMouthEnabled -or [string]::IsNullOrWhiteSpace($script:postMealPendingAnim)) { return $false }
    $pendingAnim = $script:postMealPendingAnim
    $script:postMealPendingAnim = ""
    Set-PudgePostMealFoodKind $pendingAnim
    $roll = Get-PudgePostMealRandomInt 0 100 $Random
    if (-not $ForceCreate -and $roll -ge [int]$postMealMessyMouthAppearanceProbability) { return $false }
    if ($null -eq $script:postMealMessySheet -or $null -eq $script:postMealNapkinImage) { return $false }

    # Pick once per mess so the stain shape is stable while Pudge blinks or
    # notices the cursor. The same Random instance keeps tests deterministic.
    $variantRoll = Get-PudgePostMealRandomInt 0 3 $Random
    if ($variantRoll -eq 0) { Set-PudgePostMealMessyVariant "a" }
    if ($variantRoll -eq 1) { Set-PudgePostMealMessyVariant "c" }
    # Roll 2 keeps the base sheet chosen by Set-PudgePostMealFoodKind.

    $script:postMealMessyActive = $true
    $script:postMealCleaningCompleted = $false
    $script:postMealMouthTouched = $false
    $script:postMealHasBeenWiped = $false
    $script:postMealMouthWipeTouches = 0
    $script:postMealNapkinInsideMouth = $false
    $script:postMealNapkinCenter = [System.Drawing.PointF]::new(244.0, 151.0)
    if ($null -ne $script:postMealTimeoutTimer) {
        $script:postMealTimeoutTimer.Interval = [Math]::Max(1000, [int]$postMealMessyMouthTimeoutMs)
        $script:postMealTimeoutTimer.Start()
    }
    Request-PudgePostMealRedraw
    return $true
}

function Invoke-PudgePostMealMouthReaction {
    if ($script:postMealMouthTouched) { return }
    $script:postMealMouthTouched = $true
    if ($null -ne (Get-Command Lock-PudgeAnimation -ErrorAction SilentlyContinue)) { Lock-PudgeAnimation 220 }
    if ($null -ne (Get-Command Set-ReactionPulse -ErrorAction SilentlyContinue)) { Set-ReactionPulse 1.03 140 }
}

function Invoke-PudgePostMealPleasedReaction {
    param([bool]$ShowSparkle = $true)
    if ($null -ne (Get-Command Set-Anim -ErrorAction SilentlyContinue)) {
        $script:postMealSuppressAnimationCleanup = $true
        try {
            Set-Anim "smiling"
            if ($null -ne (Get-Command Set-PudgeMood -ErrorAction SilentlyContinue)) { Set-PudgeMood "happy" }
            if ($null -ne (Get-Command Lock-PudgeAnimation -ErrorAction SilentlyContinue)) {
                Lock-PudgeAnimation ([Math]::Max(300, [int]$postMealCompletionReactionDurationMs - 80))
            }
            if ($null -ne (Get-Command Set-ReactionPulse -ErrorAction SilentlyContinue)) { Set-ReactionPulse 1.06 180 }
            if ($null -ne $petSettleTimer) {
                $petSettleTimer.Stop()
                $petSettleTimer.Interval = [Math]::Max(400, [int]$postMealCompletionReactionDurationMs)
                $petSettleTimer.Start()
            }
        } finally {
            $script:postMealSuppressAnimationCleanup = $false
        }
    }
    if ($ShowSparkle) {
        $script:postMealSparkleUntil = [DateTime]::Now.AddMilliseconds(900)
        if ($null -ne $script:postMealEffectTimer) { $script:postMealEffectTimer.Start() }
    }
}

function Complete-PudgePostMealCleaning {
    if ($script:postMealCleaningCompleted -or -not $script:postMealMessyActive) { return $false }
    $script:postMealCleaningCompleted = $true
    $script:postMealMessyActive = $false
    $script:postMealNapkinDragging = $false
    $script:postMealNapkinHovered = $false
    $script:postMealNapkinInsideMouth = $false
    $script:postMealInteractionQuietUntil = [DateTime]::Now.AddMilliseconds(1200)
    if ($null -ne $script:postMealTimeoutTimer) { $script:postMealTimeoutTimer.Stop() }
    if ($null -ne $script:postMealNapkinReleaseTimer) { $script:postMealNapkinReleaseTimer.Stop() }
    if ($null -ne $form -and -not $form.IsDisposed) { $form.Capture = $false }
    Set-PudgePostMealNapkinCursor
    Invoke-PudgePostMealPleasedReaction $true
    Invoke-PudgeOptionalSoundEvent "pudge_cleaned_after_eating" | Out-Null
    Request-PudgePostMealRedraw
    return $true
}

function Test-PudgePostMealNapkinHit {
    param([System.Drawing.Point]$ClientPoint)
    if (-not $script:postMealMessyActive) { return $false }
    $point = ConvertTo-PudgePostMealBasePoint $ClientPoint
    $bounds = Get-PudgePostMealNapkinRectangle $true
    $bounds.Inflate(7.0, 7.0)
    return $bounds.Contains($point)
}

function Start-PudgePostMealNapkinDrag {
    param([System.Drawing.Point]$ClientPoint)
    if (-not (Test-PudgePostMealNapkinHit $ClientPoint)) { return $false }
    $script:postMealNapkinDragging = $true
    $script:postMealNapkinHovered = $true
    $script:postMealNapkinInsideMouth = $false
    # WinForms raises DoubleClick after the second napkin click. Keep that
    # synthetic click from falling through to Pudge's love/inspect reaction.
    $script:postMealNapkinSuppressDoubleClickUntil = [DateTime]::Now.AddMilliseconds(550)
    $script:postMealInteractionQuietUntil = [DateTime]::Now.AddMilliseconds(1200)
    Set-PudgePostMealNapkinCursor
    if ($null -ne $form -and -not $form.IsDisposed) { $form.Capture = $true }
    if ($null -ne $script:postMealNapkinReleaseTimer) { $script:postMealNapkinReleaseTimer.Start() }
    Update-PudgePostMealNapkinDrag $ClientPoint | Out-Null
    return $true
}

function Update-PudgePostMealNapkinDrag {
    param([System.Drawing.Point]$ClientPoint)
    if (-not $script:postMealNapkinDragging) { return $false }
    $point = ConvertTo-PudgePostMealBasePoint $ClientPoint
    $x = [Math]::Max(15, [Math]::Min($cellW - 15, $point.X))
    $y = [Math]::Max(16, [Math]::Min($cellH - 16, $point.Y))
    $script:postMealNapkinCenter = [System.Drawing.PointF]::new([single]$x, [single]$y)
    $script:postMealInteractionQuietUntil = [DateTime]::Now.AddMilliseconds(750)

    $mouth = Get-PudgePostMealMouthPosition
    $radius = [Math]::Max(12.0, [double]$postMealNapkinCollisionSize / 2.0)
    $insideMouth = Test-PudgePostMealCircleCollision $x $y $radius $mouth.X $mouth.Y 24 18
    if ($insideMouth -and -not $script:postMealNapkinInsideMouth) {
        $script:postMealNapkinInsideMouth = $true
        $script:postMealHasBeenWiped = $true
        $script:postMealMouthWipeTouches += 1
        Add-PudgePostMealPuff $mouth.X $mouth.Y
        Invoke-PudgePostMealMouthReaction
        if ($script:postMealMouthWipeTouches -ge 2) {
            Complete-PudgePostMealCleaning | Out-Null
            return $true
        }
    } elseif (-not $insideMouth) {
        $script:postMealNapkinInsideMouth = $false
    }

    Request-PudgePostMealRedraw
    return $true
}

function Stop-PudgePostMealNapkinDrag {
    if (-not $script:postMealNapkinDragging) { return $false }
    $didWipe = $script:postMealHasBeenWiped
    $script:postMealNapkinDragging = $false
    $script:postMealNapkinHovered = $false
    $script:postMealNapkinInsideMouth = $false
    $script:postMealInteractionQuietUntil = [DateTime]::Now.AddMilliseconds(1200)
    if ($null -ne $script:postMealNapkinReleaseTimer) { $script:postMealNapkinReleaseTimer.Stop() }
    if ($null -ne $form -and -not $form.IsDisposed) { $form.Capture = $false }
    Set-PudgePostMealNapkinCursor
    if ($didWipe -and $script:postMealMessyActive) {
        Complete-PudgePostMealCleaning | Out-Null
    } else {
        $script:postMealNapkinCenter = [System.Drawing.PointF]::new(244.0, 151.0)
        Request-PudgePostMealRedraw
    }
    return $true
}

function Update-PudgePostMealNapkinHover {
    param([System.Drawing.Point]$ClientPoint)
    if ($script:postMealNapkinDragging) { return $true }
    $hovered = Test-PudgePostMealNapkinHit $ClientPoint
    if ($hovered) { $script:postMealInteractionQuietUntil = [DateTime]::Now.AddMilliseconds(500) }
    if ($hovered -ne $script:postMealNapkinHovered) {
        $script:postMealNapkinHovered = $hovered
        Set-PudgePostMealNapkinCursor
        Request-PudgePostMealRedraw
    }
    return $hovered
}

function Clear-PudgePostMealNapkinHover {
    if ($script:postMealNapkinDragging -or -not $script:postMealNapkinHovered) { return }
    $script:postMealNapkinHovered = $false
    Set-PudgePostMealNapkinCursor
    Request-PudgePostMealRedraw
}

function Invoke-PudgePostMealMessTimeout {
    $hadMess = $script:postMealMessyActive
    Clear-PudgePostMealMess "timeout"
    if ($hadMess -and $postMealSelfCleanAnimationEnabled) { Invoke-PudgePostMealPleasedReaction $false }
}

function Handle-PudgePostMealAnimationChange {
    param([string]$Name)
    if (-not $postMealWipeMouthEnabled -or $script:postMealSuppressAnimationCleanup) { return }
    $quietAnimations = @("idle", "noticeCenter", "noticeLeft", "noticeRight", "noticeUp", "noticeDown")
    if (-not [string]::IsNullOrWhiteSpace($script:postMealPendingAnim)) {
        if ($Name -ne $script:postMealPendingAnim -and $Name -notin $quietAnimations) { Clear-PudgePostMealMess "animation" }
        return
    }
    if ($script:postMealMessyActive -and $Name -notin $quietAnimations) { Clear-PudgePostMealMess "animation" }
}

function Draw-PudgePixelPattern {
    param(
        [string[]]$Rows,
        [double]$CenterX,
        [double]$CenterY,
        [hashtable]$Palette,
        [double]$PixelSize = 2.0
    )
    if ($Rows.Count -eq 0) { return }
    $scaleX = $script:renderW / [double]$cellW
    $scaleY = $script:renderH / [double]$cellH
    $columns = ($Rows | Measure-Object -Property Length -Maximum).Maximum
    $pixelW = [Math]::Max(1, [int][Math]::Round($PixelSize * $scaleX))
    $pixelH = [Math]::Max(1, [int][Math]::Round($PixelSize * $scaleY))
    $originX = [int][Math]::Round($CenterX * $scaleX) - [int][Math]::Floor(($columns * $pixelW) / 2.0)
    $originY = [int][Math]::Round($CenterY * $scaleY) - [int][Math]::Floor(($Rows.Count * $pixelH) / 2.0)
    $brushes = @{}
    try {
        foreach ($key in $Palette.Keys) { $brushes[$key] = [System.Drawing.SolidBrush]::new($Palette[$key]) }
        for ($rowIndex = 0; $rowIndex -lt $Rows.Count; $rowIndex++) {
            $row = $Rows[$rowIndex]
            for ($column = 0; $column -lt $row.Length; $column++) {
                $key = $row[$column].ToString()
                if ($key -eq "." -or -not $brushes.ContainsKey($key)) { continue }
                $script:gfx.FillRectangle($brushes[$key], $originX + ($column * $pixelW), $originY + ($rowIndex * $pixelH), $pixelW, $pixelH)
            }
        }
    } finally {
        foreach ($brush in $brushes.Values) { $brush.Dispose() }
    }
}

function Draw-PudgePostMealNapkin {
    if ($null -eq $script:postMealNapkinImage) { return }
    $napkin = Get-PudgePostMealNapkinRectangle $true
    $scaleX = $script:renderW / [double]$cellW
    $scaleY = $script:renderH / [double]$cellH
    $destination = [System.Drawing.Rectangle]::new(
        [int][Math]::Round($napkin.X * $scaleX),
        [int][Math]::Round($napkin.Y * $scaleY),
        [Math]::Max(1, [int][Math]::Round($napkin.Width * $scaleX)),
        [Math]::Max(1, [int][Math]::Round($napkin.Height * $scaleY))
    )
    $source = [System.Drawing.Rectangle]::new(0, 0, $script:postMealNapkinImage.Width, $script:postMealNapkinImage.Height)
    $script:gfx.DrawImage($script:postMealNapkinImage, $destination, $source, [System.Drawing.GraphicsUnit]::Pixel)
}

function Draw-PudgePostMealOverlay {
    if (-not $postMealWipeMouthEnabled -or $null -eq $script:gfx) { return }
    $scaleX = $script:renderW / [double]$cellW
    $scaleY = $script:renderH / [double]$cellH
    $graphicsState = $script:gfx.Save()
    $script:gfx.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
    $script:gfx.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $script:gfx.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    try {
        $now = [DateTime]::Now
        foreach ($puff in @($script:postMealPuffs.ToArray())) {
            if ($puff.ExpiresAt -le $now) { continue }
            $px = [int][Math]::Round($puff.X * $scaleX)
            $py = [int][Math]::Round($puff.Y * $scaleY)
            $brush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(170, 255, 239, 224))
            try {
                $script:gfx.FillRectangle($brush, $px - 5, $py - 2, 3, 3)
                $script:gfx.FillRectangle($brush, $px + 2, $py - 5, 3, 3)
                $script:gfx.FillRectangle($brush, $px + 5, $py + 1, 2, 2)
            } finally {
                $brush.Dispose()
            }
        }

        if ($script:postMealMessyActive) { Draw-PudgePostMealNapkin }

        if ($script:postMealSparkleUntil -gt $now) {
            $sparklePattern = @("...Y...", "...Y...", ".YYYYY.", "YYYYYYY", ".YYYYY.", "...Y...", "...Y...")
            $sparklePalette = @{ Y = [System.Drawing.Color]::FromArgb(255, 255, 226, 92) }
            Draw-PudgePixelPattern $sparklePattern 173 91 $sparklePalette 1.5
        }
    } finally {
        $script:gfx.Restore($graphicsState)
    }
}

function Initialize-PudgePostMealMess {
    if ($null -ne $script:postMealFinishTimer) { return }

    $script:postMealFinishTimer = New-Object System.Windows.Forms.Timer
    $script:postMealFinishTimer.Add_Tick({
        $script:postMealFinishTimer.Stop()
        Complete-PudgePostMealMessAfterEating | Out-Null
    })

    $script:postMealTimeoutTimer = New-Object System.Windows.Forms.Timer
    $script:postMealTimeoutTimer.Interval = [Math]::Max(1000, [int]$postMealMessyMouthTimeoutMs)
    $script:postMealTimeoutTimer.Add_Tick({ Invoke-PudgePostMealMessTimeout })

    $script:postMealEffectTimer = New-Object System.Windows.Forms.Timer
    $script:postMealEffectTimer.Interval = 90
    $script:postMealEffectTimer.Add_Tick({
        $now = [DateTime]::Now
        for ($index = $script:postMealPuffs.Count - 1; $index -ge 0; $index--) {
            if ($script:postMealPuffs[$index].ExpiresAt -le $now) { $script:postMealPuffs.RemoveAt($index) }
        }
        if ($script:postMealPuffs.Count -eq 0 -and $script:postMealSparkleUntil -le $now) { $script:postMealEffectTimer.Stop() }
        Request-PudgePostMealRedraw
    })

    $script:postMealNapkinReleaseTimer = New-Object System.Windows.Forms.Timer
    $script:postMealNapkinReleaseTimer.Interval = 45
    $script:postMealNapkinReleaseTimer.Add_Tick({
        if (-not $script:postMealNapkinDragging) {
            $script:postMealNapkinReleaseTimer.Stop()
        } elseif ([System.Windows.Forms.Control]::MouseButtons -ne [System.Windows.Forms.MouseButtons]::Left) {
            Stop-PudgePostMealNapkinDrag | Out-Null
        }
    })
}

function Stop-PudgePostMealMessTimers {
    foreach ($timer in @($script:postMealFinishTimer, $script:postMealTimeoutTimer, $script:postMealEffectTimer, $script:postMealNapkinReleaseTimer)) {
        if ($null -ne $timer) { $timer.Stop(); $timer.Dispose() }
    }
    foreach ($image in @($script:postMealMessySheets.Values) + @($script:postMealNapkinImage)) {
        if ($null -ne $image) { $image.Dispose() }
    }
    foreach ($variantSet in $script:postMealMessyVariantSheets.Values) {
        foreach ($image in $variantSet.Values) {
            if ($null -ne $image) { $image.Dispose() }
        }
    }
    $script:postMealMessySheet = $null
    $script:postMealNapkinImage = $null
}
