-- backup.ms : save a copy of the open scene next to it, keep working in the original.
(
local TAG = "before_edit"   -- short reason, goes into the file name
if maxFileName == "" do throw "Scene is not saved yet"
local bk = maxFilePath + (getFilenameFile maxFileName) + "_backup_" + TAG + ".max"
saveMaxFile bk useNewFile:false quiet:true
format "backup: % exists:%  open file still: %\n" bk (doesFileExist bk) maxFileName to:ClaudeOut
"BACKUP_OK"
)
