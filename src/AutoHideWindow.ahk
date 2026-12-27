#Requires AutoHotkey v2.0

class AutoHideWindow extends WindowBase {
    IsHidden := false
    LastMonitorSignature := ""
    LastPositionedHwnd := 0
    PositionIsPending := true
    LastControlErrorTick := -5000

    Init() {
        if !this.Launch()
            return false

        deadline := A_TickCount + Config.WindowReadyTimeout * 1000
        while A_TickCount < deadline {
            if this.IsWindowReady() {
                Logger.Write("OneCommander window is ready.", "INFO")
                try {
                    this.RefreshMonitor(true)
                } catch as err {
                    this.LogControlError("Could not resolve the target display: " . err.Message)
                    return false
                }
                return this.Hide(true)
            }
            Sleep(200)
        }

        Logger.Write("OneCommander window did not become ready before timeout.", "ERROR")
        return false
    }

    IsWindowReady() {
        if !this.FindWindow()
            return false
        try {
            return WinGetTitle("ahk_id " . this.Hwnd) != ""
                && WinGetStyle("ahk_id " . this.Hwnd) != 0
        } catch as err {
            Logger.Write("Could not check OneCommander readiness: " . err.Message, "DEBUG")
            return false
        }
    }

    Update() {
        try {
            this.RefreshMonitor()
            if !this.FindWindow()
                return

            MouseGetPos(&mouseX, &mouseY, &hoverHwnd)
            processName := hoverHwnd ? WinGetProcessName("ahk_id " . hoverHwnd) : ""
            shouldShow := this.IsMouseInTriggerZone(mouseX, mouseY)
        } catch as err {
            this.LogControlError("Could not update OneCommander auto-hide state: " . err.Message)
            return
        }

        isRelatedWindow := StrLower(processName) = StrLower(this.ProcessName)
            || (Config.QuickLookProcess != "" && StrLower(processName) = StrLower(Config.QuickLookProcess))

        if shouldShow && this.IsHidden {
            Logger.Write("Showing OneCommander from the left-edge trigger zone.", "DEBUG")
            this.Show()
        } else if !isRelatedWindow && !shouldShow && !this.IsHidden {
            Logger.Write("Hiding OneCommander after pointer leaves its windows.", "DEBUG")
            this.Hide()
        }
    }

    RefreshMonitor(force := false) {
        monitor := MonitorHelper.GetRect(MonitorHelper.GetLeftmostIndex())
        signature := monitor.L . "|" . monitor.T . "|" . monitor.W . "|" . monitor.H
        needsPositioning := force || this.PositionIsPending
            || signature != this.LastMonitorSignature || this.Hwnd != this.LastPositionedHwnd
        if !needsPositioning
            return

        this.TargetMonitor := monitor.Index
        this.LastMonitorSignature := signature
        Logger.Write("Auto-hide target is leftmost monitor " . monitor.Index . ".", "INFO")
        if !this.Hwnd || !WinExist("ahk_id " . this.Hwnd) {
            this.PositionIsPending := true
            return
        }

        try {
            if this.IsHidden {
                WinMove(monitor.L - 10, monitor.T, monitor.W / 2 + 20, monitor.H + 10, "ahk_id " . this.Hwnd)
            } else {
                WinMove(monitor.L, monitor.T, monitor.W / 2 + 20, monitor.H + 10, "ahk_id " . this.Hwnd)
            }
            this.LastPositionedHwnd := this.Hwnd
            this.PositionIsPending := false
        } catch as err {
            this.PositionIsPending := true
            this.LogControlError("Could not reposition OneCommander for the display layout: " . err.Message)
        }
    }

    IsMouseInTriggerZone(x, y) {
        monitor := MonitorHelper.GetRect(this.TargetMonitor)
        return x >= monitor.L && x < monitor.L + 2 && y >= monitor.T && y < monitor.T + 200
    }

    Show() {
        if !this.IsHidden || !this.FindWindow()
            return false

        try {
            monitor := MonitorHelper.GetRect(this.TargetMonitor)
            WinMove(monitor.L, monitor.T, monitor.W / 2 + 20, monitor.H + 10, "ahk_id " . this.Hwnd)
            WinShow("ahk_id " . this.Hwnd)
            WinActivate("ahk_id " . this.Hwnd)
            this.IsHidden := false
            return true
        } catch as err {
            this.LogControlError("Could not show OneCommander: " . err.Message)
            return false
        }
    }

    Hide(force := false) {
        if (this.IsHidden && !force) || !this.FindWindow()
            return this.IsHidden

        try {
            monitor := MonitorHelper.GetRect(this.TargetMonitor)
            if WinGetMinMax("ahk_id " . this.Hwnd) = 1
                WinRestore("ahk_id " . this.Hwnd)

            WinMove(monitor.L - 10, monitor.T, monitor.W / 2 + 20, monitor.H + 10, "ahk_id " . this.Hwnd)
            WinHide("ahk_id " . this.Hwnd)
            if WinActive("ahk_id " . this.Hwnd)
                Send("!{Esc}")
            this.IsHidden := true
            return true
        } catch as err {
            this.LogControlError("Could not hide OneCommander: " . err.Message)
            return false
        }
    }

    LogControlError(message) {
        if A_TickCount - this.LastControlErrorTick < 5000
            return
        Logger.Write(message, "ERROR")
        this.LastControlErrorTick := A_TickCount
    }

    RestoreOnExit() {
        if !this.Hwnd || !WinExist("ahk_id " . this.Hwnd)
            return

        try {
            monitor := MonitorHelper.GetRect(MonitorHelper.GetLeftmostIndex())
            WinShow("ahk_id " . this.Hwnd)
            WinRestore("ahk_id " . this.Hwnd)
            WinMove(monitor.L, monitor.T, monitor.W, monitor.H, "ahk_id " . this.Hwnd)
            WinMaximize("ahk_id " . this.Hwnd)
            Logger.Write("Restored OneCommander on exit.", "INFO")
        } catch as err {
            Logger.Write("Could not restore OneCommander on exit: " . err.Message, "ERROR")
        }
    }
}
