# direnv extension

Loads a project's direnv environment into a running pi, so tools that depend on its dev shell work.

## 1. Purpose

Subagents and new jj workspaces start without the project's dev shell.
Commands it provides, such as `cargo`, are then missing, and so are the tools that run them, such as `cargo-clippy`.
This extension lets the agent allow an `.envrc` and load its environment into the pi process, which every later tool call inherits.

## 2. Layout

`pi/extensions/direnv/`, following `pi/extensions/nix/`:

- `index.ts` registers the tools with the prompt guideline "When `.envrc` exists, use `direnv-refresh` to load its environment and `direnv-allow` if it is blocked."
- One file per tool, defined with `defineTool`.
- Commands run through `run` and `fail` from `../lib/run-command.ts`; results use `text` from `../lib/tool-result.ts`.

`home-manager/pi.nix` already deploys the whole extensions folder and `home-manager/direnv.nix` installs `direnv`, so no Nix change is needed.

## 3. Tools

### `direnv-allow`

- Parameter `path`, optional, defaulting to the working directory.
- Runs `direnv allow <path>`.
- Returns its output; fails on a non-zero exit.

### `direnv-refresh`

- No parameters.
- Runs `direnv export json` in the working directory.
- Applies the JSON to `process.env`: a string sets the variable, `null` deletes it.
- Reports the names of the changed variables, or that nothing changed.
- If the `.envrc` is blocked, fails with a hint to call `direnv-allow`.
- If there is no `.envrc`, says so.

## 4. Permissions

Both tools change state, so both always ask the user:

- neither declares `readOnlyHint`;
- both are added to `ALWAYS_CONFIRM` in `pi/extensions/permissions.ts`, so they keep asking even if annotated later.

## 5. Out of scope

Later parts, tracked separately:

- copying ignored files such as `.env` into new workspaces;
- allowing an `.envrc` in a new workspace when it matches an allowed one;
- starting subagents through `direnv exec` and warming the dev shell before the start timeout.

## 6. Acceptance checks

After `home-manager switch`, in a repository with `use flake` in its `.envrc`:

1. `direnv-refresh` loads the dev shell and `cargo-clippy` then finds `cargo`.
2. With a blocked `.envrc`, `direnv-refresh` fails with the `direnv-allow` hint.
3. `direnv-allow` followed by `direnv-refresh` loads the environment.
4. Without an `.envrc`, `direnv-refresh` reports there is none.
5. Both tools ask for confirmation on every call.
