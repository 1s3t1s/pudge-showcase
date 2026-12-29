# The pillow is a single trip, not an idle row. The overlay's existing animation
# timer owns it; the current working area and home position stay fixed for the trip.
$script:pillowTrip = $null
$script:pillowUsedNight = ''
$script:pillowReminderNight = ''
$script:pillowReminderCount = 0

function Get-PudgePillowNightKey([datetime]$Now) {
    if ($Now.Hour -ge 7 -and $Now.Hour -lt 22) { return '' }
    if ($Now.Hour -lt 7) { $Now = $Now.AddDays(-1) }
    return $Now.ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
}

# Travel is measured in actual screen pixels and scales with Pudge. A few
# frames of acceleration/deceleration let him step off and land gently, not
# accelerate across the entire screen to meet a fixed animation deadline.
function New-PudgePillowTiming([int]$TravelPx, [double]$Scale) {
    $speed = [Math]::Max(105.0, 190.0 * $Scale)
    $walkMs = 150 + [int][Math]::Ceiling(1000.0 * $TravelPx / $speed)
    $carryMs = 150 + [int][Math]::Ceiling(1000.0 * $TravelPx / ($speed * 0.9))
    $walkOutAt = 180
    $fetchAt = $walkOutAt + $walkMs
    $carryInAt = $fetchAt + 290
    $plopAt = $carryInAt + $carryMs
    $carryOutAt = $plopAt + 1880
    $stowAt = $carryOutAt + $carryMs
    $walkInAt = $stowAt + 290
    $homeAt = $walkInAt + $walkMs
    return @{
        WalkOutAt = $walkOutAt; FetchAt = $fetchAt; CarryInAt = $carryInAt
        PlopAt = $plopAt; SpeakAt = $plopAt + 150; SpeakUntil = $plopAt + 1590
        CarryOutAt = $carryOutAt; StowAt = $stowAt; WalkInAt = $walkInAt
        HomeAt = $homeAt; EndAt = $homeAt + 130
    }
}

function Get-PudgePillowWalkProgress([int]$ElapsedMs, [int]$DurationMs) {
    if ($ElapsedMs -le 0) { return 0.0 }
    if ($ElapsedMs -ge $DurationMs) { return 1.0 }
    $ease = [Math]::Min(150.0, $DurationMs / 3.0)
    $effective = $DurationMs - $ease
    if ($ElapsedMs -lt $ease) {
        return ($ElapsedMs * $ElapsedMs) / (2.0 * $ease * $effective)
    }
    if ($ElapsedMs -gt $DurationMs - $ease) {
        $remaining = $DurationMs - $ElapsedMs
        return 1.0 - (($remaining * $remaining) / (2.0 * $ease * $effective))
    }
    return ($ElapsedMs - $ease / 2.0) / $effective
}

# Distance: 0 = home, 1 = fully clipped. Walk: 1 = toward edge, -1 = toward home.
# A negative Cell uses the existing ordinary idle/walk art instead of pillow art.
function Get-PudgePillowSample([int]$ElapsedMs, $Timing) {
    $cell = -1
    $distance = 0.0
    $walk = 0
    $step = 0
    if ($ElapsedMs -lt $Timing.WalkOutAt) {
        # A short beat before stepping off.
    } elseif ($ElapsedMs -lt $Timing.FetchAt) {
        $leg = $ElapsedMs - $Timing.WalkOutAt
        $distance = Get-PudgePillowWalkProgress $leg ($Timing.FetchAt - $Timing.WalkOutAt)
        $walk = 1
        $step = [int][Math]::Floor($leg / 115.0)
    } elseif ($ElapsedMs -lt $Timing.CarryInAt) {
        $distance = 1.0
        if ($ElapsedMs -ge $Timing.FetchAt + 70) { $cell = 0 }
    } elseif ($ElapsedMs -lt $Timing.PlopAt) {
        $leg = $ElapsedMs - $Timing.CarryInAt
        $distance = 1.0 - (Get-PudgePillowWalkProgress $leg ($Timing.PlopAt - $Timing.CarryInAt))
        $cell = @(0,1,0,2)[[int][Math]::Floor($leg / 120.0) % 4]
    } elseif ($ElapsedMs -lt $Timing.CarryOutAt) {
        $pose = $ElapsedMs - $Timing.PlopAt
        if ($pose -lt 150) { $cell = 0 }
        elseif ($pose -lt 400) { $cell = 3 }
        elseif ($pose -lt 960) { $cell = 4 }
        elseif ($pose -lt 1110) { $cell = 5 }
        elseif ($pose -lt 1590) { $cell = 4 }
        elseif ($pose -lt 1750) { $cell = 3 }
        else { $cell = 0 }
    } elseif ($ElapsedMs -lt $Timing.StowAt) {
        $leg = $ElapsedMs - $Timing.CarryOutAt
        $distance = Get-PudgePillowWalkProgress $leg ($Timing.StowAt - $Timing.CarryOutAt)
        $cell = @(0,2,0,1)[[int][Math]::Floor($leg / 120.0) % 4]
    } elseif ($ElapsedMs -lt $Timing.WalkInAt) {
        $distance = 1.0
        if ($ElapsedMs -lt $Timing.StowAt + 70) { $cell = 0 }
    } elseif ($ElapsedMs -lt $Timing.HomeAt) {
        $leg = $ElapsedMs - $Timing.WalkInAt
        $distance = 1.0 - (Get-PudgePillowWalkProgress $leg ($Timing.HomeAt - $Timing.WalkInAt))
        $walk = -1
        $step = [int][Math]::Floor($leg / 115.0)
    }
    return [pscustomobject]@{
        Cell = $cell; Distance = $distance; Walk = $walk; Step = $step
        Complete = ($ElapsedMs -ge $Timing.EndAt)
    }
}

function Get-PudgePillowEdge([Drawing.Rectangle]$Bounds, [Drawing.Rectangle]$Area) {
    if ($Bounds.Left - $Area.Left -le $Area.Right - $Bounds.Right) { return $Area.Left - $Bounds.Width }
    return $Area.Right
}

function Test-PudgePillowInterrupted {
    param([switch]$AllowAmbientMotion)

    return ($script:pudgeHidden -or $script:isAsleep -or $script:gameMode -or $script:isFocusMode -or
        $script:mouseDown -or $script:dragging -or $script:buttonUiMouseDown -or
        $script:isEdgeHiding -or $script:edgeLatchSide -or
        (!$AllowAmbientMotion -and ($script:moving -or $script:eyeTrackingActive)) -or
        $script:draggedFood -or $script:bowlGrab -or $script:rimPress -or $script:foodTarget -or
        $script:postMealMessyActive -or $script:postMealNapkinDragging -or $script:postMealPendingAnim)
}

function Start-PudgePillowReminder([datetime]$At, [string]$Line) {
    $night = Get-PudgePillowNightKey $At
    if (!$night -or $night -eq $script:pillowUsedNight -or (Test-PudgePillowInterrupted)) { return $false }
    # Count delivered bedtime reminders only, not timer ticks, meals or wake grace.
    if ($night -ne $script:pillowReminderNight) {
        $script:pillowReminderNight = $night
        $script:pillowReminderCount = 0
    }
    $script:pillowReminderCount++
    if ($script:pillowReminderCount -lt 3 -or $script:currentAnim -ne 'idle' -or
        $script:reactionScale -ne 1 -or (Test-PudgeAnimationLocked)) { return $false }
    if (!(Start-PudgePillowTrip $Line)) { return $false }

    $script:pillowUsedNight = $night
    Save-PudgeState
    return $true
}

function Test-PudgePillowPreviewReady {
    if ((Test-PudgePillowInterrupted -AllowAmbientMotion) -or $script:reactionScale -ne 1 -or
        (Test-PudgeAnimationLocked)) { return $false }
    # Context clicks often arrive during an ordinary walk or a nearby glance.
    # The preview can replace those, but never an active reaction or reminder.
    return ($script:currentAnim -in @('idle','runLeft','runRight') -or (Test-PudgeNoticeAnim $script:currentAnim))
}

function Start-PudgePillowPreview {
    if (!(Test-PudgePillowPreviewReady)) { return $false }
    return Start-PudgePillowTrip (Get-PudgeLine $pudgeLines.sleepReminder) -Preview
}

function Start-PudgePillowTrip([string]$Line, [switch]$Preview) {
    $bounds = $form.Bounds
    $area = [Windows.Forms.Screen]::FromRectangle($bounds).WorkingArea
    if (!$area.Contains($bounds)) { return $false }
    $art = $null
    try {
        $art = [PudgeApp]::Image('pudge-pillow-nudge.png')
        if ($art.Width -ne 1536 -or $art.Height -ne 1024) { return $false }
        $edge = Get-PudgePillowEdge $bounds $area
        $timing = New-PudgePillowTiming ([Math]::Abs($edge - $bounds.Left)) ($script:renderW / $cellW)
        if ($Preview) {
            if ($script:moving -or $script:currentAnim -ne 'idle') { Stop-Walk }
            $script:eyeTrackingActive = $false
            $script:cursorNoticeEndsAt = [DateTime]::MinValue
        }
        $script:pillowTrip = @{
            Home = $bounds.Location; Area = $area; Edge = $edge; Timing = $timing
            Art = $art; Clock = [Diagnostics.Stopwatch]::StartNew(); Said = $false; Line = $Line
            Preview = [bool]$Preview; PriorSpeech = $null
            LastMs = 0; Carry = $false; Clipped = $false; LastFrameKey = $null
        }
        $art = $null
    } catch { return $false }
    finally { if ($art) { $art.Dispose() } }
    $animTimer.Interval = 40
    return $true
}

function Stop-PudgePillow {
    $trip = $script:pillowTrip
    if (!$trip) { return }
    $script:pillowTrip = $null
    $trip.Clock.Stop()
    $trip.Art.Dispose()
    if ($trip.Said -and $script:lastSpeechText -eq $trip.Line) {
        $speechTimer.Stop()
        $speechForm.Hide()
        if ($trip.Preview) { $script:lastSpeechText = $trip.PriorSpeech }
    }
    $area = [Windows.Forms.Screen]::FromPoint($trip.Home).WorkingArea
    $point = Get-PudgeBoundedLocation $trip.Home $form.Size $area
    Draw-Frame $script:currentAnim $script:frame $point
    $animTimer.Interval = $anims[$script:currentAnim].durations[$script:frame]
    Position-PudgeButtons
}

# Painted bounds from the six 512px source cells, aligned to idle's foot line
# (y=183 on the 272x208 seat). Pillow space extends to the right, not into Pudge.
$script:pillowCels = @(
    @(100,113,328,305, 44,18,178,166),
    @(584,111,343,314, 38,13,187,171),
    @(1102,111,338,308, 43,17,180,167),
    @(69,645,382,299, 43,23,207,161),
    @(64,625,386,319, 43,11,210,173),
    @(62,625,388,319, 42,10,211,174)
)

# Bounds of the existing walk-row cels in playback order. The left row is
# the reverse of the right. Anchor to the idle's foot line and soften the
# full-speed squash/stretch for this particular leisurely walk only.
$script:pillowWalkTop = @(9, 8, 35, 5, 16, 27, 25, 9)
$script:pillowWalkBottom = @(198, 199, 173, 203, 191, 181, 182, 199)

function Get-PudgePillowWalkCel([int]$Step, [bool]$Left) {
    $index = if ($Left) { ($Step + 1) % 8 } else { ($Step + 6) % 8 }
    $bounds = if ($Left) { 7 - $index } else { $index }
    $row = if ($Left) { $anims.runLeft.row } else { $anims.runRight.row }
    $top = $script:pillowWalkTop[$bounds]
    $height = $script:pillowWalkBottom[$bounds] - $top
    return [pscustomobject]@{
        Row = $row; Index = $index; Top = $top; Height = $height
        WaddleHeight = 159 + ($height - 159) * 0.36
    }
}

function Draw-PudgePillowSample($Trip, $Sample) {
    # Keep the actual window on this monitor. Translate inside its bitmap for
    # the last part, so even a shared monitor edge clips the entire character.
    $x = [int][Math]::Round($Trip.Home.X + ($Trip.Edge - $Trip.Home.X) * $Sample.Distance)
    $left = [Math]::Max($Trip.Area.Left, [Math]::Min($Trip.Area.Right - $script:renderW, $x))
    $dx = $x - $left
    $carry = $Sample.Cell -ge 0
    $clipped = ($Sample.Distance -ge 1.0 -or ($carry -ne $Trip.Carry -and !$Trip.Clipped))
    $walk = if (!$clipped -and $Sample.Walk) {
        Get-PudgePillowWalkCel $Sample.Step ((($Trip.Edge - $Trip.Home.X) * $Sample.Walk) -lt 0)
    }
    $key = "$left,$dx,$clipped,$($Sample.Cell),$($walk.Row),$($walk.Index)"
    if ($key -eq $Trip.LastFrameKey) { return }
    $script:gfx.Clear([Drawing.Color]::Transparent)
    if (!$clipped) {
        if ($carry) {
            $box = $script:pillowCels[$Sample.Cell]
            $src = [Drawing.Rectangle]::new($box[0], $box[1], $box[2], $box[3])
            $sx = $script:renderW / $cellW
            $sy = $script:renderH / $cellH
            $dst = [Drawing.Rectangle]::new($dx + $box[4]*$sx, $box[5]*$sy, $box[6]*$sx, $box[7]*$sy)
            $script:gfx.DrawImage($Trip.Art, $dst, $src, [Drawing.GraphicsUnit]::Pixel)
        } elseif ($walk) {
            $sy = $script:renderH / $cellH
            $src = [Drawing.Rectangle]::new($walk.Index * $cellW, $walk.Row * $cellH + $walk.Top, $cellW, $walk.Height)
            $h = [int][Math]::Round($walk.WaddleHeight * $sy)
            $y = [int][Math]::Round(183 * $sy) - $h
            $dst = [Drawing.Rectangle]::new($dx, $y, $script:renderW, $h)
            $script:gfx.DrawImage($sheet, $dst, $src, [Drawing.GraphicsUnit]::Pixel)
        } else {
            $src = [Drawing.Rectangle]::new(0, 0, $cellW, $cellH)
            $dst = [Drawing.Rectangle]::new($dx, 0, $script:renderW, $script:renderH)
            $script:gfx.DrawImage($sheet, $dst, $src, [Drawing.GraphicsUnit]::Pixel)
        }
    }
    Update-Layered-Bitmap $script:frameBitmap ([Drawing.Point]::new($left, $Trip.Home.Y))
    $Trip.Clipped = $clipped
    $Trip.Carry = $carry
    $Trip.LastFrameKey = $key
}

function Update-PudgePillow {
    $trip = $script:pillowTrip
    try {
        $ms = $trip.Clock.ElapsedMilliseconds
        if ($ms -ge $trip.Timing.EndAt -or $ms - $trip.LastMs -gt 500 -or (Test-PudgePillowInterrupted) -or
            [Windows.Forms.Screen]::FromPoint($trip.Home).WorkingArea -ne $trip.Area) {
            Stop-PudgePillow
            return
        }
        $trip.LastMs = $ms
        $sample = Get-PudgePillowSample $ms $trip.Timing
        Draw-PudgePillowSample $trip $sample
        if (!$trip.Said -and $ms -ge $trip.Timing.SpeakAt -and $ms -lt $trip.Timing.SpeakUntil) {
            $trip.Said = $true
            if ($trip.Preview) { $trip.PriorSpeech = $script:lastSpeechText }
            Show-PudgeSpeech $trip.Line
            $speechTimer.Interval = $trip.Timing.SpeakUntil - $ms
        }
    } catch {
        Stop-PudgePillow
    }
}
