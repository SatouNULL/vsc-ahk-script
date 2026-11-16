#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
#Include %A_LineFile%\..\dependencies\AccentColour.ahk

; ---------------- config ----------------
TB_PollMs      := 2000
TB_IdleCpu     := 1.0      ; % of one CPU core; Wallpaper Engine below this counts as paused
TB_IdleSamples := 3        ; polls in a row below TB_IdleCpu before restoring (so a quiet wallpaper doesn't flicker)
TB_WEProcesses := ["wallpaper64.exe", "wallpaper32.exe", "webwallpaper32.exe"]   ; processes that render wallpapers
; ----------------------------------------

TB_Original := ""          ; your colour, taken while Wallpaper Engine isn't playing
TB_WEColour := ""          ; Wallpaper Engine's colour, so it can be put back when it resumes
TB_Playing := false
TB_WasRunning := false
TB_QuietCount := 0
TB_LastCpu := ""
TB_LastTick := 0

SetTimer(TB_Check, TB_PollMs)
TB_Check()
OnExit(TB_OnExit)

; Shutting down while WE plays (or in a call) would leave that colour in the registry for the next boot.
; Runs after CallMode's exit handler, so your colour wins over the pre-call one.
TB_OnExit(reason, code) {
    if ((TB_Playing || TB_InCall()) && TB_Original != "" && (reason = "Shutdown" || reason = "Logoff"))
        AccentApply(TB_Original, false)            ; no repaint needed, next boot reads the registry
}

; CallMode's InCall flag, when both scripts run together from Main.ahk
TB_InCall() {
    global InCall
    return IsSet(InCall) && InCall
}

TB_Check() {
    Global TB_Original, TB_WEColour, TB_Playing, TB_WasRunning, TB_QuietCount, TB_LastCpu, TB_LastTick
    static warned := false

    ; Playing = renderer processes are using CPU. Paused (by WE itself, the tray menu or CallMode's
    ; "-control stop") and closed both look idle, so this doesn't depend on WE's pause settings.
    cpu := TB_CpuTime(), now := A_TickCount
    running := (cpu != "")
    if (running && TB_LastCpu != "" && cpu >= TB_LastCpu)
        busy := (cpu - TB_LastCpu) / ((now - TB_LastTick) * 10000) * 100 >= TB_IdleCpu   ; times are in 100ns
    else
        busy := running        ; first sample or a process restarted: assume playing until measured
    TB_LastCpu := cpu, TB_LastTick := now
    TB_QuietCount := busy ? 0 : TB_QuietCount + 1
    playing := running && (busy || TB_QuietCount < TB_IdleSamples)

    ; CallMode owns the colour during a call and puts the pre-call colour back afterwards. State stays as
    ; it was before the call, and WE gets TB_IdleSamples polls to resume before it counts as paused.
    if TB_InCall() {
        TB_QuietCount := 0
        return
    }

    current := AccentRead()
    if playing {
        if !TB_Playing && TB_WasRunning && TB_WEColour != "" && current = TB_Original
            AccentApply(TB_WEColour)               ; resumed: WE doesn't always reapply its colour itself
        if (TB_Original = "" && !warned) {
            warned := true
            TrayTip("Close Wallpaper Engine once so your normal taskbar colour can be saved.", "TaskbarColour")
        }
    } else if TB_Playing {                         ; just paused or closed
        if (current != TB_Original)
            TB_WEColour := current
        if (TB_Original != "")
            AccentApply(TB_Original)
    } else if (current != TB_Original) {
        if (current = TB_WEColour && TB_Original != "")
            AccentApply(TB_Original)               ; WE set its colour again while paused
        else
            TB_Original := current                 ; first snapshot, or you changed the colour yourself
    }

    if !running
        TB_WEColour := ""                          ; a fresh start picks its own colour
    TB_Playing := playing, TB_WasRunning := running
}

; Total CPU time (100ns units) of the renderer processes, or "" if none are running
TB_CpuTime() {
    static wmi := ComObjGet("winmgmts:")
    where := ""
    for exe in TB_WEProcesses {
        if !ProcessExist(exe)
            continue
        where .= (where ? " OR " : "") "Name='" exe "'"
    }
    if (where = "")
        return ""
    total := 0
    for p in wmi.ExecQuery("SELECT KernelModeTime, UserModeTime FROM Win32_Process WHERE " where)
        total += p.KernelModeTime + p.UserModeTime
    return total
}
