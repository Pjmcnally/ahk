;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

; The build shortcuts are disabled because get_dev_path() and
; get_update_database_url() are not defined in the repository.
; Restore the configuration functions before enabling these shortcuts.
;
; FinishBuild(UpdateDatabase) {
;     if UpdateDatabase
;         Run(get_update_database_url(), , "Min")
;
;     pluginServerPath := get_dev_path() . "\pluginServer"
;     RunWait('"' pluginServerPath '\z Refresh Plugins.cmd"', pluginServerPath)
;     FileRecycle(pluginServerPath "\InfoLogs\*")
;     FileRecycle(pluginServerPath "\Logs\*")
; }
;
; !^F6::FinishBuild(false)
; ^!+F6::FinishBuild(true)
