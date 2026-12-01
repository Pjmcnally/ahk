#Requires AutoHotkey v2.0

class Validate {
    /**
     * Validates that a value is a strict AHK boolean (0/false or 1/true).
     */
    static IsBoolean(Val) {
        if !(Val is Integer) || !(Val = 0 || Val = 1)
            throw TypeError("Expected a Boolean value", -1, Val)
    }
}
