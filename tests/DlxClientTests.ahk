#Requires AutoHotkey v2.0

#Include "..\src\Config.ahk"
#Include "..\src\Logger.ahk"
#Include "..\src\DlxClient.ahk"
#Include "..\src\LearningStore.ahk"

testPid := DllCall("GetCurrentProcessId", "UInt")
try {
    sample := '中文 and English 😃`n"quoted" \ slash'
    Assert(DlxClient.DecodeJsonString(DlxClient.EscapeJsonString(sample)) = sample, "JSON string round-trip failed.")
    Assert(DlxClient.DecodeJsonString('\uD83D\uDE03') = "😃", "Unicode surrogate decoding failed.")

    response := '{"code":200,"data":"Hello, \"world\" \u4e2d"}'
    Assert(DlxClient.ParseResponse(200, response) = 'Hello, "world" 中', "DLX response decoding failed.")
    AssertThrows(() => DlxClient.ParseResponse(503, '{"code":503,"message":"failed"}'), "HTTP errors must fail.")
    AssertThrows(() => DlxClient.ParseResponse(200, '{"code":503,"data":"not translated"}'), "DLX errors must fail.")

    longText := ""
    Loop 3200
        longText .= "汉"
    parts := DlxClient.SplitText(longText)
    rebuilt := ""
    for part in parts {
        Assert(StrLen(part) <= DlxClient.MaxRequestLength, "A request chunk exceeded the DLX limit.")
        rebuilt .= part
    }
    Assert(rebuilt = longText, "Chunking changed the source text.")

    emojiText := ""
    Loop 800
        emojiText .= "😃"
    emojiParts := DlxClient.SplitText(emojiText)
    rebuilt := ""
    for part in emojiParts {
        utf16Units := StrPut(part, "UTF-16") // 2 - 1
        Assert(utf16Units <= DlxClient.MaxRequestLength, "An emoji chunk exceeded the DLX UTF-16 limit.")
        rebuilt .= part
    }
    Assert(rebuilt = emojiText, "Emoji chunking changed the source text.")

    boundaryText := ""
    Loop 1399
        boundaryText .= "a"
    boundaryText .= "😃 and more"
    boundaryParts := DlxClient.SplitText(boundaryText)
    rebuilt := ""
    for part in boundaryParts {
        utf16Units := StrPut(part, "UTF-16") // 2 - 1
        Assert(utf16Units <= DlxClient.MaxRequestLength, "A boundary chunk exceeded the DLX UTF-16 limit.")
        firstCode := Ord(SubStr(part, 1, 1))
        lastCode := Ord(SubStr(part, -1))
        Assert(firstCode < 0xDC00 || firstCode > 0xDFFF, "A chunk starts with an isolated low surrogate.")
        Assert(lastCode < 0xD800 || lastCode > 0xDBFF, "A chunk ends with an isolated high surrogate.")
        rebuilt .= part
    }
    Assert(rebuilt = boundaryText, "Chunking changed a boundary emoji.")

    emojiBoundaryText := ""
    Loop 1391
        emojiBoundaryText .= "a"
    Loop 4
        emojiBoundaryText .= "😃"
    emojiBoundaryText .= ",tail"
    emojiBoundaryParts := DlxClient.SplitText(emojiBoundaryText)
    rebuilt := ""
    for part in emojiBoundaryParts {
        lastCode := Ord(SubStr(part, -1))
        Assert(lastCode < 0xD800 || lastCode > 0xDBFF, "A preferred split ended on an isolated high surrogate.")
        rebuilt .= part
    }
    Assert(rebuilt = emojiBoundaryText, "Preferred splitting changed an emoji boundary.")

    record := LearningStore.FormatRecord("id-1", "2026-12-27T12:00:00", "code.exe", "line one`nline two")
    Assert(InStr(record, '---`r`nid: "id-1"') = 1, "YAML document header is missing.")
    Assert(InStr(record, 'app: "code.exe"') > 0, "YAML application field is missing.")
    Assert(InStr(record, "text: |2-`r`n  line one`r`n  line two") > 0, "YAML text block was not formatted.")

    testConfig := A_Temp . "\file_explorer_enhancer_test_" . testPid . ".ini"
    testLog := A_Temp . "\file_explorer_enhancer_test_" . testPid . ".log"
    testData := A_Temp . "\fe-learning-test-" . testPid . "-" . Random(100000, 999999)
    try {
        repositoryConfig := A_ScriptDir . "\..\config.ini"
        Assert(IniRead(repositoryConfig, "Settings", "DlxUrl", "") = Config.DlxUrl, "The checked-in DLX endpoint is not readable.")
        FileAppend("[Settings]`r`nTargetMonitor=2`r`n", testConfig, "UTF-8")
        Config.ConfigFile := testConfig
        Config.LogFile := testLog
        Config.Load()
        Assert(IniRead(testConfig, "Settings", "TargetMonitor", "__missing__") = "__missing__", "Legacy monitor pin was not migrated.")
        Assert(IniRead(testConfig, "Settings", "OneCmdProcess", "") = Config.OneCmdProcess, "Missing process settings were not initialized.")
        Assert(IniRead(testConfig, "Settings", "EdgeUrl", "") = Config.EdgeUrl, "Missing EdgeUrl was not initialized.")
        Assert(IniRead(testConfig, "Settings", "DlxUrl", "") = Config.DlxUrl, "Missing DLX URL was not initialized.")
    } finally {
        if FileExist(testConfig)
            FileDelete(testConfig)
        if FileExist(testLog)
            FileDelete(testLog)
    }

    try {
        LearningStore.RootDirectory := testData
        Config.LogLevel := "ERROR"
        LearningStore.Append("Original line`nSecond line", "Translated line`nSecond sentence", "test.exe")
        dateKey := FormatTime(A_Now, "yyyyMMdd")
        yearDirectory := testData . "\" . SubStr(dateKey, 1, 4)
        originalPath := yearDirectory . "\" . dateKey . ".original.yaml"
        translatedPath := yearDirectory . "\" . dateKey . ".translated.yaml"
        originalYaml := FileRead(originalPath, "UTF-8")
        translatedYaml := FileRead(translatedPath, "UTF-8")
        Assert(RegExMatch(originalYaml, 'id: "([^"]+)"', &recordId), "Original YAML record ID is missing.")
        Assert(InStr(translatedYaml, recordId[1]) > 0, "The paired YAML files do not share an ID.")
        Assert(InStr(originalYaml, "Original line") > 0, "Original text was not persisted.")
        Assert(InStr(translatedYaml, "Translated line") > 0, "Translated text was not persisted.")
    } finally {
        if DirExist(testData)
            DirDelete(testData, true)
        if FileExist(testLog)
            FileDelete(testLog)
    }

    if A_Args.Length && A_Args[1] = "integration" {
        translated := DlxClient.Translate("请把这句话翻译成英文。")
        Assert(translated != "" && !RegExMatch(translated, "[\x{4E00}-\x{9FFF}]"), "Local DLX did not return English text.")
    }
    ExitApp(0)
} catch as err {
    OutputDebug("DlxClientTests failed: " . err.Message)
    ExitApp(1)
}

Assert(condition, message) {
    if !condition
        throw Error(message)
}

AssertThrows(callback, message) {
    didThrow := false
    try callback()
    catch
        didThrow := true
    Assert(didThrow, message)
}
