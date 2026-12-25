;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes\ExtensionBase.ahk"
#Include "%A_LineFile%\..\..\Classes\Validate.ahk"
;@endregion Includes

;@region Class _ArrayExtensions
; Array.ahk - Extension methods for Array objects
class _ArrayExtensions extends ExtensionBase {
    static Target := Array

    ;@region Static Methods
    class StaticMethods {
        /**
         * Generates an array of integers from Start to Stop (inclusive).
         * @param {Integer} Start The starting integer.
         * @param {Integer} Stop The ending integer.
         * @param {Integer} [Step=0] The increment/decrement amount. Zero defaults to 1 when Start <= Stop, otherwise -1.
         * @returns {Array} An array of integers.
         * @example
         * Array.Range(1, 5)       ; -> [1, 2, 3, 4, 5]
         * Array.Range(5, 1)       ; -> [5, 4, 3, 2, 1]
         * Array.Range(2, 10, 2)   ; -> [2, 4, 6, 8, 10]
         */
        static Range(Start, Stop, Step := 0) {
            Validate.RequireInteger(Start, "Start")
            Validate.RequireInteger(Stop, "Stop")
            Validate.RequireInteger(Step, "Step")

            if (Step = 0)
                Step := (Start <= Stop) ? 1 : -1

            if ((Start < Stop && Step < 0) || (Start > Stop && Step > 0))
                throw ValueError("Step direction does not move from Start toward Stop.", -1)

            result := []
            current := Start
            while (Step > 0 ? current <= Stop : current >= Stop) {
                result.Push(current)
                current += Step
            }
            return result
        }

        /**
         * Creates a new array of a given length populated with a default value.
         * @param {Integer} Count The number of elements in the array.
         * @param {Any} [Value=""] The default value for each element.
         * @returns {Array} A new array filled with the specified value.
         * @example
         * Array.Fill(3)        ; -> ["", "", ""]
         * Array.Fill(3, 0)     ; -> [0, 0, 0]
         */
        static Fill(Count, Value := "") {
            Validate.RequireInteger(Count, "Count")
            Validate.RequireNumberPositive(Count, "Count")

            result := []
            result.Capacity := Count
            loop Count {
                result.Push(Value)
            }
            return result
        }

        /**
         * Merges multiple arrays into a new array.
         * @param {Array} Arrays* The arrays to merge.
         * @returns {Array} A new array containing all elements from the input arrays.
         * @example
         * Array.Concat([1, 2], [3, 4])   ; -> [1, 2, 3, 4]
         * Array.Concat([1], [2], [3])    ; -> [1, 2, 3]
         */
        static Concat(Arrays*) {
            result := []
            for arr in Arrays {
                if !(arr is Array)
                    throw TypeError("All arguments must be Arrays.", -1)
                result.Push(arr*)
            }
            return result
        }

    }
    ;@endregion Static Methods

    ;@region Instance Methods
    /**
     * Joins the elements of an array into a string, separated by a specified delimiter.
     * @param {String} [Delimiter=","] The string to use as a separator.
     * @returns {String} The joined string.
     * @example
     * values := [1, 2, 3]
     * values.Join("-") ; -> "1-2-3"
     * values.Join()    ; -> "1,2,3"
     */
    static Join(Delimiter := ",") {
        Validate.RequireString(Delimiter, "Delimiter")
        str := ""
        for index, value in this {
            str .= (index = 1 ? "" : Delimiter) . value
        }
        return str
    }

    /**
     * Checks if a value exists in an array.
     * @param {Any} Value The value to search for.
     * @returns {Boolean} True if the value exists in the array, false otherwise.
     * @example
     * values := [1, 2, 3]
     * values.Includes(2) ; -> true
     * values.Includes(4) ; -> false
     */
    static Includes(Value) {
        for index, element in this {
            if (element = Value) {
                return true
            }
        }
        return false
    }

    /**
     * Returns a random item from the array.
     * @returns {Any} A random item from the array, or an empty string if the array is empty.
     * @example
     * values := [1, 2, 3]
     * values.GetRandomItem() ; -> 1 (or 2, or 3)
     */
    static GetRandomItem() {
        if (this.Length = 0) {
            return ""
        }

        randomIndex := Random(1, this.Length)
        return this[randomIndex]
    }

    /**
     * Returns an array containing a randomly selected subset of the original array.
     * Order of the returned elements most likely will not match the original order.
     * @param {Integer} Count The non-negative integer number of items to select. If `Count` is greater than the length of the array, all items in the array will be returned.
     * @returns {Array} An array containing a randomly selected subset of the original array.
     * @example
     * values := [1, 2, 3]
     * values.GetRandomSample(2) ; -> [1, 3] (or any other 2-element subset)
     * values.GetRandomSample(5) ; -> all 3 elements in a random order
     */
    static GetRandomSample(Count) {
        Validate.RequireInteger(Count, "Count")
        Validate.RequireNumberNonNegative(Count, "Count")
        tempArray := this.clone()
        tempArray.Shuffle()

        if (tempArray.Length <= Count) {
            resultArray := tempArray
        } else {
            resultArray := []
            while (Count > 0 and tempArray.Length > 0) {
                resultArray.Push(tempArray.Pop())
                Count -= 1
            }
        }

        return resultArray
    }

    /**
     * Shuffles an array in place using the Fisher-Yates algorithm.
     * Does not return a value.
     * @example
     * values := [1, 2, 3]
     * values.Shuffle() ; values is now [2, 1, 3] (or any other permutation)
     */
    static Shuffle() {
        i := this.Length
        while (i > 1) {
            randomIndex := Random(1, i)
            this.Swap(i, randomIndex)
            i -= 1
        }
    }

    /**
     * Swaps the specified elements of an array in place.
     * @param {Integer} i The one-based index of the first element to swap.
     * @param {Integer} j The one-based index of the second element to swap.
     * Does not return a value.
     * @example
     * values := [4, 5, 6]
     * values.Swap(1, 3) ; values is now [6, 5, 4]
     */
    static Swap(i, j) {
        Validate.RequireInteger(i, "i")
        Validate.RequireInteger(j, "j")
        temp := this[i]
        this[i] := this[j]
        this[j] := temp
    }

    /**
     * Sorts an array of objects or maps using the Insertion Sort algorithm.
     * @param {String} Prop The property name (for objects) or key name (for Maps).
     * @param {Boolean} [Ascending=true] True for ascending order, false for descending.
     * Sorts the array in place and does not return a value.
     * @example
     * people := [{Name: "Bob"}, {Name: "Alice"}]
     * people.SortObjects("Name") ; people is now [{Name: "Alice"}, {Name: "Bob"}]
     */
    static SortObjects(Prop, Ascending := true) {
        Validate.RequireString(Prop, "Prop")
        Validate.RequireBoolean(Ascending, "Ascending")

        if (this.Length <= 1)
            return

        loop this.Length - 1 {
            i := A_Index + 1
            currentElement := this[i]

            currentVal := HasMethod(currentElement, "Has") && currentElement.Has(Prop) ? currentElement[Prop] : (HasProp(currentElement, Prop) ? currentElement.%Prop% : "")

            j := i - 1
            while (j >= 1) {
                compareVal := HasMethod(this[j], "Has") && this[j].Has(Prop) ? this[j][Prop] : (HasProp(this[j], Prop) ? this[j].%Prop% : "")

                shouldShift := Ascending ? (compareVal > currentVal) : (compareVal < currentVal)

                if !shouldShift
                    break

                this[j + 1] := this[j]
                j -= 1
            }
            this[j + 1] := currentElement
        }
    }
    ;@endregion Instance Methods
}
;@endregion Class _ArrayExtensions
