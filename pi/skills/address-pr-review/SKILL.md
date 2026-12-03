---
name: address-pr-review
description: Evaluate the review comments of a GitHub PR and plan how to resolve them, one commit per issue, executing only once the user confirms. Use when given a PR or comment references and asked to address, fix or resolve review comments.
---

# Address PR review comments

The user gives either a PR, to address all its comments, or references to particular comments, to address only those.

## Evaluate

Read the comments with `gh-pr-comments`.
Check each one against the code, as a reviewer may be wrong or may have missed changes already on the branch.
Classify it as:

- Valid: it can be addressed.
- Not addressable: valid, but without a viable fix; explain why.
- False, incorrect or misleading: explain why, with evidence from the code.

## Plan

Present the plan, then stop until the user confirms it:

- For each comment: its location, a short summary, the classification and the reasoning.
- For each addressable comment: the planned change and its commit title.

Never suggest how to reply to a comment.
Replying is up to the user, based on the evaluation.

## Execute

Only after the user confirms, and only for what they approved.
Fix each issue or bug in its own commit on top of the branch.
Afterwards, list each comment with the commit addressing it.
