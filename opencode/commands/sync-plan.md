# **Command: sync-plan**

**Description**: Synchronizes the AI session state with the active plan and the PostgreSQL backend.

## **Instructions**

1. **Initialize Context**:
   - Read `AGENTS.md` to refresh the "Context & Token Management" rules and DB schema details.
   - Locate `plan.md` in the root directory. If it doesn't exist, create it using the template defined in `AGENTS.md`.
2. **Query PostgreSQL State**:
   - Use the `lifecoach-mcp-postgres` tool to perform the following checks:
     - **Active Tasks**: Query the `todos` table for tasks with `status = 'in_progress'`.
     - **Recent History**: Query `context_memory` for the most recent entry where `context_type = 'session_summary'`.
     - **Recent Decisions**: Check for any `context_type = 'decision'` entries created in the last 24 hours.
3. **Update plan.md**:
   - **Phase**: Update based on the nature of the active tasks.
   - **Current Objective**: Derive from the highest priority `in_progress` todo.
   - **Next 3 Steps**:
     1. Map the immediate next sub-task from `todos`.
     2. Define the technical action (e.g., "Update src/agents/coach.py").
     3. Define the verification step (e.g., "Run just test \-k test_coach").
   - **Progress Snapshot**: List the last 2-3 completed `task_id`s found in the database.
4. **Confirm Alignment**:
   - Briefly state: "State synchronized with PostgreSQL. Current objective is [Objective]. Ready to proceed with Step 1."

## **Constraints**

- **Do not** hallucinate task IDs. Only use `task_id` values found in the `todos` table.
- **Do not** create a plan that contradicts the `Branch Strategy` in `AGENTS.md`. Check the current git branch before finalizing.
