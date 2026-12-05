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
    static RunHidden(command) {
        ; Encode the command as UTF-16LE Base64 for PowerShell's -EncodedCommand
        buf := Buffer(StrPut(command, "UTF-16LE") - 2)
        StrPut(command, buf, "UTF-16LE")
        DllCall("Crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", buf.Size, "UInt", 0x40000001, "Ptr", 0, "UInt*", &b64Len := 0)
        encoded := Buffer(b64Len * 2)
        DllCall("Crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", buf.Size, "UInt", 0x40000001, "Ptr", encoded, "UInt*", &b64Len)

        return RunWait('pwsh.exe -NoProfile -NonInteractive -EncodedCommand ' StrGet(encoded, "UTF-16"), , "Hide")
    }
}
;@endregion Class PowerShell
