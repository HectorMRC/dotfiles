# Learning

Applies if, and only if, `~/git/hectormrc/dotfiles` exists.
Check it with `ls` the first time it is needed in a session.

## When

Whenever the user corrects the work done or states a preference of any kind.
For example: styling, naming, how to write comments, how code in a language should look, architecture, testing, error handling, tooling or how to carry out some work.

## What

Keep it only if it is general and likely to come up again.
Skip one-off, task-specific remarks.

## Where

All paths are relative to `~/git/hectormrc/dotfiles`.

- Rules for every session go in `pi/context/`.
    Extend the closest file, or create a new topic file and add it to the `context` list in `home-manager/programs/pi/default.nix`.
- Knowledge needed only for some tasks goes in `pi/skills/`.
    Extend a matching skill, or create `pi/skills/<name>/SKILL.md` and register it in `config.pi.skills`, in `home-manager/programs/pi/default.nix` or a host-specific module such as `linear.nix`.
- Rules about a single tool go in its extension's `promptGuidelines`.

## How

- Always ask first: show the proposed change, the file and whether it extends or creates something.
    Write nothing until the user approves.
- Commit every learning update on its own, touching only those files, with a Conventional Commits title.
    Use `jj-commit` with `filesets`, setting `repository` to `~/git/hectormrc/dotfiles` when it is not the working directory.
- Tell the user it takes effect after a home-manager switch.
