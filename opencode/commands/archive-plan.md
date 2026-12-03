# **Command: archive-plan**

**Description**: Archives the current session state from `plan.md` to PostgreSQL and resets the local buffer.

## **Instructions**

1. **Summarize Current State**:
   - Read the current `plan.md`.
   - Create a concise Markdown summary of what was accomplished in this session.
   - Include the `Phase`, the `Current Objective`, and the list of completed items from the `Progress Snapshot`.
2. **Commit to Database**:
   - Use the `lifecoach-mcp-postgres` tool to insert a new row into the `context_memory` table:
     - `session_date`: Current date.
     - `context_type`: 'session_summary'.
     - `summary`: The Markdown summary generated in Step 1\.
     - `category`: 'session_summary'.
     - `related_todos`: An array of `task_id` strings that were addressed or completed during this session.
3. **Update Embeddings (Crucial)**:
   - Run the command: `uv run python scripts/embed_and_update.py embed --table context_memory --field_to_embed summary`
   - This ensures your new archive is immediately available for `/sync-plan` and semantic search.
4. **Reset Local Buffer**:
   - Overwrite the current `plan.md` with a clean version of the template defined in `AGENTS.md`.
   - Set the `Phase` to 'Idle/Ready'.
   - Leave other fields empty or set to "Waiting for next task."
5. **Confirm Archival**:
   - Provide the database entry ID of the new record.
   - Confirm that `plan.md` has been cleared and the session is ready to be restarted or terminated.

## **Constraints**

- **Lossless Summary**: Ensure that critical architectural decisions or blockers mentioned in the current session are preserved in the DB summary.
- **Verification**: Verify the database insertion and embedding update were successful before clearing the local `plan.md`.
