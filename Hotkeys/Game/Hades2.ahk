;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Hades.ahk"
;@endregion Includes

;@region Functions
/**
 * Gets the Hades II save archive.
 * @returns {SaveArchive} The configured archive.
 */
Hades2Archive() {
    static archive := SaveArchive("Hades II", EnvGet("USERPROFILE") "\Saved Games\Hades II", "Hades2.exe", "1145350")
    return archive
}

/**
 * Prompts for the game whose latest save backup should be restored and relaunched.
 */
RestoreHadesSave() {
    choice := MsgBox("Restore the latest backup and relaunch the selected game?`n`nYes: Hades`nNo: Hades II`nCancel: Do nothing",
        "Restore Hades save", "YesNoCancel Icon? Default3")
    if (choice = "Yes")
        HadesArchive().Restore()
    else if (choice = "No")
        Hades2Archive().Restore()
    else if (choice != "Cancel")
        throw Error("Could not display the restore selection.")
}
;@endregion Functions

;@region Hotkeys
#HotIf WinActive("ahk_exe Hades2.exe")
; AutoHotkey cannot suppress the original controller input.
Joy10::Hades2Archive().Backup()
Space::Hades2Archive().Backup()
#HotIf

^!+b::RestoreHadesSave()
;@endregion Hotkeys
