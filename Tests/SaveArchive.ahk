/*
Purpose:
    Checks save backup creation, restore behavior, collision handling, legacy
    folder names, process locks, junctions, and archive configuration.

Usage:
    Run SaveArchive.ahk with AutoHotkey v2. It creates and removes temporary
    backup data and exits with 0 on success or 1 on failure.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes\SaveArchive.ahk"
;@endregion Includes

;@region Functions
Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

AssertThrows(Callback, ExpectedType) {
    try Callback()
    catch as err {
        if !(err is ExpectedType)
            throw err
        return
    }
    throw Error("Expected " ExpectedType.Prototype.__Class)
}
;@endregion Functions

;@region Tests
root := A_Temp "\ahk-save-archive-tests-" DllCall("GetCurrentProcessId") "-" A_TickCount
if FileExist(root)
    throw Error("Test directory already exists: " root)
DirCreate(root)
exitCode := 0
try {
    source := root "\Game"
    backups := root "\Backups\Game\Saves"
    DirCreate(source "\nested")
    FileAppend("first", source "\nested\save.txt", "UTF-8-RAW")

    Assert(System.GetLatestDirectoryBackup(backups, "Game") = "", "Missing backup directory must return no backup")
    AssertThrows(() => System.RestoreLatestDirectoryBackup(source, backups, "Game"), Error)
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "first", "Missing backups must not modify the source")
    AssertThrows(() => System.BackupDirectory(source, source "\Backups", "Game"), ValueError)
    AssertThrows(() => System.BackupDirectory(source, root, "Game"), ValueError)
    AssertThrows(() => System.BackupDirectory(source, backups, "..\Game"), ValueError)
    alias := root "\GameAlias"
    if RunWait('"' A_ComSpec '" /d /c mklink /J "' alias '" "' source '" >nul', , "Hide")
        throw Error("Could not create test junction.")
    AssertThrows(() => System.BackupDirectory(source, alias "\nested\Backups", "Game"), ValueError)
    sourceKey := System._ResolvedDirectoryPath(source)
    System._BeginDirectoryOperation(sourceKey)
    try AssertThrows(() => System.BackupDirectory(alias, backups, "Game"), Error)
    finally System._EndDirectoryOperation(sourceKey)

    first := System.BackupDirectory(source, backups, "Game")
    Assert(FileRead(first "\nested\save.txt", "UTF-8") = "first", "Backup must include nested files")
    FileDelete(source "\nested\save.txt")
    FileAppend("second", source "\nested\save.txt", "UTF-8-RAW")
    second := System.BackupDirectory(source, backups, "Game")
    Assert(first != second, "Backups must never overwrite one another")
    Assert(FileRead(first "\nested\save.txt", "UTF-8") = "first", "Earlier backup must remain unchanged")
    Assert(FileRead(second "\nested\save.txt", "UTF-8") = "second", "Later backup must contain current files")
    Assert(System.GetLatestDirectoryBackup(backups, "Game") = second, "Latest backup must be selected by name")

    fixedClock := DateTime("2024-12-01 10:11:12.123")
    nowProperty := DateTime.GetOwnPropDesc("Now")
    DateTime.DefineProp("Now", {
        Get: (*) => fixedClock
    })
    try {
        collisionBackups := root "\Collisions"
        collision1 := System.BackupDirectory(source, collisionBackups, "Game")
        collision2 := System.BackupDirectory(source, collisionBackups, "Game")
        Assert(collision1 != collision2 && DirExist(collision1) && DirExist(collision2),
            "Backups in the same millisecond must both be retained")
        Assert(System.GetLatestDirectoryBackup(collisionBackups, "Game") = collision2,
            "Same-millisecond backups must sort in creation order")
    } finally {
        DateTime.DefineProp("Now", nowProperty)
    }

    locked := FileOpen(source "\nested\save.txt", "r -r")
    try AssertThrows(() => System.BackupDirectory(source, backups, "Game"), Error)
    finally locked.Close()
    Assert(System.GetLatestDirectoryBackup(backups, "Game") = second, "Failed backups must not become restorable")

    SplitPath(A_AhkPath, &ownProcess)
    AssertThrows(() => System.RestoreLatestDirectoryBackup(source, backups, "Game", ownProcess), Error)
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "second", "Running process must block restore")

    FileDelete(source "\nested\save.txt")
    FileAppend("current", source "\nested\save.txt", "UTF-8-RAW")
    locked := FileOpen(second "\nested\save.txt", "r -r")
    try AssertThrows(() => System.RestoreLatestDirectoryBackup(source, backups, "Game"), Error)
    finally locked.Close()
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "current", "Failed restore copies must not change the target")

    result := System.RestoreLatestDirectoryBackup(source, backups, "Game")
    Assert(result.BackupPath = second, "Restore must select the newest backup")
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "second", "Restore must install backup contents")
    Assert(FileRead(result.PreviousPath "\nested\save.txt", "UTF-8") = "current", "Restore must preserve the previous contents")

    DirMove(source, root "\RemovedGame", "R")
    result := System.RestoreLatestDirectoryBackup(source, backups, "Game")
    Assert(result.PreviousPath = "", "Restore must allow a missing target")
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "second", "Missing target must be restored")

    legacy := root "\Legacy"
    DirCreate(legacy "\Game (II)_2024-10-30_033411")
    DirCreate(legacy "\Game (II)_2024-10-30_033412")
    DirCreate(legacy "\Game (II)_9999-99-99_999999")
    DirCreate(legacy "\Game (II)_2024-10-30_033412.999-incomplete")
    DirCreate(legacy "\Game III_2025-01-01_000000")
    Assert(System.GetLatestDirectoryBackup(legacy, "Game (II)") = legacy "\Game (II)_2024-10-30_033412",
        "Legacy names must be supported and invalid, incomplete, or unrelated folders ignored")
    DirCreate(legacy "\Game (II)_2024-10-30_033412.001")
    Assert(System.GetLatestDirectoryBackup(legacy, "Game (II)") = legacy "\Game (II)_2024-10-30_033412.001",
        "Millisecond backups must sort after legacy backups in the same second")

    archive := SaveArchive("Game", source, ownProcess, "12345", root "\Backups")
    Assert(archive.BackupDirectory = backups, "SaveArchive must configure the standard layout")
    AssertThrows(() => archive.Restore(), Error)
    Assert(FileRead(source "\nested\save.txt", "UTF-8") = "second", "SaveArchive must not restore while the process is running")
    AssertThrows(() => SaveArchive("Game", source, "", "12345", root), ValueError)
    AssertThrows(() => SaveArchive("Game", source, "game.exe", "invalid", root), ValueError)

    FileAppend("Save archive checks passed`n", "*")
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    exitCode := 1
} finally {
    DirDelete(root, true)
}
ExitApp(exitCode)
;@endregion Tests
