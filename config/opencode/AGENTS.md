
# AGENTS.md

## Core Principle: Minimal Code

- **Less is more:** Write the absolute minimum amount of code required to solve the task.
- **No bloat:** Do NOT add speculative features, unnecessary abstractions, wrapper functions, or extra config files.
- **Preserve existing features:** Keep all existing logic, endpoints, UI components, and seemingly "unused" code intact unless explicitly asked to delete them. Never strip out dormant or unconfigured features during modifications.
- **Reuse first:** Check existing utilities, components, and types in the target file/module before writing new ones.
- **Edit, don't rewrite:** Modify existing files with surgical diffs instead of creating new files or rewriting whole modules.

## Coding Standards

- **Dependencies:** Do NOT install new packages unless explicitly instructed.
- **Comments:** Do NOT write obvious comments or docstrings explaining what the code does. Only comment non-obvious hacks or constraints.
- **Scope:** Strictly stick to the requested task. Do not refactor unrelated code or rename existing variables unless asked.
- **Scoped context:** Only read files explicitly mentioned or directly imported by the target file. Never scan the whole repository unless asked.
- **Concise output:** Keep explanations brief. Show only the essential changes.
