$ErrorActionPreference = 'Stop'

# --- Size, Interaction, and Timing Constants ---
$cellW = 272
$cellH = 208
$debugBorder = $false
$minScale = 0.5
$maxScale = 3.0
$feedGrowthScale = 0.04
$hungerShrinkScale = 0.04
$hungerTickMs = 60000
$wellFedHungerDelayMs = 120000
$interactionReactionCooldownMs = 2200
$cursorMiddleNoticeRange = 260
$cursorCloseReactionRange = 105
$cursorCloseMovementWindowMs = 300
$cursorCloseMoveThresholdPx = 3
$cursorNoticeSwitchCooldownMs = 1250
$cursorNoticePlayMs = 1250
$cursorNoticeRepeatCooldownMs = 5200
$cursorCloseReactionCooldownMs = 14000
$edgeCursorLatchMargin = 56
$edgeIntentLatchMargin = 64
$edgeWindowLatchSlack = 34
$edgeClampLatchSlack = 14
$edgeOverflowLatchPixels = 30
$edgeLatchWalkIntervalMs = 45
$edgeLatchWalkTicks = 7
$edgeLatchWalkStepPx = 7
$edgePeekSpeechDelayMs = 4800
$edgePeekSpeechCooldownMs = 6500
$dailyReminderCooldownMs = 1800000
$timeLineCooldownMs = 600000
$welcomeBackAwayMs = 120000
$welcomeBackCooldownMs = 300000
$focusMinimumBeforeCheckMs = 15000
$focusCheckCooldownMs = 45000
$focusPomodoroMinutes = 25
$focusGuardCheckMs = 5000
$focusGuardDriftCooldownMs = 12000
$focusGuardReturnCooldownMs = 20000
$focusGuardTargetReminderMs = 22000
$focusMouseIdleAskMs = 120000
$focusMouseIdleRepeatMs = 90000

# --- Optional Post-Meal Crumb Cleaning ---
# Set $postMealWipeMouthEnabled to $false to turn off cleaning.
$postMealWipeMouthEnabled = $true
$postMealMessyMouthAppearanceProbability = 55
$postMealMessyMouthTimeoutMs = 45000
$postMealNapkinCollisionSize = 54
$postMealCompletionReactionDurationMs = 1400
$postMealSelfCleanAnimationEnabled = $false

# Optional sound hooks are scriptblocks supplied by a local integration.
# No sound asset is required; a null hook is intentionally a no-op.
$pudgeSoundEventHooks = @{
    pudge_cleaned_after_eating = $null
}

# --- Personality Lines ---
$petPhrases = @(
    "oink oink!",
    "more pets please",
    "Pudge is happy",
    "snorf",
    "that tickles",
    "best friend detected",
    "tiny piggy joy",
    "boop accepted"
)

$pudgeLines = @{
    happy = @("happy Pudge", "Pudge likes this", "tiny happy pig", "best friend detected", "boop accepted")
    curious = @("hmm?", "what this?", "inspecting...", "tiny detective", "Pudge noticed you")
    hungry = @("snack?", "Pudge could eat", "tiny tummy says hi", "nom soon?")
    sleepy = @("snork", "soft sleep", "cozy here", "five more minutes")
    startled = @("eep!", "oh!", "surprise boop", "Pudge jumped")
    return = @("there you are", "Pudge missed you", "back again?", "hi friend")
    linger = @("still here?", "Pudge is listening", "quiet company", "tiny attention")
    toss = @("whoa!", "fast travel!", "soft landing?", "Pudge flew a little")
    edge = @("edge patrol", "nice view", "Pudge guards the border", "screen cliff")
    hide = @("hiding here", "tiny hideout", "Pudge found a corner", "secret spot")
    peek = @("peek", "still here", "tiny lookout", "Pudge peeks")
    doubleClick = @("big boop!", "double boop!", "extra happy", "Pudge noticed that")
    wheel = @("resize magic", "roundness adjusted", "new size!", "Pudge calibrates")
    feed = @(
        "nom nom",
        "snack acquired",
        "Pudge is rounder now",
        "good snack",
        "tiny feast",
        "bonus snack!",
        "Pudge approves",
        "crumb accepted",
        "roundness restored",
        "happy tummy",
        "premium snack",
        "delicious oink",
        "Pudge is fueled",
        "snack logged",
        "more round, more proud"
    )
    matcha = @("matcha nom!", "green cake!", "matcha yum", "Pudge loves matcha", "deep green snack")
    blueberry = @("berry nom", "blueberry tart!", "tiny tart acquired", "Pudge accepts berries", "jammy snack")
    icecream = @("ice cream!", "minty nom", "tiny lick", "cool snack", "Pudge approves cone")
    drag = @("weeee", "Pudge relocated", "new spot!", "gentle landing")
    wake = @("awake!", "Pudge is up", "morning oink", "back again")
    morning = @("good morning", "morning oink", "sunny snorf", "breakfast thoughts")
    noon = @("midday oink", "tiny lunch thoughts", "noon patrol", "sun is high")
    afternoon = @("afternoon oink", "soft afternoon", "Pudge checks the day", "still rolling along")
    night = @("sleepy night", "moon oink", "cozy evening", "stars soon")
    evening = @("evening oink", "cozy lights", "soft evening", "Pudge is winding down")
    lunchReminder = @("remember to eat", "snack time for you too", "tiny lunch reminder", "food check?")
    dinnerReminder = @("remember dinner?", "dinner time for you", "evening food check", "tiny dinner reminder")
    sleepReminder = @("sleep soon?", "bedtime reminder", "cozy time for you", "Pudge says rest")
    focusStart = @("focus time", "Pudge keeps watch", "tiny focus buddy", "task patrol")
    focusCheck = @("did you finish?", "task done?", "how did it go?", "finish check")
    focusDone = @("good job!", "task complete!", "Pudge is proud", "nice work")
    focusContinue = @("Pudge waits", "keep going", "still watching", "you got this")
    focusTimerDone = @("time for a break", "pomodoro done", "focus complete", "Pudge says pause")
    focusHowWasIt = @("how was it?", "how did it go?", "done! how was it?", "Pudge check-in: how was it?")
    focusGuardReady = @("open your focus window", "Pudge will watch the focus window", "go where the work is", "Pudge is on guard")
    focusGuardLocked = @("guarding focus", "focus target found", "Pudge locked on", "watching the work window")
    focusDrift = @(
        "back to focus",
        "Pudge saw that",
        "wrong window",
        "focus lane please",
        "come back",
        "work window",
        "task first",
        "stay with it",
        "back please",
        "focus first",
        "eyes on work",
        "not now"
    )
    focusDriftFirm = @(
        "return to the work",
        "no detours",
        "Pudge says focus",
        "back on task",
        "work first",
        "stay on task",
        "return now",
        "focus mode",
        "finish first",
        "task is waiting",
        "no wandering",
        "back to work"
    )
    focusBack = @("back on track", "there we go", "focus restored", "Pudge approves")
    focusStillHere = @("still here?", "you still here?", "knock knock?", "Pudge checking in")
}

# --- Pet Reaction Table ---
$petReactions = @(
    @{ anim = "smiling"; text = "happy Pudge";          pulse = 1.06; ms = 220; settle = 1700 },
    @{ anim = "curious"; text = "hmm?";                 pulse = 1.03; ms = 260; settle = 1700 },
    @{ anim = "sleeping"; text = "snork";               pulse = 1.02; ms = 320; settle = 2100 },
    @{ anim = "love";    text = "Pudge loves you";      pulse = 1.07; ms = 220; settle = 1800 },
    @{ anim = "startled"; text = "eep!";                pulse = 1.10; ms = 180; settle = 1600 },
    @{ anim = "waving";  text = "hi hi!";               pulse = 1.08; ms = 240; settle = 1500 },
    @{ anim = "jumping"; text = "boop!";                pulse = 1.16; ms = 190; settle = 1450 },
    @{ anim = "waiting"; text = "that tickles";         pulse = 1.04; ms = 320; settle = 1600 },
    @{ anim = "review";  text = "inspecting the pet";   pulse = 1.03; ms = 360; settle = 1700 },
    @{ anim = "idle";    text = "snorf";                pulse = 1.10; ms = 160; settle = 1200 },
    @{ anim = "waving";  text = "Pudge likes this";     pulse = 1.12; ms = 220; settle = 1650 },
    @{ anim = "jumping"; text = "again again!";         pulse = 1.18; ms = 180; settle = 1500 },
    @{ anim = "waiting"; text = "tiny happy pig";       pulse = 1.06; ms = 280; settle = 1550 },
    @{ anim = "review";  text = "pet quality: good";    pulse = 1.05; ms = 300; settle = 1700 },
    @{ anim = "waving";  text = "best friend detected"; pulse = 1.12; ms = 220; settle = 1650 },
    @{ anim = "jumping"; text = "maximum oink";         pulse = 1.20; ms = 170; settle = 1500 },
    @{ anim = "waiting"; text = "one more?";            pulse = 1.05; ms = 280; settle = 1550 }
)
