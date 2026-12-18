# Contributing

Thanks for helping. Everything in this toolkit was tested in a real scene first; please keep it that way.

## Version reports
Run `tests/lib_selftest.ms` through the bridge and open a **Version report** issue with your 3ds Max and
Corona versions and the contents of `outbox\lib_selftest.txt`.

## New traps
Open a **MAXScript / Corona trap** issue: what you ran, what happened, what works instead, and your versions.
A trap goes into `references/maxscript-pitfalls.md` (or the lighting skill's `verified-api.md`) once it is
reproduced.

## New recipes
Open a **Recipe** issue or a pull request with:
- the request in one or two sentences (no client names, addresses or quotes);
- the script, with the scene guard (`if maxFileName != ...`) and sections in `try/catch`;
- a clay render of the result;
- real dimensions of the product, if it is one.

## Rules for pull requests
- No client data: names, addresses, company names, file paths with user names, coordinates that identify a site.
- Keep the conventions in `skills/3dsmax-bridge-modeling/SKILL.md` (layers, prefixes, backup, undo per section).
- Say what you tested and on which versions. Untested files are marked as such in the skill's Scripts table.
