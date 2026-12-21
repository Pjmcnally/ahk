/*
Purpose:
    Verifies that migrated game modules load and retain their expected singleton
    controllers and archive behavior.

Usage:
    Run GameMigration.ahk with AutoHotkey v2. It exits with 0 on success or 1 on
    failure.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Hotkeys\Game\brotato.ahk"
#Include "%A_LineFile%\..\..\Hotkeys\Game\dungeon_encounters.ahk"
#Include "%A_LineFile%\..\..\Hotkeys\Game\path_of_exile.ahk"
#Include "%A_LineFile%\..\..\Hotkeys\Game\skyrim.ahk"
;@endregion Includes

Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

loop 2 {
    try {
        BrotatoArchive()
        throw Error("An empty Brotato save path must be rejected.")
    } catch ValueError {
    }
}

Assert(PoE() == PoE(), "Path of Exile must retain one controller.")
PoE().activateRightClick()
Assert(PoE().Active, "Right-click activation must update the controller.")
PoE().deactivateRightClick()
Assert(!PoE().Active, "Right-click release must update the controller.")
Assert(DungeonEncounters() == DungeonEncounters(), "Dungeon Encounters must retain one controller.")
Assert(Skyrim() == Skyrim(), "Skyrim must retain one controller.")

FileAppend("Game migration tests passed.`n", "*")
ExitApp(0)

