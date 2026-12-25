/*
Purpose:
    Provides shared assertions for tests.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Class TestAssert
class TestAssert {
    static That(Condition, Message) {
        if !Condition
            throw Error(Message)
    }

    static Equal(Actual, Expected) {
        if (Actual != Expected)
            throw Error("Expected '" Expected "', got '" Actual "'")
    }

    static Throws(Callback, ExpectedType) {
        try Callback()
        catch as err {
            if !(err is ExpectedType)
                throw err
            return
        }
        throw Error("Expected " ExpectedType.Prototype.__Class)
    }
}
;@endregion Class TestAssert
