;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Validate.ahk"
;@endregion Includes

;@region Class System
class System {
    static DownloadsPath => RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders", "{374DE290-123F-4565-9164-39C4925E467B}")

    /**
     * Gets the path to a random file from a specified directory
     * @param {String} DirectoryPath The path to the folder containing files
     * @param {String} [NameFilter] The file name filter use to search for files in the folder. Default is "*" (all).
     * @param {String} [Extension] The extension of files to include in the search. Default is "*" (all).
     * @returns {String} The path to the selected file
     * @Example GetRandomFile("C:\Users\ahk\Desktop")
     * @Example GetRandomFile(A_Desktop, "temp")
     * @Example GetRandomFile(A_Desktop, "temp_*", "txt")
    */
    static GetRandomFile(DirectoryPath, NameFilter := "*", Extension := "*") {
        Validate.RequireExistingPath(DirectoryPath, "DirectoryPath")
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
     * Gets an array of random files from a folder.
     * @param {String} DirectoryPath The path to the folder containing files
     * @param {String} [NameFilter] The file name filter use to search for files in the folder. Default is "*" (all).
     * @param {String} [Extension] The extension of files to include in the search. Default is "*" (all).
     * @param {Integer} [Count] The max number of files to return. If no files match the provided criteria then an empty array is returned. Default is 1.
     * @returns {Array} An array of files.
     * @Example GetRandomFiles("C:\Users\ahk\Desktop")
     * @Example GetRandomFiles(A_Desktop, "temp")
     * @Example GetRandomFiles(A_Desktop, "temp_*", "txt")
     * @Example GetRandomFiles(A_Desktop, "temp_*", "txt", 5)
    */
    static GetRandomFiles(DirectoryPath, NameFilter := "*", Extension := "*", Count := 1) {
        Validate.RequireExistingPath(DirectoryPath, "DirectoryPath")
        Validate.RequireString(NameFilter, "NameFilter")
        Validate.RequireString(Extension, "Extension")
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
