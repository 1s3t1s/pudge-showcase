function Get-PudgeObjectValue {
    param(
        [object]$Object,
        [string]$Name,
        [object]$Default = $null
    )

    if ($null -eq $Object) { return $Default }

    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property -or $null -eq $property.Value) { return $Default }

    return $property.Value
}

function Convert-PudgeBool {
    param(
        [object]$Value,
        [bool]$Default = $false
    )

    if ($null -eq $Value) { return $Default }
    if ($Value -is [bool]) { return $Value }

    try {
        return [System.Convert]::ToBoolean($Value)
    } catch {
        return $Default
    }
}

function Read-PudgeState {
    if (-not [IO.File]::Exists($statePath)) { return $null }

    try {
        if ([IO.FileInfo]::new($statePath).Length -gt 16384) { return $null }
        $raw = [IO.File]::ReadAllText($statePath)
        if (-not $raw -or $raw.Trim() -eq "") { return $null }
        return $raw | ConvertFrom-Json -ErrorAction Stop
    } catch {
        return $null
    }
}

function Restore-PudgeStateForStartup {
    $state = Read-PudgeState
    if ($null -eq $state) { return $false }

    $restored = $false
    $script:suppressStateSave = $true
    try {
        $script:pillowUsedNight = [string](Get-PudgeObjectValue $state "pillowUsedNight" "")
        $scaleValue = Get-PudgeObjectValue $state "scale" $null
        if ($null -ne $scaleValue) {
            $script:scale = [Math]::Max($minScale, [Math]::Min($maxScale, [double]$scaleValue))
            Reset-FrameBitmap
        }

        $hungerValue = Get-PudgeObjectValue $state "hunger" $null
        if ($null -ne $hungerValue) {
            $script:hunger = [Math]::Max(0, [Math]::Min(10, [int]$hungerValue))
        }

        $affectionValue = Get-PudgeObjectValue $state "affection" $null
        if ($null -ne $affectionValue) {
            $script:affection = [Math]::Max(0, [Math]::Min(20, [int]$affectionValue))
        }

        $moodValue = Get-PudgeObjectValue $state "mood" $null
        if ($moodValue) { $script:mood = [string]$moodValue }

        $script:isAsleep = Convert-PudgeBool (Get-PudgeObjectValue $state "isAsleep" $false) $false
        $script:buttonUiCollapsed = Convert-PudgeBool (Get-PudgeObjectValue $state "buttonUiCollapsed" $false) $false
        $script:buttonUiManualFoldedPosition = Convert-PudgeBool (Get-PudgeObjectValue $state "buttonUiManualFoldedPosition" $false) $false
        Update-PudgeButtonUiVisibility
        Set-PudgeGameMode (Convert-PudgeBool (Get-PudgeObjectValue $state "gameMode" $false) $false)

        $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
        $leftValue = Get-PudgeObjectValue $state "left" $null
        $topValue = Get-PudgeObjectValue $state "top" $null
        if ($null -ne $leftValue -and $null -ne $topValue) {
            $form.Left = [int]$leftValue
            $form.Top = [int]$topValue
        } else {
            $form.Left = [int]($area.Left + (($area.Width - $script:renderW) / 2))
            $form.Top = [int]($area.Top + (($area.Height - $script:renderH) / 2))
        }
        Keep-On-Screen

        if ($script:buttonUiManualFoldedPosition) {
            $buttonLeft = Get-PudgeObjectValue $state "buttonLeft" $null
            $buttonTop = Get-PudgeObjectValue $state "buttonTop" $null
            if ($null -ne $buttonLeft -and $null -ne $buttonTop) {
                $buttonForm.Left = [int]$buttonLeft
                $buttonForm.Top = [int]$buttonTop
                Keep-PudgeButtonFormOnScreen
            }
        }

        $bowlLeft = Get-PudgeObjectValue $state "bowlLeft"
        $bowlTop = Get-PudgeObjectValue $state "bowlTop"
        if ($null -ne $bowlLeft -and $null -ne $bowlTop) {
            # Keep saved positions relative to the original tray, not its transparent lift space.
            $script:savedBowlLocation = [Drawing.Point]::new($bowlLeft, $bowlTop - $script:rimHeadroom)
        }
        $restored = $true
    } catch {
        $restored = $false
    } finally {
        $script:suppressStateSave = $false
    }

    return $restored
}

function Save-PudgeState {
    if ($script:suppressStateSave) { return }
    if ($null -eq $form -or $form.IsDisposed) { return }

    $buttonLeft = $null
    $buttonTop = $null
    if ($script:buttonUiManualFoldedPosition -and $null -ne $buttonForm -and -not $buttonForm.IsDisposed) {
        $buttonLeft = [int]$buttonForm.Left
        $buttonTop = [int]$buttonForm.Top
    }

    # A pillow trip is temporary, including when an autosave lands mid-step.
    $homePoint = if ($script:pillowTrip) { $script:pillowTrip.Home } else { $form.Location }
    $state = [ordered]@{
        version = 1
        left = [int]$homePoint.X
        top = [int]$homePoint.Y
        pillowUsedNight = [string]$script:pillowUsedNight
        scale = [Math]::Round([double]$script:scale, 3)
        hunger = [int]$script:hunger
        affection = [int]$script:affection
        mood = [string]$script:mood
        gameMode = [bool]$script:gameMode
        isAsleep = [bool]$script:isAsleep
        buttonUiCollapsed = [bool]$script:buttonUiCollapsed
        buttonUiManualFoldedPosition = [bool]$script:buttonUiManualFoldedPosition
        buttonLeft = $buttonLeft
        buttonTop = $buttonTop
        bowlLeft = $bowlForm.Left
        bowlTop = $bowlForm.Top + $script:rimHeadroom
    }

    try {
        $json = $state | ConvertTo-Json -Depth 4
        [PudgeApp]::Save($statePath, $json)
    } catch {
    }
}

function Request-PudgeStateSave {
    if ($script:suppressStateSave) { return }

    if ($null -eq $stateSaveTimer) {
        Save-PudgeState
        return
    }

    $stateSaveTimer.Stop()
    $stateSaveTimer.Interval = 500
    $stateSaveTimer.Start()
}
