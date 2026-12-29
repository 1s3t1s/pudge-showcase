Initialize-PudgePostMealMess

function Get-PudgeTimeLine {
    $hour = (Get-Date).Hour

    if ($hour -ge 5 -and $hour -lt 12) {
        return Get-PudgeLine $pudgeLines.morning
    }

    if ($hour -ge 12 -and $hour -lt 14) {
        return Get-PudgeLine $pudgeLines.noon
    }

    if ($hour -ge 14 -and $hour -lt 18) {
        return Get-PudgeLine $pudgeLines.afternoon
    }

    if ($hour -ge 18 -and $hour -lt 22) {
        return Get-PudgeLine $pudgeLines.evening
    }

    return ""
}

function Get-PudgeDailyReminderLine {
    $script:bedtimeReminderAt = $null
    $now = Get-Date
    $hour = $now.Hour

    if ($hour -ge 7 -and $hour -lt 11 -and ($now - $script:lastMorningReminderAt).TotalMilliseconds -ge $dailyReminderCooldownMs) {
        $script:lastMorningReminderAt = $now
        return Get-PudgeLine $pudgeLines.morning
    }

    if ($hour -ge 11 -and $hour -lt 14 -and ($now - $script:lastLunchReminderAt).TotalMilliseconds -ge $dailyReminderCooldownMs) {
        $script:lastLunchReminderAt = $now
        return Get-PudgeLine $pudgeLines.lunchReminder
    }

    if ($hour -ge 18 -and $hour -lt 21 -and ($now - $script:lastDinnerReminderAt).TotalMilliseconds -ge $dailyReminderCooldownMs) {
        $script:lastDinnerReminderAt = $now
        return Get-PudgeLine $pudgeLines.dinnerReminder
    }

    if (($hour -ge 22 -or $hour -lt 7) -and ($now - $script:lastSleepReminderAt).TotalMilliseconds -ge $dailyReminderCooldownMs) {
        $script:lastSleepReminderAt = $now
        $script:bedtimeReminderAt = $now
        return Get-PudgeLine $pudgeLines.sleepReminder
    }

    return ""
}

function Test-PudgeAnimationLocked {
    return ($null -ne $script:pillowTrip -or [DateTime]::Now -lt $script:animationLockUntil)
}

function Lock-PudgeAnimation {
    param([int]$DurationMs)

    $script:animationLockUntil = [DateTime]::Now.AddMilliseconds($DurationMs)
}

function Set-Anim {
    param([string]$Name)

    if ($script:pillowTrip) { Stop-PudgePillow }
    Handle-PudgePostMealAnimationChange $Name
    if (-not $anims.ContainsKey($Name)) { $Name = "idle" }
    $script:oneShotAnim = ""
    $script:oneShotAfterAnim = ""
    $script:oneShotReverse = $false
    $script:currentAnim = $Name
    $script:frame = 0
    Draw-Frame $script:currentAnim $script:frame
    $animTimer.Interval = $anims[$script:currentAnim].durations[0]
}

function Start-OneShotAnim {
    param(
        [string]$Name,
        [string]$AfterAnim,
        [bool]$Reverse = $false
    )

    if ($script:pillowTrip) { Stop-PudgePillow }
    Handle-PudgePostMealAnimationChange $Name
    if (-not $anims.ContainsKey($Name)) { return }
    if (-not $anims.ContainsKey($AfterAnim)) { $AfterAnim = "idle" }

    $anim = $anims[$Name]
    $script:oneShotAnim = $Name
    $script:oneShotAfterAnim = $AfterAnim
    $script:oneShotReverse = $Reverse
    $script:currentAnim = $Name
    $script:frame = if ($Reverse) { $anim.frames - 1 } else { 0 }
    Draw-Frame $script:currentAnim $script:frame
    $animTimer.Interval = $anim.durations[$script:frame % $anim.durations.Count]
    Lock-PudgeAnimation (Get-AnimDurationMs $Name)
}

function Get-AnimDurationMs {
    param([string]$Name)

    if (-not $anims.ContainsKey($Name)) { return 0 }

    $total = 0
    foreach ($duration in $anims[$Name].durations) {
        $total += [int]$duration
    }
    return $total
}

function Keep-On-Screen {
    if ($script:isEdgeHiding) { return }

    $area = [System.Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    $form.Left = [Math]::Max($area.Left, [Math]::Min($area.Right - $script:renderW, $form.Left))
    $form.Top = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $script:renderH, $form.Top))
}

function Get-PudgeEdgeSide {
    param([System.Drawing.Point]$Point = [System.Windows.Forms.Cursor]::Position)

    $area = [System.Windows.Forms.Screen]::FromPoint($Point).WorkingArea
    $edgeMargin = $edgeCursorLatchMargin

    $distances = @(
        @{ side = "left"; value = [Math]::Abs($Point.X - $area.Left) },
        @{ side = "right"; value = [Math]::Abs($area.Right - $Point.X) },
        @{ side = "top"; value = [Math]::Abs($Point.Y - $area.Top) },
        @{ side = "bottom"; value = [Math]::Abs($area.Bottom - $Point.Y) }
    )

    $nearest = $distances | Sort-Object value | Select-Object -First 1
    if ($nearest.value -le $edgeMargin) {
        return $nearest.side
    }

    return ""
}

function Get-PudgeClampedEdgeSide {
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $edgeSlack = $edgeClampLatchSlack
    $leftDistance = [Math]::Abs($form.Left - $area.Left)
    $rightDistance = [Math]::Abs(($form.Left + $script:renderW) - $area.Right)
    $topDistance = [Math]::Abs($form.Top - $area.Top)
    $bottomDistance = [Math]::Abs(($form.Top + $script:renderH) - $area.Bottom)

    $edges = @(
        @{ side = "left"; value = $leftDistance },
        @{ side = "right"; value = $rightDistance },
        @{ side = "top"; value = $topDistance },
        @{ side = "bottom"; value = $bottomDistance }
    )

    $nearest = $edges | Sort-Object value | Select-Object -First 1
    if ($nearest.value -le $edgeSlack) {
        return $nearest.side
    }

    return ""
}

function Get-PudgeNearWindowEdgeSide {
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $edgeSlack = $edgeWindowLatchSlack

    $edges = @(
        @{ side = "left"; value = [Math]::Abs($form.Left - $area.Left) },
        @{ side = "right"; value = [Math]::Abs(($form.Left + $script:renderW) - $area.Right) },
        @{ side = "top"; value = [Math]::Abs($form.Top - $area.Top) },
        @{ side = "bottom"; value = [Math]::Abs(($form.Top + $script:renderH) - $area.Bottom) }
    )

    $nearest = $edges | Sort-Object value | Select-Object -First 1
    if ($nearest.value -le $edgeSlack) {
        return $nearest.side
    }

    return ""
}

function Get-PudgeDraggedEdgeSide {
    param(
        [double]$DesiredLeft,
        [double]$DesiredTop
    )

    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $overflow = @(
        @{ side = "left"; value = [Math]::Max(0, $area.Left - $DesiredLeft) },
        @{ side = "right"; value = [Math]::Max(0, ($DesiredLeft + $script:renderW) - $area.Right) },
        @{ side = "top"; value = [Math]::Max(0, $area.Top - $DesiredTop) },
        @{ side = "bottom"; value = [Math]::Max(0, ($DesiredTop + $script:renderH) - $area.Bottom) }
    )

    $strongest = $overflow | Sort-Object value -Descending | Select-Object -First 1
    if ($strongest.value -ge $edgeOverflowLatchPixels) {
        return $strongest.side
    }

    return ""
}

function Get-PudgeDragIntentEdgeSide {
    $pos = [System.Windows.Forms.Cursor]::Position
    $dx = $pos.X - $script:dragStart.X
    $dy = $pos.Y - $script:dragStart.Y

    if ([Math]::Abs($dx) -lt 12 -and [Math]::Abs($dy) -lt 12) {
        return ""
    }

    if ([Math]::Abs($dx) -ge [Math]::Abs($dy)) {
        if ($dx -lt 0) { return "left" }
        return "right"
    }

    if ($dy -lt 0) { return "top" }
    return "bottom"
}

function Test-PudgePointNearEdge {
    param(
        [string]$Side,
        [System.Drawing.Point]$Point = [System.Windows.Forms.Cursor]::Position
    )

    if ($Side -eq "") { return $false }

    $area = [System.Windows.Forms.Screen]::FromPoint($Point).WorkingArea
    $edgeMargin = $edgeIntentLatchMargin

    if ($Side -eq "left") { return ([Math]::Abs($Point.X - $area.Left) -le $edgeMargin) }
    if ($Side -eq "right") { return ([Math]::Abs($area.Right - $Point.X) -le $edgeMargin) }
    if ($Side -eq "top") { return ([Math]::Abs($Point.Y - $area.Top) -le $edgeMargin) }
    if ($Side -eq "bottom") { return ([Math]::Abs($area.Bottom - $Point.Y) -le $edgeMargin) }

    return $false
}

function Test-PudgeDragMayLatchEdge {
    param([string]$Side)

    if ($Side -eq "") { return $false }
    if ($script:dragStartedFromEdgeSide -eq "") { return $true }
    if ($Side -ne $script:dragStartedFromEdgeSide) { return $true }

    $intentEdgeSide = Get-PudgeDragIntentEdgeSide
    return ($intentEdgeSide -eq $Side -and (Test-PudgePointNearEdge $Side))
}

function Get-PudgeEdgeVisiblePixels {
    if ($script:edgeHideSide -eq "left" -or $script:edgeHideSide -eq "right") {
        return [int][Math]::Round($script:renderW * $script:edgePeekFraction)
    }

    return [int][Math]::Round($script:renderH * $script:edgePeekFraction)
}

function Set-PudgeEdgePosition {
    param([int]$VisiblePixels)

    if ($script:edgeHideSide -eq "") { return }

    $screenPoint = [System.Drawing.Point]::new(
        [Math]::Max(-32000, [Math]::Min(32000, $form.Left + ($script:renderW / 2))),
        [Math]::Max(-32000, [Math]::Min(32000, $form.Top + ($script:renderH / 2)))
    )
    $area = [System.Windows.Forms.Screen]::FromPoint($screenPoint).WorkingArea
    $edgeSize = if ($script:edgeHideSide -eq "left" -or $script:edgeHideSide -eq "right") { $script:renderW } else { $script:renderH }
    $visible = [Math]::Max(32, [Math]::Min($edgeSize - 8, $VisiblePixels))

    if ($script:edgeHideSide -eq "left") {
        $form.Left = [int]($area.Left - $script:renderW + $visible)
        $form.Top = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $script:renderH, $form.Top))
    } elseif ($script:edgeHideSide -eq "right") {
        $form.Left = [int]($area.Right - $visible)
        $form.Top = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $script:renderH, $form.Top))
    } elseif ($script:edgeHideSide -eq "top") {
        $form.Top = [int]($area.Top - $script:renderH + $visible)
        $form.Left = [Math]::Max($area.Left, [Math]::Min($area.Right - $script:renderW, $form.Left))
    } elseif ($script:edgeHideSide -eq "bottom") {
        $form.Top = [int]($area.Bottom - $visible)
        $form.Left = [Math]::Max($area.Left, [Math]::Min($area.Right - $script:renderW, $form.Left))
    }

    Update-Layered-Bitmap $script:frameBitmap
}

function Stop-PudgeEdgeLatch {
    $edgeLatchTimer.Stop()
    $script:edgeLatchSide = ""
    $script:edgeLatchTicksRemaining = 0
}

function Get-PudgeEdgeWalkAnim {
    param([string]$Side)

    if ($Side -eq "left") { return "runLeft" }
    if ($Side -eq "right") { return "runRight" }

    $area = [System.Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    $centerX = $form.Left + ($script:renderW / 2)
    if ($centerX -lt ($area.Left + ($area.Width / 2))) {
        return "runLeft"
    }

    return "runRight"
}

function Move-PudgeTowardEdge {
    param([string]$Side)

    $area = [System.Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    if ($Side -eq "left") {
        $form.Left = [int][Math]::Max($area.Left, $form.Left - $edgeLatchWalkStepPx)
    } elseif ($Side -eq "right") {
        $form.Left = [int][Math]::Min($area.Right - $script:renderW, $form.Left + $edgeLatchWalkStepPx)
    } elseif ($Side -eq "top") {
        $form.Top = [int][Math]::Max($area.Top, $form.Top - $edgeLatchWalkStepPx)
    } elseif ($Side -eq "bottom") {
        $form.Top = [int][Math]::Min($area.Bottom - $script:renderH, $form.Top + $edgeLatchWalkStepPx)
    }

    Update-Layered-Bitmap $script:frameBitmap
    Position-PudgeButtons
}

function Start-PudgeEdgeLatch {
    param([string]$Side)

    if ($Side -eq "") { return $false }
    if ($script:isEdgeHiding) { return $false }

    $script:edgeLatchSide = $Side
    $script:edgeLatchTicksRemaining = $edgeLatchWalkTicks
    $script:moving = $false
    $moveTimer.Stop()
    $ambientSettleTimer.Stop()
    $petSettleTimer.Stop()
    $edgePeekTimer.Stop()
    Set-PudgeMood "curious"
    Lock-PudgeAnimation (($edgeLatchWalkIntervalMs * $edgeLatchWalkTicks) + 250)
    Set-Anim (Get-PudgeEdgeWalkAnim $Side)
    $buttonForm.Hide()
    $edgeLatchTimer.Interval = $edgeLatchWalkIntervalMs
    $edgeLatchTimer.Start()
    return $true
}

function Hide-PudgeAtEdge {
    param([string]$Side)

    if ($Side -eq "") { return $false }

    Stop-PudgeEdgeLatch
    $script:isEdgeHiding = $true
    $script:edgeHideSide = $Side
    $script:moving = $false
    $moveTimer.Stop()
    $ambientSettleTimer.Stop()
    $petSettleTimer.Stop()
    $edgePeekTimer.Stop()
    Set-PudgeMood "curious"
    Set-Anim "idle"
    Set-PudgeEdgePosition (Get-PudgeEdgeVisiblePixels)
    $buttonForm.Hide()
    $now = [DateTime]::Now
    $script:lastEdgeSpeechAt = $now
    $script:edgePeekSpeechAllowedAt = $now.AddMilliseconds($edgePeekSpeechDelayMs)
    Show-PudgeSpeech (Get-PudgeLine $pudgeLines.hide)
    $edgePeekTimer.Interval = 1800
    $edgePeekTimer.Start()
    return $true
}

function Peek-PudgeFromEdge {
    if (-not $script:isEdgeHiding) { return }

    $edgePeekTimer.Stop()
    Set-PudgeEdgePosition (Get-PudgeEdgeVisiblePixels)
    if ($script:currentAnim -ne "idle") {
        Set-Anim "idle"
    }

    $now = [DateTime]::Now
    if ($now -lt $script:edgePeekSpeechAllowedAt) {
        $edgePeekTimer.Interval = 1800
        $edgePeekTimer.Start()
        return
    }

    if (($now - $script:lastEdgeSpeechAt).TotalMilliseconds -lt $edgePeekSpeechCooldownMs) {
        $edgePeekTimer.Interval = 1800
        $edgePeekTimer.Start()
        return
    }

    if ((Get-Random -Minimum 0 -Maximum 100) -lt 35) {
        $script:lastEdgeSpeechAt = $now
        $script:edgePeekSpeechAllowedAt = $now.AddMilliseconds($edgePeekSpeechCooldownMs)
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.peek)
    }

    $edgePeekTimer.Interval = 1800
    $edgePeekTimer.Start()
}

function Reveal-PudgeFromEdge {
    param([bool]$Talk = $true)

    if (-not $script:isEdgeHiding) { return }

    $side = $script:edgeHideSide
    $script:isEdgeHiding = $false
    $script:edgeHideSide = ""
    $script:edgePeekSpeechAllowedAt = [DateTime]::MinValue
    $edgePeekTimer.Stop()

    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    if ($side -eq "left") {
        $form.Left = $area.Left
    } elseif ($side -eq "right") {
        $form.Left = $area.Right - $script:renderW
    } elseif ($side -eq "top") {
        $form.Top = $area.Top
    } elseif ($side -eq "bottom") {
        $form.Top = $area.Bottom - $script:renderH
    }

    Keep-On-Screen
    Draw-Frame $script:currentAnim $script:frame
    if (-not $buttonForm.Visible) {
        if (-not $script:gameMode) { $buttonForm.Show() }
    }
    Position-PudgeButtons
    Set-PudgeMood "happy"
    Set-Anim "jumping"
    Set-ReactionPulse 1.08 210
    if ($Talk) {
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.return)
    }
    $petSettleTimer.Stop()
    $petSettleTimer.Interval = 1300
    $petSettleTimer.Start()
}

function Move-Pudge-To-Center {
    if ($script:pillowTrip) { Stop-PudgePillow }
    if ($script:isEdgeHiding) { Reveal-PudgeFromEdge $false }
    if ($script:isAsleep) { Wake-Pudge }
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $form.Left = $area.Left + (($area.Width - $script:renderW) / 2)
    $form.Top = $area.Top + (($area.Height - $script:renderH) / 2)
    Stop-Walk
    Set-Anim "waving"
    Position-PudgeButtons
    Request-PudgeStateSave
}

function Keep-PudgeButtonFormOnScreen {
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $buttonX = $buttonForm.Left
    $buttonY = $buttonForm.Top
    $buttonX = [Math]::Max($area.Left, [Math]::Min($area.Right - $buttonForm.Width, $buttonX))
    $buttonY = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $buttonForm.Height, $buttonY))

    $buttonForm.Left = $buttonX
    $buttonForm.Top = $buttonY
}

function Position-PudgeButtons {
    if (-not $buttonForm.Visible) { return }

    if ($script:buttonUiCollapsed -and $script:buttonUiManualFoldedPosition) {
        Keep-PudgeButtonFormOnScreen
        return
    }

    $buttonX = [int]($form.Left + ($script:renderW / 2) - ($buttonForm.Width / 2))
    $buttonY = [int]($form.Top + $script:renderH + 8)

    $area = [System.Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    if ($buttonY + $buttonForm.Height -gt $area.Bottom) {
        $buttonY = [int]($form.Top - $buttonForm.Height - 8)
    }

    $buttonForm.Left = [Math]::Max($area.Left, [Math]::Min($area.Right - $buttonForm.Width, $buttonX))
    $buttonForm.Top = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $buttonForm.Height, $buttonY))
}

function Stop-Walk {
    $script:moving = $false
    $moveTimer.Stop()
    if ($script:isEdgeHiding) { return }
    if ($script:isFocusMode) {
        Set-Anim "focus"
    } else {
        Set-Anim "idle"
    }
}

function Start-Walk {
    if ($script:foodTarget.Phase -in @('peek','sneak','caught','pickup','sniff') -and -not $script:isFocusMode -and -not $script:isEdgeHiding) { return }
    if ($script:pudgeHidden) { return }
    if ($script:isEdgeHiding) { return }
    if ($script:edgeLatchSide -ne "") { return }
    if ($script:isAsleep) { return }
    if ($script:isFocusMode) { return }
    if ($script:dragging) { return }
    if ([DateTime]::Now -lt $script:wakeGraceUntil) { return }
    $script:moving = $true
    $script:dir = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { -1 } else { 1 }
    Set-Anim $(if ($script:dir -gt 0) { "runRight" } else { "runLeft" })
    $moveTimer.Start()
}

function Test-PudgeSleepingSnoutPoint {
    param([Drawing.Point]$Point)

    $x = $Point.X * $cellW / $script:renderW
    $y = $Point.Y * $cellH / $script:renderH
    $dx = ($x - 115.0) / 26.0
    $dy = ($y - 154.0) / 18.0
    return ($dx * $dx + $dy * $dy) -le 1.0
}

function Test-PudgeSleepingSnoutHover {
    param([Drawing.Point]$Point)

    if (-not $script:isAsleep -or -not $script:sleepSnoutTuckSheet) { return $false }
    if ($script:gameMode -or $script:pudgeHidden -or $script:isEdgeHiding -or $script:mouseDown -or $script:dragging) { return $false }
    return Test-PudgeSleepingSnoutPoint $Point
}

function Sleep-Pudge {
    $script:pillowReminderCount = 0
    if ($script:pillowTrip) { Stop-PudgePillow }
    if ($script:isFocusMode) { Stop-PudgeFocus $false }
    $script:isAsleep = $true
    $script:moving = $false
    $moveTimer.Stop()
    $behaviorTimer.Stop()
    $hungerTimer.Stop()
    $ambientSettleTimer.Stop()
    $petSettleTimer.Stop()
    $petBurstResetTimer.Stop()
    $speechTimer.Stop()
    $speechForm.Hide()
    $sleepItem.Text = "Wake"
    $sleepButton.Text = "Wake"
    Set-PudgeMood "sleepy"
    Start-OneShotAnim "cozySleep" "cozyBlanket" $false
    Request-PudgeStateSave
}

function Wake-Pudge {
    param([string]$BiscuitRemark)
    if (-not $script:isAsleep) { return }
    $script:isAsleep = $false
    $sleepItem.Text = "Sleep here"
    $sleepButton.Text = "Sleep"
    $script:wakeGraceUntil = [DateTime]::Now.AddSeconds(3)
    Set-PudgeMood "curious"
    Start-OneShotAnim "cozySleep" "idle" $true
    $behaviorTimer.Start()
    $hungerTimer.Start()
    if ($BiscuitRemark) {
        Show-PudgeSpeech $BiscuitRemark
    } else {
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.wake)
    }
    Request-PudgeStateSave
}

function Play-AmbientAnimation {
    param(
        [string]$Name,
        [int]$DurationMs
    )

    if (Test-PudgeAnimationLocked) { return }
    if ($script:isAsleep) { return }
    if ($script:isFocusMode -and $Name -ne "focus") { return }
    if ($script:edgeLatchSide -ne "") { return }
    if ($script:mouseDown -or $script:dragging) { return }

    $script:moving = $false
    $moveTimer.Stop()
    Set-Anim $Name

    $ambientSettleTimer.Stop()
    $ambientSettleTimer.Interval = $DurationMs
    $ambientSettleTimer.Start()
}

function Invoke-PudgeMoment {
    param(
        [string]$Anim,
        [string]$Text,
        [double]$Pulse = 1.06,
        [int]$PulseMs = 220,
        [int]$SettleMs = 1600,
        [string]$Mood = "curious"
    )

    if ($script:isAsleep) { return }

    Stop-Walk
    $ambientSettleTimer.Stop()
    Set-PudgeMood $Mood
    $script:eyeTrackingActive = $false
    Lock-PudgeAnimation ([Math]::Max(300, $SettleMs - 80))
    Set-Anim $Anim
    if ($Text -ne "") {
        Show-PudgeSpeech $Text
    }
    Set-ReactionPulse $Pulse $PulseMs

    $petSettleTimer.Stop()
    $petSettleTimer.Interval = $SettleMs
    $petSettleTimer.Start()
}

function Get-PudgeLandingReaction {
    $now = [DateTime]::Now
    $dragMs = [Math]::Max(1, ($now - $script:dragStartedAt).TotalMilliseconds)
    $speed = $script:dragTravel / $dragMs
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $nearEdge = (
        $form.Left -le ($area.Left + 12) -or
        $form.Top -le ($area.Top + 12) -or
        ($form.Left + $script:renderW) -ge ($area.Right - 12) -or
        ($form.Top + $script:renderH) -ge ($area.Bottom - 12)
    )

    if ($speed -gt 1.2 -or $script:dragTravel -gt 900) {
        return @{ anim = "startled"; text = (Get-PudgeLine $pudgeLines.toss); pulse = 1.14; ms = 190; settle = 1850; mood = "startled" }
    }

    if ($nearEdge) {
        return @{ anim = "curious"; text = (Get-PudgeLine $pudgeLines.edge); pulse = 1.06; ms = 230; settle = 1750; mood = "curious" }
    }

    return @{ anim = "jumping"; text = (Get-PudgeLine $pudgeLines.drag); pulse = 1.08; ms = 220; settle = 1300; mood = "curious" }
}

function Invoke-PudgeFeed {
    param(
        [string]$Anim,
        [string[]]$Lines,
        [int]$SettleMs,
        [int]$AffectionBonus = 1
    )

    $singlePassMs = Get-AnimDurationMs $Anim
    if ($singlePassMs -gt 0) {
        $SettleMs = [Math]::Min($SettleMs, [Math]::Max(300, $singlePassMs - 40))
    }

    if ($script:isEdgeHiding) { Reveal-PudgeFromEdge $false }
    if ($script:isAsleep) { Wake-Pudge }

    $script:moving = $false
    $moveTimer.Stop()
    $ambientSettleTimer.Stop()
    Set-PudgeScale ($script:scale + $feedGrowthScale)
    if ($script:hunger -lt 8) {
        $now = [DateTime]::Now
        $delayStart = if ($script:nextHungerTickAllowedAt -gt $now) { $script:nextHungerTickAllowedAt } else { $now }
        $script:nextHungerTickAllowedAt = $delayStart.AddMilliseconds($wellFedHungerDelayMs)
    }
    $script:hunger = 0
    $script:affection = [Math]::Min(20, $script:affection + $AffectionBonus)
    Set-PudgeMood "happy"
    Lock-PudgeAnimation ([Math]::Max(100, $SettleMs - 80))
    Set-Anim $Anim
    Show-PudgeSpeech (Get-PudgeLine $Lines)

    $petSettleTimer.Stop()
    $petSettleTimer.Interval = $SettleMs
    $petSettleTimer.Start()
    # All four treats can leave crumbs, whether chosen from the tray or the toolbar.
    Start-PudgePostMealMessAfterEating $Anim $SettleMs
}

function Update-PudgeButtonUiVisibility {
    $showMainButtons = -not $script:buttonUiCollapsed
    $buttonUiToggleButton.Text = if ($script:buttonUiCollapsed) { "+" } else { "-" }
    $buttonUiToggleButton.Width = if ($script:buttonUiCollapsed) { 34 } else { 34 }
    $buttonUiToggleButton.AccessibleDescription = if ($script:buttonUiCollapsed) { "Show buttons" } else { "Hide buttons" }

    $targetText = if ($script:focusGuardTargetProcessId -gt 0) { "Focus locked" } else { "Pick focus window" }
    $focusTargetLabel.Text = $targetText
    $focusTargetToolTip.SetToolTip($focusTargetLabel, $targetText)

    $feedButton.Visible = $showMainButtons
    $sleepButton.Visible = $showMainButtons
    $focusButton.Visible = $showMainButtons
    $focusStatusPanel.Visible = ($showMainButtons -and $script:isFocusMode)
    $focusTimerLabel.Visible = $focusStatusPanel.Visible
    $focusTargetLabel.Visible = $focusStatusPanel.Visible
    $focusDoneButton.Visible = ($showMainButtons -and $script:showFocusAnswerButtons)
    $focusStillButton.Visible = ($showMainButtons -and $script:showFocusAnswerButtons)
    Position-PudgeButtons
}

function Toggle-PudgeButtonUi {
    $script:buttonUiCollapsed = -not $script:buttonUiCollapsed
    if (-not $script:buttonUiCollapsed) {
        $script:buttonUiManualFoldedPosition = $false
    }
    Update-PudgeButtonUiVisibility
    Request-PudgeStateSave
}

function Hide-PudgeFocusAnswerButtons {
    $script:showFocusAnswerButtons = $false
    Update-PudgeButtonUiVisibility
}

function Show-PudgeFocusAnswerButtons {
    $script:showFocusAnswerButtons = $true
    Update-PudgeButtonUiVisibility
}

function Format-PudgeFocusRemaining {
    if (-not $script:isFocusMode) { return "25:00" }

    $remaining = $script:focusEndsAt - [DateTime]::Now
    if ($remaining.TotalSeconds -lt 0) {
        $remaining = [TimeSpan]::Zero
    }

    $totalMinutes = [Math]::Floor($remaining.TotalMinutes)
    return "{0:00}:{1:00}" -f $totalMinutes, $remaining.Seconds
}

function Update-PudgeFocusTimerDisplay {
    $focusTimerLabel.Text = Format-PudgeFocusRemaining
    Update-PudgeButtonUiVisibility
}

function Get-PudgeForegroundWindowInfo {
    $handle = [LayeredWindow]::GetForegroundWindow()
    if ($handle -eq [IntPtr]::Zero) { return $null }

    $processId = 0
    [LayeredWindow]::GetWindowThreadProcessId($handle, [ref]$processId) | Out-Null
    if ($processId -le 0) { return $null }

    # Compare handles and process IDs only during a focus session.
    return [pscustomobject]@{
        Handle = $handle
        ProcessId = [int]$processId
    }
}

function Test-PudgeFocusWindowIsSelf {
    param([object]$WindowInfo)

    if ($null -eq $WindowInfo) { return $true }
    if ([int]$WindowInfo.ProcessId -eq [int]$PID) { return $true }

    return $false
}

function Clear-PudgeFocusGuardTarget {
    $script:focusGuardTargetHandle = [IntPtr]::Zero
    $script:focusGuardTargetProcessId = 0
    $script:focusGuardDriftCount = 0
    $script:focusGuardLastDriftAt = [DateTime]::MinValue
    $script:focusGuardLastReturnAt = [DateTime]::MinValue
    $script:focusGuardLastTargetReminderAt = [DateTime]::MinValue
    Update-PudgeButtonUiVisibility
}

function Set-PudgeFocusGuardTarget {
    param([object]$WindowInfo)

    if ($null -eq $WindowInfo) { return $false }
    if (Test-PudgeFocusWindowIsSelf $WindowInfo) { return $false }

    $script:focusGuardTargetHandle = $WindowInfo.Handle
    $script:focusGuardTargetProcessId = [int]$WindowInfo.ProcessId
    $script:focusGuardDriftCount = 0
    $script:focusGuardLastDriftAt = [DateTime]::MinValue
    $script:focusGuardLastReturnAt = [DateTime]::MinValue
    Update-PudgeButtonUiVisibility

    Invoke-PudgeMoment "focus" (Get-PudgeLine $pudgeLines.focusGuardLocked) 1.03 180 1700 "curious"
    return $true
}

function Test-PudgeFocusWindowMatchesTarget {
    param([object]$WindowInfo)

    if ($null -eq $WindowInfo) { return $true }
    if (Test-PudgeFocusWindowIsSelf $WindowInfo) { return $true }
    if ($script:focusGuardTargetProcessId -le 0) { return $false }
    if ([int]$WindowInfo.ProcessId -eq [int]$script:focusGuardTargetProcessId) { return $true }
    if ($WindowInfo.Handle -eq $script:focusGuardTargetHandle) { return $true }

    return $false
}

function Start-PudgeFocusGuard {
    Clear-PudgeFocusGuardTarget
    Reset-PudgeFocusMouseIdleWatch
    $focusGuardTimer.Interval = $focusGuardCheckMs
    $focusGuardTimer.Start()
}

function Stop-PudgeFocusGuard {
    $focusGuardTimer.Stop()
    Clear-PudgeFocusGuardTarget
}

function Reset-PudgeFocusMouseIdleWatch {
    $script:focusLastMousePosition = [System.Windows.Forms.Cursor]::Position
    $script:focusLastMouseMovedAt = [DateTime]::Now
    $script:focusLastIdleAskAt = [DateTime]::MinValue
}

function Invoke-PudgeHeadbutt {
    if ($script:isEdgeHiding) { Reveal-PudgeFromEdge $false }
    if ($script:pudgeHidden) { Show-Pudge }
    if ($script:isAsleep) { Wake-Pudge }

    Stop-Walk
    $ambientSettleTimer.Stop()
    Invoke-PudgeMoment "focusKnock" (Get-PudgeLine $pudgeLines.focusStillHere) 1.05 180 2500 "curious"
}

function Update-PudgeFocusMouseIdleWatch {
    if (-not $script:isFocusMode -or $script:focusTimerCompleted) { return }

    $pos = [System.Windows.Forms.Cursor]::Position
    if ($script:focusLastMouseMovedAt -eq [DateTime]::MinValue) {
        $script:focusLastMousePosition = $pos
        $script:focusLastMouseMovedAt = [DateTime]::Now
        return
    }

    $dx = $pos.X - $script:focusLastMousePosition.X
    $dy = $pos.Y - $script:focusLastMousePosition.Y
    if (([Math]::Abs($dx) + [Math]::Abs($dy)) -gt 2) {
        $script:focusLastMousePosition = $pos
        $script:focusLastMouseMovedAt = [DateTime]::Now
        return
    }

    $now = [DateTime]::Now
    if (($now - $script:focusLastMouseMovedAt).TotalMilliseconds -lt $focusMouseIdleAskMs) { return }
    if (($now - $script:focusLastIdleAskAt).TotalMilliseconds -lt $focusMouseIdleRepeatMs) { return }
    if (Test-PudgeAnimationLocked) { return }

    $script:focusLastIdleAskAt = $now
    Invoke-PudgeHeadbutt
}

function Invoke-PudgeFocusGuardDrift {
    param([object]$WindowInfo)

    $now = [DateTime]::Now
    if (($now - $script:focusGuardLastDriftAt).TotalMilliseconds -lt $focusGuardDriftCooldownMs) { return }

    $script:focusGuardLastDriftAt = $now
    $script:focusGuardDriftCount += 1

    if ($script:isEdgeHiding) { Reveal-PudgeFromEdge $false }
    if ($script:pudgeHidden) { Show-Pudge }

    if ($script:focusGuardDriftCount -ge 3) {
        Show-PudgeFocusAnswerButtons
        Invoke-PudgeMoment "failed" (Get-PudgeLine $pudgeLines.focusDriftFirm) 1.12 220 2600 "startled"
        return
    }

    Invoke-PudgeMoment "startled" (Get-PudgeLine $pudgeLines.focusDrift) 1.08 190 2100 "startled"
}

function Update-PudgeFocusGuard {
    if (-not $script:isFocusMode -or $script:focusTimerCompleted) {
        $focusGuardTimer.Stop()
        return
    }

    $windowInfo = Get-PudgeForegroundWindowInfo
    if ($null -eq $windowInfo) { return }

    if ($script:focusGuardTargetProcessId -le 0) {
        if (Set-PudgeFocusGuardTarget $windowInfo) { return }

        $now = [DateTime]::Now
        if (($now - $script:focusGuardLastTargetReminderAt).TotalMilliseconds -ge $focusGuardTargetReminderMs) {
            $script:focusGuardLastTargetReminderAt = $now
            Show-PudgeSpeech (Get-PudgeLine $pudgeLines.focusGuardReady)
        }
        return
    }

    if (Test-PudgeFocusWindowMatchesTarget $windowInfo) {
        if ($script:focusGuardDriftCount -gt 0) {
            $now = [DateTime]::Now
            if (($now - $script:focusGuardLastReturnAt).TotalMilliseconds -ge $focusGuardReturnCooldownMs) {
                $script:focusGuardLastReturnAt = $now
                Invoke-PudgeMoment "smiling" (Get-PudgeLine $pudgeLines.focusBack) 1.04 180 1500 "happy"
            }
            $script:focusGuardDriftCount = 0
        }
        Update-PudgeFocusMouseIdleWatch
        return
    }

    Invoke-PudgeFocusGuardDrift $windowInfo
}

function Start-PudgeFocusTimer {
    $script:focusStartedAt = [DateTime]::Now
    $script:lastFocusCheckAt = [DateTime]::MinValue
    $script:focusEndsAt = $script:focusStartedAt.AddMinutes($focusPomodoroMinutes)
    $script:focusTimerCompleted = $false
    Update-PudgeFocusTimerDisplay
    $focusTimer.Start()
}

function Complete-PudgeFocusTimer {
    if (-not $script:isFocusMode) { return }
    if ($script:focusTimerCompleted) { return }

    $script:isFocusMode = $false
    $script:focusTimerCompleted = $true
    $script:moving = $false
    $focusTimer.Stop()
    Stop-PudgeFocusGuard
    $moveTimer.Stop()
    $ambientSettleTimer.Stop()
    $focusTimerLabel.Text = "00:00"
    $focusTimerLabel.Visible = $false
    $focusItem.Text = "Focus buddy (25m)"
    $focusButton.Text = "Focus"
    Show-PudgeFocusAnswerButtons
    Set-PudgeMood "happy"
    Lock-PudgeAnimation 2600
    Set-Anim "jumping"
    Set-ReactionPulse 1.12 240
    Show-PudgeSpeech ("{0} - {1}" -f (Get-PudgeLine $pudgeLines.focusTimerDone), (Get-PudgeLine $pudgeLines.focusHowWasIt))
    $petSettleTimer.Stop()
    $petSettleTimer.Interval = 2600
    $petSettleTimer.Start()
}

function Start-PudgeFocus {
    if ($script:isEdgeHiding) { Reveal-PudgeFromEdge $false }
    if ($script:isAsleep) { Wake-Pudge }
    $script:isFocusMode = $true
    Stop-Walk
    Set-PudgeMood "curious"
    $ambientSettleTimer.Stop()
    $petSettleTimer.Stop()
    $script:moving = $false
    $moveTimer.Stop()
    $focusItem.Text = "End focus buddy"
    $focusButton.Text = "Check"
    Hide-PudgeFocusAnswerButtons
    Start-PudgeFocusTimer
    Start-PudgeFocusGuard
    Set-Anim "focus"
    Show-PudgeSpeech ("{0} - {1}:00. {2}" -f (Get-PudgeLine $pudgeLines.focusStart), $focusPomodoroMinutes, (Get-PudgeLine $pudgeLines.focusGuardReady))
}

function Stop-PudgeFocus {
    param([bool]$Completed)

    if (-not $script:isFocusMode -and -not $script:focusTimerCompleted) { return }
    $script:isFocusMode = $false
    $script:focusTimerCompleted = $false
    $focusTimer.Stop()
    Stop-PudgeFocusGuard
    $focusItem.Text = "Focus buddy (25m)"
    $focusButton.Text = "Focus"
    $focusTimerLabel.Visible = $false
    Hide-PudgeFocusAnswerButtons
    if ($Completed) {
        Set-PudgeMood "happy"
        Lock-PudgeAnimation 2100
        Set-Anim "love"
        Set-ReactionPulse 1.07 220
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.focusDone)
        $petSettleTimer.Stop()
        $petSettleTimer.Interval = 1900
        $petSettleTimer.Start()
    } else {
        Set-PudgeMood "curious"
        Set-Anim "idle"
        Show-PudgeSpeech "focus stopped"
    }
}

function Ask-PudgeFocusStatus {
    if ($script:focusTimerCompleted) {
        Show-PudgeFocusAnswerButtons
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.focusHowWasIt)
        return
    }
    if (-not $script:isFocusMode) { return }

    $now = [DateTime]::Now
    $script:lastFocusCheckAt = $now
    Set-Anim "curious"
    Show-PudgeSpeech (Get-PudgeLine $pudgeLines.focusCheck)
    Show-PudgeFocusAnswerButtons
}

function Continue-PudgeFocus {
    if (-not $script:isFocusMode -and -not $script:focusTimerCompleted) { return }

    $script:isFocusMode = $true
    Hide-PudgeFocusAnswerButtons
    Start-PudgeFocusTimer
    Start-PudgeFocusGuard
    Stop-Walk
    $focusButton.Text = "Check"
    $focusItem.Text = "End focus buddy"
    Set-PudgeMood "curious"
    Lock-PudgeAnimation 1700
    Set-Anim "waving"
    Set-ReactionPulse 1.04 180
    Show-PudgeSpeech (Get-PudgeLine $pudgeLines.focusContinue)
    $petSettleTimer.Stop()
    $petSettleTimer.Interval = 1500
    $petSettleTimer.Start()
}

function Invoke-PudgeFocus {
    if ($script:focusTimerCompleted) {
        Continue-PudgeFocus
    } elseif ($script:isFocusMode) {
        Ask-PudgeFocusStatus
    } else {
        Start-PudgeFocus
    }
}

function Feed-Pudge {
    $feedOptions = @(
        @{ anim = "eating"; lines = $pudgeLines.feed; settle = 1900; bonus = 1 },
        @{ anim = "eatingMatcha"; lines = $pudgeLines.matcha; settle = 2200; bonus = 2 },
        @{ anim = "eatingBlueberry"; lines = $pudgeLines.blueberry; settle = 2200; bonus = 2 },
        @{ anim = "eatingIcecream"; lines = $pudgeLines.icecream; settle = 2300; bonus = 2 }
    )

    $choice = Get-Random -InputObject $feedOptions
    Invoke-PudgeFeed $choice["anim"] $choice["lines"] $choice["settle"] $choice["bonus"]
}

function Feed-PudgeMatcha {
    Invoke-PudgeFeed "eatingMatcha" $pudgeLines.matcha 2200 2
}

function Feed-PudgeBlueberry {
    Invoke-PudgeFeed "eatingBlueberry" $pudgeLines.blueberry 2200 2
}

function Feed-PudgeIcecream {
    Invoke-PudgeFeed "eatingIcecream" $pudgeLines.icecream 2300 2
}

function Finish-PudgePointerRelease {
    if (-not $script:mouseDown) { return }

    $wasDragging = $script:dragging

    if (-not $wasDragging) {
        if (-not $script:suppressClickPet) {
            Pet-Pudge
        }
    } else {
        $edgeSide = $script:pendingEdgeSide
        $intentEdgeSide = Get-PudgeDragIntentEdgeSide
        if ($intentEdgeSide -ne "" -and (Test-PudgePointNearEdge $intentEdgeSide)) {
            $edgeSide = $intentEdgeSide
        }
        if (-not (Test-PudgeDragMayLatchEdge $edgeSide)) {
            $edgeSide = ""
        }
        if ($edgeSide -eq "") {
            $candidateEdgeSide = Get-PudgeClampedEdgeSide
            if (Test-PudgeDragMayLatchEdge $candidateEdgeSide) {
                $edgeSide = $candidateEdgeSide
            }
        }
        if ($edgeSide -eq "") {
            $candidateEdgeSide = Get-PudgeNearWindowEdgeSide
            if (Test-PudgeDragMayLatchEdge $candidateEdgeSide) {
                $edgeSide = $candidateEdgeSide
            }
        }
        if ($edgeSide -eq "") {
            $candidateEdgeSide = Get-PudgeEdgeSide ([System.Windows.Forms.Cursor]::Position)
            if (Test-PudgeDragMayLatchEdge $candidateEdgeSide) {
                $edgeSide = $candidateEdgeSide
            }
        }
        if (-not (Start-PudgeEdgeLatch $edgeSide)) {
            $reaction = if ($edgeSide -ne "") {
                @{ anim = "jumping"; text = (Get-PudgeLine $pudgeLines.drag); pulse = 1.08; ms = 220; settle = 1300; mood = "curious" }
            } else {
                Get-PudgeLandingReaction
            }
            Invoke-PudgeMoment $reaction.anim $reaction.text $reaction.pulse $reaction.ms $reaction.settle $reaction.mood
        }
    }

    $script:mouseDown = $false
    $script:dragging = $false
    $script:pendingEdgeSide = ""
    $script:dragStartedFromEdgeSide = ""
    $script:suppressClickPet = $false
    $form.Capture = $false
    $dragReleaseTimer.Stop()
    Request-PudgeStateSave
}

function Pet-Pudge {
    if ($script:isAsleep) {
        Wake-Pudge
        return
    }

    $script:affection = [Math]::Min(20, $script:affection + 1)
    Request-PudgeStateSave
    Set-PudgeMood "happy"
    $now = [DateTime]::Now
    if ($petBurstResetTimer.Enabled -eq $false) {
        $script:petCount = 0
    }

    $script:petCount += 1
    $petBurstResetTimer.Stop()
    $petBurstResetTimer.Interval = $script:petBurstWindowMs
    $petBurstResetTimer.Start()

    Stop-Walk
    $ambientSettleTimer.Stop()

    $isOverload = (
        $script:petCount -ge $script:petBurstThreshold -and
        $now -ge $script:petOverloadCooldownUntil
    )

    if ($isOverload) {
        $reaction = @{ anim = "failed"; text = "too many pets!"; pulse = 0.94; ms = 300; settle = 2100 }
        Set-PudgeMood "startled"
        $script:petCount = 0
        $script:petOverloadCooldownUntil = $now.AddSeconds(5)
        $petBurstResetTimer.Stop()
    } elseif ($script:affection -ge 5 -and (Get-Random -Minimum 0 -Maximum 100) -lt 45) {
        $reaction = @{ anim = "love"; text = (Get-PudgeLine $pudgeLines.happy); pulse = 1.10; ms = 220; settle = 1800 }
    } else {
        $reaction = Get-Random -InputObject $petReactions
        if ($reaction.text -eq $script:lastSpeechText) {
            $reaction = @{ anim = $reaction.anim; text = (Get-PudgeLine $pudgeLines.happy); pulse = $reaction.pulse; ms = $reaction.ms; settle = $reaction.settle }
        }
    }

    Set-Anim $reaction.anim
    $script:eyeTrackingActive = $false
    Lock-PudgeAnimation ([Math]::Max(300, $reaction.settle - 80))
    Show-PudgeSpeech $reaction.text
    Set-ReactionPulse $reaction.pulse $reaction.ms

    $petSettleTimer.Stop()
    $petSettleTimer.Interval = $reaction.settle
    $petSettleTimer.Start()
}

$animTimer = New-Object System.Windows.Forms.Timer
$animTimer.Interval = 120
$animTimer.Add_Tick({
    if ($script:pillowTrip) { Update-PudgePillow; return }
    $anim = $anims[$script:currentAnim]
    if (-not $anim) { return }

    if ($script:oneShotAnim -ne "" -and $script:currentAnim -eq $script:oneShotAnim) {
        # The nose disappears under the blanket. Poll its original hit area rather
        # than relying on MouseLeave from the layered window's changing pixels.
        if ($script:currentAnim -eq "sleepSnoutTuck" -and $script:frame -ge $anim.holdFrame -and
            (Test-PudgeSleepingSnoutHover ($form.PointToClient([Windows.Forms.Cursor]::Position)))) {
            if ($script:frame -eq $anim.holdFrame) {
                $animTimer.Interval = 80
                return  # Keep the covered cel without redrawing it.
            }
            # Hovering again mid-peek backs up the return cels, not the whole tuck.
            $script:frame -= 1
        } elseif ($script:oneShotReverse) {
            if ($script:frame -le 0) {
                $afterAnim = $script:oneShotAfterAnim
                Set-Anim $afterAnim
                return
            }
            $script:frame -= 1
        } else {
            if ($script:frame -ge ($anim.frames - 1)) {
                $afterAnim = $script:oneShotAfterAnim
                Set-Anim $afterAnim
                return
            }
            $script:frame += 1
        }

        Draw-Frame $script:currentAnim $script:frame
        $animTimer.Interval = $anim.durations[$script:frame % $anim.durations.Count]
        return
    }

    $script:frame = ($script:frame + 1) % $anim.frames
    Draw-Frame $script:currentAnim $script:frame
    $animTimer.Interval = $anim.durations[$script:frame % $anim.durations.Count]
})

$moveTimer = New-Object System.Windows.Forms.Timer
$moveTimer.Interval = 35
$moveTimer.Add_Tick({
    if (-not $script:moving) { return }
    if ($script:isAsleep) {
        $script:moving = $false
        $moveTimer.Stop()
        return
    }

    $expectedAnim = if ($script:dir -gt 0) { "runRight" } else { "runLeft" }
    if ($script:currentAnim -ne $expectedAnim) {
        Set-Anim $expectedAnim
    }

    $area = [System.Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    $next = [Drawing.Point]::new($form.Left + $script:dir * 3, $form.Top)
    $form.Location = Get-PudgeBoundedLocation $next $form.Size $area

    if ($form.Left -le $area.Left) {
        $script:dir = 1
        Set-Anim "runRight"
    } elseif ($form.Left -ge ($area.Right - $script:renderW)) {
        $script:dir = -1
        Set-Anim "runLeft"
    } else {
        Update-Layered-Bitmap $script:frameBitmap
    }
    Position-PudgeButtons
})

$hungerTimer = New-Object System.Windows.Forms.Timer
$hungerTimer.Interval = $hungerTickMs
$hungerTimer.Add_Tick({
    if ($script:pillowTrip) { $hungerTimer.Interval = 1000; return }
    if ($hungerTimer.Interval -ne $hungerTickMs) { $hungerTimer.Interval = $hungerTickMs }
    if ($script:isAsleep) { return }
    if ($script:isEdgeHiding) { return }
    if ($script:isFocusMode) { return }
    if ([DateTime]::Now -lt $script:nextHungerTickAllowedAt) { return }

    $previousHunger = $script:hunger
    $script:hunger = [Math]::Min(10, $script:hunger + 1)
    if ($script:hunger -gt $previousHunger) {
        Set-PudgeScale ($script:scale - $hungerShrinkScale)
    }
})

$behaviorTimer = New-Object System.Windows.Forms.Timer
$behaviorTimer.Interval = 6500
$behaviorTimer.Add_Tick({
    if (Test-PudgePostMealInteractionQuiet) { return }
    if ($script:foodTarget.Phase -in @('peek','sneak','caught','pickup','sniff') -and -not $script:isFocusMode -and -not $script:isEdgeHiding) { return }
    if ($script:pudgeHidden) { return }
    if ($script:isEdgeHiding) { return }
    if ($script:edgeLatchSide -ne "") { return }
    if ($script:isAsleep) { return }
    if ($script:isFocusMode) {
        if (Test-PudgeAnimationLocked) { return }
        if (-not $script:moving -and -not $script:mouseDown -and -not $script:dragging -and $script:currentAnim -ne "focus") {
            Set-Anim "focus"
        }
        return
    }
    if ($script:dragging) { return }
    if ($script:mouseDown) { return }
    if (Test-PudgeAnimationLocked) { return }
    if ($script:eyeTrackingActive -or (Test-PudgeNoticeAnim $script:currentAnim)) { return }

    if ($script:affection -gt 0 -and (Get-Random -Minimum 0 -Maximum 100) -lt 35) {
        $script:affection -= 1
        Request-PudgeStateSave
    }

    if ($script:moving) {
        if ((Get-Random -Minimum 0 -Maximum 100) -lt 45) { Stop-Walk }
    } else {
        $cursorDistance = (Get-PudgeCursorOffset).distance
        if ($cursorDistance -le $cursorCloseReactionRange) {
            Invoke-PudgeCursorCloseReaction $cursorDistance | Out-Null
            return
        }

        $roll = Get-Random -Minimum 0 -Maximum 100
        $reminderLine = if ($script:hunger -lt 8) { Get-PudgeDailyReminderLine } else { "" }

        if ([DateTime]::Now -lt $script:wakeGraceUntil) {
            Play-AmbientAnimation "curious" 1500
        } elseif ($reminderLine -ne "") {
            Set-PudgeMood "curious"
            if ($script:bedtimeReminderAt -and (Start-PudgePillowReminder $script:bedtimeReminderAt $reminderLine)) { return }
            Play-AmbientAnimation "waving" 1900
            Show-PudgeSpeech $reminderLine
        } elseif (
            $script:hunger -lt 8 -and
            (Get-Random -Minimum 0 -Maximum 100) -lt 12 -and
            ([DateTime]::Now - $script:lastTimeLineAt).TotalMilliseconds -ge $timeLineCooldownMs
        ) {
            $timeLine = Get-PudgeTimeLine
            if ($timeLine -ne "") {
                $script:lastTimeLineAt = [DateTime]::Now
                Set-PudgeMood "curious"
                Play-AmbientAnimation "curious" 1900
                Show-PudgeSpeech $timeLine
            } else {
                Play-AmbientAnimation "waiting" 1600
            }
        } elseif ($script:hunger -ge 8 -and $roll -lt 35) {
            Set-PudgeMood "hungry"
            Play-AmbientAnimation "waiting" 1800
            if ((Get-Random -Minimum 0 -Maximum 100) -lt 35) {
                Show-PudgeSpeech (Get-PudgeLine $pudgeLines.hungry)
            }
        } elseif ($script:mood -eq "happy" -and $roll -lt 35) {
            Play-AmbientAnimation "smiling" 1800
        } elseif ($roll -lt 30) {
            Start-Walk
        } elseif ($roll -lt 55) {
            Set-PudgeMood "curious"
            Play-AmbientAnimation "curious" 1900
        } elseif ($roll -lt 68) {
            Set-PudgeMood "sleepy"
            Play-AmbientAnimation "sleeping" 3200
        } elseif ($roll -lt 84) {
            Play-AmbientAnimation "smiling" 1800
        } else {
            Play-AmbientAnimation "waiting" 1600
        }
    }
})

$reactionPulseTimer = New-Object System.Windows.Forms.Timer
$reactionPulseTimer.Interval = 260
$reactionPulseTimer.Add_Tick({
    $reactionPulseTimer.Stop()

    if ($script:reactionScale -ne 1.0) {
        $script:reactionScale = 1.0
        Update-PudgeScaledFrame
    }
})

$petSettleTimer = New-Object System.Windows.Forms.Timer
$petSettleTimer.Interval = 1600
$petSettleTimer.Add_Tick({
    $petSettleTimer.Stop()
    if (Test-PudgeAnimationLocked) {
        $petSettleTimer.Interval = 150
        $petSettleTimer.Start()
        return
    }
    if (-not $script:mouseDown -and -not $script:dragging) {
        if ($script:isFocusMode) {
            Set-Anim "focus"
        } else {
            Set-Anim "idle"
        }
    }
})

$ambientSettleTimer = New-Object System.Windows.Forms.Timer
$ambientSettleTimer.Interval = 1800
$ambientSettleTimer.Add_Tick({
    $ambientSettleTimer.Stop()
    if (Test-PudgeAnimationLocked) { return }
    if (-not $script:isAsleep -and -not $script:mouseDown -and -not $script:dragging -and -not $script:moving) {
        if ($script:isFocusMode) {
            Set-Anim "focus"
            return
        }
        Set-Anim "idle"
    }
})

$petBurstResetTimer = New-Object System.Windows.Forms.Timer
$petBurstResetTimer.Interval = $script:petBurstWindowMs
$petBurstResetTimer.Add_Tick({
    $petBurstResetTimer.Stop()
    $script:petCount = 0
})

$speechTimer = New-Object System.Windows.Forms.Timer
$speechTimer.Interval = 1700
$speechTimer.Add_Tick({
    $speechTimer.Stop()
    $speechForm.Hide()
})

$stateSaveTimer = New-Object System.Windows.Forms.Timer
$stateSaveTimer.Interval = 500
$stateSaveTimer.Add_Tick({
    $stateSaveTimer.Stop()
    Save-PudgeState
})

$stateAutosaveTimer = New-Object System.Windows.Forms.Timer
$stateAutosaveTimer.Interval = 15000
$stateAutosaveTimer.Add_Tick({
    Save-PudgeState
})

$dragReleaseTimer = New-Object System.Windows.Forms.Timer
$dragReleaseTimer.Interval = 50
$dragReleaseTimer.Add_Tick({
    if (-not $script:mouseDown) {
        $dragReleaseTimer.Stop()
        return
    }

    if ([System.Windows.Forms.Control]::MouseButtons -ne [System.Windows.Forms.MouseButtons]::Left) {
        Finish-PudgePointerRelease
    }
})

$eyeTrackTimer = New-Object System.Windows.Forms.Timer
$eyeTrackTimer.Interval = 85
$eyeTrackTimer.Add_Tick({
    Update-PudgeEyeTracking
})

$edgeLatchTimer = New-Object System.Windows.Forms.Timer
$edgeLatchTimer.Interval = $edgeLatchWalkIntervalMs
$edgeLatchTimer.Add_Tick({
    if ($script:edgeLatchSide -eq "") {
        $edgeLatchTimer.Stop()
        return
    }

    if ($script:mouseDown -or $script:dragging) {
        Stop-PudgeEdgeLatch
        return
    }

    $side = $script:edgeLatchSide
    $expectedAnim = Get-PudgeEdgeWalkAnim $side
    if ($script:currentAnim -ne $expectedAnim) {
        Set-Anim $expectedAnim
    }

    Move-PudgeTowardEdge $side
    $script:edgeLatchTicksRemaining -= 1

    if ($script:edgeLatchTicksRemaining -le 0) {
        $edgeLatchTimer.Stop()
        Hide-PudgeAtEdge $side | Out-Null
    }
})

$edgePeekTimer = New-Object System.Windows.Forms.Timer
$edgePeekTimer.Interval = 1500
$edgePeekTimer.Add_Tick({
    $edgePeekTimer.Stop()
    if ($script:isEdgeHiding -and -not $script:mouseDown -and -not $script:dragging) {
        Set-PudgeEdgePosition (Get-PudgeEdgeVisiblePixels)
        if ($script:currentAnim -ne "idle") {
            Set-Anim "idle"
        }
        $edgePeekTimer.Interval = 1800
        $edgePeekTimer.Start()
    }
})

$focusTimer = New-Object System.Windows.Forms.Timer
$focusTimer.Interval = 1000
function Update-PudgeFocusCountdown {
    if (-not $script:isFocusMode) {
        $focusTimer.Stop()
        return
    }

    $focusTimerLabel.Text = Format-PudgeFocusRemaining
    if ([DateTime]::Now -ge $script:focusEndsAt) {
        Complete-PudgeFocusTimer
    }
}
$focusTimer.Add_Tick({ Update-PudgeFocusCountdown })

$focusGuardTimer = New-Object System.Windows.Forms.Timer
$focusGuardTimer.Interval = $focusGuardCheckMs
$focusGuardTimer.Add_Tick({
    Update-PudgeFocusGuard
})

$showEventTimer = New-Object System.Windows.Forms.Timer
$showEventTimer.Interval = 300
$showEventTimer.Add_Tick({
    if ($showEvent.WaitOne(0)) {
        Show-Pudge
    }
})

function Exit-Pudge {
    param([bool]$Restart)
    if ($script:pillowTrip) { Stop-PudgePillow }

    Save-PudgeState

    $script:exiting = $true
    [PudgeApp]::Restart = $Restart

    Close-PudgeFoodBowl
    Stop-PudgePostMealMessTimers
    $animTimer.Stop()
    $moveTimer.Stop()
    $behaviorTimer.Stop()
    $hungerTimer.Stop()
    $reactionPulseTimer.Stop()
    $petSettleTimer.Stop()
    $ambientSettleTimer.Stop()
    $petBurstResetTimer.Stop()
    $speechTimer.Stop()
    $stateSaveTimer.Stop()
    $stateAutosaveTimer.Stop()
    $dragReleaseTimer.Stop()
    $eyeTrackTimer.Stop()
    $edgeLatchTimer.Stop()
    $edgePeekTimer.Stop()
    $focusTimer.Stop()
    $focusGuardTimer.Stop()
    $showEventTimer.Stop()
    $topGuardTimer.Stop()
    if ($feedButton.Image) { $feedButton.Image.Dispose() }
    if ($sleepButton.Image) { $sleepButton.Image.Dispose() }
    if ($focusButton.Image) { $focusButton.Image.Dispose() }
    $buttonToolTip.Dispose()
    $speechSprite.Dispose()
    if ($speechForm.BackgroundImage) { $speechForm.BackgroundImage.Dispose() }
    $speechForm.Close()
    $buttonForm.Close()
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    [LayeredWindow]::DestroyIcon($trayIcon.Handle) | Out-Null
    $trayIconGfx.Dispose()
    $trayIconBmp.Dispose()
    if ($script:gfx) { $script:gfx.Dispose() }
    if ($script:frameBitmap) { $script:frameBitmap.Dispose() }
    $sheet.Dispose()
    $form.Close()
}

# --- System Tray Icon ---
$trayIconBmp = New-Object System.Drawing.Bitmap 16, 16
$trayIconGfx = [System.Drawing.Graphics]::FromImage($trayIconBmp)
$trayIconGfx.Clear([System.Drawing.Color]::Transparent)
$trayIconGfx.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$trayIconGfx.FillEllipse([System.Drawing.Brushes]::HotPink, 1, 3, 14, 11)
$trayIconGfx.FillEllipse([System.Drawing.Brushes]::White, 5, 5, 3, 3)
$trayIconGfx.FillEllipse([System.Drawing.Brushes]::White, 9, 5, 3, 3)
$trayIconGfx.FillEllipse([System.Drawing.Brushes]::LightPink, 5, 9, 6, 3)
$trayIconHandle = $trayIconBmp.GetHicon()
$trayIcon = [System.Drawing.Icon]::FromHandle($trayIconHandle)

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = $trayIcon
$notifyIcon.Text = "Pudge Desktop"
$notifyIcon.Visible = $true

# Tray context menu
$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$bringItem = $trayMenu.Items.Add("Bring to front")
$gameModeTrayItem = $trayMenu.Items.Add("Game mode (click-through)")
$trayMenu.Items.Add("-") | Out-Null
$biggerTrayItem = $trayMenu.Items.Add("Bigger")
$smallerTrayItem = $trayMenu.Items.Add("Smaller")
$previewPillowTrayItem = $trayMenu.Items.Add("Preview pillow reminder")
$trayMenu.Items.Add("-") | Out-Null
$restartTrayItem = $trayMenu.Items.Add("Restart Pudge")
$exitTrayItem = $trayMenu.Items.Add("Exit Pudge")
$notifyIcon.ContextMenuStrip = $trayMenu

# Tray actions
$bringItem.Add_Click({
    Show-Pudge
})
$gameModeItem.Add_Click({ Set-PudgeGameMode (-not $script:gameMode) })
$gameModeTrayItem.Add_Click({ Set-PudgeGameMode (-not $script:gameMode) })
$menu.Add_Opening({ $previewPillowItem.Enabled = Test-PudgePillowPreviewReady })
$trayMenu.Add_Opening({ $previewPillowTrayItem.Enabled = Test-PudgePillowPreviewReady })
$previewPillowItem.Add_Click({ Start-PudgePillowPreview | Out-Null })
$previewPillowTrayItem.Add_Click({ Start-PudgePillowPreview | Out-Null })
$biggerTrayItem.Add_Click({ Set-PudgeScale ($script:scale + 0.15) })
$smallerTrayItem.Add_Click({ Set-PudgeScale ($script:scale - 0.15) })
$restartTrayItem.Add_Click({
    Exit-Pudge $true
})
$exitTrayItem.Add_Click({
    Exit-Pudge $false
})

# Left click restores Pudge.
$notifyIcon.Add_Click({
    Show-Pudge
})

# Keep the pet visible unless game mode is active.
$topGuardTimer = New-Object System.Windows.Forms.Timer
$topGuardTimer.Interval = 3000
$topGuardTimer.Add_Tick({
    if ($script:gameMode) { return }
    foreach ($window in @($form, $buttonForm)) {
        if ($window.IsDisposed -or -not $window.Visible) { continue }
        [LayeredWindow]::RestoreOverlayOrder($window.Handle)
    }
})
$topGuardTimer.Start()
$showEventTimer.Start()

$biggerItem.Add_Click({
    Set-PudgeScale ($script:scale + 0.15)
})

$smallerItem.Add_Click({
    Set-PudgeScale ($script:scale - 0.15)
})

$resetSizeItem.Add_Click({
    Set-PudgeScale 1.0
})

$feedItem.Add_Click({
    Feed-Pudge
})

$feedMatchaItem.Add_Click({
    Feed-PudgeMatcha
})

$feedBlueberryItem.Add_Click({
    Feed-PudgeBlueberry
})

$feedIcecreamItem.Add_Click({
    Feed-PudgeIcecream
})

$feedButton.Add_Click({
    Feed-Pudge
})

$buttonUiToggleButton.Add_Click({
    if ($script:buttonUiSuppressClick) {
        $script:buttonUiSuppressClick = $false
        return
    }
    Toggle-PudgeButtonUi
})

$buttonUiToggleButton.Add_MouseDown({
    if (-not $script:buttonUiCollapsed) { return }
    if ($_.Button -ne [System.Windows.Forms.MouseButtons]::Left) { return }

    $script:buttonUiMouseDown = $true
    $script:buttonUiDragging = $false
    $script:buttonUiSuppressClick = $false
    $script:buttonUiDragStart = [System.Drawing.Point]::new([System.Windows.Forms.Cursor]::Position.X, [System.Windows.Forms.Cursor]::Position.Y)
    $script:buttonUiWindowStart = [System.Drawing.Point]::new($buttonForm.Left, $buttonForm.Top)
})

$buttonUiToggleButton.Add_MouseMove({
    if (-not $script:buttonUiCollapsed) { return }
    if (-not $script:buttonUiMouseDown) { return }

    $pos = [System.Windows.Forms.Cursor]::Position
    $dx = $pos.X - $script:buttonUiDragStart.X
    $dy = $pos.Y - $script:buttonUiDragStart.Y

    if ([Math]::Abs($dx) -gt 4 -or [Math]::Abs($dy) -gt 4) {
        $script:buttonUiDragging = $true
        $script:buttonUiSuppressClick = $true
    }

    if ($script:buttonUiDragging) {
        $script:buttonUiManualFoldedPosition = $true
        $buttonForm.Left = $script:buttonUiWindowStart.X + $dx
        $buttonForm.Top = $script:buttonUiWindowStart.Y + $dy
        Keep-PudgeButtonFormOnScreen
    }
})

$buttonUiToggleButton.Add_MouseUp({
    if ($_.Button -ne [System.Windows.Forms.MouseButtons]::Left) { return }
    $script:buttonUiMouseDown = $false
    $script:buttonUiDragging = $false
    Request-PudgeStateSave
})

$focusButton.Add_Click({
    Invoke-PudgeFocus
})

$focusDoneButton.Add_Click({
    Stop-PudgeFocus $true
})

$focusStillButton.Add_Click({
    Continue-PudgeFocus
})

$sleepItem.Add_Click({
    if ($script:isAsleep) {
        Wake-Pudge
    } else {
        Sleep-Pudge
    }
})

$sleepButton.Add_Click({
    if ($script:isAsleep) {
        Wake-Pudge
    } else {
        Sleep-Pudge
    }
})

$focusItem.Add_Click({
    if ($script:isFocusMode) {
        Stop-PudgeFocus $false
    } else {
        Start-PudgeFocus
    }
})

$headbuttItem.Add_Click({
    Invoke-PudgeHeadbutt
})

$resetItem.Add_Click({
    Move-Pudge-To-Center
})

$hideItem.Add_Click({
    Hide-Pudge
})

$restartItem.Add_Click({
    Exit-Pudge $true
})

$exitItem.Add_Click({
    Exit-Pudge $false
})

$form.Add_MouseDown({
    if ($script:pillowTrip) { Stop-PudgePillow }
    if ($_.Button -ne [System.Windows.Forms.MouseButtons]::Left) { return }
    if (Start-PudgePostMealNapkinDrag $_.Location) { return }

    if ($script:edgeLatchSide -ne "") {
        Stop-PudgeEdgeLatch
    }

    if ($script:isEdgeHiding) {
        $pos = [System.Windows.Forms.Cursor]::Position
        $edgeHideSide = $script:edgeHideSide
        Reveal-PudgeFromEdge $true
        $script:mouseDown = $true
        $script:dragging = $false
        $script:dragStart = [System.Drawing.Point]::new($pos.X, $pos.Y)
        $script:dragLastPoint = $script:dragStart
        $script:windowStart = [System.Drawing.Point]::new($form.Left, $form.Top)
        $script:dragStartedAt = [DateTime]::Now
        $script:dragTravel = 0.0
        $script:pendingEdgeSide = ""
        $script:dragStartedFromEdgeSide = $edgeHideSide
        $script:suppressClickPet = $true
        $form.Capture = $true
        $dragReleaseTimer.Start()
        Stop-Walk
        return
    }

    if ($script:isAsleep) {
        Wake-Pudge
        $script:mouseDown = $false
        $script:dragging = $false
        return
    }
    $script:mouseDown = $true
    $script:dragging = $false
    $script:dragStart = [System.Drawing.Point]::new([System.Windows.Forms.Cursor]::Position.X, [System.Windows.Forms.Cursor]::Position.Y)
    $script:dragLastPoint = $script:dragStart
    $script:windowStart = [System.Drawing.Point]::new($form.Left, $form.Top)
    $script:dragStartedAt = [DateTime]::Now
    $script:dragTravel = 0.0
    $script:pendingEdgeSide = ""
    $script:dragStartedFromEdgeSide = ""
    $script:suppressClickPet = $false
    $form.Capture = $true
    $dragReleaseTimer.Start()
    Stop-Walk
})

$form.Add_MouseEnter({
    if (Test-PudgePostMealInteractionQuiet) { return }
    if ($script:foodTarget.Phase -in @('peek','sneak','caught','pickup','sniff') -and -not $script:isFocusMode -and -not $script:isEdgeHiding) { return }
    if ($script:isEdgeHiding) {
        Peek-PudgeFromEdge
        return
    }

    if ($script:isAsleep) { return }
    if ($script:mouseDown -or $script:dragging) { return }
    if (Test-PudgeAnimationLocked) { return }

    $now = [DateTime]::Now
    $awayMs = ($now - $script:lastMouseLeftAt).TotalMilliseconds
    if ($script:isFocusMode) {
        if ($script:focusTimerCompleted) {
            Ask-PudgeFocusStatus
        } else {
            Set-Anim "focus"
        }
        return
    }

    if (($now - $script:lastInteractionAt).TotalMilliseconds -lt $interactionReactionCooldownMs) { return }
    if (($now - $script:lastHoverAt).TotalMilliseconds -lt 1200) { return }
    $script:lastHoverAt = $now

    if ($script:hunger -ge 8) {
        Set-PudgeMood "hungry"
        Play-AmbientAnimation "waiting" 1700
        Show-PudgeSpeech (Get-PudgeLine $pudgeLines.hungry)
    } elseif (
        $awayMs -gt $welcomeBackAwayMs -and
        $script:hunger -lt 8 -and
        ($now - $script:lastWelcomeBackAt).TotalMilliseconds -ge $welcomeBackCooldownMs
    ) {
        $script:lastWelcomeBackAt = $now
        Invoke-PudgeMoment "waving" (Get-PudgeLine $pudgeLines.return) 1.07 220 1600 "happy"
    } elseif ($script:mood -eq "sleepy") {
        Play-AmbientAnimation "sleeping" 1800
    } else {
        Invoke-PudgeCursorCloseReaction ((Get-PudgeCursorOffset).distance) | Out-Null
    }
})

$form.Add_MouseLeave({
    Clear-PudgePostMealNapkinHover
    $script:lastMouseLeftAt = [DateTime]::Now
})

$form.Add_MouseHover({
    if (Test-PudgePostMealInteractionQuiet) { return }
    if ($script:foodTarget.Phase -in @('peek','sneak','caught','pickup','sniff') -and -not $script:isFocusMode -and -not $script:isEdgeHiding) { return }
    if ($script:isEdgeHiding) {
        Peek-PudgeFromEdge
        return
    }

    if ($script:isAsleep) { return }
    if ($script:isFocusMode) { return }
    if ($script:mouseDown -or $script:dragging) { return }
    if (Test-PudgeAnimationLocked) { return }
    if (([DateTime]::Now - $script:lastInteractionAt).TotalMilliseconds -lt 2800) { return }

    Invoke-PudgeCursorCloseReaction ((Get-PudgeCursorOffset).distance) | Out-Null
})

$form.Add_MouseMove({
    if (Update-PudgePostMealNapkinDrag $_.Location) { return }
    if ($script:isAsleep) {
        if ($script:currentAnim -eq "cozyBlanket" -and (Test-PudgeSleepingSnoutHover $_.Location)) {
            Start-OneShotAnim "sleepSnoutTuck" "cozyBlanket"
        }
        return
    }
    if (-not $script:mouseDown -and (Update-PudgePostMealNapkinHover $_.Location)) { return }
    if (-not $script:mouseDown) { return }

    $pos = [System.Windows.Forms.Cursor]::Position
    $dx = $pos.X - $script:dragStart.X
    $dy = $pos.Y - $script:dragStart.Y

    if ([Math]::Abs($dx) -gt 4 -or [Math]::Abs($dy) -gt 4) {
        $script:dragging = $true
    }

    if ($script:dragging) {
        $edgeSide = Get-PudgeEdgeSide $pos
        if (Test-PudgeDragMayLatchEdge $edgeSide) {
            $script:pendingEdgeSide = $edgeSide
        }

        $stepDx = $pos.X - $script:dragLastPoint.X
        $stepDy = $pos.Y - $script:dragLastPoint.Y
        $script:dragTravel += [Math]::Sqrt(($stepDx * $stepDx) + ($stepDy * $stepDy))
        $script:dragLastPoint = $pos
        $desiredLeft = $script:windowStart.X + $dx
        $desiredTop = $script:windowStart.Y + $dy
        $draggedEdgeSide = Get-PudgeDraggedEdgeSide $desiredLeft $desiredTop
        if (Test-PudgeDragMayLatchEdge $draggedEdgeSide) {
            $script:pendingEdgeSide = $draggedEdgeSide
        }
        $form.Left = $desiredLeft
        $form.Top = $desiredTop
        Keep-On-Screen
        $clampedEdgeSide = Get-PudgeClampedEdgeSide
        if ($script:pendingEdgeSide -eq "" -and (Test-PudgeDragMayLatchEdge $clampedEdgeSide)) {
            $script:pendingEdgeSide = $clampedEdgeSide
        }
        Update-Layered-Bitmap $script:frameBitmap
        Position-PudgeButtons
    }
})

$form.Add_MouseUp({
    if (Stop-PudgePostMealNapkinDrag) { return }
    if ($_.Button -ne [System.Windows.Forms.MouseButtons]::Left) { return }
    Finish-PudgePointerRelease
})

$form.Add_DoubleClick({
    if ($script:isAsleep) { return }
    if ([DateTime]::Now -lt $script:postMealNapkinSuppressDoubleClickUntil) { return }
    if (Test-PudgeAnimationLocked) { return }
    if ($script:isEdgeHiding) {
        Reveal-PudgeFromEdge $true
        return
    }
    Invoke-PudgeMoment "love" (Get-PudgeLine $pudgeLines.doubleClick) 1.12 190 1800 "happy"
})

$form.Add_MouseWheel({
    if ($script:isEdgeHiding) {
        Reveal-PudgeFromEdge $false
    }
    if ($script:isAsleep) { Wake-Pudge }
    $oldScale = $script:scale
    if ($_.Delta -gt 0) {
        Set-PudgeScale ($script:scale + 0.1)
    } else {
        Set-PudgeScale ($script:scale - 0.1)
    }
    if ([Math]::Abs($script:scale - $oldScale) -gt 0.001) {
        $script:lastInteractionAt = [DateTime]::Now
        if ((Get-Random -Minimum 0 -Maximum 100) -lt 35) {
            Show-PudgeSpeech (Get-PudgeLine $pudgeLines.wheel)
        }
    }
})

$form.Add_HandleCreated({ Update-PudgeGameModeStyle })
$form.Add_FormClosing({
    if (-not $script:exiting) {
        Save-PudgeState
        $notifyIcon.Visible = $false
        $notifyIcon.Dispose()
    }
})
$form.Add_Shown({
    $style = [LayeredWindow]::GetWindowLong($form.Handle, [LayeredWindow]::GWL_EXSTYLE)
    [LayeredWindow]::SetWindowLong($form.Handle, [LayeredWindow]::GWL_EXSTYLE, $style -bor [LayeredWindow]::WS_EX_LAYERED -bor [LayeredWindow]::WS_EX_TOOLWINDOW) | Out-Null

    if (-not (Restore-PudgeStateForStartup)) {
        $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $form.Left = [int]($area.Left + (($area.Width - $script:renderW) / 2))
        $form.Top = [int]($area.Top + (($area.Height - $script:renderH) / 2))
    }

    if ($script:isAsleep) {
        $sleepItem.Text = "Wake"
        $sleepButton.Text = "Wake"
        Set-Anim "cozyBlanket"
    } else {
        Set-Anim "idle"
    }

    if ($null -eq $script:savedBowlLocation) {
        $script:savedBowlLocation = [Drawing.Point]::new($form.Right + 10, $form.Top + $script:renderH * 0.7)
    }
    Set-PudgeBowlLocation $script:savedBowlLocation
    $script:bowlReady = $true
    Sync-PudgeFoodVisibility
    $animTimer.Start()
    $eyeTrackTimer.Start()
    $stateAutosaveTimer.Start()
    if (-not $script:isAsleep) {
        $behaviorTimer.Start()
        $hungerTimer.Start()
    }
    if (-not $script:gameMode) { $buttonForm.Show() }
    Position-PudgeButtons
    if (-not $script:isAsleep) {
        Start-Walk
    }
})

try {
    [System.Windows.Forms.Application]::Run($form)
} finally {
    if ($script:pillowTrip) { $script:pillowTrip.Art.Dispose() }
    if ($script:sleepSnoutTuckSheet) { $script:sleepSnoutTuckSheet.Dispose() }
}
