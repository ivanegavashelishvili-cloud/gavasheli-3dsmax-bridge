# Bridge protocol (for the agent)

The bridge (`bridge/claude_bridge.ms` in this repo) runs inside 3ds Max and watches a folder,
by default `%USERPROFILE%\Documents\claude_max`.

## Send a script

1. Find the next number: list `done\` and `outbox\` and take the highest number + 1. Check every time: several
   chats can use the bridge at once. Numbers make the folders a readable log and avoid overwriting an earlier
   result.
2. Write `NNNN_short_name.ms` into `inbox\`.
   - Claude Code or another agent on the same PC: write the file directly.
   - Claude in a cloud session linked to the PC: write the file in the workspace, then copy it to the PC with
     the device file tool (for example `device_commit_files` to `...\claude_max\inbox\NNNN_name.ms`).
3. Wait. Probes take about 1 s; a save takes 5–20 s; a render takes its time limit plus about 10 s.
4. Read `outbox\NNNN_short_name.txt` (stage it first from a cloud session). If it is not there yet, wait
   and read again. Never send the same editing script twice because a result is late.

## Result file

```
OK | ERROR
time_ms: <n>
result: <value of the last expression in the script, or the exception>
----
<text written with  format "..." to:ClaudeOut>
```

- Make the last expression of a script a short marker string (`"PROBE_OK"`), so `result:` shows the
  script reached its end.
- Print everything you will need later to `ClaudeOut` (bounds, counts, before/after values). The listener is
  not visible to you.
- An `ERROR` result means the whole `execute` threw. Sections wrapped in `try/catch` report their own errors
  inside the text instead.

## Images

- `ClaudeShot "name"`: active viewport to `outbox\name.png` (fast, rough).
- Renders: `render camera:c outputwidth:w outputheight:h vfb:false`, then set `bmp.filename` and `save bmp`.
  Write renders to a project folder (for example `...\007_Claude_Chat\` for working images, or the client
  preview folder when the user asks), then stage and look at them.
- A render that comes back as a tiny, blank file (around 5 KB) usually means the PC was locked or the display
  was off. Ask the user to unlock it and render again.

## Large files

Attachments for email are limited (Gmail: 25 MB per message, including quoted attachments in a reply).
Check sizes before sending; a reply in a long thread with images can exceed the limit even with a small new
attachment.
