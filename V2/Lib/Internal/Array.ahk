; Directives
#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\"
#Include "Validate.ahk"

; Array.ahk - Extension methods for Array objects

/**
 * Joins the elements of an array into a string, separated by a specified delimiter.
 * @param {String} Delimiter The string to use as a separator.
 * @returns {String} The joined string.
 */
Array_Join(this, Delimiter := ",") {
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
 */
Array_Includes(this, Value) {
    for index, element in this {
        if (element = Value) {
            return true
        }
    }
    return false
}

/**
 * Returns a random item from the array.
 * @returns {Any} A random item from the array.
 */
Array_GetRandomItem(this) {
    if (this.Length() = 0) {
        return ""
    }

    randomIndex := Random(1, this.Length())
    return this[randomIndex]
}

/**
 * Returns an array containing a randomly selected subset of the original array.
 * Order of the returned elements most likely will not match the original order.
 * @param {Integer} Count The number of items to select. If `Count` is greater than the length of the array, all items in the array will be returned.
 * @returns {Array} An array containing a randomly selected subset of the original array.
 */
Array_GetRandomSample(this, Count) {
    Validate.RequireInteger(Count, "Count")
    tempArray := this.clone() ; Create a temporary array so we don't modify the original
    tempArray.Shuffle() ; Randomize the order of the elements in the temporary array

    ; If we are going to return the entire array we can save some steps and just return it. No need to loop.
    if (tempArray.Length() >= Count) {
        resultArray := tempArray
    } else { ; Otherwise we need to loop through the array until we have enough items.
        resultArray := []
        while (Count > 0 and tempArray.Length() > 0) {
            resultArray.Push(tempArray.Pop())
            Count -= 1
        }
    }

    return resultArray
}

/**
 * Shuffles an array in place using the Fischer-Yates algorithm
 * @returns {String} Always returns an empty string
 */
Array_Shuffle(this) {
    ; Loop backwards from the last element down to the second element
    i := this.Length
    while (i > 1) {
        ; Generate a random index between 1 and the current index (inclusive)
        randomIndex := Random(1, i)

        ; Swap elements
        this.Swap(i, randomIndex)

        ; Move the boundary dividing the randomized and un-randomized elements
        i -= 1
    }
}

/**
 * Swaps the specified elements of an array in place.
 * @param {Integer} i The index of the first element to swap
 * @param {Integer} j The index of the second element to swap
 */
Array_Swap(this, i, j) {
    Validate.RequireInteger(i, "i")
    Validate.RequireInteger(j, "j")
    temp := this[i]
    this[i] := this[j]
    this[j] := temp
}

/**
 * Sorts an array of objects or maps using the Insertion Sort algorithm.
 * @param {Array} this The array to sort (modified in place).
 * @param {String} Prop The property name (for objects) or key name (for Maps).
 * @param {Boolean} Ascending True for A-Z/0-9, False for Z-A/9-0.
 */
; TO DO: Generalize this so it can sort objects as well as simple ints and strings.
Array_SortObjects(this, Prop, Ascending := true) {
    Validate.RequireString(Prop, "Prop")
    Validate.RequireBoolean(Ascending, "Ascending")
    if (this.Length <= 1)
        return

    loop this.Length - 1 {
        i := A_Index + 1
        currentElement := this[i]

        ; Extract the comparison value for the current element
        currentVal := HasMethod(currentElement, "Has") && currentElement.Has(Prop) ? currentElement[Prop] : (HasProp(currentElement, Prop) ? currentElement.%Prop% : "")

        j := i - 1
        while (j >= 1) {
            ; Extract the comparison value for the element being shifted
            compareVal := HasMethod(this[j], "Has") && this[j].Has(Prop) ? this[j][Prop] : (HasProp(this[j], Prop) ? this[j].%Prop% : "")

            ; Determine if we should shift based on direction
            shouldShift := Ascending ? (compareVal > currentVal) : (compareVal < currentVal)

            if !shouldShift
                break

            this[j + 1] := this[j]
            j--
        }
        this[j + 1] := currentElement
    }
}

; Inject the methods into the Array prototype so they can be called on any array instance
Array.Prototype.DefineProp("Join", {Call: Array_Join})
Array.Prototype.DefineProp("Includes", {Call: Array_Includes})
Array.Prototype.DefineProp("GetRandomItem", {Call: Array_GetRandomItem})
Array.Prototype.DefineProp("GetRandomSample", {Call: Array_GetRandomSample})
Array.Prototype.DefineProp("Shuffle", {Call: Array_Shuffle})
Array.Prototype.DefineProp("Swap", {Call: Array_Swap})
Array.Prototype.DefineProp("SortObjects", {Call: Array_SortObjects})
