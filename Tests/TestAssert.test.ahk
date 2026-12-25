/*
Purpose:
    Checks assertion failures and exception-type handling in the shared test helpers.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region TestHelpers
RaiseValueError() {
    throw ValueError("original error")
}
;@endregion TestHelpers

;@region Tests
class TestAssertTest {
    _Capture(Callback) {
        try Callback()
        catch as err
            return err
        throw Error("Expected the assertion to throw.")
    }

    ChecksConditions() {
        TestAssert.That(true, "unexpected failure")
        err := this._Capture(() => TestAssert.That(false, "condition failed"))
        if !(err is Error) || err.Message != "condition failed"
            throw Error("Condition assertion did not preserve the failure message.")
    }

    ChecksEquality() {
        TestAssert.Equal("same", "same")
        err := this._Capture(() => TestAssert.Equal("actual", "expected"))
        if !(err is Error) || err.Message != "Expected 'expected', got 'actual'"
            throw Error("Equality assertion did not report both values.")
    }

    ChecksExceptionTypes() {
        TestAssert.Throws(RaiseValueError, ValueError)
        err := this._Capture(() => TestAssert.Throws(() => 1, ValueError))
        if !(err is Error) || err.Message != "Expected ValueError"
            throw Error("Missing exception was not reported.")
        err := this._Capture(() => TestAssert.Throws(RaiseValueError, TypeError))
        if !(err is ValueError) || err.Message != "original error"
            throw Error("Unexpected exception was not propagated.")
    }
}
;@endregion Tests
