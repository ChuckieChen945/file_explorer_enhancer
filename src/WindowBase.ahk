#Requires AutoHotkey v2.0

class WindowBase {
    ProcessName := ""
    TargetMonitor := 0
    Hwnd := 0
    Pid := 0
    IsInitialized := false

    __New(processName, monitorIndex := 0) {
        this.ProcessName := processName
        this.TargetMonitor := monitorIndex
        Logger.Write("Created window controller for " . processName, "DEBUG")
    }

    Launch(parameter := "") {
        if ProcessExist(this.ProcessName) {
            Logger.Write(this.ProcessName . " is already running.", "DEBUG")
        } else {
            try {
                runCommand := '"' . this.ProcessName . '"'
                if parameter != ""
                    runCommand .= ' "' . parameter . '"'
                Logger.Write("Launching " . this.ProcessName, "INFO")
                Run(runCommand)
            } catch as err {
                Logger.Write("Could not launch " . this.ProcessName . ": " . err.Message, "ERROR")
                return false
            }
        }

        if !this.WaitForWindow(Config.WindowReadyTimeout) {
            Logger.Write("Timed out waiting for a window from " . this.ProcessName, "ERROR")
            return false
        }
        this.IsInitialized := true
        return true
    }

    WaitForWindow(timeoutSeconds) {
        deadline := A_TickCount + timeoutSeconds * 1000
        while A_TickCount < deadline {
            if this.FindWindow()
                return true
            Sleep(250)
        }
        return this.FindWindow()
    }

    FindWindow() {
        try {
            if !ProcessExist(this.ProcessName) {
                if this.Hwnd
                    Logger.Write("Process exited: " . this.ProcessName, "WARN")
                this.Hwnd := 0
                this.Pid := 0
                return false
            }

            if this.Hwnd && WinExist("ahk_id " . this.Hwnd)
                return true

            this.Hwnd := 0
            this.Pid := 0
            hiddenCandidate := 0
            for hwnd in WinGetList("ahk_exe " . this.ProcessName) {
                if this.IsValidWindow(hwnd) {
                    if (WinGetStyle("ahk_id " . hwnd) & 0x10000000) {
                        this.Hwnd := hwnd
                        break
                    }
                    if !hiddenCandidate
                        hiddenCandidate := hwnd
                }
            }
            if !this.Hwnd
                this.Hwnd := hiddenCandidate
            if this.Hwnd {
                this.Pid := WinGetPID("ahk_id " . this.Hwnd)
                Logger.Write("Found " . this.ProcessName . " window [Hwnd:" . this.Hwnd . "]", "INFO")
                return true
            }
        } catch as err {
            Logger.Write("Window discovery failed for " . this.ProcessName . ": " . err.Message, "ERROR")
        }
        return false
    }

    IsValidWindow(hwnd) {
        try {
            return WinGetTitle("ahk_id " . hwnd) != ""
        } catch as err {
            Logger.Write("Could not inspect a " . this.ProcessName . " window: " . err.Message, "DEBUG")
            return false
        }
    }

    MoveToMonitor(monitorIndex := 0) {
        if !this.FindWindow()
            return false

        monitor := MonitorHelper.GetRect(monitorIndex)
        try {
            WinRestore("ahk_id " . this.Hwnd)
            WinMove(monitor.L, monitor.T, monitor.W, monitor.H, "ahk_id " . this.Hwnd)
            WinMaximize("ahk_id " . this.Hwnd)
            return true
        } catch as err {
            Logger.Write("Could not move " . this.ProcessName . " to monitor " . monitor.Index . ": " . err.Message, "ERROR")
            return false
        }
    }
}
