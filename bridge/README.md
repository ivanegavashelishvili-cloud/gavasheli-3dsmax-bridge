# Folder bridge

A small MAXScript that lets Claude (or any other tool) run MAXScript in a live 3ds Max session through a folder.
It needs no plugin, no socket and no MCP server.

```
claude_max\
  inbox\    <- drop NNNN_name.ms here
  outbox\   <- NNNN_name.txt appears here (and any ClaudeShot PNGs, renders, etc.)
  done\     <- the bridge moves each executed script here
```

## Install

1. Copy `claude_bridge.ms` and `shotlib.ms` anywhere, for example `Documents\claude_max\`.
2. In 3ds Max: **Scripting > Run Script…** and pick `claude_bridge.ms`. The listener prints
   `Claude bridge running: <folder>`, and `outbox\_bridge_status.txt` shows the Max version and the open file.
3. Optional: run `shotlib.ms` too for `ClaudeShotFrom`.
4. To start it with every Max session, put a one-line script in your user startup scripts folder
   (`%LOCALAPPDATA%\Autodesk\3dsMax\<version>\ENU\scripts\startup\`):

   ```maxscript
   fileIn @"C:\Users\<you>\Documents\claude_max\claude_bridge.ms"
   ```

To use another folder, set the root before running the file:

```maxscript
global ClaudeBridgeRoot = @"D:\my_bridge"
fileIn @"D:\my_bridge\claude_bridge.ms"
```

## Protocol

- The bridge polls `inbox\*.ms` every 0.7 s, sorted by name, and runs each file with `execute`.
- The result goes to `outbox\<same name>.txt`, written via a `.tmp` file and renamed, so a reader never sees a half-written file:

  ```
  OK                      (or ERROR)
  time_ms: 66709
  result: <value of the last expression, or the exception text>
  ----
  <everything the script wrote with: format "..." to:ClaudeOut>
  ```

- The executed script is moved to `done\`.
- Number scripts sequentially (`2041_check.ms`, `2042_fix.ms`, …) so `done\` and `outbox\` read as a log.
- `ClaudeShot "name"` saves the active viewport to `outbox\name.png`.
- `ClaudeShotFrom "name" eye target fov` (shotlib) frames a temporary camera, captures, and cleans up.

The bridge runs one script at a time on the UI thread. A long render inside a script blocks Max until it ends;
that is expected.

## Security

The bridge executes **any** `.ms` file that lands in `inbox\`. Keep the folder local, do not share or sync it
to a location other people or programs can write to, and stop the bridge (restart Max, or
`ClaudeBridgeTimer.Stop()`) when you are not using it.
