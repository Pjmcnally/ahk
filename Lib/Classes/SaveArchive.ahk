;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\System.ahk"
#Include "%A_LineFile%\..\Logger.ahk"
;@endregion Includes

;@region Class SaveArchive
/**
 * Manages timestamped save backups for a game and relaunches it after a restore.
 * The game process must be closed before its saves can be restored.
 */
class SaveArchive {
    /**
     * Configures a game's save and backup locations.
     * @param {String} GameName Backup name and directory component.
     * @param {String} SaveDirectory Directory containing the game's saves.
     * @param {String} ProcessName Executable that must be closed before restoring.
     * @param {String} SteamAppId Steam application ID used to relaunch the game.
     * @param {String} [BackupRoot] Root directory for game backups.
     */
    __New(GameName, SaveDirectory, ProcessName, SteamAppId, BackupRoot := A_MyDocuments "\Saved Games\Backups") {
        Validate.RequireString(GameName, "GameName")
        Validate.RequireValidPath(SaveDirectory, "SaveDirectory")
        Validate.RequireString(ProcessName, "ProcessName")
        Validate.RequireString(SteamAppId, "SteamAppId")
        Validate.RequireValidPath(BackupRoot, "BackupRoot")
        if (ProcessName = "" || !RegExMatch(SteamAppId, "^\d+$"))
            throw ValueError("A process name and numeric Steam application ID are required.")
        System.ValidateBackupName(GameName)

        this.GameName := GameName
        this.SaveDirectory := SaveDirectory
        this.ProcessName := ProcessName
        this.SteamAppId := SteamAppId
        this.BackupDirectory := RTrim(BackupRoot, "\/") "\" GameName "\Saves"
    }

    /**
     * Copies the current save to a new timestamped backup.
     * When the game is running, consistency depends on whether it is writing during the copy.
     * @returns {String} Path of the completed backup.
     */
    Backup() {
        Logger.WriteInfo("Backing up " this.GameName " saves from: " this.SaveDirectory)
        path := System.BackupDirectory(this.SaveDirectory, this.BackupDirectory, this.GameName)
        Logger.WriteInfo(this.GameName " backup created: " path)
        SoundPlay("*48")
        return path
    }

    /**
     * Restores the latest backup, preserving the current save, then relaunches the game.
     * @returns {Object} BackupPath and PreviousPath returned by System.
     */
    Restore() {
        Logger.WriteInfo("Restoring latest " this.GameName " backup.")
        result := System.RestoreLatestDirectoryBackup(
            this.SaveDirectory, this.BackupDirectory, this.GameName, this.ProcessName)
        Logger.WriteInfo(this.GameName " restored from: " result.BackupPath
            "; previous save: " (result.PreviousPath = "" ? "(none)" : result.PreviousPath))
        Sleep(2000)
        Run("steam://rungameid/" this.SteamAppId)
        SoundPlay("*48")
        return result
    }
}
;@endregion Class SaveArchive
