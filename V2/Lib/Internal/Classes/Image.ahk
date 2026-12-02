;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Mouse.ahk"
#Include "Keyboard.ahk"
#Include "Validate.ahk"
;@endregion Includes

;@region Class Image
/**
 * A class for searching for images on the screen.
 * This class is static and should not be instantiated. All methods and properties are static and can be accessed directly from the class.
 */
class image {
    /**
     * Clicks on an image on the screen.
     * @param {Number} X1 The x coordinate of the top left corner area to search for the image.
     * @param {Number} Y1 The y coordinate of the top left corner area to search for the image.
     * @param {Number} X2 The x coordinate of the bottom right corner area to search for the image.
     * @param {Number} Y2 The y coordinate of the bottom right corner area to search for the image.
     * @param {String} ImagePath The path to the image to search for.
     * @param {Number} [Delay] The delay in milliseconds to wait after clicking the image.
     * @param {Number} [MaxTryCount] The number of times to attempt to find the image before giving up. Default = 1
     * @param {Boolean} [MustFind] Whether to throw an error if the image is not found.
     * @return {Object} An object containing a boolean success property and the x and y coordinates of the image if found.
     * @example Image.Click(0, 0, 1920, 1080, "C:\Temp\image.png", 100, 1, false)
     */
    static Click(X1, Y1, X2, Y2, ImagePath, Delay := 100, MaxTryCount := 1, MustFind := false) {
        Validate.RequireInteger(X1, "X1")
        Validate.RequireInteger(Y1, "Y1")
        Validate.RequireInteger(X2, "X2")
        Validate.RequireInteger(Y2, "Y2")
        Validate.RequireExistingPath(ImagePath, "ImagePath")
        Validate.RequireInteger(Delay, "Delay")
        Validate.RequireInteger(MaxTryCount, "MaxTryCount")
        Validate.RequireBoolean(MustFind, "MustFind")

        results := this.Find(X1, Y1, X2, Y2, ImagePath, MaxTryCount, MustFind)
        if (results.success) {
            ; GlobalLogger.WriteDebug("Clicking image at X: " . results.x . " Y: " . results.y)
            Mouse.ClickWait(results.x, results.y, 1, Delay)
        }

        return results
    }

    /**
     * Finds an image on the screen.
     * @param {Number} X1 The x coordinate of the top left corner area to search for the image.
     * @param {Number} Y1 The y coordinate of the top left corner area to search for the image.
     * @param {Number} X2 The x coordinate of the bottom right corner area to search for the image.
     * @param {Number} Y2 The y coordinate of the bottom right corner area to search for the image.
     * @param {String} ImagePath The path to the image to search for.
     * @param {Number} [MaxTryCount] The maximum number of times to attempt to find the image before giving up. Default = 1
     * @param {Boolean} [MustFind] Whether to throw an error if the image is not found.
     * @return {Object} An object containing a boolean success property and the x and y coordinates of the image if found.
     * @example Image.Find(0, 0, 1920, 1080, "C:\Temp\image.png", 1, false)
     */
    static Find(X1, Y1, X2, Y2, ImagePath, MaxTryCount := 1, MustFind := false) {
        Validate.RequireInteger(X1, "X1")
        Validate.RequireInteger(Y1, "Y1")
        Validate.RequireInteger(X2, "X2")
        Validate.RequireInteger(Y2, "Y2")
        Validate.RequireExistingPath(ImagePath, "ImagePath")
        Validate.RequireInteger(MaxTryCount, "MaxTryCount")
        Validate.RequireBoolean(MustFind, "MustFind")

        ; GlobalLogger.WriteDebug("Searching for image by path: " . ImagePath)
        ; GlobalLogger.WriteDebug("Searching area X1: " . X1 . " Y1: " . Y1 . " X2: " . X2 . " Y2: " . Y2)

        outX := unset
        outY := unset
        success := false

        attemptCount := 1
        errorRetryCount := 0
        while ((attemptCount <= MaxTryCount) and !success) {
            ; GlobalLogger.WriteDebug("Attempt: " . attemptCount)

            try {
                if (ImageSearch(&outX, &outY, X1, Y1, X2, Y2, "*50 " . ImagePath)) {
                    ; GlobalLogger.WriteDebug("Image found at X: " . outX . " Y: " . outY)
                    success := true
                } else {
                    attemptCount += 1
                    ; GlobalLogger.WriteDebug("Image not found")
                }
            } catch OSError as e {
                if (errorRetryCount < 3) {
                    errorRetryCount += 1
                    ; GlobalLogger.WriteDebug("Retrying image search after error. Retry count: " . errorRetryCount)
                    Sleep(1000 * errorRetryCount) ; Wait before retrying in case of transient error
                } else {
                    ; GlobalLogger.WriteError("Max retry attempts reached for image search. Aborting search for: " . ImagePath)
                    ; GlobalLogger.WriteError("Final error: " . e.Message, e)
                    throw e
                }
            }

            Sleep(250 * attemptCount) ; Wait before next attempt, increasing with each try to allow for any transient issues to resolve
        }

        if (!success && MustFind) {
            ; GlobalLogger.WriteError("Image not found after [" . attemptCount . "] attempts. " . ImagePath)
            throw Error("Image not found after [" . attemptCount . "] attempts. " . ImagePath)
        }

        return {success: success, x: outX, y: outY}
    }
}
;@endregion Class Image
