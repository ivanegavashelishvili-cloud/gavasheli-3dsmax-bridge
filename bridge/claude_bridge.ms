-- Claude folder bridge for 3ds Max (tested on 2021/2022/2026)
-- Watches <root>\inbox for *.ms files, runs them, writes results to <root>\outbox\<name>.txt
-- Scripts can write extra output with:  format "..." to:ClaudeOut
-- Viewport capture helper:            ClaudeShot "name"   -> outbox\name.png
(
-- Root folder: set ClaudeBridgeRoot before running this file to override.
-- Default: %USERPROFILE%\Documents\claude_max
global ClaudeBridgeRoot
if ClaudeBridgeRoot == undefined do ClaudeBridgeRoot = (systemTools.getEnvVariable "USERPROFILE") + "\\Documents\\claude_max"
global ClaudeOut
global ClaudeBridgeBusy = false
global ClaudeBridgeTimer
global ClaudeBridgeTick
global ClaudeShot

local IOFile = dotNetClass "System.IO.File"
local IODir  = dotNetClass "System.IO.Directory"
for d in #("inbox","outbox","done") do IODir.CreateDirectory (ClaudeBridgeRoot + "\\" + d)

fn ClaudeShot nm = (
	local img = gw.getViewportDib()
	img.filename = ClaudeBridgeRoot + "\\outbox\\" + nm + ".png"
	save img
	close img
	img.filename
)

fn ClaudeBridgeTick sender args = (
	if not ClaudeBridgeBusy do (
		ClaudeBridgeBusy = true
		try (
			local IOFile = dotNetClass "System.IO.File"
			local files = sort (getFiles (ClaudeBridgeRoot + "\\inbox\\*.ms"))
			for f in files do (
				local nm = getFilenameFile f
				local code = IOFile.ReadAllText f
				local outTmp = ClaudeBridgeRoot + "\\outbox\\" + nm + ".tmp"
				local outTxt = ClaudeBridgeRoot + "\\outbox\\" + nm + ".txt"
				local doneF  = ClaudeBridgeRoot + "\\done\\" + nm + ".ms"
				try (IOFile.Delete doneF) catch()
				try (IOFile.Move f doneF) catch (try (IOFile.Delete f) catch())
				ClaudeOut = stringstream ""
				local status = "OK"
				local res = undefined
				local t0 = timestamp()
				try (res = execute code) catch (status = "ERROR"; res = getCurrentException())
				local txt = status + "\r\n" + "time_ms: " + ((timestamp() - t0) as string) + "\r\n" + "result: " + (res as string) + "\r\n----\r\n" + (ClaudeOut as string)
				IOFile.WriteAllText outTmp txt
				try (IOFile.Delete outTxt) catch()
				IOFile.Move outTmp outTxt
			)
		) catch (
			try ((dotNetClass "System.IO.File").WriteAllText (ClaudeBridgeRoot + "\\outbox\\_bridge_error.txt") (getCurrentException())) catch()
		)
		ClaudeBridgeBusy = false
	)
)

if ClaudeBridgeTimer != undefined do (try (ClaudeBridgeTimer.Stop()) catch())
ClaudeBridgeTimer = dotNetObject "System.Windows.Forms.Timer"
ClaudeBridgeTimer.Interval = 700
dotNet.addEventHandler ClaudeBridgeTimer "Tick" ClaudeBridgeTick
dotNet.setLifetimeControl ClaudeBridgeTimer #mxs
ClaudeBridgeTimer.Start()

IOFile.WriteAllText (ClaudeBridgeRoot + "\\outbox\\_bridge_status.txt") ("RUNNING\r\nmax: " + ((maxVersion())[1] as string) + "\r\nfile: " + maxFilePath + maxFileName + "\r\nstarted: " + localTime + "\r\n")
format "Claude bridge running: %\n" ClaudeBridgeRoot
)
