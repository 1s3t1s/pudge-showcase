# Embedded only in the optional console test build. No production settings are used.
function Assert-Pet([bool]$Pass, [string]$Label) {
    if (!$Pass) { throw "Failed $Label" }
    [Console]::WriteLine("OK  $Label")
}

function Test-PetWindow {
    Assert-Pet ($form.Visible -and $form.IsHandleCreated -and $form.Width -gt 0 -and
        $animTimer.Enabled -and $notifyIcon.Visible) 'visible window, tray and animation clock'
    Assert-Pet ($buttonForm.Visible -and $bowlForm.Visible -and $foodKinds.Count -eq 4) 'toolbar and snack tray'
    Stop-Walk
    $script:animationLockUntil = [datetime]::MinValue
    Set-Anim 'idle'
    Assert-Pet (Start-PudgePillowPreview) 'pillow reminder'
    Update-PudgePillow
    Stop-PudgePillow
    Assert-Pet ($sheet.Size -eq [Drawing.Size]::new(2176,6864) -and
        $script:sleepSnoutTuckSheet.Width -eq 1632 -and $anims.Count -eq 27) 'pet and snout sheets'
    foreach ($name in $anims.Keys) {
        $anim = $anims[$name]
        if ($anim.durations.Count -ne $anim.frames) { throw "Invalid timings for $name" }
        Draw-Frame $name ($anim.frames - 1)
    }
    $variations = 0
    foreach ($kind in $foodKinds) {
        Set-PudgePostMealFoodKind $kind.Anim
        $script:postMealMessyActive = $true
        foreach ($variant in @('base','a','c')) {
            if ($variant -ne 'base') { Set-PudgePostMealMessyVariant $variant }
            foreach ($name in $script:postMealMessyRows.Keys) {
                $part = Get-PudgePostMealMessyFrame $name 5
                if (!$part -or !$part.Image -or $part.Source.Bottom -gt $part.Image.Height) { throw 'Missing messy sprite' }
                Draw-Frame $name 5
                $variations++
            }
        }
        Clear-PudgePostMealMess 'test'
    }
    Assert-Pet ($variations -eq 72) 'all food, stain and gaze combinations'
    Set-Anim 'idle'
    $snack = $foodItems[0]
    Start-PudgeFoodToss $snack
    for ($i=0; $i -lt 20; $i++) { Update-PudgeFoodToss $snack }
    Assert-Pet ($snack.Phase -ne 'toss' -and $foodItems.Count -eq 5) 'toss and refill the tray'
    Complete-PudgeFoodMeal $snack $snack.Kind.Lines
    Assert-Pet ($foodItems.Count -eq 4 -and $script:postMealPendingAnim -eq 'eating') 'tray meal'
    Pet-Pudge
    Assert-Pet ($script:affection -gt 0) 'petting'
    Set-PudgeScale 1.0
    foreach ($kind in $foodKinds) {
        Invoke-PudgeFeed $kind.Anim $kind.Lines $kind.Settle $kind.Bonus
        Assert-Pet ($script:currentAnim -eq $kind.Anim -and $script:postMealPendingAnim -eq $kind.Anim) $kind.Label
    }
    Set-Anim "idle"
    Assert-Pet (Complete-PudgePostMealMessAfterEating -ForceCreate) 'messy snout'
    $a = [Drawing.Point]::new(244*$script:renderW/$cellW,151*$script:renderH/$cellH)
    Assert-Pet (Start-PudgePostMealNapkinDrag $a) 'pick up napkin'
    $p = Get-PudgePostMealMouthPosition
    Update-PudgePostMealNapkinDrag ([Drawing.Point]::new($p.X*$script:renderW/$cellW,$p.Y*$script:renderH/$cellH)) | Out-Null
    Stop-PudgePostMealNapkinDrag | Out-Null
    Assert-Pet (!$script:postMealMessyActive -and $script:postMealCleaningCompleted) 'wipe snout'
    Sleep-Pudge
    Assert-Pet ($script:isAsleep -and $script:oneShotAfterAnim -eq 'cozyBlanket') 'sleep transition'
    Assert-Pet (Test-PudgeSleepingSnoutPoint ([Drawing.Point]::new(115*$script:renderW/$cellW,154*$script:renderH/$cellH))) 'sleeping snout hover'
    Wake-Pudge
    Assert-Pet (!$script:isAsleep -and $script:oneShotReverse) 'wake'
    Start-PudgeFocus
    Assert-Pet ($script:isFocusMode -and ($script:focusEndsAt-$script:focusStartedAt).TotalMinutes -eq 25) '25-minute focus clock'
    $mock = [pscustomobject]@{Handle=[IntPtr]::new(1); ProcessId=2147483646}
    Assert-Pet (Set-PudgeFocusGuardTarget $mock) 'synthetic focus target'
    Assert-Pet (Test-PudgeFocusWindowMatchesTarget $mock) 'stay with the same app'
    $other = [pscustomobject]@{Handle=[IntPtr]::new(2); ProcessId=2147483645}
    Assert-Pet (!(Test-PudgeFocusWindowMatchesTarget $other)) 'detect a different app'
    Invoke-PudgeFocusGuardDrift $other
    Assert-Pet ($script:focusGuardDriftCount -eq 1) 'gentle focus nudge'
    Ask-PudgeFocusStatus
    Assert-Pet ($focusDoneButton.Visible -and $focusStillButton.Visible) 'check-in'
    $script:focusEndsAt = [DateTime]::Now.AddSeconds(-1)
    Update-PudgeFocusCountdown
    Assert-Pet ($script:focusTimerCompleted -and !$script:isFocusMode) 'end of timer'
    Continue-PudgeFocus
    Assert-Pet ($script:isFocusMode -and $focusTimer.Enabled) 'another round'
    Stop-PudgeFocus $true
    Assert-Pet (!$script:isFocusMode -and !$focusGuardTimer.Enabled) 'focus complete'
    foreach ($side in @('left','right','top','bottom')) {
        Assert-Pet (Hide-PudgeAtEdge $side) "hide on $side edge"
        Peek-PudgeFromEdge
        Reveal-PudgeFromEdge $false
        if ($script:isEdgeHiding) { throw 'Reveal failed' }
    }
    Move-Pudge-To-Center
    Toggle-PudgeButtonUi
    Set-PudgeGameMode $true
    Assert-Pet ($gameModeTrayItem.Checked -and !$buttonForm.Visible) 'click-through game mode'
    Assert-Pet ($bowlForm.ClickThrough -and $speechForm.GameMode) "click-through tray and speech"
    Set-PudgeGameMode $false
    Assert-Pet (!$bowlForm.ClickThrough) "restore snack controls"
    Hide-Pudge
    Assert-Pet (!$form.Visible -and $notifyIcon.Visible) 'hide to tray'
    Show-Pudge
    Assert-Pet ($form.Visible) 'restore from tray'
    Set-PudgeScale 0.85
    Save-PudgeState
    $stored = Read-PudgeState
    Assert-Pet ($stored.scale -eq 0.85 -and $stored.buttonUiCollapsed -and $null -ne $stored.bowlLeft) 'local save'
    Set-PudgeScale 0.6
    Assert-Pet ((Restore-PudgeStateForStartup) -and $script:scale -eq 0.85) 'restore preferences'
}

$script:checksOK = $false
$checkTimer = [Windows.Forms.Timer]::new()
$checkTimer.Interval = 1450
$checkTimer.Add_Tick({
    $checkTimer.Stop()
    try {
        Test-PetWindow
        $script:checksOK = $true
    } catch {
        [Console]::Error.WriteLine($_.ToString() + [Environment]::NewLine + $_.ScriptStackTrace)
    } finally {
        Exit-Pudge $false
    }
})
$form.Add_Shown({ $checkTimer.Start() })
