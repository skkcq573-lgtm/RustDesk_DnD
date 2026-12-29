#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
CoordMode("Mouse", "Screen")
CoordMode("ToolTip", "Screen")

; ==============================================================================
; RustDesk 双方向ファイル転送（本機側だけで完結・シンプル統合版）
; 1. 手元PC ➔ RustDesk操作窓（相手エクスプローラー等）へD&Dコピー
; 2. RustDesk操作窓内のファイルを中クリック ➔ リモートへCtrl+C送信
; ==============================================================================

Global IsDragging := false
Global StartWin := 0
Global StartProc := ""
Global StartX := 0
Global StartY := 0

Global MidStartX := 0
Global MidStartY := 0
Global MidWin := 0

GetRustDeskSessionWin() {
    WinList := WinGetList("ahk_exe rustdesk.exe")
    for hwnd in WinList {
        try {
            WinGetPos(&x, &y, &w, &h, hwnd)
            title := WinGetTitle(hwnd)
            if (w > 500 && h > 400 && title != "" && title != "RustDesk") {
                return hwnd
            }
        }
    }
    return 0
}

ShowNotice(msg, x, y, durationMs := 1500) {
    ToolTip(msg, x, y)
    SetTimer(() => ToolTip(), -durationMs)
}

; ------------------------------------------------------------------------------
; 1. 手元PC ➔ RustDesk操作ウィンドウ内へのドラッグ＆ドロップ転送
; ------------------------------------------------------------------------------
UpdateDragBadge() {
    Global IsDragging, StartProc, StartX, StartY
    if (!IsDragging || !GetKeyState("LButton", "P")) {
        ToolTip()
        SetTimer(UpdateDragBadge, 0)
        return
    }
    SessionWin := GetRustDeskSessionWin()
    if (!SessionWin) {
        ToolTip()
        return
    }
    MouseGetPos(&CurX, &CurY, &CurWin)
    if (Abs(CurX - StartX) < 60 && Abs(CurY - StartY) < 60) {
        ToolTip()
        return
    }
    if (StartProc = "explorer.exe" && CurWin = SessionWin) {
        ToolTip("➕ リモートへコピー", CurX + 16, CurY - 32)
    } else {
        ToolTip()
    }
}

~LButton:: {
    Global IsDragging, StartWin, StartProc, StartX, StartY
    if (!GetRustDeskSessionWin()) {
        IsDragging := false
        return
    }
    MouseGetPos(&StartX, &StartY, &StartWin)
    StartProc := ""
    try StartProc := WinGetProcessName(StartWin)
    StartClass := ""
    try StartClass := WinGetClass(StartWin)

    if (StartProc = "explorer.exe" && StartClass != "Shell_TrayWnd") {
        IsDragging := true
        SetTimer(UpdateDragBadge, 30)
    } else {
        IsDragging := false
    }
}

~LButton Up:: {
    Global IsDragging, StartWin, StartProc, StartX, StartY
    SetTimer(UpdateDragBadge, 0)
    ToolTip()
    if (!IsDragging)
        return
    IsDragging := false

    SessionWin := GetRustDeskSessionWin()
    if (!SessionWin)
        return

    MouseGetPos(&EndX, &EndY, &EndWin)
    if (Abs(EndX - StartX) < 60 && Abs(EndY - StartY) < 60)
        return

    if (StartProc = "explorer.exe" && EndWin = SessionWin) {
        Sleep(100)
        Send("{LButton Up}")

        WinActivate(StartWin)
        Sleep(80)
        Send("^c")
        Sleep(250)

        WinActivate(SessionWin)
        Sleep(180)
        Click(EndX, EndY)
        Sleep(300)

        Send("{Ctrl down}")
        Sleep(50)
        Send("v")
        Sleep(50)
        Send("{Ctrl up}")
        Sleep(80)
        Send("{LButton Up}")

        ShowNotice("✅ リモートへコピー完了", EndX + 16, EndY - 28, 1500)
    }
}

; ------------------------------------------------------------------------------
; 2. RustDesk操作ウィンドウ内のファイルを中クリックでコピー
; ------------------------------------------------------------------------------
~MButton:: {
    Global MidStartX, MidStartY, MidWin
    MouseGetPos(&MidStartX, &MidStartY, &MidWin)
}

~MButton Up:: {
    Global MidStartX, MidStartY, MidWin
    if (!MidWin)
        return

    SessionWin := GetRustDeskSessionWin()
    if (!SessionWin || MidWin != SessionWin)
        return

    MouseGetPos(&endX, &endY, &endWin)
    if (Abs(endX - MidStartX) > 35 || Abs(endY - MidStartY) > 35)
        return

    WinActivate(SessionWin)
    Sleep(60)
    Click(MidStartX, MidStartY)
    Sleep(120)

    Send("{Ctrl down}")
    Sleep(50)
    Send("c")
    Sleep(50)
    Send("{Ctrl up}")

    ShowNotice("📋 コピーされたよ（貼り付けOK）", MidStartX + 16, MidStartY - 28, 1500)
}
