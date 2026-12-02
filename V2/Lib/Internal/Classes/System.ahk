;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Validate.ahk"
#Include "%A_LineFile%\..\..\Extensions\"
#Include "Array.ahk"
;@endregion Includes

;@region Class System
class System {
    /**
     * Gets the current user's Downloads folder path.
     * @type {String}
     */
    static DownloadsPath => RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders", "{374DE290-123F-4565-9164-39C4925E467B}")

    /**
     * Gets the path to a random file matching the specified filters.
     * @param {String} DirectoryPath The path to the folder containing files.
     * @param {String} [NameFilter] The file name filter used to search the folder. Default is "*" (all names).
     * @param {String} [Extension] The extension of files to include. Default is "*" (all extensions).
     * @returns {String} The selected file path, or an empty string if no files match.
     * @example
     * System.GetRandomFile(A_Desktop) ; -> "C:\Users\ahk\Desktop\notes.txt"
     * System.GetRandomFile(A_Desktop, "temp_*", "txt") ; -> "C:\Users\ahk\Desktop\temp_1.txt"
    */
    static GetRandomFile(DirectoryPath, NameFilter := "*", Extension := "*") {
        Validate.RequireExistingPath(DirectoryPath, "DirectoryPath", "Dir")
        Validate.RequireString(NameFilter, "NameFilter")
        Validate.RequireString(Extension, "Extension")
        fileList := []
        Loop Files, DirectoryPath "\" . NameFilter . "." . Extension
        {
            fileList.Push(A_LoopFilePath)
        }

        return fileList.GetRandomItem()
    }

    /**
     * Gets up to a specified number of randomly selected file paths from a folder.
     * @param {String} DirectoryPath The path to the folder containing files.
     * @param {String} [NameFilter] The file name filter used to search the folder. Default is "*" (all names).
     * @param {String} [Extension] The extension of files to include. Default is "*" (all extensions).
     * @param {Integer} [Count] The maximum number of file paths to return. Must be a non-negative integer. Default is 1.
     * @returns {Array} An array of matching file paths, or an empty array if none match.
     * @example
     * System.GetRandomFiles(A_Desktop) ; -> ["C:\Users\ahk\Desktop\notes.txt"]
     * System.GetRandomFiles(A_Desktop, "temp_*", "txt", 5) ; -> ["C:\Users\ahk\Desktop\temp_1.txt", ...] (up to 5 paths)
    */
    static GetRandomFiles(DirectoryPath, NameFilter := "*", Extension := "*", Count := 1) {
        Validate.RequireExistingPath(DirectoryPath, "DirectoryPath", "Dir")
        Validate.RequireString(NameFilter, "NameFilter")
        Validate.RequireString(Extension, "Extension")
        Validate.RequireInteger(Count, "Count")
        Validate.RequireNumberNonNegative(Count, "Count")

        fileList := []
        Loop Files, DirectoryPath "\" . NameFilter . "." . Extension
        {
            fileList.Push(A_LoopFilePath)
        }

        resultArray := fileList.GetRandomSample(Count)

        return resultArray
    }
}
;@endregion Class System
