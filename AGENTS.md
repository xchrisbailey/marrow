# Marrow Workflow Rules

## Branching and Pull Requests

Do all new work on a fresh branch created from up-to-date `main`, and deliver it through a pull request into `main`. Commit directly to `main` only when the user explicitly requests it.

### Single-step changes
1. Create a descriptive branch from `main` (e.g. `feat/<topic>`, `fix/<topic>`, `refactor/<topic>`, `chore/<topic>`).
2. Make scoped commits on that branch.
3. Verify `blood check`, `blood test`, and `blood lint src/` pass cleanly.
4. Push the branch and open a pull request targeting `main`.

### Multi-step / phased work
1. Create an integration branch from `main` (e.g. `feat/<epic>` or `refactor/<epic>`).
2. Execute each phase or sub-task on its own branch branched from the integration branch, verify each phase, and merge it into the integration branch.
3. Once all phases are merged into the integration branch and full verification (`blood check`, `blood test`, `blood lint src/`) passes, push the integration branch and open a single pull request targeting `main`.

## Architecture Guardrails
- Keep `marrow.util` (`src/util/`) a zero-dependency leaf namespace (no `marrow.*` imports).
- Keep the `marrow.*` namespace dependency graph strictly acyclic (DAG).
