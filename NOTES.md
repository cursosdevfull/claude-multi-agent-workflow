# NOTES — final-tool

## What the plugin does

`final-tool` is a small **code-quality** plugin for the Express API in `course-api/`.

| Piece | Name | What it does |
|---|---|---|
| Subagent (read-only) | `list-files` | Finds every file/line that contains `console.log`. |
| Subagent (writer) | `remove-console` | Removes `console.log` from the files it is given. |
| Subagent (runner) | `run-test` | Runs `npm test` in `course-api/` and reports the result. |
| Command (workflow) | `/final-tool:improve-code-qa` | Orchestrates the three subagents (see below). |
| Skill | `logging-standards` | Rules for when `console.log` is allowed and how to remove it safely. |
| Hook | `PostToolUse` on `Edit\|Write\|MultiEdit` | Runs `hooks/scripts/check-console-log.sh`; if an edited `.js` file still contains `console.log`, it tells Claude so it can fix it. |

## How to install

From a Claude Code session:

```
/plugin marketplace add cursosdevfull/claude-multi-agent-workflow
/plugin install final-tool@my-tools
```

Then run the workflow:

```
/final-tool:improve-code-qa
```

To develop locally instead, from the repo root:

```
cd course-api && npm install && cd ..
claude --plugin-dir .
```

Use `/reload-plugins` after editing any plugin file.

## Scoping decision

- **`list-files` is read-only** (`Read, Grep, Glob`, model `sonnet`). Its job is only to find occurrences, so it cannot edit or run anything. That makes it safe to run in parallel with other work.
- **`remove-console` gets `Edit`** but no `Bash` and no `Write`: it only needs to change lines in existing files, never create files or run commands. It does not search on its own either — it receives the exact list from `list-files`, so it cannot "wander" and edit files outside that list.
- **`run-test` gets `Bash`** because it must execute `npm test`, and uses **`haiku`**: running a command and reporting pass/fail is a simple job, so a faster, cheaper model is enough. (It originally had only read tools, which meant it could not run tests at all — found while testing locally.)

## Orchestration decision (parallel vs. sequential)

1. **Parallel:** `run-test` (baseline) and `list-files` run together because they are independent — neither needs the other's output, and neither modifies files, so they cannot interfere.
2. **Sequential:** `remove-console` must wait for `list-files`, because its input *is* that list.
3. **Sequential:** the final `run-test` must wait for `remove-console`, because its purpose is to prove the edits did not break anything. Comparing it with the baseline from step 1 shows whether any failure is new.

## Local test result

Ran `/final-tool:improve-code-qa` against `course-api/`: baseline 5/5 tests passing, only `console.log` found was the allowed startup message in `server.js` (kept), final run 5/5 passing.
