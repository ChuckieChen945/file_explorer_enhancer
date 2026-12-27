#Requires AutoHotkey v2.0

class Logger {
    static MaxSize := 2097152
    static MaxBackups := 3

    static Init() {
        this.Write("=== File Explorer Enhancer started ===")
    }

    static Write(message, level := "INFO") {
        if !this.ShouldWrite(level)
            return

        timestamp := FormatTime(, "yyyy-MM-dd HH:mm:ss") . "." . A_MSec
        line := "[" . timestamp . "] [" . level . "] " . message . "`r`n"
        try {
            if FileExist(Config.LogFile) && FileGetSize(Config.LogFile) >= this.MaxSize
                this.Rotate()
            FileAppend(line, Config.LogFile, "UTF-8")
        } catch as err {
            OutputDebug("File Explorer Enhancer logger failure: " . err.Message)
        }
    }

    static ShouldWrite(level) {
        priorities := Map("DEBUG", 1, "INFO", 2, "WARN", 3, "ERROR", 4)
        configured := Config.LogLevel
        if !priorities.Has(level)
            level := "INFO"
        return priorities[level] >= priorities.Get(configured, 2)
    }

    static Rotate() {
        backup := Config.LogFile . "." . this.MaxBackups
        if FileExist(backup)
            FileDelete(backup)
        Loop this.MaxBackups - 1 {
            source := Config.LogFile . "." . (this.MaxBackups - A_Index)
            target := Config.LogFile . "." . (this.MaxBackups - A_Index + 1)
            if FileExist(source)
                FileMove(source, target, true)
        }
        FileMove(Config.LogFile, Config.LogFile . ".1", true)
    }
}
