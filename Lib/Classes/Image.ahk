;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Time.ahk"
#Include "%A_LineFile%\..\Mouse.ahk"
#Include "%A_LineFile%\..\Keyboard.ahk"
#Include "%A_LineFile%\..\Validate.ahk"
;@endregion Includes

;@region Class Image
/**
 * A class for searching for images on the screen.
 * This class is static and should not be instantiated. All methods and properties are static and can be accessed directly from the class.
 */
class Image {
    /**
     * Clicks on an image on the screen.
     * Coordinates use the current Pixel coordinate mode. The Mouse coordinate mode is temporarily matched to it for the click.
     * @param {Integer} X1 The x coordinate of the top left corner area to search for the image.
     * @param {Integer} Y1 The y coordinate of the top left corner area to search for the image.
     * @param {Integer} X2 The x coordinate of the bottom right corner area to search for the image.
     * @param {Integer} Y2 The y coordinate of the bottom right corner area to search for the image.
     * @param {String} ImagePath The path to the image to search for.
     * @param {Integer} [Delay=100] The delay in milliseconds after clicking the image. Must be at least 25ms.
     * @param {Integer} [MaxTryCount=1] The number of times to attempt to find the image before giving up. Must be greater than 0.
     * @param {Boolean} [MustFind=false] Whether to throw an error if the image is not found.
     * @returns {Object} An object with a `success` Boolean and, when found, the image's `x` and `y` coordinates. Coordinates are empty strings when no image is found.
     * @example Image.Click(0, 0, 1920, 1080, "C:\Temp\image.png") ; -> {success: true, x: 100, y: 200}
     */
    static Click(X1, Y1, X2, Y2, ImagePath, Delay := 100, MaxTryCount := 1, MustFind := false) {
        Validate.RequireInteger(X1, "X1")
        Validate.RequireInteger(Y1, "Y1")
        Validate.RequireInteger(X2, "X2")
        Validate.RequireInteger(Y2, "Y2")
        Validate.RequireExistingPath(ImagePath, "ImagePath")
        Validate.RequireInteger(Delay, "Delay")
        Validate.RequireNumberGreaterOrEqual(Delay, 25, "Delay")
        Validate.RequireInteger(MaxTryCount, "MaxTryCount")
        Validate.RequireNumberPositive(MaxTryCount, "MaxTryCount")
        Validate.RequireBoolean(MustFind, "MustFind")

        results := this.Find(X1, Y1, X2, Y2, ImagePath, MaxTryCount, MustFind)
        if (results.success) {
            ; GlobalLogger.WriteDebug("Clicking image at X: " . results.x . " Y: " . results.y)
            previousMouseMode := CoordMode("Mouse", A_CoordModePixel)
            try Mouse.ClickWait(results.x, results.y, 1, TimeSpan.FromMilliseconds(Delay))
            finally CoordMode("Mouse", previousMouseMode)
        }

        return results
    }

    /**
     * Finds an image on the screen.
     * Coordinates use the current Pixel coordinate mode.
     * @param {Integer} X1 The x coordinate of the top left corner area to search for the image.
     * @param {Integer} Y1 The y coordinate of the top left corner area to search for the image.
     * @param {Integer} X2 The x coordinate of the bottom right corner area to search for the image.
     * @param {Integer} Y2 The y coordinate of the bottom right corner area to search for the image.
     * @param {String} ImagePath The path to the image to search for.
     * @param {Integer} [MaxTryCount=1] The maximum number of times to attempt to find the image before giving up. Must be greater than 0.
     * @param {Boolean} [MustFind=false] Whether to throw an error if the image is not found.
     * @returns {Object} An object with a `success` Boolean and, when found, the image's `x` and `y` coordinates. Coordinates are empty strings when no image is found.
     * @example Image.Find(0, 0, 1920, 1080, "C:\Temp\image.png") ; -> {success: true, x: 100, y: 200}
     */
    static Find(X1, Y1, X2, Y2, ImagePath, MaxTryCount := 1, MustFind := false) {
        Validate.RequireInteger(X1, "X1")
        Validate.RequireInteger(Y1, "Y1")
        Validate.RequireInteger(X2, "X2")
        Validate.RequireInteger(Y2, "Y2")
        Validate.RequireExistingPath(ImagePath, "ImagePath")
        Validate.RequireInteger(MaxTryCount, "MaxTryCount")
        Validate.RequireNumberPositive(MaxTryCount, "MaxTryCount")
        Validate.RequireBoolean(MustFind, "MustFind")

        ; GlobalLogger.WriteDebug("Searching for image by path: " . ImagePath)
        ; GlobalLogger.WriteDebug("Searching area X1: " . X1 . " Y1: " . Y1 . " X2: " . X2 . " Y2: " . Y2)

        outX := ""
        outY := ""
        success := false

        attemptCount := 0
        errorRetryCount := 0
        while (attemptCount < MaxTryCount and !success) {
            ; GlobalLogger.WriteDebug("Attempt: " . (attemptCount + 1))

            try {
                if (ImageSearch(&outX, &outY, X1, Y1, X2, Y2, "*50 " . ImagePath)) {
                    ; GlobalLogger.WriteDebug("Image found at X: " . outX . " Y: " . outY)
                    success := true
                }
                attemptCount += 1
            } catch OSError as e {
                if (errorRetryCount < 3) {
                    errorRetryCount += 1
                    ; GlobalLogger.WriteDebug("Retrying image search after error. Retry count: " . errorRetryCount)
                    Sleep(1000 * errorRetryCount) ; Wait before retrying in case of transient error
                    continue
                } else {
                    ; GlobalLogger.WriteError("Max retry attempts reached for image search. Aborting search for: " . ImagePath)
                    ; GlobalLogger.WriteError("Final error: " . e.Message, e)
                    throw e
                }
            }

            if (!success && attemptCount < MaxTryCount)
                Sleep(250 * (attemptCount + 1))
        }

        if (!success && MustFind) {
            ; GlobalLogger.WriteError("Image not found after [" . attemptCount . "] attempts. " . ImagePath)
            throw Error("Image not found after [" . attemptCount . "] attempts. " . ImagePath)
        }

        return {
            success: success,
            x: outX,
            y: outY
        }
    }
}
;@endregion Class Image
