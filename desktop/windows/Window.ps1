# Native Windows pet. Images are loaded from the packaged resources.
$sheet = [PudgeApp]::Image('spritesheet-expanded.png')
$script:sleepSnoutTuckSheet = [PudgeApp]::Image('pudge-sleep-snout-tuck-v2.png')
$anims = @{
    idle     = @{ row = 0; frames = 6; durations = @(280, 110, 110, 140, 140, 320) }
    runRight = @{ row = 1; frames = 8; durations = @(120, 120, 120, 120, 120, 120, 120, 220) }
    runLeft  = @{ row = 2; frames = 8; durations = @(120, 120, 120, 120, 120, 120, 120, 220) }
    waving   = @{ row = 3; frames = 4; durations = @(140, 140, 140, 280) }
    jumping  = @{ row = 4; frames = 5; durations = @(140, 140, 140, 140, 280) }
    failed   = @{ row = 5; frames = 8; durations = @(140, 140, 140, 140, 140, 140, 140, 240) }
    waiting  = @{ row = 6; frames = 6; durations = @(150, 150, 150, 150, 150, 260) }
    review   = @{ row = 8; frames = 6; durations = @(150, 150, 150, 150, 150, 280) }
    eating   = @{ row = 9; frames = 8; durations = @(180, 160, 160, 160, 160, 160, 160, 260) }
    smiling  = @{ row = 10; frames = 8; durations = @(160, 140, 140, 180, 180, 140, 140, 260) }
    curious  = @{ row = 11; frames = 8; durations = @(170, 150, 150, 170, 150, 150, 150, 260) }
    sleeping = @{ row = 12; frames = 8; durations = @(220, 180, 180, 220, 180, 180, 220, 300) }
    love     = @{ row = 13; frames = 8; durations = @(160, 140, 140, 180, 180, 140, 140, 260) }
    startled = @{ row = 14; frames = 8; durations = @(120, 120, 140, 140, 140, 160, 180, 260) }
    eatingMatcha = @{ row = 15; frames = 8; durations = @(170, 150, 170, 150, 170, 150, 170, 320) }
    eatingBlueberry = @{ row = 16; frames = 8; durations = @(170, 150, 170, 150, 170, 150, 170, 320) }
    eatingIcecream = @{ row = 17; frames = 8; durations = @(180, 160, 180, 160, 180, 160, 180, 320) }
    focus    = @{ row = 18; frames = 8; durations = @(180, 180, 220, 180, 180, 220, 180, 360) }
    noticeCenter = @{ row = 25; frames = 8; durations = @(150, 130, 130, 150, 150, 130, 130, 210) }
    noticeLeft   = @{ row = 26; frames = 8; durations = @(150, 130, 130, 150, 150, 130, 130, 210) }
    noticeRight  = @{ row = 27; frames = 8; durations = @(150, 130, 130, 150, 150, 130, 130, 210) }
    noticeUp     = @{ row = 28; frames = 8; durations = @(150, 130, 130, 150, 150, 130, 130, 210) }
    noticeDown   = @{ row = 29; frames = 8; durations = @(150, 130, 130, 150, 150, 130, 130, 210) }
    focusKnock   = @{ row = 30; frames = 8; durations = @(170, 150, 130, 130, 130, 160, 180, 320) }
    cozyBlanket  = @{ row = 31; frames = 8; durations = @(420, 420, 520, 420, 560, 420, 520, 600) }
    cozySleep    = @{ row = 32; frames = 8; durations = @(180, 170, 170, 190, 210, 230, 260, 320) }
    sleepSnoutTuck = @{ row = 31; frames = 6; holdFrame = 3; durations = @(90, 130, 190, 225, 130, 125) }
}

$script:currentAnim = "idle"
$script:frame = 0
$script:oneShotAnim = ""
$script:oneShotAfterAnim = ""
$script:oneShotReverse = $false
$script:moving = $false
$script:dir = 1
$script:mouseDown = $false
$script:dragging = $false
$script:dragStart = [System.Drawing.Point]::Empty
$script:dragLastPoint = [System.Drawing.Point]::Empty
$script:windowStart = [System.Drawing.Point]::Empty
$script:dragStartedAt = [DateTime]::MinValue
$script:dragTravel = 0.0
$script:pendingEdgeSide = ""
$script:dragStartedFromEdgeSide = ""
$script:suppressClickPet = $false
$script:scale = 0.75
$script:reactionScale = 1.0
$script:renderW = $cellW
$script:renderH = $cellH
$script:petCount = 0
$script:petBurstWindowMs = 4000
$script:petBurstThreshold = 7
$script:petOverloadCooldownUntil = [DateTime]::MinValue
$script:isAsleep = $false
$script:isEdgeHiding = $false
$script:edgeHideSide = ""
$script:edgePeekFraction = 0.52
$script:edgeLatchSide = ""
$script:edgeLatchTicksRemaining = 0
$script:lastEdgeSpeechAt = [DateTime]::MinValue
$script:edgePeekSpeechAllowedAt = [DateTime]::MinValue
$script:mood = "curious"
$script:affection = 0
$script:hunger = 0
$script:lastSpeechText = ""
$script:lastInteractionAt = [DateTime]::Now
$script:lastHoverAt = [DateTime]::MinValue
$script:lastCursorNoticeAt = [DateTime]::MinValue
$script:lastCursorNoticeAnimAt = [DateTime]::MinValue
$script:cursorNoticeEndsAt = [DateTime]::MinValue
$script:lastCursorCloseReactionAt = [DateTime]::MinValue
$script:lastCursorSamplePosition = [System.Drawing.Point]::Empty
$script:lastCursorSampleAt = [DateTime]::MinValue
$script:lastCursorMovedAt = [DateTime]::MinValue
$script:lastMouseLeftAt = [DateTime]::Now
$script:lastWelcomeBackAt = [DateTime]::MinValue
$script:lastTimeLineAt = [DateTime]::MinValue
$script:eyeTrackingActive = $false
$script:cursorNoticeRange = 430
$script:wakeGraceUntil = [DateTime]::MinValue
$script:animationLockUntil = [DateTime]::MinValue
$script:nextHungerTickAllowedAt = [DateTime]::MinValue
$script:lastMorningReminderAt = [DateTime]::MinValue
$script:lastLunchReminderAt = [DateTime]::MinValue
$script:lastDinnerReminderAt = [DateTime]::MinValue
$script:lastSleepReminderAt = [DateTime]::MinValue
$script:isFocusMode = $false
$script:focusStartedAt = [DateTime]::MinValue
$script:lastFocusCheckAt = [DateTime]::MinValue
$script:focusEndsAt = [DateTime]::MinValue
$script:focusTimerCompleted = $false
$script:focusGuardTargetHandle = [IntPtr]::Zero
$script:focusGuardTargetProcessId = 0
$script:focusGuardDriftCount = 0
$script:focusGuardLastDriftAt = [DateTime]::MinValue
$script:focusGuardLastReturnAt = [DateTime]::MinValue
$script:focusGuardLastTargetReminderAt = [DateTime]::MinValue
$script:focusLastMousePosition = [System.Drawing.Point]::Empty
$script:focusLastMouseMovedAt = [DateTime]::MinValue
$script:focusLastIdleAskAt = [DateTime]::MinValue

$script:suppressStateSave = $false

$form = New-Object PudgePetForm
$form.Text = "Pudge Desktop"
$form.Width = $cellW
$form.Height = $cellH
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.BackColor = [System.Drawing.Color]::Black

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$biggerItem = $menu.Items.Add("Bigger")
$smallerItem = $menu.Items.Add("Smaller")
$resetSizeItem = $menu.Items.Add("Reset size")
$menu.Items.Add("-") | Out-Null
$feedItem = $menu.Items.Add("Feed")
$feedMatchaItem = $menu.Items.Add("Feed matcha cake")
$feedBlueberryItem = $menu.Items.Add("Feed blueberry tart")
$feedIcecreamItem = $menu.Items.Add("Feed ice cream")
$sleepItem = $menu.Items.Add("Sleep here")
$previewPillowItem = $menu.Items.Add("Preview pillow reminder")
$focusItem = $menu.Items.Add("Focus buddy (25m)")
$headbuttItem = $menu.Items.Add("Knock on screen")
$resetItem = $menu.Items.Add("Reset position")
$gameModeItem = $menu.Items.Add("Game mode (click-through)")
$hideItem = $menu.Items.Add("Hide Pudge")
$restartItem = $menu.Items.Add("Restart Pudge")
$exitItem = $menu.Items.Add("Exit Pudge")
$form.ContextMenuStrip = $menu

$speechSprite = [PudgeApp]::Image('pudge-speech-bubble.png')
$speechForm = New-Object PudgeSpeechForm
$speechForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$speechForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$speechForm.TopMost = $true
$speechForm.ShowInTaskbar = $false
$speechForm.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
$speechForm.BackColor = [System.Drawing.Color]::FromArgb(255, 239, 209)
$speechForm.BackgroundImageLayout = [System.Windows.Forms.ImageLayout]::None

$speechLabel = New-Object System.Windows.Forms.Label
$speechLabel.UseMnemonic = $false
$speechLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$speechLabel.Font = New-Object System.Drawing.Font "Consolas", 13, ([System.Drawing.FontStyle]::Bold)
$speechLabel.ForeColor = [System.Drawing.Color]::FromArgb(91, 28, 55)
$speechLabel.BackColor = [System.Drawing.Color]::Transparent
$speechForm.Controls.Add($speechLabel)

$buttonForm = New-Object System.Windows.Forms.Form
$buttonForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
$buttonForm.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$buttonForm.TopMost = $true
$buttonForm.ShowInTaskbar = $false
$buttonForm.BackColor = [System.Drawing.Color]::FromArgb(1, 2, 3)
$buttonForm.TransparencyKey = $buttonForm.BackColor
$buttonForm.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
$buttonToolTip = New-Object System.Windows.Forms.ToolTip
$buttonForm.Padding = New-Object System.Windows.Forms.Padding 6
$buttonForm.AutoSize = $true
$buttonForm.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$buttonForm.Visible = $false

$buttonStackPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$buttonStackPanel.AutoSize = $true
$buttonStackPanel.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$buttonStackPanel.FlowDirection = [System.Windows.Forms.FlowDirection]::TopDown
$buttonStackPanel.WrapContents = $false
$buttonStackPanel.Margin = New-Object System.Windows.Forms.Padding 0
$buttonStackPanel.Padding = New-Object System.Windows.Forms.Padding 0
$buttonForm.Controls.Add($buttonStackPanel)

$buttonPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$buttonPanel.AutoSize = $true
$buttonPanel.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$buttonPanel.FlowDirection = [System.Windows.Forms.FlowDirection]::LeftToRight
$buttonPanel.WrapContents = $false
$buttonPanel.Margin = New-Object System.Windows.Forms.Padding 0
$buttonPanel.Padding = New-Object System.Windows.Forms.Padding 0
$buttonStackPanel.Controls.Add($buttonPanel) | Out-Null

$focusStatusPanel = New-Object System.Windows.Forms.FlowLayoutPanel
$focusStatusPanel.AutoSize = $true
$focusStatusPanel.AutoSizeMode = [System.Windows.Forms.AutoSizeMode]::GrowAndShrink
$focusStatusPanel.FlowDirection = [System.Windows.Forms.FlowDirection]::LeftToRight
$focusStatusPanel.WrapContents = $false
$focusStatusPanel.Margin = New-Object System.Windows.Forms.Padding 0
$focusStatusPanel.Padding = New-Object System.Windows.Forms.Padding 0
$focusStatusPanel.Visible = $false
$buttonStackPanel.Controls.Add($focusStatusPanel) | Out-Null

function New-PudgeButton {
    param(
        [string]$Text,
        [string]$ToolTip
    )

    $button = New-Object PudgePixelButton
    $button.Text = $Text
    $button.AccessibleDescription = $ToolTip
    $button.Margin = New-Object System.Windows.Forms.Padding 2
    $buttonToolTip.SetToolTip($button, $ToolTip)
    return $button
}

$feedButton = New-PudgeButton "Feed" "Give Pudge a snack"
$sleepButton = New-PudgeButton "Sleep" "Toggle sleep"
$focusButton = New-PudgeButton "Focus" "Start focus buddy"
$focusDoneButton = New-PudgeButton "Done" "Tell Pudge the task is done"
$focusStillButton = New-PudgeButton "Still" "Keep focusing"
$buttonUiToggleButton = New-PudgeButton "-" "Hide buttons"
$buttonUiToggleButton.Width = 34
$focusTimerLabel = New-Object System.Windows.Forms.Label
$focusTimerLabel.Text = "25:00"
$focusTimerLabel.Width = 58
$focusTimerLabel.Height = 34
$focusTimerLabel.Margin = New-Object System.Windows.Forms.Padding 3
$focusTimerLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$focusTimerLabel.BackColor = [System.Drawing.Color]::FromArgb(255, 230, 238)
$focusTimerLabel.ForeColor = [System.Drawing.Color]::FromArgb(74, 41, 52)
$focusTimerLabel.Font = New-Object System.Drawing.Font "Consolas", 10, ([System.Drawing.FontStyle]::Bold)
$focusTimerLabel.Visible = $false
$focusTargetLabel = New-Object System.Windows.Forms.Label
$focusTargetLabel.Text = "Pick focus window"
$focusTargetLabel.Width = 220
$focusTargetLabel.Height = 34
$focusTargetLabel.Margin = New-Object System.Windows.Forms.Padding 3
$focusTargetLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$focusTargetLabel.BackColor = [System.Drawing.Color]::FromArgb(255, 230, 238)
$focusTargetLabel.ForeColor = [System.Drawing.Color]::FromArgb(74, 41, 52)
$focusTargetLabel.Font = New-Object System.Drawing.Font "Segoe UI", 8.5, ([System.Drawing.FontStyle]::Bold)
$focusTargetLabel.AutoEllipsis = $true
$focusTargetLabel.Visible = $false
$focusTargetToolTip = New-Object System.Windows.Forms.ToolTip
$script:gameMode = $false
$script:buttonUiCollapsed = $false
$script:showFocusAnswerButtons = $false
$script:buttonUiMouseDown = $false
$script:buttonUiDragging = $false
$script:buttonUiSuppressClick = $false
$script:buttonUiManualFoldedPosition = $false
$script:buttonUiDragStart = [System.Drawing.Point]::Empty
$script:buttonUiWindowStart = [System.Drawing.Point]::Empty
$script:pudgeHidden = $false
$script:buttonFormVisibleBeforeHide = $false

$feedButton.Image = [PudgeApp]::Image('feed-button.png')
$feedButton.ImageAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$feedButton.TextAlign = [System.Drawing.ContentAlignment]::MiddleRight

$sleepButton.Image = [PudgeApp]::Image('sleep-button.png')
$sleepButton.ImageAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$sleepButton.TextAlign = [System.Drawing.ContentAlignment]::MiddleRight

$focusButton.Image = [PudgeApp]::Image('check-button.png')
$focusButton.ImageAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$focusButton.TextAlign = [System.Drawing.ContentAlignment]::MiddleRight

$buttonPanel.Controls.Add($buttonUiToggleButton) | Out-Null
$buttonPanel.Controls.Add($feedButton) | Out-Null
$buttonPanel.Controls.Add($sleepButton) | Out-Null
$buttonPanel.Controls.Add($focusButton) | Out-Null
$buttonPanel.Controls.Add($focusDoneButton) | Out-Null
$buttonPanel.Controls.Add($focusStillButton) | Out-Null
$focusStatusPanel.Controls.Add($focusTimerLabel) | Out-Null
$focusStatusPanel.Controls.Add($focusTargetLabel) | Out-Null
$focusDoneButton.Visible = $false
$focusStillButton.Visible = $false

$script:frameBitmap = $null
$script:gfx = $null

function Reset-FrameBitmap {
    if ($script:gfx) { $script:gfx.Dispose() }
    if ($script:frameBitmap) { $script:frameBitmap.Dispose() }

    $totalScale = $script:scale * $script:reactionScale
    $script:renderW = [Math]::Max(1, [int][Math]::Round($cellW * $totalScale))
    $script:renderH = [Math]::Max(1, [int][Math]::Round($cellH * $totalScale))

    $script:frameBitmap = New-Object System.Drawing.Bitmap $script:renderW, $script:renderH, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $script:gfx = [System.Drawing.Graphics]::FromImage($script:frameBitmap)
    $script:gfx.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $script:gfx.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $script:gfx.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
}

Reset-FrameBitmap

function Update-Layered-Bitmap {
    param([System.Drawing.Bitmap]$Bitmap, [Drawing.Point]$ScreenPoint = $form.Location)

    $screenDc = [LayeredWindow]::GetDC([IntPtr]::Zero)
    $memoryDc = [LayeredWindow]::CreateCompatibleDC($screenDc)
    $bitmapHandle = $Bitmap.GetHbitmap([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    $oldObject = [LayeredWindow]::SelectObject($memoryDc, $bitmapHandle)

    $position = [LayeredWindow+POINT]::new($ScreenPoint.X, $ScreenPoint.Y)
    $size = [LayeredWindow+SIZE]::new($script:renderW, $script:renderH)
    $source = [LayeredWindow+POINT]::new(0, 0)
    $blend = New-Object LayeredWindow+BLENDFUNCTION
    $blend.BlendOp = [LayeredWindow]::AC_SRC_OVER
    $blend.BlendFlags = 0
    $blend.SourceConstantAlpha = 255
    $blend.AlphaFormat = [LayeredWindow]::AC_SRC_ALPHA

    [LayeredWindow]::UpdateLayeredWindow($form.Handle, $screenDc, [ref]$position, [ref]$size, $memoryDc, [ref]$source, 0, [ref]$blend, [LayeredWindow]::ULW_ALPHA) | Out-Null
    [LayeredWindow]::SelectObject($memoryDc, $oldObject) | Out-Null
    [LayeredWindow]::DeleteObject($bitmapHandle) | Out-Null
    [LayeredWindow]::DeleteDC($memoryDc) | Out-Null
    [LayeredWindow]::ReleaseDC([IntPtr]::Zero, $screenDc) | Out-Null
    if ($form.Location -ne $ScreenPoint -or $form.Size -ne $Bitmap.Size) {
        $form.SyncLayeredBounds()
    }
}

function Test-PudgeNoticeAnim {
    param([string]$Name)

    return $Name -in @("noticeCenter", "noticeLeft", "noticeRight", "noticeUp", "noticeDown")
}

function Get-PudgeCursorOffset {
    $cursor = [System.Windows.Forms.Cursor]::Position
    $centerX = $form.Left + ($script:renderW / 2)
    $centerY = $form.Top + ($script:renderH / 2)
    $dx = $cursor.X - $centerX
    $dy = $cursor.Y - $centerY
    $distance = [Math]::Sqrt(($dx * $dx) + ($dy * $dy))

    return @{ dx = $dx; dy = $dy; distance = $distance; position = $cursor }
}

function Update-PudgeCursorMotion {
    param([System.Drawing.Point]$Position)

    $now = [DateTime]::Now
    if ($script:lastCursorSampleAt -eq [DateTime]::MinValue) {
        $script:lastCursorSamplePosition = $Position
        $script:lastCursorSampleAt = $now
        return $false
    }

    $dx = $Position.X - $script:lastCursorSamplePosition.X
    $dy = $Position.Y - $script:lastCursorSamplePosition.Y
    $moved = ([Math]::Sqrt(($dx * $dx) + ($dy * $dy)) -ge $cursorCloseMoveThresholdPx)

    $script:lastCursorSamplePosition = $Position
    $script:lastCursorSampleAt = $now
    if ($moved) {
        $script:lastCursorMovedAt = $now
    }

    return $moved
}

function Test-PudgeCursorMovedRecently {
    param([DateTime]$Now = [DateTime]::Now)

    if ($script:lastCursorMovedAt -eq [DateTime]::MinValue) { return $false }
    return (($Now - $script:lastCursorMovedAt).TotalMilliseconds -le $cursorCloseMovementWindowMs)
}

function Get-PudgeDirectionalLook {
    param([double]$Dx, [double]$Dy)

    if ([Math]::Abs($Dy) -gt ([Math]::Abs($Dx) * 0.8)) {
        if ($Dy -lt 0) { return "noticeUp" }
        return "noticeDown"
    }

    if ($Dx -lt 0) { return "noticeLeft" }
    return "noticeRight"
}

function Get-PudgeNoticeAnim {
    param([double]$Dx, [double]$Dy, [double]$Distance)

    if ($Distance -gt $cursorMiddleNoticeRange) {
        return "noticeCenter"
    }

    if ([Math]::Abs($Dx) -lt 24 -and [Math]::Abs($Dy) -lt 24) {
        return "noticeCenter"
    }

    return Get-PudgeDirectionalLook $Dx $Dy
}

function Invoke-PudgeCursorCloseReaction {
    param([double]$Distance)

    $now = [DateTime]::Now
    if ($Distance -gt $cursorCloseReactionRange) { return $false }
    if (-not (Test-PudgeCursorMovedRecently $now)) { return $false }
    if (($now - $script:lastCursorCloseReactionAt).TotalMilliseconds -lt $cursorCloseReactionCooldownMs) { return $false }
    if (($now - $script:lastInteractionAt).TotalMilliseconds -lt $interactionReactionCooldownMs) { return $false }
    if ($script:currentAnim -ne "idle" -and -not (Test-PudgeNoticeAnim $script:currentAnim)) { return $false }

    $script:lastCursorCloseReactionAt = $now
    $script:lastCursorNoticeAt = $now
    $script:eyeTrackingActive = $false
    $script:cursorNoticeEndsAt = [DateTime]::MinValue

    if ((Get-Random -Minimum 0 -Maximum 100) -lt 35) {
        Invoke-PudgeMoment "startled" (Get-PudgeLine $pudgeLines.startled) 1.08 190 1400 "startled"
    } else {
        Invoke-PudgeMoment "curious" (Get-PudgeLine $pudgeLines.curious) 1.04 220 1600 "curious"
    }

    return $true
}

function Update-PudgeEyeTracking {
    if (Test-PudgePostMealInteractionQuiet) { return }
    if ($script:foodTarget.Phase -in @('peek','sneak','caught','pickup','sniff') -and -not $script:isFocusMode -and -not $script:isEdgeHiding) { return }
    $now = [DateTime]::Now

    if ($script:pudgeHidden -or $script:isAsleep -or $script:isFocusMode -or $script:mouseDown -or $script:dragging) {
        if ($script:eyeTrackingActive) {
            $script:eyeTrackingActive = $false
            $script:cursorNoticeEndsAt = [DateTime]::MinValue
            if (Test-PudgeNoticeAnim $script:currentAnim) {
                Set-Anim "idle"
            } else {
                Draw-Frame $script:currentAnim $script:frame
            }
        }
        return
    }

    if (
        $script:eyeTrackingActive -and
        $script:cursorNoticeEndsAt -ne [DateTime]::MinValue -and
        $now -ge $script:cursorNoticeEndsAt
    ) {
        $script:eyeTrackingActive = $false
        $script:lastCursorNoticeAt = $now
        $script:cursorNoticeEndsAt = [DateTime]::MinValue
        if (Test-PudgeNoticeAnim $script:currentAnim) {
            Set-Anim "idle"
        }
    }

    $cursorOffset = Get-PudgeCursorOffset
    $dx = $cursorOffset.dx
    $dy = $cursorOffset.dy
    $distance = $cursorOffset.distance
    Update-PudgeCursorMotion $cursorOffset.position | Out-Null
    $near = ($distance -le $script:cursorNoticeRange)

    if (-not $near) {
        if ($script:eyeTrackingActive) {
            $script:eyeTrackingActive = $false
            $script:cursorNoticeEndsAt = [DateTime]::MinValue
            if (Test-PudgeNoticeAnim $script:currentAnim) {
                Set-Anim "idle"
            } else {
                Draw-Frame $script:currentAnim $script:frame
            }
        }
        return
    }

    if ($script:moving) { return }

    if (Test-PudgeAnimationLocked) {
        return
    }

    if ($script:currentAnim -ne "idle" -and -not (Test-PudgeNoticeAnim $script:currentAnim)) {
        $script:eyeTrackingActive = $false
        return
    }

    if ($distance -le $cursorCloseReactionRange) {
        if (Invoke-PudgeCursorCloseReaction $distance) { return }
        if (Test-PudgeNoticeAnim $script:currentAnim) {
            $script:eyeTrackingActive = $false
            $script:cursorNoticeEndsAt = [DateTime]::MinValue
            Set-Anim "idle"
        }
        return
    }

    if (-not $script:eyeTrackingActive -and ($now - $script:lastCursorNoticeAt).TotalMilliseconds -lt $cursorNoticeRepeatCooldownMs) {
        return
    }

    $script:eyeTrackingActive = $true
    if ($script:cursorNoticeEndsAt -eq [DateTime]::MinValue) {
        $script:cursorNoticeEndsAt = $now.AddMilliseconds($cursorNoticePlayMs)
    }
    $noticeAnim = Get-PudgeNoticeAnim $dx $dy $distance
    $canSwitchNotice = (
        -not (Test-PudgeNoticeAnim $script:currentAnim) -or
        $script:currentAnim -eq $noticeAnim -or
        ($now - $script:lastCursorNoticeAnimAt).TotalMilliseconds -ge $cursorNoticeSwitchCooldownMs
    )

    if ($script:currentAnim -ne $noticeAnim -and $canSwitchNotice) {
        $script:lastCursorNoticeAnimAt = $now
        Set-Anim $noticeAnim
    }
}

function Draw-PudgeSleepSnoutTuck {
    param([int]$Frame)

    # One independently drawn cel per frame, including the return motion.
    $pose = $Frame
    $src = [Drawing.Rectangle]::new($pose * $cellW, 0, $cellW, $cellH)
    $dst = [Drawing.Rectangle]::new(0, 0, $script:renderW, $script:renderH)
    $script:gfx.DrawImage($script:sleepSnoutTuckSheet, $dst, $src, [Drawing.GraphicsUnit]::Pixel)
}

function Draw-Frame {
    param([string]$Name, [int]$Frame, [Drawing.Point]$ScreenPoint = $form.Location)

    $anim = $anims[$Name]
    if (-not $anim) { $anim = $anims.idle }

    $col = $Frame % $anim.frames
    $row = $anim.row
    $src = New-Object System.Drawing.Rectangle ($col * $cellW), ($row * $cellH), $cellW, $cellH
    $dst = New-Object System.Drawing.Rectangle 0, 0, $script:renderW, $script:renderH

    $script:gfx.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $script:gfx.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    $script:gfx.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
    $messyFrame = Get-PudgePostMealMessyFrame $Name $Frame
    if ($Name -eq "sleepSnoutTuck" -and $script:sleepSnoutTuckSheet) {
        Draw-PudgeSleepSnoutTuck $col
    } elseif ($messyFrame) {
        $script:gfx.DrawImage($messyFrame.Image, $dst, $messyFrame.Source, [System.Drawing.GraphicsUnit]::Pixel)
    } else {
        $script:gfx.DrawImage($sheet, $dst, $src, [System.Drawing.GraphicsUnit]::Pixel)
    }
    if ($script:postMealMessyActive -or $script:postMealPuffs.Count -or $script:postMealSparkleUntil -gt [DateTime]::Now) {
        Draw-PudgePostMealOverlay
    }
    if ($debugBorder) {
        $script:gfx.DrawRectangle([System.Drawing.Pens]::Red, 0, 0, $script:renderW - 1, $script:renderH - 1)
    }
    Update-Layered-Bitmap $script:frameBitmap $ScreenPoint
}

function Get-PudgeScaledBounds {
    param([double]$NewScale, [double]$ReactionScale = $script:reactionScale)

    $total = [Math]::Max($minScale, [Math]::Min($maxScale, $NewScale)) * $ReactionScale
    $width = [Math]::Max(1, [int][Math]::Round($cellW * $total))
    $height = [Math]::Max(1, [int][Math]::Round($cellH * $total))
    $bounds = [Drawing.Rectangle]::new(
        $form.Left + ($script:renderW - $width) / 2, $form.Top + ($script:renderH - $height) / 2,
        $width, $height)
    if (-not $script:isEdgeHiding) {
        $area = [Windows.Forms.Screen]::FromRectangle($bounds).WorkingArea
        $bounds.X = [Math]::Max($area.Left, [Math]::Min($area.Right - $width, $bounds.X))
        $bounds.Y = [Math]::Max($area.Top, [Math]::Min($area.Bottom - $height, $bounds.Y))
    }
    return $bounds
}

# UpdateLayeredWindow publishes the pixels, position and dimensions in one operation.
function Update-PudgeScaledFrame {
    if ($script:pillowTrip) { Stop-PudgePillow }
    $bounds = Get-PudgeScaledBounds $script:scale
    if ($bounds.Size -ne $script:frameBitmap.Size) { Reset-FrameBitmap }
    Draw-Frame $script:currentAnim $script:frame $bounds.Location
    Position-PudgeButtons
}

function Set-PudgeScale {
    param([double]$NewScale)

    $script:scale = [Math]::Max($minScale, [Math]::Min($maxScale, $NewScale))
    Update-PudgeScaledFrame
    Request-PudgeStateSave
}

function Set-ReactionPulse {
    param([double]$PulseScale, [int]$DurationMs)

    $script:reactionScale = $PulseScale
    Update-PudgeScaledFrame
    $reactionPulseTimer.Stop()
    $reactionPulseTimer.Interval = $DurationMs
    $reactionPulseTimer.Start()
}

function Update-PudgeGameModeStyle {
    if (-not $form.IsHandleCreated) { return }
    # Layered + transparent passes mouse input to windows underneath.
    $style = [LayeredWindow]::GetWindowLong($form.Handle, [LayeredWindow]::GWL_EXSTYLE)
    $flags = [LayeredWindow]::WS_EX_TRANSPARENT -bor [LayeredWindow]::WS_EX_NOACTIVATE
    if ($script:gameMode) {
        $style = $style -bor $flags
    } else {
        $style = $style -band (-bnot $flags)
    }
    [LayeredWindow]::SetWindowLong($form.Handle, [LayeredWindow]::GWL_EXSTYLE, $style) | Out-Null
}

function Set-PudgeGameMode {
    param([bool]$Enabled)
    if ($script:pillowTrip) { Stop-PudgePillow }
    $script:gameMode = $Enabled
    Sync-PudgeFoodVisibility
    $speechForm.GameMode = $Enabled
    Update-PudgeGameModeStyle
    $gameModeItem.Checked = $Enabled
    $gameModeTrayItem.Checked = $Enabled
    $notifyIcon.Text = if ($Enabled) { "Pudge Desktop - Game mode (click-through)" } else { "Pudge Desktop" }
    if ($Enabled) {
        Stop-PudgePostMealNapkinDrag | Out-Null
        $script:mouseDown = $false
        $script:dragging = $false
        $script:buttonUiMouseDown = $false
        $script:buttonUiDragging = $false
        $form.Capture = $false
        $buttonForm.Capture = $false
        $buttonForm.Hide()
    } elseif (-not $script:pudgeHidden -and -not $script:isEdgeHiding) {
        Update-PudgeButtonUiVisibility
        if (-not $script:gameMode) { $buttonForm.Show() }
        Position-PudgeButtons
    }
    Request-PudgeStateSave
}

function Show-PudgeSpeech {
    param([string]$Text)

    if ($script:pudgeHidden) { return }

    $script:lastSpeechText = $Text
    $speechLabel.Text = $Text
    $petBounds = [System.Drawing.Rectangle]::new($form.Left, $form.Top, $script:renderW, $script:renderH)
    $area = [System.Windows.Forms.Screen]::FromRectangle($petBounds).WorkingArea
    $buttons = if ($buttonForm.Visible) { $buttonForm.Bounds } else { [System.Drawing.Rectangle]::Empty }
    [PudgeBalloon]::Place($speechForm, $speechLabel, $speechSprite, $petBounds, $area, $buttons)
    $speechForm.Show()
    $speechForm.Refresh()
    if (-not $script:gameMode) { $speechForm.BringToFront() }

    $speechTimer.Stop()
    $speechTimer.Interval = 1700
    $speechTimer.Start()
}

function Hide-Pudge {
    if ($script:pillowTrip) { Stop-PudgePillow }
    if ($script:pudgeHidden) { return }

    $script:pudgeHidden = $true
    Sync-PudgeFoodVisibility
    $script:buttonFormVisibleBeforeHide = (-not $buttonForm.IsDisposed -and $buttonForm.Visible)
    $script:mouseDown = $false
    $script:dragging = $false
    Stop-Walk
    $speechTimer.Stop()
    $speechForm.Hide()
    $buttonForm.Hide()
    $form.Hide()
    if ($bringItem) { $bringItem.Text = "Show Pudge" }
}

function Show-Pudge {
    if ($script:isEdgeHiding) {
        Reveal-PudgeFromEdge $true
        return
    }

    if (-not $script:pudgeHidden -and $form.Visible) {
        if (-not $script:gameMode) { $form.Activate() }
        $form.BringToFront()
        return
    }

    $script:pudgeHidden = $false
    $form.Show()
    Sync-PudgeFoodVisibility
    if (-not $script:gameMode) { $form.Activate() }
    $form.BringToFront()
    $form.TopMost = $true
    Draw-Frame $script:currentAnim $script:frame

    if ($script:buttonFormVisibleBeforeHide) {
        if (-not $script:gameMode) { $buttonForm.Show() }
        Position-PudgeButtons
    }

    if ($bringItem) { $bringItem.Text = "Bring to front" }
    Set-Anim "waving"
    Show-PudgeSpeech "found me!"
    Start-Walk
}

function Get-PudgeLine {
    param([string[]]$Options)

    if (-not $Options -or $Options.Count -eq 0) { return "" }

    $choices = @($Options | Where-Object { $_ -ne $script:lastSpeechText })
    if ($choices.Count -eq 0) { $choices = $Options }

    return (Get-Random -InputObject $choices)
}

function Set-PudgeMood {
    param([string]$Mood)

    $script:mood = $Mood
    $script:lastInteractionAt = [DateTime]::Now
}
