;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Local.ahk"

#Include "%A_LineFile%\..\..\..\Lib\Classes\Clipboard.ahk"

#Include "%A_LineFile%\..\..\..\Lib\Extensions\Array.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Extensions\String.ahk"
;@endregion Includes

;@region Functions
/**
 * Pastes a dedented SQL query and optionally runs it.
 * @param {String} Query Query to paste.
 * @param {Integer} Indent Number of leading spaces to remove.
 * @param {Boolean} [RunQuery=true] Whether to send F5.
 * @param {String} [ExtraAction=""] Additional keys to send.
 */
MakeQuery(Query, Indent, RunQuery := true, ExtraAction := "") {
    Clipboard.PasteText(Query.Dedent(Indent))
    if RunQuery
        Send("{F5}")
    if ExtraAction
        Send(ExtraAction)
}

/**
 * Formats newline-separated values as a SQL list.
 * @param {String} Text Values copied from Excel or SSMS.
 * @returns {String} Quoted values separated by commas and CRLF.
 */
FormatSqlList(Text) {
    values := StrSplit(Trim(Text, "`r`n`t"), "`n", "`r")
    result := []
    for value in values
        result.Push("'" value "'")
    return result.Join(",`r`n")
}

/**
 * Pastes clipboard values as a SQL list.
 */
PasteAsSqlList() {
    Clipboard.PasteText(FormatSqlList(Clipboard.GetText()))
}
;@endregion Functions

;@region Hotstrings
#HotIf WinActive("ahk_exe Code.exe")
; DB Queries
:Xo:bt::MakeQuery(GetBtQuery(), 8, false, "{Up 3}")
:Xo:pmc::MakeQuery(GetPmcQuery(), 8)
; Sys_ User IDs
:o:suidl::'3eae7805-be3f-42cc-b36f-b05f00d3c29b'
:o:suidt::'ef4ac40d-9bc6-4a24-8dd5-b18400e21dda'
; Guid format from Tab to quoted SQL list
:o:glfix::{
    Send("^h")
    Send("^a")
    SendText("^(\s*)([a-f0-9\-]{36})$")
    Send("{Tab}^a")
    SendText("$1'$2',")
}
;@endregion Hotstrings

;@region Hotkeys
^!+l::PasteAsSqlList()
#HotIf
;@endregion Hotkeys
