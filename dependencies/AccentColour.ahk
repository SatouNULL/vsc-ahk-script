#Requires AutoHotkey v2.0
; Shared by CallMode and TaskbarColour: read / apply the Windows accent (taskbar) colour.
; A colour is a string "index=value|index=value..." (index into AccentValues), easy to compare and store.

AccentValues() {
    static values := [         ; registry values that make up the accent / taskbar colour
        ["HKCU\Software\Microsoft\Windows\DWM", "AccentColor", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\DWM", "ColorizationColor", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\DWM", "ColorizationAfterglow", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\DWM", "ColorPrevalence", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentColorMenu", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "StartColorMenu", "REG_DWORD"],
        ["HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent", "AccentPalette", "REG_BINARY"],
        ["HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "ColorPrevalence", "REG_DWORD"]
    ]
    return values
}

AccentRead() {
    snap := ""
    for i, v in AccentValues() {
        try val := RegRead(v[1], v[2])
        catch
            continue
        snap .= (snap ? "|" : "") i "=" val
    }
    return snap
}

AccentApply(snap, repaint := true) {
    if (snap = "")
        return
    for part in StrSplit(snap, "|") {
        p := InStr(part, "=")
        v := AccentValues()[Integer(SubStr(part, 1, p - 1))]
        val := SubStr(part, p + 1)
        try RegWrite(v[3] = "REG_DWORD" ? Integer(val) : val, v[3], v[1], v[2])
    }
    ; Tell Explorer the accent changed so the taskbar repaints (WM_SETTINGCHANGE, SMTO_ABORTIFHUNG)
    if repaint
        DllCall("SendMessageTimeoutW", "Ptr", 0xFFFF, "UInt", 0x1A, "Ptr", 0, "Str", "ImmersiveColorSet"
            , "UInt", 0x2, "UInt", 1000, "Ptr", 0)
}
