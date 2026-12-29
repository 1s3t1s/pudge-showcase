# Each loose serving owns its window and interaction state. One scheduler drives Pudge.
$foodItems = [Collections.ArrayList]::new()
$script:foodTarget = $null
$script:biscuitPickupFrames = 40
$script:bowlGrab = $null
# A serving detaches on press as before. Only a release inside the drag slop is a click.
$script:rimPress = $null
$script:rimPick = $null
$script:rimPop = @(0, 4, 8, 12, 15, 16, 15, 13, 12)
$script:rimHeadroom = 16
$script:draggedFood = $null
$script:bowlReady = $false
$script:lastBiscuitSniff = ''
$script:biscuitCaughtLines = @('eep!', 'oink?', 'snorf...', 'who, me?', 'just sniffing')
$script:lastBiscuitCaughtLine = ''
$script:heistInnocentLines = @(
    'what snack?', 'just looking', 'good pig.', 'only sniffed', 'crumb? where?',
    'empty hooves', 'oh, hi.', 'just passing', 'no nibble.', 'nice floor.',
    'tiny stretch', 'was dust.', 'smelled something', 'see? sitting.', 'my belly oinked'
)
$script:lastHeistInnocentLine = ''

function New-PudgeFoodWindow([string]$Title, [int]$Width, [int]$Height) {
    $window = New-Object PudgeFoodForm
    $window.Text = $Title
    $window.FormBorderStyle = 'None'
    $window.StartPosition = 'Manual'
    $window.ShowInTaskbar = $false
    $window.TopMost = $true
    $window.AutoScaleMode = 'None'
    # Size the native window after creation so Windows keeps the tiny sprite bounds.
    [void]$window.Handle
    $window.ClientSize = [Drawing.Size]::new($Width, $Height)
    $window.BackColor = [Drawing.Color]::Magenta
    $window.TransparencyKey = $window.BackColor
    return $window
}

function Get-PudgeBoundedLocation([Drawing.Point]$Point, [Drawing.Size]$Size, [Drawing.Rectangle]$Area) {
    return [Drawing.Point]::new(
        [Math]::Max($Area.Left, [Math]::Min($Area.Right - $Size.Width, $Point.X)),
        [Math]::Max($Area.Top, [Math]::Min($Area.Bottom - $Size.Height, $Point.Y)))
}

function Set-PudgeDraggedFood($item, [Drawing.Point]$Pointer) {
    $area = [Windows.Forms.Screen]::FromPoint($Pointer).WorkingArea
    $point = [Drawing.Point]::Subtract($Pointer, [Drawing.Size]$item.Grab)
    $item.Window.Location = Get-PudgeBoundedLocation $point $item.Window.Size $area
}

function Start-PudgeFoodEdgeDrop($item, [Drawing.Rectangle]$Area) {
    $bounds = $item.Window.Bounds
    $inset = 18
    if ($bounds.Left -ge $Area.Left + $inset -and $bounds.Right -le $Area.Right - $inset -and
        $bounds.Top -ge $Area.Top + $inset -and $bounds.Bottom -le $Area.Bottom - $inset) { return }

    $x = $bounds.X
    if ($bounds.Left -lt $Area.Left + $inset) { $x += 38 }
    if ($bounds.Right -gt $Area.Right - $inset) { $x -= 38 }
    $item.DropStart = $bounds.Location
    $item.DropArea = $Area
    $item.DropEnd = Get-PudgeBoundedLocation ([Drawing.Point]::new(
        $x, [Math]::Min($bounds.Y + 48, $Area.Bottom - $bounds.Height - 10))) $bounds.Size $Area
    $item.DropFrame = 0
    $item.Phase = 'fall'
    $item.Interval = 25
}

function Update-PudgeFoodEdgeDrop($item) {
    $item.DropFrame++
    $start = $item.DropStart
    $end = $item.DropEnd
    $t = [Math]::Min(1, $item.DropFrame / 12.0)
    $x = $start.X + ($end.X - $start.X) * $t
    $y = $start.Y + ($end.Y - $start.Y) * $t * $t
    if ($end.Y -le $start.Y) { $y -= 18 * 4 * $t * (1 - $t) }
    if ($item.DropFrame -gt 12) {
        $bounce = ($item.DropFrame - 12) / 8.0
        $y = $end.Y - 11 * 4 * $bounce * (1 - $bounce)
    }
    $item.Window.Location = Get-PudgeBoundedLocation ([Drawing.Point]::new($x,$y)) $item.Window.Size $item.DropArea
    if ($item.DropFrame -ge 20) {
        $item.Phase = 'waiting'
        $item.Interval = 65
    }
}

function Set-PudgeBowlLocation([Drawing.Point]$Point) {
    $area = [Windows.Forms.Screen]::FromPoint($Point).WorkingArea
    $bowlForm.Location = Get-PudgeBoundedLocation $Point $bowlForm.Size $area
    foreach ($item in $foodItems) {
        if ($item.Phase -eq 'stocked') { Set-PudgeFoodOnRim $item }
    }
}

# Bowl furniture and dragged servings use a fixed desk scale.
function Initialize-PudgeFoodBowlLayout {
    $sy = 1.0
    $gap = 6
    $padding = 10
    $x = $padding
    $tallest = 0
    foreach ($kind in $foodKinds) {
        $size = $kind.Image.Size
        $kind.RimBounds = [Drawing.Rectangle]::new($x, 0, $size.Width, $size.Height)
        $tallest = [Math]::Max($tallest, $size.Height)
        $x += $size.Width + $gap
    }
    # Reserve space above the cone; lifting a card never resizes or moves the tray.
    $baseline = $tallest + 3 + $script:rimHeadroom
    foreach ($kind in $foodKinds) {
        $bounds = $kind.RimBounds
        $bounds.Y = $baseline - $bounds.Height
        $kind.RimBounds = $bounds
    }
    $script:bowlPaintTop = $baseline - 20 * $sy
    $script:bowlPaintScale = $sy
    $bowlForm.ClientSize = [Drawing.Size]::new($x - $gap + $padding, $baseline + 22 * $sy)
}

function Get-PudgeFoodDropSize($item) {
    $pet = Get-PudgeScaledBounds $script:scale 1.0
    return [Drawing.Size]::new(
        $item.Kind.Image.Width * $pet.Width / $cellW, $item.Kind.Image.Height * $pet.Height / $cellH)
}

function Set-PudgeFoodDropSize($item, [Drawing.Rectangle]$Area) {
    $old = $item.Window.Bounds
    $size = Get-PudgeFoodDropSize $item
    if ($size -eq $old.Size) { return }
    $point = [Drawing.Point]::new($old.X + ($old.Width - $size.Width) / 2,
        $old.Y + ($old.Height - $size.Height) / 2)
    $item.Window.Bounds = [Drawing.Rectangle]::new((Get-PudgeBoundedLocation $point $size $Area), $size)
}

function Set-PudgeFoodOnRim($item) {
    $item.Window.ClientSize = $item.Kind.RimBounds.Size
    $item.Window.Location = $bowlForm.PointToScreen($item.Kind.RimBounds.Location)
}

function Get-PudgeRimBounds($item) {
    $slot = $item.Kind.RimBounds
    if ($item -ne $script:rimPick.Item) { return $slot }
    $lift = $script:rimPop[$script:rimPick.Frame]
    return [Drawing.Rectangle]::new($slot.X, $slot.Y - $lift, $slot.Width, $slot.Height)
}

function Get-PudgeRimFood([Drawing.Point]$Point) {
    foreach ($item in $foodItems) {
        if ($item.Phase -ne 'stocked') { continue }
        # Keep the original silhouette clickable as the snack rises under a still pointer.
        $bounds = Get-PudgeRimBounds $item
        $sprite = $item.Kind.Image
        if ($bounds.Contains($Point) -and $sprite.GetPixel(($Point.X-$bounds.X),($Point.Y-$bounds.Y)).A -gt 0) { return $item }
        if ($item -eq $script:rimPick.Item) {
            $slot = $item.Kind.RimBounds
            if ($slot.Contains($Point) -and $sprite.GetPixel(($Point.X-$slot.X),($Point.Y-$slot.Y)).A -gt 0) { return $item }
        }
    }
}

function Draw-PudgeFoodSprite($Graphics, $Sprite, [Drawing.Rectangle]$Bounds) {
    $Graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $Graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
    $Graphics.DrawImage($Sprite,$Bounds,0,0,$Sprite.Width,$Sprite.Height,[Drawing.GraphicsUnit]::Pixel)
}

function Return-PudgeFood($item) {
    if ($script:foodTarget -eq $item) { $script:foodTarget = $null }
    foreach ($other in $foodItems) {
        if ($other -ne $item -and $other.Kind -eq $item.Kind -and $other.Phase -eq 'stocked') {
            $item.Phase = 'removed'
            $foodItems.Remove($item)
            $item.Window.Dispose()
            return
        }
    }
    $item.Phase = 'stocked'
    $item.Window.Hide()
    Set-PudgeFoodOnRim $item
    $bowlForm.Invalidate()
}

function Sync-PudgeFoodVisibility {
    if (-not $script:bowlReady) { return }
    if ($script:pudgeHidden) {
        $script:rimPress = $script:rimPick = $null
        $script:bowlGrab = $null
        $foodDragTimer.Stop()
        if ($null -ne $script:draggedFood) {
            Return-PudgeFood $script:draggedFood
            $script:draggedFood = $null
        }
        foreach ($item in $foodItems) { $item.Window.Hide() }
        $bowlForm.Hide()
        return
    }
    $bowlForm.ClickThrough = [bool]$script:gameMode
    if (-not $bowlForm.Visible) { $bowlForm.Show($form) }
    foreach ($item in $foodItems) {
        if ($item.Phase -eq 'stocked') { continue }
        $item.Window.ClickThrough = $script:gameMode -or $item.Phase -in @('drag','toss')
        if (-not $item.Window.Visible) { $item.Window.Show($bowlForm) }
    }
}

function Get-PudgeFoodEatingBounds($item) {
    $pet = Get-PudgeScaledBounds ($script:scale + $feedGrowthScale) 1.0
    return [Drawing.Rectangle]::new(
        $pet.Left + $item.Kind.Anchor.X * $pet.Width / $cellW, $pet.Top + $item.Kind.Anchor.Y * $pet.Height / $cellH,
        $item.Kind.Image.Width * $pet.Width / $cellW, $item.Kind.Image.Height * $pet.Height / $cellH)
}

function Test-PudgeFoodOnPet($item) {
    if ($null -eq $script:frameBitmap) { return $false }
    $pet = [Drawing.Rectangle]::new($form.Location, $script:frameBitmap.Size)
    $food = $item.Window.Bounds
    $overlap = [Drawing.Rectangle]::Intersect($pet, $food)
    for ($y = $overlap.Top; $y -lt $overlap.Bottom; $y++) {
        $foodY = [int][Math]::Floor(($y - $food.Top) * $item.Kind.Image.Height / $food.Height)
        for ($x = $overlap.Left; $x -lt $overlap.Right; $x++) {
            if ($script:frameBitmap.GetPixel($x - $pet.Left, $y - $pet.Top).A -eq 0) { continue }
            $foodX = [int][Math]::Floor(($x - $food.Left) * $item.Kind.Image.Width / $food.Width)
            if ($item.Kind.Image.GetPixel($foodX, $foodY).A -gt 0) { return $true }
        }
    }
    return $false
}

function Complete-PudgeFoodMeal($item, [string[]]$Lines) {
    Invoke-PudgeFeed $item.Kind.Anim $Lines $item.Kind.Settle $item.Kind.Bonus
    Return-PudgeFood $item
}

function Update-PudgeFoodPickup($item) {
    $target = Get-PudgeFoodEatingBounds $item
    # Leave the aligned biscuit visible for a tick before the baked-in sprite takes over.
    if ($item.PickupFrame -eq $script:biscuitPickupFrames -and $item.Window.Bounds -eq $target) {
        Complete-PudgeFoodMeal $item $item.PickupLines
        return
    }

    $item.PickupFrame = [Math]::Min($script:biscuitPickupFrames, $item.PickupFrame + 1)
    $t = $item.PickupFrame / [double]$script:biscuitPickupFrames
    $ease = $t * $t * (3 - 2 * $t)
    $start = $item.PickupStart
    $item.Window.Bounds = [Drawing.Rectangle]::new(
        $start.X + ($target.X - $start.X) * $ease,
        $start.Y + ($target.Y - $start.Y) * $ease,
        $start.Width + ($target.Width - $start.Width) * $ease,
        $start.Height + ($target.Height - $start.Height) * $ease)
}

function Test-PudgeHeistWatched {
    $cursor = $form.PointToClient([Windows.Forms.Cursor]::Position)
    return ([Math]::Abs($cursor.X - $script:renderW / 2) -lt $script:renderW * 0.34 -and
        [Math]::Abs($cursor.Y - $script:renderH / 2) -lt $script:renderH * 0.42)
}

# The food scheduler owns the catch sequence while the animation timer advances its frames.
function Update-PudgeCaughtHeist($item) {
    if ($script:oneShotAnim) { return }
    $now = [DateTime]::UtcNow
    switch ($item.CatchStage) {
        'idle' {
            if ($now -lt $item.CatchUntil) { return }
            $item.CatchStage = 'look'
            Set-Anim 'noticeCenter'
            $item.CatchUntil = $now.AddMilliseconds((Get-AnimDurationMs 'noticeCenter'))
            return
        }
        'look' {
            if ($now -lt $item.CatchUntil) { return }
            Set-Anim (Get-Random -InputObject @('waiting','curious'))
            $choices = $script:heistInnocentLines -ne $script:lastHeistInnocentLine
            $script:lastHeistInnocentLine = Get-Random -InputObject $choices
            Show-PudgeSpeech $script:lastHeistInnocentLine
            $item.CatchStage = 'acting'
            $item.CatchUntil = $now.AddMilliseconds([Math]::Max((Get-AnimDurationMs $script:currentAnim), [int]$speechTimer.Interval))
            return
        }
        'acting' {
            if ($now -lt $item.CatchUntil) { return }
        }
    }

    # Both the first startle and every completed excuse settle into a fresh idle pause.
    if ($script:currentAnim -ne 'idle') { Set-Anim 'idle' }
    $item.CatchStage = 'idle'
    $item.CatchUntil = $now.AddMilliseconds((Get-Random -Minimum 1400 -Maximum 3201))
}

function Update-PudgeFood($item) {
    if ($item.Phase -eq 'direct') {
        if ($script:pudgeHidden) { return }
        if (-not $script:isAsleep) {
            Complete-PudgeFoodMeal $item $item.Kind.Lines
            return
        }
        $item.Phase = 'sniff'
        $script:moving = $false
        $moveTimer.Stop()
        $ambientSettleTimer.Stop()
        $petSettleTimer.Stop()
        $choices = $item.Kind.Sniff -ne $script:lastBiscuitSniff
        $script:lastBiscuitSniff = Get-Random -InputObject $choices
        Wake-Pudge -BiscuitRemark $script:lastBiscuitSniff
        return
    }
    if ($item.Phase -eq 'sniff') {
        if ($script:isAsleep -or $script:pudgeHidden -or
            $script:oneShotAnim -eq 'cozySleep' -or (Test-PudgeAnimationLocked)) { return }
        Complete-PudgeFoodMeal $item $item.Kind.Lines
        return
    }
    if ($item.Phase -eq 'fall') {
        if (-not $script:pudgeHidden) { Update-PudgeFoodEdgeDrop $item }
        return
    }
    if ($item.Phase -notin @('waiting','peek','sneak','caught','pickup')) { return }
    if ($script:isAsleep -or $script:pudgeHidden -or $script:isEdgeHiding -or
        $script:edgeLatchSide -or $script:mouseDown -or $script:dragging -or $script:postMealNapkinDragging -or
        (Test-PudgeAnimationLocked)) { return }

    if ($item.Phase -eq 'pickup') {
        if ($script:currentAnim -ne $item.Kind.PickupWalk) { Set-Anim $item.Kind.PickupWalk }
        Update-PudgeFoodPickup $item
        return
    }
    $watched = Test-PudgeHeistWatched
    if ($item.Phase -eq 'caught') {
        if ($script:isFocusMode -or $script:oneShotAnim -eq 'startled') { return }
        if ($watched) { Update-PudgeCaughtHeist $item; return }
        $item.Phase = 'sneak'
    }
    $mouth = Get-PudgePostMealMouthPosition
    $dx = $item.Window.Left + $item.Window.Width / 2 - ($form.Left + $mouth.X * $script:renderW / $cellW)
    $dy = $item.Window.Top + $item.Window.Height / 2 - ($form.Top + $mouth.Y * $script:renderH / $cellH)
    # Stop at the closest position from which Pudge can collect the biscuit on screen.
    $dropArea = [Windows.Forms.Screen]::FromRectangle($item.Window.Bounds).WorkingArea
    $destination = Get-PudgeBoundedLocation ([Drawing.Point]::new($form.Left + $dx, $form.Top + $dy)) $form.Size $dropArea
    $travelX = $destination.X - $form.Left
    $travelY = $destination.Y - $form.Top
    $distance = [Math]::Sqrt($travelX * $travelX + $travelY * $travelY)
    if ($distance -le [Math]::Max(16, 26 * $script:renderW / $cellW)) {
        $moveTimer.Stop()
        $ambientSettleTimer.Stop()
        $petSettleTimer.Stop()
        $script:moving = $false
        $script:eyeTrackingActive = $false
        $item.PickupLines = if ($item.Phase -in @('sneak','caught')) {
            $item.Kind.Heist
        } else {
            $item.Kind.Lines
        }
        $item.Phase = 'pickup'
        $item.PickupStart = $item.Window.Bounds
        $item.PickupFrame = 0
        $item.Interval = 32
        Set-Anim $item.Kind.PickupWalk
        return
    }
    if ($script:isFocusMode) { return }
    $moveTimer.Stop()
    $script:moving = $false
    $script:eyeTrackingActive = $false
    if ($item.Phase -eq 'waiting') {
        $ambientSettleTimer.Stop()
        $petSettleTimer.Stop()
        $item.Phase = 'peek'
        $item.PeekUntil = [DateTime]::Now.AddMilliseconds(750)
        Set-Anim (Get-PudgeDirectionalLook $dx $dy)
        return
    }
    if ($item.Phase -eq 'peek' -and [DateTime]::Now -lt $item.PeekUntil) { return }
    if ($watched) {
        $item.Phase = 'caught'
        $item.CatchStage = 'startled'
        Start-OneShotAnim 'startled' 'idle'
        $choices = $script:biscuitCaughtLines -ne $script:lastBiscuitCaughtLine
        $script:lastBiscuitCaughtLine = Get-Random -InputObject $choices
        Show-PudgeSpeech $script:lastBiscuitCaughtLine
        return
    }

    $item.Phase = 'sneak'
    $walk = if ($dx -lt 0) { 'runLeft' } else { 'runRight' }
    if ($script:currentAnim -ne $walk) { Set-Anim $walk }
    $step = [Math]::Min($distance, [Math]::Max(3, 5 * $script:scale))
    $next = [Drawing.Point]::new($form.Left + $step * $travelX / $distance, $form.Top + $step * $travelY / $distance)
    $area = [Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    $nextBounds = [Drawing.Rectangle]::new($next, $form.Size)
    if (-not $area.Contains($nextBounds)) {
        # Crossing a monitor seam is safe only when every pixel is on usable desktop.
        $covered = 0
        foreach ($screen in [Windows.Forms.Screen]::AllScreens) {
            $part = [Drawing.Rectangle]::Intersect($screen.WorkingArea, $nextBounds)
            $covered += $part.Width * $part.Height
        }
        if ($covered -lt $form.Width * $form.Height) { $next = Get-PudgeBoundedLocation $next $form.Size $area }
    }
    $form.Location = $next
    Position-PudgeButtons
}

function Get-PudgeNearestFood {
    if ($script:foodTarget.Phase -in @('sniff','pickup')) { return $script:foodTarget }
    $mouth = Get-PudgePostMealMouthPosition
    $x = $form.Left + $mouth.X * $script:renderW / $cellW
    $y = $form.Top + $mouth.Y * $script:renderH / $cellH
    $nearest = $null
    $best = [double]::PositiveInfinity
    foreach ($item in $foodItems) {
        if ($item.Phase -eq 'direct') { return $item }
        if ($item.Phase -notin @('waiting','peek','sneak','caught')) { continue }
        $dx = $item.Window.Left + $item.Window.Width / 2 - $x
        $dy = $item.Window.Top + $item.Window.Height / 2 - $y
        $distance = $dx * $dx + $dy * $dy
        if ($distance -lt $best) { $best = $distance; $nearest = $item }
    }
    # Keep the same catch while watched, then pursue the nearest loose serving.
    if ($script:foodTarget.Phase -eq 'caught' -and (Test-PudgeHeistWatched)) { return $script:foodTarget }
    return $nearest
}

function Get-PudgeTossDestination($item, [Drawing.Rectangle]$Area) {
    # Reserve room for both the desk-sized sprite and its scaled landing footprint.
    $land = Get-PudgeFoodDropSize $item
    $w = [Math]::Max($land.Width, $item.Window.Width)
    $h = [Math]::Max($land.Height, $item.Window.Height)
    $left = $Area.Left + 18
    $top = $Area.Top + 18
    $right = [Math]::Max($left, $Area.Right - $w - 18)
    $bottom = [Math]::Max($top, $Area.Bottom - $h - 18)
    $tray = [Drawing.Rectangle]::Inflate($bowlForm.Bounds, 42, 42)
    $pet = [Drawing.Rectangle]::Inflate($form.Bounds, 28, 28)
    $best = -1
    # On crowded screens try the four corners too, preferring to miss the tray.
    for ($i = 0; $i -lt 20; $i++) {
        if ($i -lt 16) {
            $x = Get-Random -Minimum $left -Maximum ($right + 1)
            $y = Get-Random -Minimum $top -Maximum ($bottom + 1)
        } else {
            $x = if ($i % 2) { $left } else { $right }
            $y = if ($i -lt 18) { $top } else { $bottom }
        }
        $box = [Drawing.Rectangle]::new($x,$y,$w,$h)
        $score = 0
        if (-not $tray.IntersectsWith($box)) { $score += 2 }
        if (-not $pet.IntersectsWith($box)) { $score++ }
        if ($score -gt $best) { $choice = $box; $best = $score }
        if ($score -eq 3) { break }
    }
    $point = [Drawing.Point]::new($choice.X + ($w-$item.Window.Width)/2, $choice.Y + ($h-$item.Window.Height)/2)
    return Get-PudgeBoundedLocation $point $item.Window.Size $Area
}

function Start-PudgeFoodToss($item) {
    # Land on Pudge's monitor, even if the tray is across an impassable monitor seam.
    $item.DropArea = [Windows.Forms.Screen]::FromRectangle($form.Bounds).WorkingArea
    $item.DropStart = $item.Window.Location
    $item.DropEnd = Get-PudgeTossDestination $item $item.DropArea
    $item.DropFrame = 0
    $item.Interval = 16
    $item.NextTick = [DateTime]::MinValue
    $item.Phase = 'toss'
    $item.Window.ClickThrough = $true
    New-PudgeServing $item.Kind | Out-Null
    $foodTimer.Start()
}

function Update-PudgeFoodToss($item) {
    $item.DropFrame++
    $start = $item.DropStart
    $end = $item.DropEnd
    $t = [Math]::Min(1.0, $item.DropFrame / 20.0)
    # A quadratic arc with its control point kept below the work area's top.
    $lift = [Math]::Min(150.0, [Math]::Max(0.0, ($start.Y + $end.Y - 2*$item.DropArea.Top) / 4.0))
    $point = [Drawing.Point]::new($start.X + ($end.X-$start.X)*$t,
        $start.Y + ($end.Y-$start.Y)*$t - 4*$lift*$t*(1-$t))
    $area = [Windows.Forms.Screen]::FromPoint($point).WorkingArea
    $item.Window.Location = Get-PudgeBoundedLocation $point $item.Window.Size $area
    if ($t -lt 1) { return }
    # Only a real drag onto Pudge can wake him. A toss is always a loose serving.
    Set-PudgeFoodDropSize $item $item.DropArea
    $item.Window.ClickThrough = [bool]$script:gameMode
    $item.Phase = 'waiting'
    $item.Interval = 65
}

function Update-PudgeFoodBowl {
    if ($script:pudgeHidden) { return }
    $now = [DateTime]::UtcNow
    $animating = $false
    if ($script:rimPick -and $script:rimPick.Frame -lt ($script:rimPop.Count-1)) {
        $script:rimPick.Frame++
        $bowlForm.Invalidate()
        $animating = $true
    }
    foreach ($item in $foodItems) {
        if ($item.Phase -in @('fall','toss')) {
            $animating = $true
            if ($now -ge $item.NextTick) {
                if ($item.Phase -eq 'toss') { Update-PudgeFoodToss $item }
                else { Update-PudgeFoodEdgeDrop $item }
                $item.NextTick = $now.AddMilliseconds($item.Interval)
            }
        }
    }
    $next = Get-PudgeNearestFood
    if ($next -ne $script:foodTarget) {
        if ($script:foodTarget.Phase -in @('peek','sneak','caught')) { $script:foodTarget.Phase = 'waiting' }
        $script:foodTarget = $next
    }
    if ($null -eq $next) {
        if (-not $animating) { $foodTimer.Stop() }
        return
    }
    # Finish the current bite before starting another serving or its wake-up reaction.
    if ($script:currentAnim -like 'eating*' -or $script:postMealPendingAnim -or $script:postMealNapkinDragging) { return }
    if ($now -ge $next.NextTick) {
        Update-PudgeFood $next
        $next.NextTick = $now.AddMilliseconds($next.Interval)
    }
}

function Release-PudgeFood($item, [Drawing.Point]$Pointer) {
    if ($item.Phase -ne 'drag') { return }
    $item.Phase = 'waiting'
    $item.Window.ClickThrough = [bool]$script:gameMode
    if ($bowlForm.Bounds.Contains($Pointer)) { Return-PudgeFood $item; return }
    Set-PudgeDraggedFood $item $Pointer
    # Test the dragged sprite before it grows, so a nearby drop stays a nearby drop.
    $onPet = Test-PudgeFoodOnPet $item
    $area = [Windows.Forms.Screen]::FromPoint($Pointer).WorkingArea
    Set-PudgeFoodDropSize $item $area
    if ($onPet) {
        $item.Phase = 'direct'
    } else {
        Start-PudgeFoodEdgeDrop $item $area
    }
    if (-not ($foodItems | Where-Object { $_.Kind -eq $item.Kind -and $_.Phase -eq 'stocked' })) {
        New-PudgeServing $item.Kind | Out-Null
    }
    $item.NextTick = [DateTime]::MinValue
    $foodTimer.Start()
    Update-PudgeFoodBowl
}

function Start-PudgeFoodDrag($item, [Drawing.Point]$Grab) {
    $script:draggedFood = $item
    $old = $item.Window.Bounds
    $size = $item.Kind.RimBounds.Size
    if ($old.Size -ne $size) {
        # Re-grabbing a loose snack returns it to desk size without shifting the grabbed point.
        $scaledGrab = [Drawing.Point]::new(
            [Math]::Floor($Grab.X * $size.Width / $old.Width),
            [Math]::Floor($Grab.Y * $size.Height / $old.Height))
        $pointer = [Drawing.Point]::Add($old.Location, [Drawing.Size]$Grab)
        $item.Grab = $scaledGrab
        $area = [Windows.Forms.Screen]::FromPoint($pointer).WorkingArea
        $point = [Drawing.Point]::Subtract($pointer, [Drawing.Size]$scaledGrab)
        $item.Window.Bounds = [Drawing.Rectangle]::new((Get-PudgeBoundedLocation $point $size $area), $size)
    } else {
        $item.Grab = $Grab
    }
    $item.Phase = 'drag'
    $item.Interval = 65
    $item.Window.ClickThrough = $true
    if (-not $item.Window.Visible) { $item.Window.Show($bowlForm) }
    $bowlForm.Invalidate()
    $foodDragTimer.Start()
}

# Modeless, non-activating windows need to finish a drag even when another app
# receives the button-up. Poll only during a drag and leave native capture free.
function Update-PudgeFoodDrag([Drawing.Point]$Pointer, [bool]$LeftDown) {
    if ($null -ne $script:draggedFood) {
        $press = $script:rimPress
        if ($press) {
            $slop = [Windows.Forms.SystemInformation]::DragSize
            if (2*[Math]::Abs($Pointer.X-$press.Point.X) -ge $slop.Width -or
                2*[Math]::Abs($Pointer.Y-$press.Point.Y) -ge $slop.Height) {
                # Once dragged, coming back to the origin must not count as a click.
                $script:rimPress = $null
                $bowlForm.Invalidate()
            } elseif ($LeftDown) { return }
        }
        if ($LeftDown) { Set-PudgeDraggedFood $script:draggedFood $Pointer; return }
        $item = $script:draggedFood
        $script:draggedFood = $null
        $foodDragTimer.Stop()
        if ($script:rimPress) {
            $script:rimPress = $null
            if ($press.Double) { Start-PudgeFoodToss $item }
            else {
                $script:rimPick = $press
                Return-PudgeFood $item
                $foodTimer.Start()
            }
            return
        }
        Release-PudgeFood $item $Pointer
        return
    }
    if ($null -ne $script:bowlGrab) {
        Set-PudgeBowlLocation ([Drawing.Point]::Subtract($Pointer,[Drawing.Size]$script:bowlGrab))
        if ($LeftDown) { return }
        $script:bowlGrab = $null
        Request-PudgeStateSave
    }
    $foodDragTimer.Stop()
}

function New-PudgeServing($kind) {
    $window = New-PudgeFoodWindow $kind.Label $kind.RimBounds.Width $kind.RimBounds.Height
    $item = [pscustomobject]@{
        Kind = $kind; Window = $window; Phase = 'stocked'; Interval = 65; NextTick = [DateTime]::MinValue
        Grab = [Drawing.Point]::Empty; PeekUntil = [DateTime]::MinValue
        CatchStage = ''; CatchUntil = [DateTime]::MinValue
        DropStart = $null; DropEnd = $null; DropArea = $null; DropFrame = 0
        PickupStart = $null; PickupFrame = 0; PickupLines = $null
    }
    $window.Tag = $item
    $window.Cursor = [Windows.Forms.Cursors]::Hand
    $window.AccessibleName = $kind.Label
    $window.Add_SizeChanged({ param($sender,$e) $sender.Invalidate() })
    $window.Add_Paint({
        param($sender,$e)
        Draw-PudgeFoodSprite $e.Graphics $sender.Tag.Kind.Image $sender.ClientRectangle
    })
    $window.Add_MouseDown({
        param($sender,$e)
        $sender.Capture = $false
        if ($e.Button -ne 'Left' -or $sender.Tag.Phase -in @('pickup','sniff','toss')) { return }
        Start-PudgeFoodDrag $sender.Tag $e.Location
    })
    [void]$foodItems.Add($item)
    Set-PudgeFoodOnRim $item
    $bowlForm.Invalidate()
    return $item
}

function Close-PudgeFoodBowl {
    $foodDragTimer.Dispose()
    $foodTimer.Dispose()
    foreach ($item in $foodItems.ToArray()) { $item.Window.Dispose() }
    $foodItems.Clear()
    foreach ($kind in $foodKinds) { $kind.Image.Dispose() }
    $bowlForm.Dispose()
    $bowlSprite.Dispose()
    $rimShadow.Dispose()
}

$bowlForm = New-PudgeFoodWindow 'Pudge food bowl' 1 1
$bowlForm.Cursor = [Windows.Forms.Cursors]::SizeAll
$foodTimer = New-Object Windows.Forms.Timer
$foodTimer.Interval = 16
$foodTimer.Add_Tick({ Update-PudgeFoodBowl })
$foodDragTimer = New-Object Windows.Forms.Timer
$foodDragTimer.Interval = 16
$foodDragTimer.Add_Tick({
    $down = ([Windows.Forms.Control]::MouseButtons -band [Windows.Forms.MouseButtons]::Left) -ne 0
    Update-PudgeFoodDrag ([Windows.Forms.Cursor]::Position) $down
})

function Draw-PudgeBowl($Graphics, [int]$PixelWidth, [single]$Top, [single]$Scale) {
    # The glazed end caps and the little snout stay at their native proportions.
    # Only stretch a single plain column on each side of the center medallion.
    $state = $Graphics.Save()
    try {
        $Graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $Graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
        $y = [int]($Top + 8 * $Scale)
        $height = [int](34 * $Scale)
        $unit = [Math]::Min([double]$Scale, $PixelWidth / 120.0)
        $center = $PixelWidth / 2.0
        $dst = @(0, [Math]::Ceiling(34 * $unit), [Math]::Ceiling($center - 26 * $unit),
            [Math]::Ceiling($center + 26 * $unit), [Math]::Ceiling($PixelWidth - 34 * $unit), $PixelWidth)
        $src = @(0, 20, 54, 113, 117)
        $span = @(17, 1, 26, 1, 17)
        for ($i = 0; $i -lt 5; $i++) {
            $width = $dst[$i+1] - $dst[$i]
            if ($width -le 0) { continue }
            $rect = [Drawing.Rectangle]::new($dst[$i], $y, $width, $height)
            $Graphics.DrawImage($bowlSprite, $rect, $src[$i], 0, $span[$i], 17, [Drawing.GraphicsUnit]::Pixel)
        }
        # A warm inner ledge under the original snacks, inset below the shadow.
        $lip = [int](9 * $unit)
        $shelfY = [int]($Top + 14 * $Scale)
        $shelfBottom = [Math]::Ceiling($Top + 18 * $Scale)
        $Graphics.FillRectangle([Drawing.Brushes]::Sienna, $lip, $shelfY,
            ($PixelWidth - 2 * $lip), [int]($shelfBottom - $shelfY))
    } finally { $Graphics.Restore($state) }
}

$bowlSprite = [PudgeApp]::Image('pudge-snack-tray.png')
# A berry-pink footprint keeps the second click on this color-keyed window
# even when the pointer is on the very bottom pixel of a rising snack.
$rimTint = [Drawing.Imaging.ColorMatrix]::new()
$rimTint.Matrix00 = $rimTint.Matrix11 = $rimTint.Matrix22 = 0
$rimTint.Matrix40 = 0.82
$rimTint.Matrix41 = 0.40
$rimTint.Matrix42 = 0.53
$rimShadow = [Drawing.Imaging.ImageAttributes]::new()
$rimShadow.SetColorMatrix($rimTint)
$bowlForm.Add_Paint({
    $g = $_.Graphics
    Draw-PudgeBowl $g $bowlForm.ClientSize.Width $script:bowlPaintTop $script:bowlPaintScale
    foreach ($item in $foodItems) {
        if ($item -eq $script:rimPick.Item -or $item -eq $script:rimPress.Item) {
            $sprite = $item.Kind.Image
            $g.DrawImage($sprite,$item.Kind.RimBounds,0,0,$sprite.Width,$sprite.Height,[Drawing.GraphicsUnit]::Pixel,$rimShadow)
        }
        if ($item.Phase -ne 'stocked') { continue }
        Draw-PudgeFoodSprite $g $item.Kind.Image (Get-PudgeRimBounds $item)
    }
})

$bowlForm.Add_MouseDown({
    param($sender,$e)
    $sender.Capture = $false
    if ($e.Button -ne 'Left' -or $script:draggedFood) { return }
    $item = Get-PudgeRimFood $e.Location
    if ($item) {
        $bounds = Get-PudgeRimBounds $item
        $point = $sender.PointToScreen($e.Location)
        $previous = $script:rimPick
        $zone = [Windows.Forms.SystemInformation]::DoubleClickSize
        # Capture-free polling can receive a second single press instead of WM_LBUTTONDBLCLK.
        $double = $item -eq $previous.Item -and
            $previous.Clock.ElapsedMilliseconds -le [Windows.Forms.SystemInformation]::DoubleClickTime -and
            2*[Math]::Abs($point.X-$previous.Point.X) -le $zone.Width -and
            2*[Math]::Abs($point.Y-$previous.Point.Y) -le $zone.Height
        $script:rimPress = @{
            Item=$item; Point=$point; Double=$double; Clock=[Diagnostics.Stopwatch]::StartNew(); Frame=0
        }
        $script:rimPick = $null
        $item.Window.Location = $sender.PointToScreen($bounds.Location)
        $grab = [Drawing.Point]::new($e.X - $bounds.Left, [Math]::Min($bounds.Height-1, $e.Y - $bounds.Top))
        Start-PudgeFoodDrag $item $grab
    } else {
        $script:rimPick = $null
        $bowlForm.Invalidate()
        $script:bowlGrab = $e.Location
        $foodDragTimer.Start()
    }
})
$bowlForm.Add_MouseUp({
    param($sender,$e)
    if ($e.Button -eq 'Left' -and $foodDragTimer.Enabled) {
        Update-PudgeFoodDrag ($sender.PointToScreen($e.Location)) $false
    }
})
$bowlForm.Add_MouseMove({
    param($sender,$e)
    if ($foodDragTimer.Enabled) {
        if ($script:rimPress -and $e.Button -eq 'Left') { Update-PudgeFoodDrag ($sender.PointToScreen($e.Location)) $true }
        return
    }
    $sender.Cursor = if (Get-PudgeRimFood $e.Location) { [Windows.Forms.Cursors]::Hand } else { [Windows.Forms.Cursors]::SizeAll }
})

# The anchors locate each dessert in frame zero of its eating animation.
$foodKinds = @(
    @{ Label='Biscuit'; Anim='eating'; Sprite='pudge-biscuit.png'; Anchor=[Drawing.Point]::new(85,125); Bonus=1; Settle=1900; PickupWalk='runLeft'
       Lines=$pudgeLines.feed; Sniff=@('sniff sniff...', 'biscuit?', 'smells like noms', 'snorf... snack?',
               'mmm... butter', 'pillow crumbs?', 'sniff... biscuit!', 'one sleepy nibble', 'crumb on me?')
       Heist=@('yoink!', 'sneaky nom', 'shh... nom', 'what biscuit?') }
    @{ Label='Matcha cake'; Anim='eatingMatcha'; Sprite='pudge-food-matcha.png'; Anchor=[Drawing.Point]::new(149,115); Bonus=2; Settle=2200; PickupWalk='runRight'
       Lines=@('matcha nom', 'fluffy crumb', 'green cake!'); Sniff=@('tea cake?', 'sniff... matcha', 'green crumb?',
               'mmm... matcha', 'tea already?', 'cake in bed?', 'soft little slice', 'snorf... tea leaves')
       Heist=@('sneaky slice', 'what cake?', 'shh... matcha') }
    @{ Label='Blueberry tart'; Anim='eatingBlueberry'; Sprite='pudge-food-blueberry.png'; Anchor=[Drawing.Point]::new(139,125); Bonus=2; Settle=2200; PickupWalk='runRight'
       Lines=@('berry nom', 'jammy snout', 'tiny tart!'); Sniff=@('berries?', 'sniff... jam', 'tart?',
               'mmm... blueberry', 'jam on me?', 'berry dream?', 'snorf... tiny tart', 'one eye... berries!')
       Heist=@('berry bandit', 'tart? mine.', 'what berries?') }
    @{ Label='Ice cream'; Anim='eatingIcecream'; Sprite='pudge-food-icecream.png'; Anchor=[Drawing.Point]::new(46,98); Bonus=2; Settle=2300; PickupWalk='runLeft'
       Lines=@('tiny lick', 'brr... nom', 'cold snout!'); Sniff=@('mint?', 'sniff... cream', 'cold nom?',
               'brr... my nose', 'sleepy little lick', 'mmm... minty', 'cold pillow?', 'drip... oh!')
       Heist=@('sneaky lick', 'cone acquired', 'what scoop?') }
)
foreach ($kind in $foodKinds) {
    $kind.Image = [PudgeApp]::Image($kind.Sprite)
}
Initialize-PudgeFoodBowlLayout
foreach ($kind in $foodKinds) { New-PudgeServing $kind | Out-Null }
