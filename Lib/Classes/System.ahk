;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Validate.ahk"
#Include "Time.ahk"
#Include "%A_LineFile%\..\..\Extensions\"
#Include "Array.ahk"
;@endregion Includes

;@region Class System
class System {
    static _ActiveDirectoryOperations := Map()

    /**
     * Gets the current user's Downloads folder path.
     * @type {String}
     */
    static DownloadsPath => RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders", "{374DE290-123F-4565-9164-39C4925E467B}")

    /**
     * Gets the path to a random file matching the specified filters.
     * @param {String} DirectoryPath The path to the folder containing files.
     * @param {String} [NameFilter="*"] The file name filter used to search the folder.
     * @param {String} [Extension="*"] The extension of files to include.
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
     * @param {String} [NameFilter="*"] The file name filter used to search the folder.
     * @param {String} [Extension="*"] The extension of files to include.
     * @param {Integer} [Count=1] The maximum number of file paths to return. Must be a non-negative integer.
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

    /**
     * Copies a directory into a timestamped backup without overwriting an existing backup.
     * Incomplete copies are kept under a temporary name and are not considered restorable.
     * @param {String} SourceDirectory Directory to back up.
     * @param {String} BackupDirectory Directory in which backups are stored.
     * @param {String} BackupName Single path component used to identify these backups.
     * @returns {String} Path of the completed backup.
     */
    static BackupDirectory(SourceDirectory, BackupDirectory, BackupName) {
        paths := this._BackupPaths(SourceDirectory, BackupDirectory, BackupName)
        this._BeginDirectoryOperation(paths.SourceKey)
        try {
            Validate.RequireExistingPath(paths.Source, "SourceDirectory", "Dir")
            DirCreate(paths.Backups)
            stage := this._UnusedDirectoryPath(paths.Backups "\_BackupPending")
            try DirCopy(paths.Source, stage)
            catch Error as err
                throw Error("Backup failed; any partial copy is at: " stage, -1, err.Message)

            now := DateTime.Now
            name := Format("{}_{:04d}-{:02d}-{:02d}_{:02d}{:02d}{:02d}.{:03d}",
                BackupName, now.Year, now.Month, now.Day, now.Hour, now.Minute, now.Second, now.Millisecond)
            destination := paths.Backups "\" name
            suffix := 0
            while FileExist(destination) {
                suffix += 1
                if (suffix > 999999)
                    throw Error("Unable to allocate a unique backup name. Completed copy is at: " stage)
                destination := paths.Backups "\" name "_" Format("{:06d}", suffix)
            }
            try DirMove(stage, destination, "R")
            catch Error as err
                throw Error("Could not finalize backup; completed copy is at: " stage, -1, err.Message)
            return destination
        } finally {
            this._EndDirectoryOperation(paths.SourceKey)
        }
    }

    /**
     * Finds the newest completed backup by its timestamped name.
     * Supports legacy second-resolution and newer millisecond-resolution backup names.
     * @param {String} BackupDirectory Directory containing backups.
     * @param {String} BackupName Single path component identifying the backups.
     * @returns {String} Full path of the newest backup, or "" when none exists.
     */
    static GetLatestDirectoryBackup(BackupDirectory, BackupName) {
        Validate.RequireValidPath(BackupDirectory, "BackupDirectory")
        this.ValidateBackupName(BackupName)
        if !FileExist(BackupDirectory)
            return ""
        Validate.RequireExistingPath(BackupDirectory, "BackupDirectory", "Dir")
        directory := this._FullDirectoryPath(BackupDirectory)
        prefix := BackupName "_"
        latest := ""
        Loop Files directory "\*", "D" {
            name := A_LoopFileName
            if (StrCompare(SubStr(name, 1, StrLen(prefix)), prefix, false) != 0)
                continue
            suffix := SubStr(name, StrLen(prefix) + 1)
            if !RegExMatch(suffix, "^\d{4}-\d{2}-\d{2}_\d{6}(?:\.\d{3}(?:_\d{6})?)?$")
                continue
            timestamp := StrReplace(SubStr(suffix, 1, 10), "-") SubStr(suffix, 12, 6)
            try DateTime(timestamp)
            catch ValueError
                continue
            if (latest = "" || StrCompare(name, latest, false) > 0)
                latest := name
        }
        return latest = "" ? "" : directory "\" latest
    }

    /**
     * Restores the latest backup after preserving any existing target directory.
     * A backup is copied to a sibling staging directory before the target is moved.
     * If installation fails, the original is restored when possible; retained paths are reported on error.
     * @param {String} TargetDirectory Directory to restore.
     * @param {String} BackupDirectory Directory containing backups.
     * @param {String} BackupName Single path component identifying the backups.
     * @param {String} [ProcessName=""] Executable that must not be running during the restore.
     * @returns {Object} BackupPath and PreviousPath; PreviousPath is "" if no target existed.
     */
    static RestoreLatestDirectoryBackup(TargetDirectory, BackupDirectory, BackupName, ProcessName := "") {
        Validate.RequireString(ProcessName, "ProcessName")
        paths := this._BackupPaths(TargetDirectory, BackupDirectory, BackupName)
        this._BeginDirectoryOperation(paths.SourceKey)
        try {
            backup := this.GetLatestDirectoryBackup(paths.Backups, BackupName)
            if (backup = "")
                throw Error("No matching backup exists in: " paths.Backups)
            this._RequireProcessStopped(ProcessName)
            SplitPath(paths.Source, , &parent)
            Validate.RequireExistingPath(parent, "TargetDirectory parent", "Dir")
            if FileExist(paths.Source)
                Validate.RequireExistingPath(paths.Source, "TargetDirectory", "Dir")

            stage := this._UnusedDirectoryPath(paths.Source "_RestorePending")
            try DirCopy(backup, stage)
            catch Error as err
                throw Error("Restore copy failed; the target was not changed. Any partial copy is at: " stage, -1, err.Message)

            if (ProcessName != "" && ProcessExist(ProcessName))
                throw Error(ProcessName " is running. The target was not changed; the staged copy is at: " stage)

            previous := ""
            if FileExist(paths.Source) {
                previous := this._UnusedDirectoryPath(paths.Source "_Temp")
                try DirMove(paths.Source, previous, "R")
                catch Error as err
                    throw Error("Could not preserve the current directory. The staged copy is at: " stage, -1, err.Message)
            }

            try DirMove(stage, paths.Source, "R")
            catch Error as err {
                if (previous != "") {
                    try DirMove(previous, paths.Source, "R")
                    catch Error as rollbackErr
                        throw Error("Restore and rollback failed. Original: " previous "; staged backup: " stage
                            "; rollback error: " rollbackErr.Message, -1, err.Message)
                    throw Error("Restore failed; the original directory was put back. Staged backup: " stage, -1, err.Message)
                }
                throw Error("Restore failed; the staged backup is at: " stage, -1, err.Message)
            }
            return {
                BackupPath: backup,
                PreviousPath: previous
            }
        } finally {
            this._EndDirectoryOperation(paths.SourceKey)
        }
    }

    /**
     * Requires a valid single path component for naming backup directories.
     * @param {String} Name Backup name to validate.
     */
    static ValidateBackupName(Name) {
        Validate.RequireValidPath(Name, "BackupName")
        if (Name = "." || Name = ".." || InStr(Name, "\") || InStr(Name, "/") || InStr(Name, ":"))
            throw ValueError("BackupName must be a single path component.", -1, Name)
    }

    static _BackupPaths(SourceDirectory, BackupDirectory, BackupName) {
        Validate.RequireValidPath(SourceDirectory, "SourceDirectory")
        Validate.RequireValidPath(BackupDirectory, "BackupDirectory")
        this.ValidateBackupName(BackupName)
        source := this._FullDirectoryPath(SourceDirectory)
        backups := this._FullDirectoryPath(BackupDirectory)
        resolvedSource := this._ResolvedDirectoryPath(source)
        resolvedBackups := this._ResolvedDirectoryPath(backups)
        if (this._DirectoriesOverlap(source, backups)
            || this._DirectoriesOverlap(resolvedSource, resolvedBackups))
            throw ValueError("Source and backup directories must not overlap.")
        return {
            Source: source,
            Backups: backups,
            SourceKey: resolvedSource
        }
    }

    static _DirectoriesOverlap(First, Second) {
        return First = Second || InStr(First "\", Second "\") = 1 || InStr(Second "\", First "\") = 1
    }

    static _FullDirectoryPath(Path) {
        path := StrReplace(Path, "/", "\")
        size := DllCall("Kernel32\GetFullPathNameW", "Str", path, "UInt", 0, "Ptr", 0, "Ptr", 0, "UInt")
        if !size
            throw OSError(A_LastError)
        pathBuffer := Buffer(size * 2)
        length := DllCall("Kernel32\GetFullPathNameW", "Str", path, "UInt", size, "Ptr", pathBuffer, "Ptr", 0, "UInt")
        if (!length || length >= size)
            throw OSError(A_LastError)
        fullPath := RTrim(StrGet(pathBuffer, "UTF-16"), "\")
        if RegExMatch(fullPath, "i)^[a-z]:$")
            throw ValueError("A drive root cannot be used as a backup or target directory.", -1, Path)
        return fullPath
    }

    static _ResolvedDirectoryPath(Path) {
        existing := Path
        remainder := ""
        while !FileExist(existing) {
            SplitPath(existing, &name, &parent)
            if (name = "" || parent = "" || parent = existing)
                throw Error("Unable to resolve directory path: " Path)
            remainder := "\" name remainder
            existing := parent
        }
        Validate.RequireExistingPath(existing, "Directory ancestor", "Dir")
        handle := DllCall("Kernel32\CreateFileW", "Str", existing, "UInt", 0, "UInt", 7,
            "Ptr", 0, "UInt", 3, "UInt", 0x02000000, "Ptr", 0, "Ptr")
        if (handle = -1)
            throw OSError(A_LastError)
        try {
            size := DllCall("Kernel32\GetFinalPathNameByHandleW", "Ptr", handle, "Ptr", 0, "UInt", 0, "UInt", 0, "UInt")
            if !size
                throw OSError(A_LastError)
            pathBuffer := Buffer(size * 2)
            length := DllCall("Kernel32\GetFinalPathNameByHandleW", "Ptr", handle,
                "Ptr", pathBuffer, "UInt", size, "UInt", 0, "UInt")
            if (!length || length >= size)
                throw OSError(A_LastError)
            resolved := StrGet(pathBuffer, "UTF-16")
        } finally {
            DllCall("Kernel32\CloseHandle", "Ptr", handle)
        }
        if (SubStr(resolved, 1, 8) = "\\?\UNC\")
            resolved := "\\" SubStr(resolved, 9)
        else if (SubStr(resolved, 1, 4) = "\\?\")
            resolved := SubStr(resolved, 5)
        return RTrim(resolved, "\") remainder
    }

    static _UnusedDirectoryPath(Prefix) {
        static sequence := 0
        loop {
            sequence += 1
            path := Prefix "_" DllCall("GetCurrentProcessId") "_" A_TickCount "_" sequence
        } until !FileExist(path)
        return path
    }

    static _RequireProcessStopped(ProcessName) {
        if (ProcessName != "" && ProcessExist(ProcessName))
            throw Error(ProcessName " is running; close it before restoring.")
    }

    static _BeginDirectoryOperation(Path) {
        previousCritical := A_IsCritical
        Critical(true)
        try {
            key := StrLower(Path)
            if this._ActiveDirectoryOperations.Has(key)
                throw Error("A backup or restore is already running for: " Path)
            this._ActiveDirectoryOperations[key] := true
        } finally {
            Critical(previousCritical)
        }
    }

    static _EndDirectoryOperation(Path) {
        this._ActiveDirectoryOperations.Delete(StrLower(Path))
    }
}
;@endregion Class System
