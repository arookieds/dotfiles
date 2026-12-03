# **AGENTS.md - Developer Guidelines for Fitby**

**⚠️ SOURCE OF TRUTH**: This document is versioned and stored in the database (`public.context_memory` table, `context_type = 'agents'`). The local file is a snapshot. Always check the database for the latest version via MCP.

## **Environment Facts**

- **Database name**: `fitby` (NOT `lifecoach` — that is a separate project). All DB references below use the `fitby` database via the `lifecoach-mcp-postgres` server.
- **Shell**: Nushell (NOT bash). Avoid bash-specific constructs like `$VAR`, `&&`-chains for control flow, `$()` command substitution. Prefer `just` recipes and standalone scripts when possible.
- **MVP = Prod**: There is no separate staging environment. The `mvp` Tofu env, the `mvp` Atlas migration chain, and what some docs call "staging" are all the live production deployment. A real staging tier will be introduced when user scale justifies it (≥ a few hundred users).
- **Worktree layout**:
  - `~/dev/products/fitby/` — main worktree, always on `main`, stable.
  - `~/dev/products/fitby-work/` — topic-branch worktrees. Create a worktree per active topic branch so `main` is never busy.

## **Context & Token Management (Optimization Layer)**

1. **Prioritize `plan.md` for Active State**: Always check the last 3–5 lines of `plan.md` at the start of every turn to ensure task alignment.
2. **Use Postgres via MCP**: Use the `lifecoach-mcp-postgres` server (pointing at the `fitby` database) to query `public.todos` and `public.context_memory`. Preferred over re-reading long chat histories.
3. **Embed & Archive**: Use `scripts/embed_and_update.py` after updates to keep semantic search accurate.
4. **Keep it Lean**: If `plan.md` grows too large, summarize the completed parts into `context_memory` (`context_type='session_summary'`) and clear those lines from the file.
5. **Cache Preservation**: Avoid changing the order of attached files mid-session for prefix-cache hits.

### **`plan.md` Template**

- **Phase**: [e.g., Initialization, Feature Dev, Debugging]
- **Current Objective**: [Single sentence goal]
- **Next 3 Steps**: `1. [Action] → 2. [Action] → 3. [Verification]`
- **Progress Snapshot**: [Brief list of what was just changed]

## **Task & Ticket Tracking**

Fitby uses **three** systems in sync. Every new ticket lives in all three; every status change lives in at least two.

### **1. Jira (`FITBY` space) — source of truth for humans**
- Human-readable board, sprints, releases, assignments.
- **Ticket keys**: `FITBY-XX`. This is the canonical identifier.
- Statuses: `To Do`, `In Progress`, `In Review`, `Done`.
- **Transition rules**:
  - Move to `In Progress` **in Jira AND the DB** the moment you start coding against a ticket.
  - Move to `Done` after the PR merges, with `fixVersion` attached.
  - Never leave a ticket `To Do` while it has active commits.
- Releases: one Jira version per tagged release (e.g. `v0.7.8`), marked `Released`.

### **2. `public.todos` (DB) — source of truth for embeddings/semantic search**
- `task_id` (varchar) — **must equal the Jira key** (e.g. `FITBY-80`). Legacy values (`FB-2026-XXX`, `TASK-2026-XXX`, `BUG-2026-XXX`) are grandfathered but no new ticket uses them.
- Status enum: `pending`, `in_progress`, `completed`, `cancelled` (mapped to Jira: `To Do`, `In Progress`, `Done`, `Done`).
- Priority: `low`, `medium`, `high` (+ `critical` for Jira `Highest`).
- `embedding` is `NOT NULL`. For new rows use a zero vector: `(SELECT array_agg(0)::vector(768) FROM generate_series(1,768))`. Backfill with `scripts/embed_and_update.py embed --table todos --field_to_embed title`.
- `related_todos` (_varchar) stores cross-references to other `task_id`s.

### **3. GitHub Issues — DEPRECATED for new tickets**
- Do **not** create new GitHub issues. Use Jira + DB only.
- Existing open GitHub issues (#77 onward) remain linked to Jira via a mirror created during the cutover; close them when the underlying Jira ticket closes.
- Code and PR bodies **do not** reference `#NN` GitHub issue numbers for new work — they reference Jira keys.

### **`public.context_memory` (DB) — long-term context**
- `context_type` values: `session_summary`, `decision`, `agents`, etc.
- `related_todos` (_varchar) — array of task_ids.
- `session_date` is `NOT NULL` — always set it.
- `embedding` nullable; backfill via `scripts/embed_and_update.py`.

## **Version Management**

When a PR changes behaviour, bump the version **locally** before opening the PR. Three files must move together:

```
pyproject.toml                         # [project] version
services/api/pyproject.toml            # [project] version
services/webapp/Cargo.toml             # [package] version
```

After bumping, run `uv lock` and `cargo update --workspace -p fitby-webapp` so `uv.lock` and `Cargo.lock` are in sync. `CACHE_VERSION` on the webapp auto-derives from `Cargo.toml` via `env!("CARGO_PKG_VERSION")` — no manual step.

Semver: patch for bug fixes, minor for features. No major bumps until post-v1.0.

## **Release Process** (after PR merges to `main`)

1. Pull the merge commit: `git checkout main && git pull origin main`.
2. Create a **lightweight** tag (NOT annotated, so GitHub shows the Verified badge on the tag): `git tag vX.Y.Z && git push origin vX.Y.Z`.
3. Create a GitHub Release with release notes (`gh release create`).
4. Mark the Jira version `Released` (and create it first if it doesn't exist).
5. Attach `fixVersion = vX.Y.Z` to every ticket landed in the release, transition them `Done`, add a comment linking the PR and tag.
6. Mark the corresponding `todos` rows `completed` with `completed_at = NOW()`.
7. Delete local and remote topic branch.

## **Git Workflow**

### **Branching**
- **main**: protected, production-ready. Never commit directly.
- **topic/`FITBY-XX-slug`**: feature branches created from `main`. One branch per atomic unit of work (or the PR evolves to cover multiple related tickets — that's fine, note all keys in the commits).
- No `dev` / integration branch. Topic → PR → main.

### **Commits**
- Conventional Commits: `type(scope): description FITBY-XX [FITBY-YY ...]`.
- Jira keys in the commit message subject trigger the GitHub ↔ Jira integration (links commits to tickets).
- Use the `conventional-commits` skill for every commit (enforces review + consent).

### **PRs**
- Title: the same conventional-commit subject.
- Body references Jira keys with `Addresses FITBY-XX` (NOT `Closes #NN`, which is GitHub-issue syntax we no longer use).
- Keep the PR description updated as scope evolves (list every ticket + every side-fix).
- Address every Codex review comment — even P2s. Mark each one with a `Resolved.` reply after pushing the fix.

### **Absolute rules**
- ❌ **Never** `git commit`, `git push`, `git merge`, or create PRs without explicit user instruction.
- ❌ **Never** read `.env` files (PII-Guard enforces this).
- ❌ **Never** force-push `main` or shared tags.
- ✅ Always create topic branches from `main`, not from another topic branch.

## **Schema & Migrations**

- **Source of truth**: `schema/*.sql` files, managed by Atlas declarative workflow.
- **Workflow**: edit `schema/`, run `just atlas-diff local` to generate a migration, review the SQL diff, run `just atlas-apply` locally, then let CI propose the migration for `mvp` via PR automation.
- **Destructive changes** (DROP COLUMN, DROP TABLE, TRUNCATE, incompatible type changes) **must be approved manually** and — when possible — split into add → backfill → drop over multiple deployments.
- Schema changes never go in without explicit user approval of the SQL diff.
- Migration files under `migrations/mvp/` are authoritative and edited by Atlas. If you hand-edit one (e.g. to add a backfill UPDATE), re-hash with `atlas migrate hash`.

## **Secrets & Sensitive Data**

- Runtime secrets (SMTP creds, OpenAI key, DB passwords, etc.) live in **OCI Vault**, provisioned by Tofu.
- `.env` on the host holds **OCIDs** of vault secrets, never plaintext values.
- Services fetch secret values via:
  - Rust webapp → OCI KMS/Vault directly (it holds the API key material).
  - Python API → via the webapp's `/internal/vault/secret/:ocid` endpoint, which enforces an **explicit OCID allowlist**. No generic secret readers.
- Migration of existing secrets out of `.env` is tracked by **FITBY-78**.

## **Core Utilities & Commands**

### **Semantic Search & Embeddings**
- **Update embeddings**: `uv run python scripts/embed_and_update.py embed --table <table> --field_to_embed <field>`
  - Uses local Ollama `nomic-embed-text`, 768-dim vectors.
- **Search context**: `uv run python scripts/semantic_search.py "query"`
  - Searches `context_memory`, `todos`, `architectural_decisions`, `agent_knowledge_base`, `schema_management_notes`.

### **Just Recipes**
- **Quality**: `just format`, `just lint`, `just typecheck`.
- **Tests**: `just tests` (full), `just tests -k <name>` (filtered).
- **Database**: `just db-up`, `just atlas-diff local`, `just atlas-apply`, `just db-init`.
- **Local compose**: `just local-down ; just local-prepare ; just local-up`.

### **Terminal commands to verify a push**
```nu
# Rust (SSR + WASM)
cd services/webapp
cargo check --features ssr --no-default-features
cargo check --features hydrate --no-default-features --target wasm32-unknown-unknown

# Python
cd services/api
uv run pytest tests/ -q

# Monorepo quality
cd ../..
just lint; just typecheck; just format
```

## **Code Style**

### **Python (FastAPI / SQLModel / sqlx-core)**
- Imports: Standard → Third-party → Local. One import per line.
- Type hints mandatory on all public functions.
- Ruff formatter, 88 columns (`just format` before commit).
- Models: SQLModel for ORM (`src/database/schema.py`), plain Pydantic for API schemas (`src/models/`). `Relationship(back_populates=...)`.
- Async everywhere for I/O.

### **Rust (Leptos / Axum / sqlx)**
- `cargo fmt` before commit. Clippy clean (no `#[allow]` without justification).
- Long-form prose / multi-paragraph comments for non-obvious logic; single-line for everything else. Avoid banner comments like `// ===== X =====`.
- `pub` only when actually needed; prefer `pub(crate)` / `pub(super)`.

### **General**
- User-facing prose is **always** generated by the LLM synthesizer, never hardcoded (see `plan.md` Core Principles).
- Log at `info` for business events, `debug` for verbose, `warn` for recoverable, `error` for bugs. Never log plaintext PII.
- Comments explain *why*, not *what*.

**When in doubt, check existing code in `services/` or query the database via `lifecoach-mcp-postgres`.**
