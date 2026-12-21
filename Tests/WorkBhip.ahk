; cspell: disable
/*
Purpose:
    Checks Jira table formatting, SQL list formatting, SQL query dedenting, and
    clipboard paste actions used by the work hotkeys.

Usage:
    Run WorkBhip.ahk with AutoHotkey v2. It uses fake clipboard methods and exits
    with 0 on success or 1 on failure.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Hotkeys\Work\Jira.ahk"
#Include "%A_LineFile%\..\..\Hotkeys\Work\Sql.ahk"
;@endregion Includes

;@region TestHelpers
Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

FakeGetText(This) {
    return "Name`tStatus`r`nFirst`tDone"
}

FakePasteText(This, Text) {
    global pastedText := Text
}
;@endregion TestHelpers

;@region Tests
try {
    Assert(FormatDbForJira("Name`tStatus`r`nFirst`tDone") =
        "|Name|Status|`r`n|---|---|`r`n|First|Done|`r`n",
        "Jira formatting must preserve rows and add a header separator")
    Assert(FormatDbForJira("one`t`tthree") = "|one||three|`r`n|---|---|---|`r`n",
        "Jira formatting must preserve empty columns")
    Assert(FormatSqlList("`r`nfirst`r`nsecond`t") = "'first',`r`n'second'",
        "SQL list formatting must trim outer whitespace and separate rows")
    Assert(FormatSqlList("single") = "'single'", "A single SQL value must not get a trailing comma")

    Clipboard.DefineProp("GetText", {
        Call: FakeGetText
    })
    Clipboard.DefineProp("PasteText", {
        Call: FakePasteText
    })
    pastedText := ""
    PasteDbForJira()
    Assert(pastedText = "|Name|Status|`r`n|---|---|`r`n|First|Done|`r`n",
        "Jira paste must use the formatted clipboard text")
    PasteAsSqlList()
    Assert(pastedText = "'Name`tStatus',`r`n'First`tDone'",
        "SQL paste must use the formatted clipboard text")
    MakeQuery("  SELECT`r`n    value", 2, false)
    Assert(pastedText = "SELECT`r`n  value", "SQL query paste must dedent the query")

    FileAppend("BHIP work checks passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
;@endregion Tests
