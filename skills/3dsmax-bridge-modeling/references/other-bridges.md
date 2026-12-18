# Running the skills through another 3ds Max connection

The skills are written for the claude_max folder bridge, but every script is plain MAXScript, so they also run
through a 3ds Max MCP server. Use the connection the user already has; do not ask them to install another one.

## Which connection is there

1. **Folder bridge**: the user has the `claude_max` folder connected (or Claude runs on the same PC) and
   `outbox\_bridge_status.txt` exists. Follow `bridge-protocol.md`. Works with 3ds Max 2021–2026, in Claude chat
   with a connected folder, in the desktop app and in Claude Code, with nothing installed in Max.
2. **An MCP server with a MAXScript tool**: a tool whose name or description says it runs or executes MAXScript
   (Autodesk's 3ds Max MCP server in 3ds Max 2027.3, Max Ultra MCP, and others). Send scripts through it as
   below.
3. **An MCP server with a Python tool only** (for example `run_python` in 3dsmax-mcp): run the MAXScript through
   `pymxs` as below.
4. None of these: ask the user to start the folder bridge (`bridge/README.md`).

Tool names differ between servers and versions; read the tool list and descriptions, never guess a name.

## Sending a script through a MAXScript tool

The bridge provides `ClaudeOut` and `ClaudeShot`; an MCP server does not. Wrap every script:

```maxscript
-- fileIn lines of the script, if any, stay here, before the block
global ClaudeOut = stringstream ""
global ClaudeShot = undefined
(
	local res = ( <the script's own block, unchanged> )
	(ClaudeOut as string) + "\n----\nresult: " + (res as string)
)
```

The tool's return value is then the same text the bridge writes to `outbox\NNNN.txt` after `----`.

## Through a Python tool

```python
from pymxs import runtime as rt
rt.execute('global ClaudeOut = stringstream ""')
res = rt.execute(r'''<the whole MAXScript, fileIn lines included>''')
print(rt.execute('ClaudeOut as string'))
print('result:', res)
```

Keep the script in a raw string; a script with `'''` in it must be split or loaded from a file with `fileIn`.

## Differences to plan for

- **Approvals.** Many servers ask the user to approve each script. Send fewer, larger scripts (one per stage,
  in sections), and say in one line what each will change before it runs.
- **Safety levels.** A server can refuse file writes, `saveMaxFile` or Python at its default level. If a call is
  refused, tell the user which setting the server would need and continue with what is allowed; never get
  around the server's safety level.
- **Undo.** Some servers wrap each call in one undo step and roll it back on error. Keep the sections and the
  try/catch anyway: the report must still say which section failed.
- **Pictures.** Use the server's own viewport or render capture tool when it has one. Otherwise save renders to a
  folder Claude can read (Claude Code on the same PC, or a connected folder) and look at the file.
- **Paths.** `fileIn` of `lib_build.ms` / `lib_shell.ms` needs a path on the PC running Max: the plugin's install
  folder, or paste the functions into the script.
- Everything else (guard, backup copy, layers, stages, checks, reporting) is the same.
