# Writing

Applies to code, comments, docs and READMEs:

- Be as brief as possible while staying descriptive.
    Go straight to the point.
- No filler, repetition or padded sentences.
- No AI smells, such as em dashes.

## Markdown

Mandatory for any text that supports Markdown, such as `.md` files, doc comments, PR descriptions, commit messages and issues.

Write one sentence per line.

## Naming

- Use the standard, widely known name for a concept whenever one exists, so its meaning is immediate.
- When working with a third-party tool or library, use the names and terms from its docs instead.
- Never use single-letter or cryptic abbreviations for variables; pick descriptive names, reusing the ones already used for the same value elsewhere in the codebase.

## Code documentation and comments

Mandatory:

- Keep them as brief as possible, straight to the point, yet descriptive.
- Public API docs hold only what clients must know to use the API.
    Never leak implementation details into them.
- Internal docs must not repeat what the code already says.
    Document only what is not obvious or details that really matter.
- Never explain implementation details, design decisions or rationale in docs or comments unless crucial, which is rare.
- Add an in-code comment if, and only if, the code is not descriptive enough on its own and cannot be refactored to make it clear.
- Tell documentation apart from notes for developers.
    Use the language's doc comment format only for what belongs in the documentation; write developer-only notes as regular comments.
