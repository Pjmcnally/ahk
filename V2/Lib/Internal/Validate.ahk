#Requires AutoHotkey v2.0

class Validate {
    /**
     * Requires a value to be an instance of the expected type.
     * @param {Any} Value The value to validate.
     * @param {Class} ExpectedType The expected class.
     * @param {String} Name The name of the value.
     * @param {String} TypeName The expected type name for the error message.
     */
    static RequireType(Value, ExpectedType, Name, TypeName := ExpectedType.Prototype.__Class) {
        if !(Value is ExpectedType) {
            article := RegExMatch(TypeName, "i)^[aeiou]") ? "an" : "a"
            throw TypeError("Expected " article " " TypeName " for '" Name "'", -1, Value)
        }
    }

    /**
     * Requires a strict AHK boolean (0/false or 1/true).
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireBoolean(Value, Name) {
        ; In AHK v2, booleans are represented as 0 or 1. There is no true Boolean type.
        if !(Value is Integer) || !(Value = 0 || Value = 1)
            throw TypeError("Expected a Boolean value for '" Name "'", -1, Value)
    }

    /**
     * Requires a callable object.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireCallable(Value, Name) {
        if !HasMethod(Value, "Call")
            throw TypeError("Expected a callable object for '" Name "'", -1, Value)
    }

    /**
     * Requires a non-negative number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNonNegativeNumber(Value, Name) {
        this.RequireType(Value, Number, Name)
        if (Value < 0)
            throw ValueError(Name " must be >= 0.", -1, Value)
    }

    /**
     * Requires a non-zero number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNonZero(Value, Name) {
        this.RequireType(Value, Number, Name)
        if (Value = 0)
            throw ValueError(Name " must be non-zero.", -1, Value)
    }
    /**
     * Requires a numeric value. Handles both numbers and numeric strings.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumeric(Value, Name) {
        if !IsNumber(Value)
            throw TypeError("Expected a numeric value for '" Name "'", -1, Value)
    }
}
