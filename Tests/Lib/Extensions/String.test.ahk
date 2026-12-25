; cspell: disable
/*
Purpose:
    Checks string casing, whitespace, prefix, suffix, and formatting extensions.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Extensions\String.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region Tests
class StringExtensionsTest {
    RunChecks() {
        TestAssert.That("Straße".ToUpper() = StrUpper("Straße"), "Uppercase must use AHK casing")
        TestAssert.That("HeLLo".ToLower() = "hello", "Lowercase must use AHK casing")
        TestAssert.That("a  b`t c".Hyphenate() = "a--b`t-c", "Hyphenate must replace spaces only")
        TestAssert.That("a  b`t c".Underscore() = "a__b`t_c", "Underscore must replace spaces only")
        TestAssert.That("  one`r`n    two`n x`r`tthree".Dedent(2) = "one`r`n  two`n x`r`tthree",
            "Dedent must preserve line endings and insufficient indentation")
        TestAssert.That("  x".Dedent(0) = "  x" && " x".Dedent(2) = " x", "Dedent must leave unqualified lines unchanged")
        manySpaces := Format("{:70000}", "")
        TestAssert.That((manySpaces "x").Dedent(70000) = "x", "Dedent must support large indentation counts")
        TestAssert.Throws(() => "x".Dedent(-1), ValueError)
        TestAssert.Throws(() => "x".Dedent(1.5), TypeError)
        TestAssert.That("Hello".StartsWith("he") && !"Hello".StartsWith("he", true), "StartsWith must honor case sensitivity")
        TestAssert.That("Hello".EndsWith("LO") && !"Hello".EndsWith("LO", true), "EndsWith must honor case sensitivity")
        TestAssert.That("".StartsWith("") && "".EndsWith("") && !"a".EndsWith("long"), "Prefix and suffix edge cases must work")
        TestAssert.That("hello".Capitalize() = "Hello" && String.FromBool(true) = "true", "Existing extensions must remain available")
    }
}
;@endregion Tests
