#Requires AutoHotkey v2.0

class Config {
    static OneCmdProcess := "onecommander.exe"
    static QuickLookProcess := "QuickLook.exe"
    static EdgeProcess := "msedge.exe"
    static EdgeUrl := "https://claude.ai/new"
    static EdgeHotkey := "#z"
    static CheckInterval := 300
    static StartupDelay := 2000
    static WindowReadyTimeout := 10
    static TranslationTimeout := 15000
    static ClipboardTimeout := 0.6
    static DlxUrl := "http://127.0.0.1:1188/translate"
    static DlxToken := ""
    static LogLevel := "INFO"
    static DebugMode := false
    static ConfigFile := A_ScriptDir "\config.ini"
    static LogFile := A_ScriptDir "\debug.log"

    static Load() {
        if !FileExist(this.ConfigFile) {
            this.Save()
            return
        }

        try {
            this.OneCmdProcess := IniRead(this.ConfigFile, "Settings", "OneCmdProcess", this.OneCmdProcess)
            this.QuickLookProcess := IniRead(this.ConfigFile, "Settings", "QuickLookProcess", this.QuickLookProcess)
            this.EdgeProcess := IniRead(this.ConfigFile, "Settings", "EdgeProcess", this.EdgeProcess)
            this.EdgeUrl := IniRead(this.ConfigFile, "Settings", "EdgeUrl", this.EdgeUrl)
            this.EdgeHotkey := IniRead(this.ConfigFile, "Settings", "EdgeHotkey", this.EdgeHotkey)
            this.CheckInterval := this.ReadInteger("CheckInterval", this.CheckInterval, 100, 60000)
            this.StartupDelay := this.ReadInteger("StartupDelay", this.StartupDelay, 0, 120000)
            this.WindowReadyTimeout := this.ReadInteger("WindowReadyTimeout", this.WindowReadyTimeout, 1, 120)
            this.TranslationTimeout := this.ReadInteger("TranslationTimeout", this.TranslationTimeout, 1000, 120000)
            this.DlxUrl := IniRead(this.ConfigFile, "Settings", "DlxUrl", this.DlxUrl)
            this.DlxToken := IniRead(this.ConfigFile, "Settings", "DlxToken", this.DlxToken)
            this.LogLevel := StrUpper(IniRead(this.ConfigFile, "Settings", "LogLevel", this.LogLevel))
            this.DebugMode := StrLower(IniRead(this.ConfigFile, "Settings", "DebugMode", "false")) = "true"
        } catch as err {
            Logger.Write("Configuration load failed: " . err.Message, "ERROR")
        }

        if !RegExMatch(this.DlxUrl, "^https?://[^ ]+/translate/?$") {
            Logger.Write("Invalid DlxUrl; using the default local DLX endpoint.", "ERROR")
            this.DlxUrl := "http://127.0.0.1:1188/translate"
        }
        if this.LogLevel != "DEBUG" && this.LogLevel != "INFO" && this.LogLevel != "WARN" && this.LogLevel != "ERROR"
            this.LogLevel := "INFO"
        if this.DebugMode
            this.LogLevel := "DEBUG"

        this.EnsureCurrentSettings()
    }

    static ReadInteger(key, fallback, minimum, maximum) {
        value := IniRead(this.ConfigFile, "Settings", key, fallback)
        try {
            number := Integer(value)
            if number >= minimum && number <= maximum
                return number
        } catch {
        }
        Logger.Write("Invalid setting " . key . "; using its default.", "WARN")
        return fallback
    }

    static EnsureCurrentSettings() {
        settings := Map(
            "OneCmdProcess", this.OneCmdProcess,
            "QuickLookProcess", this.QuickLookProcess,
            "EdgeProcess", this.EdgeProcess,
            "EdgeUrl", this.EdgeUrl,
            "EdgeHotkey", this.EdgeHotkey,
            "CheckInterval", this.CheckInterval,
            "StartupDelay", this.StartupDelay,
            "WindowReadyTimeout", this.WindowReadyTimeout,
            "TranslationTimeout", this.TranslationTimeout,
            "DlxUrl", this.DlxUrl,
            "DlxToken", this.DlxToken,
            "LogLevel", this.LogLevel,
            "DebugMode", this.DebugMode ? "true" : "false"
        )
        for key, value in settings {
            if IniRead(this.ConfigFile, "Settings", key, "__missing__") = "__missing__"
                IniWrite(value, this.ConfigFile, "Settings", key)
        }

        legacyTarget := IniRead(this.ConfigFile, "Settings", "TargetMonitor", "__missing__")
        if legacyTarget != "__missing__" {
            IniDelete(this.ConfigFile, "Settings", "TargetMonitor")
            Logger.Write("Removed legacy TargetMonitor setting; the leftmost display is selected dynamically.", "INFO")
        }
    }

    static Save() {
        IniWrite(this.OneCmdProcess, this.ConfigFile, "Settings", "OneCmdProcess")
        IniWrite(this.QuickLookProcess, this.ConfigFile, "Settings", "QuickLookProcess")
        IniWrite(this.EdgeProcess, this.ConfigFile, "Settings", "EdgeProcess")
        IniWrite(this.EdgeUrl, this.ConfigFile, "Settings", "EdgeUrl")
        IniWrite(this.EdgeHotkey, this.ConfigFile, "Settings", "EdgeHotkey")
        IniWrite(this.CheckInterval, this.ConfigFile, "Settings", "CheckInterval")
        IniWrite(this.StartupDelay, this.ConfigFile, "Settings", "StartupDelay")
        IniWrite(this.WindowReadyTimeout, this.ConfigFile, "Settings", "WindowReadyTimeout")
        IniWrite(this.TranslationTimeout, this.ConfigFile, "Settings", "TranslationTimeout")
        IniWrite(this.DlxUrl, this.ConfigFile, "Settings", "DlxUrl")
        IniWrite(this.DlxToken, this.ConfigFile, "Settings", "DlxToken")
        IniWrite(this.LogLevel, this.ConfigFile, "Settings", "LogLevel")
        IniWrite(this.DebugMode ? "true" : "false", this.ConfigFile, "Settings", "DebugMode")
    }
}
