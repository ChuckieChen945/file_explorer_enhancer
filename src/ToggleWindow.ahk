#Requires AutoHotkey v2.0

class ToggleWindow extends WindowBase {
    Url := ""

    __New(processName, url := "") {
        this.Url := url
        super.__New(processName)
    }

    Init() {
        if !this.Launch(this.Url)
            return false
        return this.Toggle()
    }

    GetMouseMonitor() {
        MouseGetPos(&mouseX, &mouseY)
        return MonitorHelper.GetMonitorAt(mouseX, mouseY)
    }

    Toggle() {
        if !this.IsInitialized {
            return this.Init()
        }

        if !this.FindWindow() {
            Logger.Write(this.ProcessName . " window disappeared; attempting recovery.", "WARN")
            this.IsInitialized := false
            return this.Init()
        }

        try {
            if WinActive("ahk_id " . this.Hwnd) {
                Logger.Write("Hiding " . this.ProcessName . ".", "INFO")
                WinHide("ahk_id " . this.Hwnd)
                Send("!{Esc}")
                return true
            } else {
                monitorIndex := this.GetMouseMonitor()
                Logger.Write("Showing " . this.ProcessName . " on monitor " . monitorIndex . ".", "INFO")
                if !this.MoveToMonitor(monitorIndex)
                    return false
                WinShow("ahk_id " . this.Hwnd)
                WinActivate("ahk_id " . this.Hwnd)
                return true
            }
        } catch as err {
            Logger.Write("Could not toggle " . this.ProcessName . ": " . err.Message, "ERROR")
            return false
        }
    }
}
