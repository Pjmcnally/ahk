;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes\"
#Include "Validate.ahk"
;@endregion Includes

;@region Class PowerShell
/**
 * @class PowerShell This class is responsible for running PowerShell scripts.
 */
class PowerShell {
    /**
     * Runs a PowerShell command hidden using pwsh.exe and waits for it to finish.
     * @param {String} command The command to encode as UTF-16LE and execute.
     * @returns {Integer} The PowerShell process exit code.
     */
    static RunHidden(command) {
        ; Encode the command as UTF-16LE Base64 for PowerShell's -EncodedCommand
        Validate.RequireString(command, "command")
        buf := Buffer(StrPut(command, "UTF-16"))
        StrPut(command, buf, "UTF-16")
        if !DllCall("Crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", buf.Size - 2, "UInt", 0x40000001, "Ptr", 0, "UInt*", &b64Len := 0)
            throw OSError(A_LastError)
        encoded := Buffer(b64Len * 2)
        if !DllCall("Crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", buf.Size - 2, "UInt", 0x40000001, "Ptr", encoded, "UInt*", &b64Len)
            throw OSError(A_LastError)

        return RunWait('pwsh.exe -NoProfile -NonInteractive -EncodedCommand ' StrGet(encoded, "UTF-16"), , "Hide")
    }
}
;@endregion Class PowerShell
