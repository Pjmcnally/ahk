; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\Mouse.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Timers.ahk"
;@endregion Includes

#HotIf WinActive("Melvor Idle")
^Space::Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(250), true)
^!Space::Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(250), false)

^g::Send("game.gp.add()")
^i::Send("game.bank.addItemByID('" . Trim(A_Clipboard) . "', , true, true, false){Left 20}")
^p::Send("game.petManager.unlockPetByID('" . Trim(A_Clipboard) . "');")
^t::Send("game.testForOffline(){Left 1}")
#HotIf ; End #IfWinActive

/*
For discovering marks
for (let i = 0; i < 61; i += 1) {game.summoning.discoverMark(game.summoning.actions.getObjectByID('melvorTotH:LightningSpirit'));}
*/
