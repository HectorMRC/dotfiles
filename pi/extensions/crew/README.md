# crew

Parallel subagents for one jj repository.
The pi you start yourself is the captain; each subagent is a full interactive pi in its own jj workspace and tmux window.

Requires tmux: the captain must run inside it.

## Roles

A pi started with `PI_CREW_ID`, `PI_CREW_NAME` and `PI_CREW_CAPTAIN_ID` is a subagent; any other pi in a jj repository is the captain of that repository's crew.
Only one captain per repository: a second one gets the crew tools disabled.

## Tools

| Tool | Role | Purpose |
|---|---|---|
| `crew_spawn` | captain | Create a workspace and start a subagent on a task, fresh or with `fork`, optionally `readOnly` |
| `crew_list` | captain | Subagents, what each is doing, and their changes |
| `crew_status` | captain | Last turns of a subagent's conversation, without model calls |
| `crew_land` | captain | `squash` an idle subagent's changes into `@`, or `rebase` its commits onto `@` |
| `crew_stop` | captain | Stop a subagent; with `forget`, also remove its workspace, sessions and notes |
| `crew_send` | both | Message `captain` or a subagent; `urgent` delivers before its next model call |
| `crew_report` | subagent | Tell the captain the task is done |
| `crew_note_write`, `crew_note_read` | both | Notes shared by the whole crew; their index is in every agent's system prompt |

## Hand-off

When the captain runs in the `default` workspace, it asks before working on a task with several steps whether to hand it to a subagent instead.
Plan mode's "what next?" picker also offers "Hand off to a subagent", which sends the plan to `crew_spawn`.

For reviews, the captain offers a read-only subagent in a workspace at the reviewed head, following the `code-review` skill.

## Read-only subagents

A subagent spawned with `readOnly` gets `PI_CREW_READ_ONLY=1`.
It keeps only read-only tools, plus `crew_send` and `crew_report`, and blocks any other call, including tools loaded later with `tool_search`.

## Commands

- `/crew [name]` switches to a subagent's tmux window, those waiting for you first.
- `/crew reopen [name]` reopens a stopped subagent with its conversation.

The captain shows a widget listing the subagents, and is notified when one goes idle or waits for you.
A subagent waiting for a confirmation also rings the bell, which tmux flags in its status bar.

## Files

| Path | Content |
|---|---|
| `$XDG_RUNTIME_DIR/pi/crew/<id>.sock` | Each running agent's socket, one JSON message per line |
| `$XDG_RUNTIME_DIR/pi/crew/<id>.json` | A running subagent's status |
| `$XDG_STATE_HOME/pi/crew/<id>.json` | Subagent membership, kept until `crew_stop` with `forget` |
| `<repo>.workspaces/.crew/notes/*.md` | Shared notes, each recording its last author |

`crew_stop` with `forget` removes everything a subagent left: its workspace, membership, pi sessions, and the notes it last wrote.

Ids are `<repo>-<hash>` for the captain and `<repo>-<hash>.<name>` for subagents, where `<hash>` comes from the repository's full path.
Without `$XDG_RUNTIME_DIR`, the runtime files go to `$TMPDIR/pi-<uid>/pi/crew`.

## Permissions

Subagents follow `permissions.ts` like any session, so every edit and write asks in the subagent's window.
To let agents edit freely inside their working directory, set `inside: "allow"` for `edit` and `write` in its `PATH_TOOLS`.
That applies to every session, the captain included; to limit it to subagents, also check `PI_CREW_ID`.
