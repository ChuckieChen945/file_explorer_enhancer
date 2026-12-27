#Requires AutoHotkey v2.0

class LearningStore {
    static RootDirectory := "D:\00_workspace\projects\english_learning"

    static Append(originalText, translatedText, appName) {
        now := A_Now
        timestamp := FormatTime(now, "yyyy-MM-dd") . "T" . FormatTime(now, "HH:mm:ss")
        dateKey := FormatTime(now, "yyyyMMdd")
        processId := DllCall("GetCurrentProcessId", "UInt")
        id := dateKey . "-" . FormatTime(now, "HHmmss") . "-" . processId . "-" . Random(1000, 9999)
        originalRecord := this.FormatRecord(id, timestamp, appName, originalText)
        translatedRecord := this.FormatRecord(id, timestamp, appName, translatedText)
        yearDirectory := this.RootDirectory . "\" . SubStr(dateKey, 1, 4)
        DirCreate(yearDirectory)

        originalPath := yearDirectory . "\" . dateKey . ".original.yaml"
        translatedPath := yearDirectory . "\" . dateKey . ".translated.yaml"
        originalTemp := originalPath . "." . id . ".tmp"
        translatedTemp := translatedPath . "." . id . ".tmp"
        originalBackup := originalPath . "." . id . ".bak"
        translatedBackup := translatedPath . "." . id . ".bak"
        originalInstalled := false
        translatedInstalled := false

        try {
            this.StageDocument(originalPath, originalTemp, originalRecord)
            this.StageDocument(translatedPath, translatedTemp, translatedRecord)
            if FileExist(originalPath)
                FileCopy(originalPath, originalBackup, true)
            if FileExist(translatedPath)
                FileCopy(translatedPath, translatedBackup, true)

            FileMove(originalTemp, originalPath, true)
            originalInstalled := true
            FileMove(translatedTemp, translatedPath, true)
            translatedInstalled := true
        } catch as err {
            if originalInstalled
                this.RollBack(originalPath, originalBackup)
            if translatedInstalled
                this.RollBack(translatedPath, translatedBackup)
            throw Error("Could not store the paired learning records: " . err.Message)
        } finally {
            this.CleanUp(originalTemp)
            this.CleanUp(translatedTemp)
            this.CleanUp(originalBackup)
            this.CleanUp(translatedBackup)
        }
        Logger.Write("Appended paired learning records for " . id . ".", "INFO")
    }

    static StageDocument(path, tempPath, record) {
        if FileExist(path) {
            FileCopy(path, tempPath, true)
            FileAppend("`r`n" . record, tempPath, "UTF-8")
        } else {
            FileAppend(record, tempPath, "UTF-8")
        }
    }

    static RollBack(path, backupPath) {
        try {
            if FileExist(backupPath)
                FileMove(backupPath, path, true)
            else if FileExist(path)
                FileDelete(path)
        } catch as err {
            Logger.Write("Could not roll back " . path . ": " . err.Message, "ERROR")
        }
    }

    static CleanUp(path) {
        if !FileExist(path)
            return
        try {
            FileDelete(path)
        } catch as err {
            Logger.Write("Could not remove temporary learning file " . path . ": " . err.Message, "WARN")
        }
    }

    static FormatRecord(id, timestamp, appName, text) {
        record := "---`r`n"
        record .= "id: " . this.Quote(id) . "`r`n"
        record .= "ts: " . this.Quote(timestamp) . "`r`n"
        record .= "app: " . this.Quote(appName) . "`r`n"
        record .= "text: |2-`r`n"

        normalized := StrReplace(StrReplace(text, "`r`n", "`n"), "`r", "`n")
        for line in StrSplit(normalized, "`n")
            record .= "  " . line . "`r`n"
        return record
    }

    static Quote(text) {
        return '"' . DlxClient.EscapeJsonString(text) . '"'
    }
}
