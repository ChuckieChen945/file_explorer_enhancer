#Requires AutoHotkey v2.0

class App {
    static Commander := ""
    static Browser := ""
    static IsReady := false

    static Init() {
        SetTitleMatchMode(2)
        DetectHiddenWindows(true)
        SetWinDelay(10)
        SetKeyDelay(0)
        CoordMode("Mouse", "Screen")

        Logger.Init()
        Config.Load()
        Logger.Write("Configuration loaded. Log level: " . Config.LogLevel . ".", "INFO")

        this.Commander := AutoHideWindow(Config.OneCmdProcess)
        this.Browser := ToggleWindow(Config.EdgeProcess, Config.EdgeUrl)

        Hotkey(Config.EdgeHotkey, (*) => this.Browser.Toggle())
        Hotkey("CapsLock", (*) => EnglishLearning.TranslateActiveInput())
        SetCapsLockState("AlwaysOff")
        OnExit((reason, code) => this.OnExit(reason, code))
        SetTimer(() => this.Start(), -(Config.StartupDelay > 0 ? Config.StartupDelay : 1))
    }

    static Start() {
        Logger.Write("Initializing managed windows.", "INFO")
        if !this.Commander.Init()
            TrayTip("OneCommander could not be initialized. See debug.log.", "File Explorer Enhancer", "Icon!")
        if !this.Browser.Init()
            TrayTip("The browser window could not be initialized. See debug.log.", "File Explorer Enhancer", "Icon!")

        this.IsReady := true
        SetTimer(() => this.Tick(), Config.CheckInterval)
        Logger.Write("Window initialization finished.", "INFO")
    }

    static Tick() {
        if !this.IsReady
            return

        this.Commander.Update()
        if WinActive("重命名 ahk_class #32770")
            Send("y")

        if Config.DebugMode {
            debugInfo := "=== Window Manager ===`n"
            debugInfo .= "Commander: " . (this.Commander.Hwnd ? "ID:" . this.Commander.Hwnd : "not found")
            debugInfo .= " | Hidden: " . (this.Commander.IsHidden ? "yes" : "no") . "`n"
            debugInfo .= "Browser: " . (this.Browser.Hwnd ? "ID:" . this.Browser.Hwnd : "not found") . "`n"
            debugInfo .= "Monitors: " . MonitorGetCount() . " | leftmost: " . MonitorHelper.GetLeftmostIndex()
            ToolTip(debugInfo, 10, 10)
        }
    }

    static OnExit(reason, code) {
        if IsObject(this.Commander)
            this.Commander.RestoreOnExit()
        ToolTip()
        Logger.Write("Exiting (reason " . reason . ", code " . code . ").", "INFO")
    }
}
