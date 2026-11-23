# Crew: parallel coding subagents

Technical specification of the `crew` extension for the pi coding agent.
It describes what the feature does and how its parts interact, independently of the implementation language, so it can be rebuilt on another agent host.

## 1. Summary

A crew lets one interactive coding agent, the captain, hand tasks to other full interactive agents, the subagents.
Each subagent works in its own jj workspace, a separate working copy of the same repository, and in its own tmux window.
The user can talk to any subagent directly in its window, or ask the captain about all of them.
All agents of a repository can message each other and share notes.
The captain brings finished work back into its own working copy.

## 2. Glossary

| Term | Meaning |
|---|---|
| Agent | One running instance of the coding agent, with its own conversation, model calls and terminal UI. |
| Crew | The captain and subagents of one repository. |
| Captain | The agent the user starts; one per repository. |
| Subagent | An agent started by the captain for one task. |
| Main workspace | The repository's original working copy, called `default` in jj. It identifies the repository. |
| Workspace | A jj working copy; a subagent's lives at `<repo>.workspaces/<name>`, next to the main one. |
| Member | A subagent's durable record; it survives restarts and reboots. |
| Status | A running agent's volatile record: process, activity and current tool. |
| Note | A short Markdown document shared by the whole crew of a repository. |
| Read-only subagent | A subagent that can only use tools that change nothing, e.g. for reviews. |
| Landing | Bringing a subagent's commits into the captain's working copy. |
| Forgetting | Removing a subagent completely: workspace, records, sessions and its notes. |

## 3. User stories

### Starting and following work

1. As a user, I ask the captain to hand a task to a subagent, so the work happens in parallel without touching my working copy.
2. As a user, I want each subagent confined to its own working copy, so parallel work never clashes.
3. As a user, I want a subagent to start fresh with a self-contained brief by default, or optionally from a copy of the captain's conversation.
4. As a user, I ask the captain what its subagents are doing, and get each one's activity, current tool, last prompt and changes.
5. As a user, I ask the captain for the last turns of one subagent's conversation, without spending model calls.
6. As a user, I see a live list of subagents and their activity above the captain's input box.
7. As a user, I talk to a subagent directly in its own terminal window, without going through the captain.
8. As a user, I switch to a subagent's window from the captain with one command.

### Communication and knowledge

9. As a captain or subagent, I send a message to any other agent of the crew, delivered after its current work or right away when urgent.
10. As a subagent, I report to the captain when my task is done.
11. As a user, I am notified in the captain when a subagent goes idle.
12. As a user, I am notified in the captain when a subagent waits for my confirmation, and the subagent's window is flagged in tmux.
13. As any agent, I write and read notes shared with the whole crew, and see an index of them in every run.

### Bringing work back and cleaning up

14. As a user, I ask the captain to land an idle subagent's work, either squashed into the captain's working copy or as commits on top of it.
15. As a user, I stop a subagent and later reopen it with its conversation intact, even after a reboot.
16. As a user, I stop and forget a subagent, and nothing from it remains: workspace, records, session files and the notes it wrote.
17. As a user, I never lose unsaved work by accident: forgetting refuses when the workspace has commits nothing else points to, unless I force it.

### Safety

18. As a user, I validate every file edit and write any agent makes, subagents included, exactly as in a normal session.
19. As a user, I can make edits inside an agent's own working copy free of confirmation with one configuration change.
20. As a user, I start read-only subagents that cannot change anything, e.g. for code reviews.
21. As a user, agents talking to each other never need my confirmation, since messages change no files.
22. As a user, I trust that messages, names and notes cannot make an agent reach outside its crew or its repository.

### Workflows

23. As a user, the captain asks me, before working on a multi-step task in the main workspace, whether to hand it to a subagent instead; it asks once per task and accepts a no.
24. As a user, after making a plan in plan mode, I choose "Hand off to a subagent" and the plan goes to a new subagent.
25. As a user, I ask for a review of a branch, a pull request or my own work, and the captain offers a read-only reviewer whose workspace is at that exact revision, so it reads the real files without disturbing anyone.

## 4. Host requirements

The design assumes an agent host with these capabilities.
A port to another host needs an equivalent for each.

| Capability | Used for |
|---|---|
| Extensions that register tools with a name, description, parameter schema and per-tool prompt guidelines | All `crew_*` tools |
| Tool annotations such as "read-only" | Permission handling and read-only subagents |
| Lifecycle events: session start and shutdown, run start, run fully settled, tool execution start and end, tool call before execution (able to block it), blocking UI prompt start and end | Status tracking, read-only enforcement, notifications |
| A hook before each run that can add a named section to the system prompt | Role description, hand-off rules, note index |
| Injecting a custom message that starts a turn, either queued after current work or delivered before the next model call | Delivering crew messages |
| A custom renderer for those messages | Showing the sender in the transcript |
| UI notifications, a widget above the input, a selection dialog, slash commands | Captain UI and `/crew` |
| Graceful shutdown requested by code | Stopping subagents |
| Listing and changing the active tool set | Read-only subagents |
| Command line options: explicit session id, session name, fork from another session file, resume a session file | Spawning and reopening subagents |
| Persistent session files with one JSON entry per line | `crew_status` and cleanup |

External programs: jj and tmux.
The platform must support Unix domain sockets and POSIX file modes.

## 5. Architecture

Every agent is a separate operating system process with its own terminal window.
There is no daemon and no central server.
Agents find each other through deterministic ids, and talk through one Unix socket per running agent.
State lives in three places:

| Location | Content | Lifetime |
|---|---|---|
| Runtime directory, `$XDG_RUNTIME_DIR/pi/crew` | Sockets and status files | While the agent runs; wiped at logout or reboot |
| State directory, `$XDG_STATE_HOME/pi/crew` (default `~/.local/state/pi/crew`) | Member files | Until the subagent is forgotten |
| Notes directory, `<repo>.workspaces/.crew/notes` | Notes, one Markdown file each | Until deleted or their author is forgotten |

This split follows the XDG Base Directory specification: data only valid while a process runs goes to the runtime directory, data needed to reopen a subagent after a reboot goes to the state directory.
Without `$XDG_RUNTIME_DIR`, the runtime directory falls back to `<tmp>/pi-<uid>/pi/crew`.
All directories are created with mode 0700.

## 6. Identity and roles

### Roles

An agent is a subagent if and only if its environment defines all of `PI_CREW_ID`, `PI_CREW_NAME` and `PI_CREW_CAPTAIN`.
`PI_CREW_READ_ONLY=1` additionally makes it read-only.
Any other agent started inside a jj repository is a captain candidate.

### Repository and ids

The repository is identified by the absolute, symlink-resolved path of its main workspace, found from any of its workspaces.
The crew id is the main workspace's folder name, a dash, and the first 8 hex characters of the SHA-256 of that full path, so same-named repositories never share a crew.
The captain's id is the crew id.
A subagent's id is the crew id, a dot, and the subagent's name.

### Names

The name `captain` is reserved and always addresses the captain.
Subagent names follow the jj workspace name rule: they start with a letter or digit, contain only letters, digits, `.`, `_` and `-`, and never contain `..`.
Names are validated whenever they are turned into an id, including names received from other agents.
Every path derived from an id must stay directly inside its directory; anything else is rejected.
Socket paths must fit in 107 bytes, the Unix socket path limit.

### One captain per repository

On session start, a captain tries to listen on its id's socket.
If another agent already answers there, it warns the user and disables its crew tools.
This holds wherever the captain runs, including secondary workspaces of the same repository.

## 7. Records

### Member file

One JSON file per subagent in the state directory, named after its id.
Fields: id, name, repository path, workspace path, session id, captain id, creation time, recorded session file path, read-only flag, tmux window id.
It is written when the subagent is spawned, updated with the session file when the subagent starts and with the window id when a window opens, and deleted when the subagent is forgotten.

### Status file

One JSON file per running subagent in the runtime directory, named after its id.
Fields: id, process id, activity (`idle`, `working` or `waiting`), current tool, last user prompt (first 200 characters), title of the prompt it waits on, update time.
A status whose process no longer exists is treated as absent and deleted when read.

### Writing rules

Both files are written atomically: to a uniquely named temporary file in the same directory, then renamed over the target, so a reader never sees a half-written file.
Member files have mode 0600.
Status files and sockets get the sticky bit, which exempts them from the 6-hour cleanup the XDG specification allows in the runtime directory.

### Listing

Listing a crew reads every member file, keeps those whose repository is this crew's, attaches each one's live status if any, and sorts them by creation time.
A member without a live status is "stopped".

## 8. Messaging protocol

### Transport

Each running agent listens on `<runtime dir>/<id>.sock`.
Before listening, it pings the path; if something answers, startup fails, otherwise a stale socket file is deleted.
The socket is removed on shutdown.

A connection carries one request and one reply, each a single line of JSON terminated by a newline.
The receiver replies `{ok: true}`, or `{ok: false, error}` when handling failed.
The sender waits up to 5 seconds, or 1 second for a ping, and fails early if the connection closes without a reply.
Connection refused or a missing socket means the target is not running.

### Message types

| Type | Fields | Sent by | Effect on the receiver |
|---|---|---|---|
| `ping` | none | anyone | Nothing; proves the agent is up. |
| `message` | from, text, urgent | any agent | Injected into the conversation as a crew message that starts a turn; queued after current work, or delivered before the next model call when urgent. |
| `report` | from, text | subagent | Like `message`, prefixed with "Report:", always queued. |
| `settled` | from | subagent | User notification "<name> is idle"; nothing reaches the model. |
| `waiting` | from, title | subagent | Warning notification "<name> is waiting for you: <title>". |
| `resumed` | from | subagent | Nothing besides the widget refresh. |
| `stop` | from | captain | The receiver shuts down gracefully. |

After any message, a captain refreshes its widget.
Crew messages are rendered in the transcript with a `[crew] <sender>` label.

## 9. Lifecycles

### Spawning a subagent

1. Require that the captain runs inside tmux; otherwise fail.
2. Reject the reserved name, an invalid name or a too-long socket path, and an existing member with that name.
3. With `fork`, require that the captain's session is saved to a file.
4. Create the jj workspace `<repo>.workspaces/<name>` with its working copy on top of the requested revision, `trunk()` by default.
5. Write the member file.
6. Open a detached tmux window named after the subagent, in the workspace, and record its window id.
   It runs the agent with the session id, the session name and, with `fork`, the captain's session file to fork from.
   The window gets the tmux server's environment plus the crew variables of section 6, none of which are secret.
   The captain's own environment is deliberately not copied: the tmux server normally shares the user's login environment, and copying it would put secrets such as API keys on command lines, which other local users can read.
7. Poll the socket every 500 ms for up to 30 seconds until the subagent answers.
8. Send the task as a `message` from the captain, which starts the subagent's first turn.
   The task never appears on a command line.
9. If any step from 5 on fails, roll back: kill the window, force-forget the workspace, delete its sessions and the member file, then report the error.

### Subagent startup

On session start, a subagent resolves the repository, listens on its socket, writes its status as `idle`, and records its session file in the member file.
A captain does the same without a status file, then shows the widget and refreshes it every 5 seconds.

### Activity tracking

| Event | New activity |
|---|---|
| A user prompt starts a run | `working`, with the prompt recorded |
| Run start, tool execution end | `working` |
| Tool execution start | `working`, with the tool name |
| A blocking UI prompt opens | `waiting`, with its title stripped of terminal colour codes; the previous activity is remembered |
| The prompt closes | The remembered activity, since prompts also open while idle |
| The run fully settles | `idle` |

When a prompt opens in a subagent, it also sends `waiting` to the captain and rings the terminal bell, which tmux flags in its status bar.
When it closes, it sends `resumed`; when the run settles, `settled`.
Status writes and messages to the captain are best effort and never break the session.

### Stopping

The captain sends `stop`, ignoring a lost reply, then polls every 500 ms for up to 15 seconds until the status file disappears.
If it does not, the subagent is probably busy or waiting for the user, and the tool says so.
A stopped subagent keeps its member file, workspace and session.

### Reopening

`/crew attach` opens a new window for a stopped member, resuming its recorded session file or session id, with the same crew variables and read-only flag, records the new window id, and waits until it answers.

### Forgetting

Forgetting stops the subagent if needed, then:
1. forgets the jj workspace and deletes its folder, subject to the unsaved work check in section 11;
2. deletes the subagent's own session files: files in the agent's default session folder for that workspace whose name ends with its session id, and the recorded session file; each folder is removed only if left empty, so sessions the user started there survive;
3. deletes the notes whose recorded author is the subagent;
4. deletes the member file.

## 10. Tools

### Captain only

| Tool | Parameters | Behaviour |
|---|---|---|
| `crew_spawn` | name, task, revision (default `trunk()`), fork, readOnly | Spawns a subagent as in section 9; the task must be a self-contained brief. |
| `crew_list` | none | For each member: name, activity, last prompt, workspace path and a diff summary of its own work as defined in section 11. Marked read-only. |
| `crew_status` | name, turns (default 10) | Activity plus the last turns read from the subagent's session file: user and assistant text, tool calls with clipped arguments, clipped tool results. Marked read-only. |
| `crew_land` | name, mode `squash` or `rebase` | Refuses unless the subagent is stopped or idle; snapshots its workspace; then either squashes its own work into the captain's working copy, keeping the captain's description, or rebases that work onto the captain's working copy. Returns the jj output and log so conflicts are visible. |
| `crew_stop` | name, forget, force | Stops, and with forget removes everything as in section 9. |

### Both roles

| Tool | Parameters | Behaviour |
|---|---|---|
| `crew_send` | to (`captain` or a name), message, urgent | Sends a `message`; refuses sending to itself. Read-only subagents may only send to the captain. |
| `crew_note_read` | title (optional) | Without a title, lists the note index; with one, returns the note without its header. Marked read-only. |
| `crew_note_write` | title, content | Creates or replaces a note; not available in read-only subagents. |

### Subagent only

| Tool | Parameters | Behaviour |
|---|---|---|
| `crew_report` | summary | Sends a `report` to the captain, marking the task as done. |

`crew_report` is a specialised `crew_send` to the captain: it gives subagents an explicit final step and lets the captain distinguish "finished" from an intermediate message.

## 11. jj integration

| Operation | Behaviour |
|---|---|
| Find the repository | The current workspace's root, and the main workspace, which a secondary workspace's metadata points to. |
| Create a workspace | Create the parent folder, then add a named jj workspace at the target path on top of the requested revision. |
| Snapshot a workspace | Run any jj command inside it, so jj records file changes made there. Done before landing and before the unsaved work check. |
| A subagent's own work | Mutable commits that are ancestors of the subagent's working copy and not ancestors of the captain's working copy. Restricting to mutable commits keeps trunk or remote history out when the subagent started from a newer base. |
| Unsaved work check | Non-empty commits between trunk and the workspace's working copy that are not ancestors of any bookmark, any remote bookmark, or another workspace's working copy. If any exist, forgetting refuses unless forced. Counting other working copies lets a reviewer built on top of the captain's unsaved work be forgotten. |
| Forget a workspace | Refuse for `default` and for the current workspace; check unsaved work; run jj workspace forget; delete the folder. |

The same workspace helpers back the general `jj-workspace-*` tools, so both behave identically.

## 12. Prompt integration

### Tool guidelines

Captain tools tell the model to hand tasks to subagents with a self-contained brief (goal, relevant files, constraints, definition of done), and to use list, status and land.
Subagent tools tell the model to stay in its workspace, ask the captain when blocked, and report when done.
The note guideline asks for short notes with a one-line summary first; read-only subagents do not get it.

### Crew section

Before every run, the agent adds a `crew` section to its system prompt containing:
- its role: captain of the crew, or subagent `<name>` in its own workspace, addressing the captain as `captain`, and whether it is read-only;
- for a captain in the main workspace only, the hand-off rule: before changing files for a task with several steps, ask once whether to hand it to a subagent; skip questions, small fixes and tasks where the user already chose where to work, such as executing a plan; for reviews of a branch, a pull request or larger work, offer a read-only reviewer as the `code-review` skill describes;
- the index of shared notes: one line per note with its title and the first line of its body.

### Read-only enforcement

In a read-only subagent:
- the active tool set is reduced to tools annotated read-only plus a fixed allow list (file reading, listing, searching, tool search, `crew_send`, `crew_report`), at session start and again after every tool search, which may activate new tools;
- every other tool call is blocked before execution with a clear reason.

## 13. Notes

Notes are Markdown files named after a slug of their title: lowercase, runs of other characters replaced by `-`, no leading or trailing dash.
Each starts with a header recording the author, the crew name of the agent that last wrote it, followed by `# <title>`, a blank line and the content.
Notes are per repository and shared by every agent of its crew.
Forgetting a subagent deletes the notes it last wrote.

## 14. Commands and UI

| Element | Behaviour |
|---|---|
| `/crew [name]` | Switches tmux to a running subagent's window by window id, falling back to its name; without a name, offers a picker listing subagents waiting for the user first. |
| `/crew attach [name]` | Reopens a stopped subagent; without a name, offers a picker. |
| Widget | Above the captain's input, one line per member with its name and activity; waiting ones first and highlighted, stopped ones dimmed. Refreshed every 5 seconds and after every crew message. |
| Notifications | Captain only: subagent idle, subagent waiting for the user. |
| Bell | A subagent rings the terminal bell when it starts waiting for the user. |

## 15. Integrations

### Permissions

The host's permission layer stays in charge: by default every edit and write asks the user, in the window of the agent making it, and any path outside the working directory always asks.
This is driven by a per-tool table where each path tool is either allowed or confirmed inside the working directory; switching `edit` and `write` to allowed confines every agent to its own working copy without prompts.
That table applies to every session, the captain included; limiting it to subagents means also checking `PI_CREW_ID`.
`crew_send` and `crew_report` never ask, since they change no files.
`crew_note_write` asks, since it writes a file other agents read.

### Plan mode

After a plan is made, the "what next?" picker offers "Hand off to a subagent" whenever `crew_spawn` exists.
Choosing it leaves plan mode without step tracking and asks the captain to call `crew_spawn` with a short name and a brief built from the plan's steps and the context they need.
The picker only appears once the agent has fully settled, never while it may still retry or run queued messages.

### Code review

The `code-review` skill offers, when `crew_spawn` is available and the user agrees, a read-only reviewer named `review-<slug>`, whose workspace is at the reviewed head: the remote bookmark of a branch or pull request, or the captain's working copy for local work.
In that workspace the branch is the reviewer's local work, so it reads real files.
It reports with `crew_report`, and the captain forgets it once the user has read the report.

## 16. Security model

The threat model is a single user on one machine, with agents that may read hostile content (pull requests, web pages) and other local users who must not gain access.

| Threat | Mitigation |
|---|---|
| An agent writing outside its workspace or without the user's consent | The host permission layer, unchanged for subagents. |
| A name or message target escaping the crew, e.g. path traversal to another socket | Name validation and the rule that derived paths stay inside their directory. |
| A read-only agent driving a writable one | Read-only agents can only message the captain, and lose write tools entirely. |
| Secrets leaking through command lines | Only non-secret crew variables are passed to tmux; the task goes over the socket, never argv. |
| Other users reading or injecting crew traffic | Private 0700 directories and 0600 files in the per-user runtime directory. |
| Half-written records misread as a stopped agent | Atomic writes. |
| Two captains fighting over one crew | One socket per id; the second captain disables itself. |
| Losing work when cleaning up | The unsaved work check, overridable only with `force`. |

## 17. Limits and timeouts

| Item | Value |
|---|---|
| Socket path length | 107 bytes |
| Request timeout | 5 seconds, 1 second for pings |
| Start timeout | 30 seconds |
| Stop timeout | 15 seconds |
| Poll interval | 500 ms |
| Widget refresh | 5 seconds |
| Recorded prompt | 200 characters |
| `crew_status` default | Last 10 messages; texts clipped to 400 characters, tool calls and results to 200 |

## 18. Known gaps

These findings of the second security review are accepted but not yet implemented:
- crew messages reach the model as user input without naming the sender, so it cannot tell agents from the user;
- the note index sits in the system prompt without being marked as untrusted data;
- socket messages are not validated, and any local process of the user can send `stop` to a captain;
- the socket server has no line length limit or idle timeout;
- status writes are not serialised, so an early write can overwrite a later one;
- two agents can keep messaging each other without the user in the loop;
- a reused process id can make a crashed subagent look alive;
- forgetting a subagent deletes notes it last edited, even if another agent created them;
- resuming a user session in a subagent window records it as the subagent's session, so forgetting deletes it;
- the runtime fallback under the temporary directory does not check ownership of existing folders;
- plan mode can reactivate write tools in a read-only subagent, although calls stay blocked;
- the start timeout can expire while the user answers a trust prompt in the new window;
- a second captain reports a misleading error;
- note titles containing newlines break the index;
- several names are inconsistent, e.g. the captain's id is called `crewId`, `captain` and `PI_CREW_CAPTAIN`.

Subagents get the tmux server's environment, so variables set only in the captain's shell, such as a project dev shell's `PATH`, are missing in them.

Only one captain can run per repository; two crews on one repository would need ids per captain session instead of per repository.

## 19. Acceptance checks

1. A subagent spawned with a task opens in its own window and workspace, receives the task and reports back.
2. Its note is saved with it as author, appears in every agent's prompt index and is readable by the captain.
3. Messages flow both ways; the user is notified when it waits for a confirmation and when it goes idle.
4. `crew_list` and `crew_status` show its activity, changes and conversation.
5. `/crew` switches to its window.
6. A committed change in the subagent appears in `crew_list` and lands with both modes.
7. A stopped subagent shows as stopped and reopens with its conversation through `/crew attach`.
8. After forgetting, no workspace, jj workspace, member file, status file, socket, session file or note of it remains.
9. A read-only reviewer at a given revision cannot edit, cannot message other subagents, and its findings arrive as a report.
10. A second captain on the same repository disables its crew tools; captains of different repositories, including same-named ones, work side by side.
11. Invalid names, names with `..` and message targets with path separators are rejected.
