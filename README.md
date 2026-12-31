# vit

[![tests](https://raw.githubusercontent.com/linuxcaffe/vit/badges/tests-1.3.svg)](https://github.com/linuxcaffe/vit/actions/workflows/tests.yml?query=branch%3A1.3)

A full-screen terminal interface for Taskwarrior 2.6.x with Vim key bindings: an uncluttered view of any
report, mouse-able, multi-select and a configurable keystroke for each common change.

![vit on a list of tasks: Enter shows one task's info from the top, q comes back, Space marks two, d and y finish them, and a filter leaves only the music](images/vit.webp)

```
tw -I vit        # install (awesome-taskwarrior)
vit              # your default report
vit ls +home     # any report, any filter
```

This is VIT 1.x, Steve Rader's Perl/Curses client, maintained as part of the
[awesome-taskwarrior](https://github.com/linuxcaffe/awesome-taskwarrior) fleet. It targets
**Taskwarrior 2.6.2**. (Upstream's Python rewrite, VIT 2.x, is a separate project.)

## How it works

Every screen is Taskwarrior's own report output, read with its colors and redrawn in curses. Any report,
any columns, your taskrc's colors: nothing to configure twice.

- **Moving:** `j` `k` `G` `gg` `H` `M` `L`, `^f` `^b`, `:N` (task N), `/` `?` `n` `N` (search)
- **Reports:** `:REPORT FILTER` (tab completes report names), `f` to filter the current one, `:summary`
  and Enter on a project
- **Changing the selected task:** `a` add, `d` done, `b` start/stop, `A` annotate, `D` delete (or denotate
  on an annotation line), `m` modify, `P` priority, `p` project, `T` tags, `w` wait, `e` edit, `u` undo,
  `=` or Enter for its information (from the top, in `less`, with Taskwarrior 2.7 and `pager.info=less -FRX`)
- **Several at once:** Spacebar marks a task (and moves to the next); with tasks marked, `d` `D` `m` `P`
  `p` `T` `w` `A` act on all of them, after vit asks, then the marks clear. Esc clears them by hand.
  Marked lines are black on yellow with a `*` beside them (`color.vit.marked` in your taskrc)
- **Nice dates:** with `nicedates=on` in your taskrc, date columns read Yesterday, Today,
  Tomorrow 3pm, Thursday, Nov20, Apr1'27, and the columns stay aligned (vit has task size them for the
  widest label). optional taskrc settings `nice.format.*` and `nice.conceal-times` shape them
  (see vitrc(5)); Ctrl-N flips them;
  `set nicedates=no` in the vitrc turns them off for vit
- **Mouse:** click selects, double-click shows the info, ctrl-click (or a right click) marks, shift-click
  marks a range (`V` from the keyboard), the wheel scrolls. Many terminals keep shift-click and the right
  button for themselves; `V` and ctrl-click always work. `set mouse=no` in the vitrc gives the mouse
  back to the terminal, for copying text without holding Shift
- **On a phone** (Termux): a tap selects and a double tap shows the info, with a finger's timing rather than a mouse's
- **`>`** finds a task as you type, among all the open ones in the context, not only the report's: Enter
  shows it, Ctrl-E edits, Ctrl-S starts or stops, Ctrl-X marks it done, Esc comes back. `:fzf garden` and
  `:fzf +work` start with a search or a filter. It needs [fzf](https://github.com/junegunn/fzf) and tw-fzf
- **`s`** syncs: `gittw sync` when gittw is installed, else `task sync`
- **`@`** changes the context (the header shows the active one)
- **`:h`** shows all the keys; `:h TEXT` the lines containing TEXT

## In the fleet

- **It acts on the task you selected.** vit keeps each line's UUID, so a change made elsewhere (tw-web,
  a sync from another station) that renumbers IDs can't redirect a keystroke to another task. After a
  re-read the selection stays on the same task.
- **No shell between vit and `task`.** What you type for `a`, `m` and `f` is split into words the way a
  terminal would (quotes work), but nothing in it is expanded or run: `call mom (sunday)`,
  `don't forget` and `pay bills * now` are plain text. Annotations go after `--`.
- **Hooks:** reads run with `rc.hooks=off`, so a refresh doesn't start every on-launch and on-exit hook.
  Writes follow the fleet's client contract (`CONVENTIONS.md`): hooks are told there's no terminal
  (`TW_NOINTERACT`, `TW_CLIENT=vit`); one that needs a terminal (`tw_needs_pty`) is offered one, and
  commands a hook spools are offered after the change, with the hook's reason when it gives one. A hook
  that ignores `TW_NOINTERACT` finds no terminal to read your keys from behind the screen.
- **Priority:** `P` offers your `uda.priority.values`, one key each.
- **Context:** vit follows Taskwarrior's context, as `task` does, and shows it in the header.

## With tw (awesome-taskwarrior)

vit uses `tw` when it's installed, and is plain `task` without it (tw is never a dependency).
What you see and do goes through `tw`: the report, your changes, the commands vit runs in the
terminal. So tw's own syntax works in `:REPORT FILTER` and `f` (`:@_ next` without context,
`:@: work ls` with a one-off context), report themes (theme-switch) show, and:

- **`@`** opens a `tw @` prompt: what you type goes to tw unchanged (`work`, `+ home`, `- home`,
  `0`, `@`).
- **`t`** opens a `tw ` prompt: dot shortcuts (`tw .`), one-shot contexts and wrappers work there.
- **`:ann`, `:deps`, `:checkup`, `:nag`, …**: tw's command wrappers run on the selected task
  (`tw <uuid> ann`), read from tw's own list, so new fleet apps appear by themselves. A report name
  wins a clash. `:dash` is the exception: it shows the whole dashboard, not the selected task's.
- **Reports open in vit:** with `tw.ui=vit` in a station's `local.rc`, a `tw` report on a
  terminal opens in vit (a bare `tw` too); `tw -V` opens one once. Never into a pipe, never from
  inside vit.

vit's own bookkeeping (counts, project and tag lists, UUIDs) stays on `task`: a `tw` call costs
about 0.2 s.

## Configuration: ~/.task/config/vitrc

vit reads `~/.task/config/vitrc` (`$TW_TASK_DIR/config/vitrc` when that's set), which syncs with the
task folder, or `~/.vitrc` when there's none; never both. No `.rc` on purpose: it's vit's own syntax,
not taskrc's, so it must never be `include`d.

```
map <F9>=:ready<Return>
map o=:!w taskopen %TASKUUID<Return>
set confirmation=no
```

`map KEY=KEYS` binds a key; `:![rw] COMMAND` runs a shell command (`r` re-reads the report, `w` waits for
Enter). In the command, `%TASKUUID` is the selected task's UUID, `%TASKID` its ID and `%TASKARGS` the
current report. Prefer `%TASKUUID` in a map that changes a task: IDs change when the data changes
elsewhere. `set` takes `confirmation`, `wait` and `burndown` (yes/no). See `man vitrc` and `man vit`
(installed under `~/.task/man`, where `man` finds them beside `~/.task/scripts` on your PATH).

`-audit` logs every `task` command vit runs to `$XDG_RUNTIME_DIR/vit/vit_audit.log`.

## Requirements

Perl with the Curses, Try::Tiny and Text::CharWidth modules (Debian/Ubuntu:
`libcurses-perl libtry-tiny-perl libtext-charwidth-perl`), and a terminal with color.

On Termux (Android), which doesn't package them, `termux-modules.sh` builds them, once and again after a
new Perl; it takes several minutes:

    pkg install perl make clang curl ncurses
    curl -fsSL https://raw.githubusercontent.com/linuxcaffe/vit/1.3/termux-modules.sh | bash

## Development

`./build.sh` joins `vit.pl` and its parts into `build/vit`; `tests/run.sh` drives the built vit in tmux
against a throwaway database; GitHub runs it on the released Taskwarrior 2 and on 2.7 in development. A
release commits the built `vit` (`./build.sh vit`). See `CLAUDE.md`.

## History

Steve Rader wrote VIT in 2012–2013; he died in May 2013. Scott Kostyshak maintained it until 2018, with
the Taskwarrior team (see `AUTHORS`). VIT 1.4.0 (2026) brings it into the awesome-taskwarrior fleet:
see `CHANGES`.
