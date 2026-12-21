;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\SaveArchive.ahk"
;@endregion Includes

;@region Functions
/**
 * Gets the Hades save archive.
 * @returns {SaveArchive} The configured archive.
 */
HadesArchive() {
    static archive := SaveArchive("Hades", A_MyDocuments "\Saved Games\Hades", "Hades.exe", "1145360")
    return archive
}

/**
 * Waits for Joy3 to be released, then sends the reload key.
 */
HadesGunReload() {
    KeyWait("Joy3")
    Send("{r down}")
    Sleep(50)
    Send("{r up}")
}
;@endregion Functions

;@region Hotkeys
#HotIf WinActive("ahk_exe Hades.exe")
; AutoHotkey cannot suppress the original controller input.
Joy10::HadesArchive().Backup()
Space::HadesArchive().Backup()
; Joy3::HadesGunReload()
; Joy4::HadesGunReload()
#HotIf
;@endregion Hotkeys
