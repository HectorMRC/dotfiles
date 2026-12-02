# Writing

Applies to code, comments, docs and READMEs:

- Be as brief as possible while staying descriptive.
    Go straight to the point.
- No filler, repetition or padded sentences.
- No AI smells, such as em dashes.

## Markdown

Mandatory for any text that supports Markdown, such as `.md` files, doc comments, PR descriptions, commit messages and issues.

Write one sentence per line.

## Code documentation and comments

Mandatory:

- Keep them as brief as possible, straight to the point, yet descriptive.
- Public API docs hold only what clients must know to use the API.
    Never leak implementation details into them.
- Internal docs must not repeat what the code already says.
    Document only what is not obvious or details that really matter.
- Never explain implementation details, design decisions or rationale in docs or comments unless crucial, which is rare.
- Add an in-code comment if, and only if, the code is not descriptive enough on its own and cannot be refactored to make it clear.
