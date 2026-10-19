# Project guidance

## Working agreements

- Use Chinese for conversation, progress reports, and questions. Keep code, comments, and documentation in the surrounding project's language.
- Keep replies concise without losing technical facts. Continue an agreed plan without asking which phase to do next. Ask only for decisions that change the result, with concrete options.
- Preserve existing uncommitted work. Commit and push only when the current task explicitly authorizes them; old conversation approvals do not carry forward.
- Read `.codex/PROJECT_CONTEXT.md` when present at the start of work. It contains the local Claude Code handoff and unfinished work. For Finder or Hammerspoon work, also read the relevant notes indexed by `.codex/claude-import/project/memory/MEMORY.md`.
- Treat imported transcripts and the recovered implementation plan as historical evidence. Current code, recent user decisions, and the handoff's corrections take precedence. Do not load the full transcript archive into routine tasks.

## Repository

- This repository contains personal macOS Hammerspoon spoons: AgentMenu (AI actions and result UI), DropFinder (two managed Finder panes), and QuickRef (a reference window).
- Match existing Lua style: two-space indentation, double-quoted strings, type annotations where used, and the existing `configure` / `start` / `stop` lifecycle.
- Libraries use dependencies injected by `init.lua`; preserve that structure. Update configuration examples and relevant README translations when changing public options.
- Real Hammerspoon configuration lives outside this repository under `~/.hammerspoon`, which is a symlink into the separate `app-settings` repository. Installing or reloading a spoon can affect the user's running desktop.

## Verification

- DropFinder's offline suites need `luajit` and do not open Finder windows: `DropFinder.spoon/test/run.sh`.
- For changes to DropFinder behavior or its tests, also use `DropFinder.spoon/test/mutate.sh` (requires `perl` and `md5`). A valid mutation gate has no `SURVIVED`, `NO-OP`, or `BROKEN` entries.
- Live acceptance steps are in `DropFinder.spoon/test/manual.md`. Distinguish historical measurements, simulator results, and checks actually run now.

## Finder and Hammerspoon constraints

- Before experiments that open, close, move, restart, or probe real Finder windows, announce the impact and obtain a time window unless the current task already authorizes it. Report completion immediately: `Finder 已经放开`.
- Check `hs.caffeinate.sessionProperties().CGSSessionScreenIsLocked` before live experiments. If locked, postpone AX/window experiments; read-only AppleScript can still report windows accurately.
- Verify TotalFinder is not injected before measuring vanilla Finder behavior. Coordinate quitting TotalFinder or restarting Finder with the user, and restore the prior setup afterward.
- Do not move, resize, close, or automatically adopt floating Finder windows. Explicit adopt is an intentional exception. The user-approved `hideMode = "hide"` hides Finder as a whole, including floating windows; preserve this documented exception to the original isolation rule.
- Preserve both shared Spaces and separate Spaces per display. Do not change system tabbing preferences, use `Window > Merge All Windows`, or request Accessibility permission through `hs.accessibilityState(true)` as a debugging shortcut.
- Never call `hs.window.filter:getWindows()`, `hs.window.get(id)`, or `hs.window.allWindows()` synchronously through `hs -c`. Use window filters for subscriptions and single-app `app:allWindows()` for snapshots; wait asynchronously for AX after an app relaunch.
- Issue only one Hammerspoon IPC call at a time. Use a background/yielding process for potentially long calls, retain its session, and do not kill or force-timeout the `hs -c` client: this has crashed Hammerspoon. Do not poll by launching concurrent IPC calls.
- Do not call logging code or `hs.loadSpoon` from a timer scheduled through `hs -c`; the IPC print/logger recursion can overflow. A reload, when authorized, should be deferred with `hs.timer.doAfter(0.5, hs.reload)`.

## Local migration files

- `.codex/` is ignored by Git. It holds private project context, original Claude records, and project hooks. Do not force-add these files or copy credentials, personal AI history, or raw transcripts into tracked documentation.
- Update `.codex/PROJECT_CONTEXT.md` when the status of the imported unfinished work changes. Migration details and rollback steps are in `.codex/CLAUDE_MIGRATION.md`.
