#Requires AutoHotkey v2.0

class EnglishLearning {
    static IsBusy := false

    static TranslateActiveInput() {
        if this.IsBusy
            return
        this.IsBusy := true
        Critical("On")
        clipboardCaptured := false
        try {
            savedClipboard := ClipboardAll()
            clipboardCaptured := true
            activeWindow := WinExist("A")
            sourceText := this.CopySelectionOrInput()
            if sourceText = ""
                throw Error("No text was copied from the focused control.")

            appName := this.GetActiveProcessName()
            translatedText := DlxClient.Translate(sourceText)
            LearningStore.Append(sourceText, translatedText, appName)

            if !activeWindow || !WinActive("ahk_id " . activeWindow)
                throw Error("The original window is no longer active; the text was not replaced.")

            A_Clipboard := translatedText
            Send("^v")
            Sleep(100)
            Logger.Write("Translation pasted into " . appName . ".", "INFO")
        } catch as err {
            Logger.Write("Caps Lock translation failed: " . err.Message, "ERROR")
            TrayTip(err.Message, "English Learning", "Iconx")
        } finally {
            if clipboardCaptured {
                try {
                    A_Clipboard := savedClipboard
                } catch as err {
                    Logger.Write("Could not restore the clipboard: " . err.Message, "ERROR")
                    TrayTip("Could not restore the clipboard: " . err.Message, "English Learning", "Iconx")
                }
            }
            savedClipboard := ""
            this.IsBusy := false
            Critical("Off")
        }
    }

    static CopySelectionOrInput() {
        A_Clipboard := ""
        Send("^c")
        if ClipWait(Config.ClipboardTimeout) && A_Clipboard != ""
            return A_Clipboard

        A_Clipboard := ""
        Send("^a")
        A_Clipboard := ""
        Send("^c")
        if !ClipWait(Config.ClipboardTimeout) || A_Clipboard = ""
            throw Error("The focused control did not provide any text.")
        return A_Clipboard
    }

    static GetActiveProcessName() {
        try {
            return WinGetProcessName("ahk_id " . WinExist("A"))
        } catch as err {
            Logger.Write("Could not identify the active application: " . err.Message, "WARN")
            return "unknown"
        }
    }
}
