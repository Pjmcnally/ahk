; cspell: disable
/*
Purpose:
    Verifies TimeSpan conversion and custom-formatting behavior, including days,
    components, literals, negatives, and fractional seconds.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes"
#Include "Time.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region Tests
class TimeSpanFormattingTest {
    RunChecks() {
        span := TimeSpan(93784567)
        TestAssert.Equal(span.ToString(), "1d 02:03:04.567")
        TestAssert.Equal(span.ToString("d'd' hh:mm:ss.fff"), "1d 02:03:04.567")
        TestAssert.Equal(span.ToString("'hmsf' hh / mm / ss f ff fff"), "hmsf 02 / 03 / 04 5 56 567")
        TestAssert.Equal(span.ToString("--hh::"), "--02::")
        TestAssert.Equal(span.ToString("'prefix' hh 'suffix'"), "prefix 02 suffix")
        TestAssert.Equal(span.ToString("'literal only'"), "literal only")
        TestAssert.Equal(span.ToString("XYZ"), "XYZ")
        TestAssert.Equal(span.Negate().ToString("hh:mm:ss.fff"), "-02:03:04.567")
    }
}
;@endregion Tests
