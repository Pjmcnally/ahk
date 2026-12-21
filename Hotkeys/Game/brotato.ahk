#Include "%A_LineFile%\..\..\..\Lib\Classes\SaveArchive.ahk"

BrotatoArchive() {
    static archive
    if !IsSet(archive)
        archive := SaveArchive("Brotato", "", "Brotato.exe", "1942280")
    return archive
}

; ^!+b::BrotatoArchive().Restore()
; Joy10::BrotatoArchive().Restore()

#HotIf WinActive("ahk_exe Brotato.exe")
Joy10::BrotatoArchive().Backup()
Space::BrotatoArchive().Backup()

#HotIf  ; Reset IfWinActive
