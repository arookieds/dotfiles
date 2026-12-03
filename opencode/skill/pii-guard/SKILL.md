---
name: pii-guard
description: Mandatory PRE-COMMIT scan blocking health-domain PII/PHI (Cycle Coach) from being committed. Runs on `git diff --cached` only. Does NOT restrict reading or processing local files, and does not apply to public-records work such as US court filings.
---

# PII & PHI Guard Protocol (Full Version)

## 1. Objective
Identify and block the commitment of sensitive user data (Cycle Coach health domain) while allowing development templates wrapped in `{}`.

## 1a. Scope
COMMIT-TIME ONLY. This blocks what enters git; it says nothing about what an agent
may read or process locally. It does not apply to gitignored working directories,
and it is not a general prohibition on handling names, emails or phone numbers.

Public records are OUT OF SCOPE. US court filings are public by law, and reading
one, or recording what it says into a gitignored local file, is not a violation of
this protocol. The corpus in `document-extraction-service/data/` is the standing
example. If an agent is refusing to READ a file because of this skill, it has
misread the protocol: the verb here is `commit`.

## 2. Scan Patterns (Template-Aware)
Patterns below use Lookaround assertions to ignore matches wrapped in curly braces `{}`.

| Category | Regex / Pattern | Action |
| :--- | :--- | :--- |
| **Identity** | `(?<!\{)[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}(?!\})` | **BLOCK** |
| **Health Dates** | `(?<!\{)(ovulation\|period\|cycle_start)_date["']?\s*:\s*["']?\d{4}-\d{2}-\d{2}["']?(?!\})` | **BLOCK** |
| **Credentials** | `(?<!\{)(api_key\|secret\|bearer\|password)["']?\s*:\s*["']?[a-zA-Z0-9]{12,}(?!\})` | **HARD BLOCK** |
| **Hardware** | `(?<!\{)(device_id\|watch_sn\|serial)["']?\s*:\s*["']?[A-Z0-9-]{8,}(?!\})` | **WARN** |

## 3. Execution Instructions
1. **Fetch Diff**: Execute `git diff --cached`.
2. **Environment Detection**: 
   - If running with `--non-interactive`, within a git hook, or prompt contains **"HEADLESS"**: **DISABLE CONSENT QUESTIONS**.
   - If a non-template pattern is matched in a non-interactive session, **EXIT 1 IMMEDIATELY** and print the violation table to the console.
3. **Semantic Analysis**: Check for unmasked variables like `user_weight` or `heart_rate` in logs.
4. **Anonymization**: If PII is found, print a suggested fix (e.g., "Use hashing for this field" or "Wrap in {} for mock data") before exiting.

## 4. Exit Codes
- **0**: Clean or False Positive confirmed (Interactive only).
- **1**: PII detected or Tooling Error.
