; cspell: disable
/*
Purpose:
    Verifies TimeSpan conversion and custom-formatting behavior, including days,
    components, literals, negatives, and fractional seconds.

Usage:
    Run TimeSpanFormatting.ahk with AutoHotkey v2. It reports a success or failure
    message and exits with the matching status.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes"
#Include "Time.ahk"
;@endregion Includes

;@region Functions
AssertEqual(Actual, Expected) {
    if (Actual != Expected)
        throw Error("Expected '" Expected "', got '" Actual "'")
}
;@endregion Functions

;@region Tests
try {
    span := TimeSpan(93784567)
    AssertEqual(span.ToString(), "1d 02:03:04.567")
    AssertEqual(span.ToString("d'd' hh:mm:ss.fff"), "1d 02:03:04.567")
    AssertEqual(span.ToString("'hmsf' hh / mm / ss f ff fff"), "hmsf 02 / 03 / 04 5 56 567")
    AssertEqual(span.ToString("--hh::"), "--02::")
    AssertEqual(span.ToString("'prefix' hh 'suffix'"), "prefix 02 suffix")
    AssertEqual(span.ToString("'literal only'"), "literal only")
    AssertEqual(span.ToString("XYZ"), "XYZ")
    AssertEqual(span.Negate().ToString("hh:mm:ss.fff"), "-02:03:04.567")
    FileAppend("TimeSpan formatting checks passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
;@endregion Tests
