#Requires AutoHotkey v2.0

class DlxClient {
    static MaxRequestLength := 1400

    static Translate(text) {
        translated := ""
        for part in this.SplitText(text) {
            translated .= this.TranslatePart(part)
        }
        return translated
    }

    static SplitText(text) {
        parts := []
        remaining := text
        while StrLen(remaining) > this.MaxRequestLength {
            sample := SubStr(remaining, 1, this.MaxRequestLength)
            splitAt := this.FindPreferredSplit(sample)
            parts.Push(SubStr(remaining, 1, splitAt))
            remaining := SubStr(remaining, splitAt + 1)
        }
        if remaining != ""
            parts.Push(remaining)
        return parts
    }

    static FindPreferredSplit(text) {
        splitAt := 0
        lowerBound := Floor(StrLen(text) * 0.6)
        Loop Parse, text {
            if A_Index >= lowerBound && InStr("`r`n.!?。！？；;，, ", A_LoopField)
                splitAt := A_Index
        }
        return splitAt ? splitAt : StrLen(text)
    }

    static TranslatePart(text) {
        requestBody := '{"text":"' . this.EscapeJsonString(text) . '","source_lang":"AUTO","target_lang":"EN"}'
        request := ComObject("WinHttp.WinHttpRequest.5.1")
        request.SetTimeouts(3000, 3000, Config.TranslationTimeout, Config.TranslationTimeout)
        request.Open("POST", Config.DlxUrl, false)
        request.SetRequestHeader("Content-Type", "application/json; charset=utf-8")
        if Config.DlxToken != ""
            request.SetRequestHeader("Authorization", "Bearer " . Config.DlxToken)
        request.Send(requestBody)

        return this.ParseResponse(request.Status, request.ResponseText)
    }

    static ParseResponse(status, response) {
        if status < 200 || status >= 300
            throw Error("DLX returned HTTP status " . status . ".")

        if !RegExMatch(response, '"code"\s*:\s*(\d+)', &codeMatch) || codeMatch[1] != "200"
            throw Error("DLX returned an unsuccessful response.")
        if !RegExMatch(response, '"data"\s*:\s*"((?:\\.|[^"\\])*)"', &dataMatch)
            throw Error("DLX response did not contain translated text.")

        translated := this.DecodeJsonString(dataMatch[1])
        if Trim(translated) = ""
            throw Error("DLX returned an empty translation.")
        return translated
    }

    static EscapeJsonString(text) {
        escaped := ""
        Loop Parse, text {
            code := Ord(A_LoopField)
            switch code {
                case 34:
                    escaped .= '\"'
                case 92:
                    escaped .= "\\"
                case 8:
                    escaped .= "\b"
                case 9:
                    escaped .= "\t"
                case 10:
                    escaped .= "\n"
                case 12:
                    escaped .= "\f"
                case 13:
                    escaped .= "\r"
                default:
                    escaped .= code < 32 ? "\u" . Format("{:04X}", code) : A_LoopField
            }
        }
        return escaped
    }

    static DecodeJsonString(text) {
        decoded := ""
        index := 1
        while index <= StrLen(text) {
            character := SubStr(text, index, 1)
            if character != "\" {
                decoded .= character
                index += 1
                continue
            }

            index += 1
            if index > StrLen(text)
                throw Error("DLX returned malformed escaped text.")
            escape := SubStr(text, index, 1)
            switch escape {
                case '"':
                    decoded .= '"'
                case "\":
                    decoded .= "\"
                case "/":
                    decoded .= "/"
                case "b":
                    decoded .= "`b"
                case "f":
                    decoded .= "`f"
                case "n":
                    decoded .= "`n"
                case "r":
                    decoded .= "`r"
                case "t":
                    decoded .= "`t"
                case "u":
                    hex := SubStr(text, index + 1, 4)
                    if !RegExMatch(hex, "^[0-9A-Fa-f]{4}$")
                        throw Error("DLX returned malformed Unicode text.")
                    code := Integer("0x" . hex)
                    index += 4
                    if code >= 0xD800 && code <= 0xDBFF
                        code := this.DecodeSurrogate(text, code, &index)
                    decoded .= Chr(code)
                default:
                    throw Error("DLX returned an unsupported escape sequence.")
            }
            index += 1
        }
        return decoded
    }

    static DecodeSurrogate(text, high, &index) {
        if SubStr(text, index + 1, 2) != "\u"
            throw Error("DLX returned an incomplete Unicode character.")
        lowHex := SubStr(text, index + 3, 4)
        if !RegExMatch(lowHex, "^[0-9A-Fa-f]{4}$")
            throw Error("DLX returned malformed Unicode text.")
        low := Integer("0x" . lowHex)
        if low < 0xDC00 || low > 0xDFFF
            throw Error("DLX returned an invalid Unicode character.")
        index += 6
        return 0x10000 + ((high - 0xD800) << 10) + (low - 0xDC00)
    }
}
