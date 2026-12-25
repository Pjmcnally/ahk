/*
Purpose:
    Verifies that migrated game modules load and retain their expected singleton
    controllers and archive behavior.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Game\brotato.ahk"
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Game\dungeon_encounters.ahk"
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Game\path_of_exile.ahk"
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Game\skyrim.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region Tests
class GameMigrationTest {
    RunChecks() {
        loop 2 {
            try {
                BrotatoArchive()
                throw Error("An empty Brotato save path must be rejected.")
            } catch ValueError {
            }
        }

        TestAssert.That(PoE() == PoE(), "Path of Exile must retain one controller.")
        PoE().activateRightClick()
        TestAssert.That(PoE().Active, "Right-click activation must update the controller.")
        PoE().deactivateRightClick()
        TestAssert.That(!PoE().Active, "Right-click release must update the controller.")
        TestAssert.That(DungeonEncounters() == DungeonEncounters(), "Dungeon Encounters must retain one controller.")
        TestAssert.That(Skyrim() == Skyrim(), "Skyrim must retain one controller.")
    }
}
;@endregion Tests
