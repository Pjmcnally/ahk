;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Local.ahk"
;@endregion Includes

;@region Functions
/**
 * Sends the BHIP signature as separate lines.
 */
SendBhaiSignature() {
    for line in [
        "Patrick McNally",
        "IP Technology Specialist 3",
        GetMyBhaiEmail()
    ] {
        SendText(line)
        Send("{Enter}")
    }
}
;@endregion Functions

;@region Hotstrings
:co:b1::BACKLOG 001
:co:ifq::Please let me know if you have any questions or if there is anything else I can help with.
:co:ifqus::Please let us know if you have any questions or if there is anything else we can help with.
:Xo:psig::SendBhaiSignature()
;@endregion Hotstrings
