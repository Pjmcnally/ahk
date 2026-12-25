; cspell: disable
/*
Purpose:
    Checks Jira table formatting, SQL list formatting, SQL query dedenting, and
    clipboard paste actions used by the work hotkeys.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Work\Jira.ahk"
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Work\Sql.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region TestHelpers
FakeGetText(This) {
    return "Name`tStatus`r`nFirst`tDone"
}

FakePasteText(This, Text) {
    global pastedText := Text
}
;@endregion TestHelpers

;@region Tests
class WorkBhipTest {
    RunChecks() {
        global pastedText
        TestAssert.That(FormatDbForJira("Name`tStatus`r`nFirst`tDone") =
            "|Name|Status|`r`n|---|---|`r`n|First|Done|`r`n",
            "Jira formatting must preserve rows and add a header separator")
        TestAssert.That(FormatDbForJira("one`t`tthree") = "|one||three|`r`n|---|---|---|`r`n",
            "Jira formatting must preserve empty columns")
        TestAssert.That(FormatSqlList("`r`nfirst`r`nsecond`t") = "'first',`r`n'second'",
            "SQL list formatting must trim outer whitespace and separate rows")
        TestAssert.That(FormatSqlList("single") = "'single'", "A single SQL value must not get a trailing comma")

        Clipboard.DefineProp("GetText", {
            Call: FakeGetText
        })
        Clipboard.DefineProp("PasteText", {
            Call: FakePasteText
        })
        pastedText := ""
        PasteDbForJira()
        TestAssert.That(pastedText = "|Name|Status|`r`n|---|---|`r`n|First|Done|`r`n",
            "Jira paste must use the formatted clipboard text")
        PasteAsSqlList()
        TestAssert.That(pastedText = "'Name`tStatus',`r`n'First`tDone'",
            "SQL paste must use the formatted clipboard text")
        MakeQuery("  SELECT`r`n    value", 2, false)
        TestAssert.That(pastedText = "SELECT`r`n  value", "SQL query paste must dedent the query")
    }
}
;@endregion Tests
