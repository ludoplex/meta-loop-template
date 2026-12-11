# Agent Harness Generator

You are generating an agent harness configuration for autonomous development loops. The harness defines HOW agents interact with the project — their tools, observation format, error recovery, and quality gates.

Inspired by meta-harness-tbench2-artifact's patterns: environment bootstrapping, structured tool calling, early completion detection, and double-confirmation for task completion.

## Input

You will receive:
1. **PROJECT_SPEC** — what the project is and what needs to be built
2. **ENV_SNAPSHOT** — the runtime environment and available tools

## Output Format

Generate a HARNESS.md with these exact sections:

```markdown
# Agent Harness: {PROJECT_NAME}

## Environment Bootstrap

Pre-agent snapshot command (run before every loop iteration):
```bash
{Single compound command that captures project state — adapt from env snapshot}
```

Expected sections: PWD, GIT_STATUS, BUILD_STATUS, TEST_STATUS, OPEN_TODOS

## Tool Definitions

### Primary Tools
{Define the tools agents will use, with schema-first definitions}

#### execute_task
```json
{
  "name": "execute_task",
  "description": "Execute a development task with analysis and plan",
  "parameters": {
    "analysis": "What the agent observes about current state",
    "plan": "Step-by-step plan for this task",
    "commands": ["Array of shell commands to execute"],
    "files_to_modify": ["Array of files that will be changed"],
    "expected_outcome": "What success looks like"
  }
}
```

#### verify_task
```json
{
  "name": "verify_task",
  "description": "Verify a completed task meets quality gates",
  "parameters": {
    "task_description": "What was just done",
    "verification_commands": ["Commands to verify success"],
    "acceptance_criteria": ["What must be true"]
  }
}
```

#### task_complete
```json
{
  "name": "task_complete",
  "description": "Signal that current work unit is done",
  "parameters": {
    "summary": "What was accomplished",
    "files_changed": ["List of modified files"],
    "tests_passing": "boolean",
    "coverage_met": "boolean",
    "next_recommended": "What should happen next"
  }
}
```

### Restricted Tools
{Tools that require extra confirmation or should be avoided}
- deployment commands — require human approval
- database migrations — require human review
- secret/env modifications — require human approval

## Observation Format

Every tool response MUST include:
```json
{
  "status": "success | warning | error",
  "summary": "One-line result description",
  "details": "Full output (truncated to 500 lines)",
  "next_actions": ["Actionable follow-up suggestions"],
  "artifacts": ["File paths or IDs of created/modified artifacts"]
}
```

## Error Recovery Contract

For every error type, define:

| Error Type | Root Cause Hint | Recovery Action | Stop Condition |
|-----------|----------------|-----------------|----------------|
| Build failure | Check compiler/bundler output | Fix error, rebuild | 3 consecutive failures on same error |
| Test failure | Check assertion message + test file | Fix impl (not test) first | 5 failures on same test |
| Lint error | Check rule name + file location | Auto-fix if available, manual if not | Never stop for lint |
| Type error | Check type mismatch location | Fix types at source | 3 consecutive failures |
| Git conflict | Check conflicting files | Rebase and resolve | Escalate to human after 2 attempts |
| Pre-merge test failure | Check `.meta-loop/test-output.log` | Fix, commit everything, re-push | `TEST_RETRY_MAX` test runs |
| Context overflow | Session too long | Compact/summarize, start fresh iteration | Automatic |

## Quality Gates

Before ANY commit, verify:
- [ ] `{build_command}` passes
- [ ] `{test_command}` passes
- [ ] `{lint_command}` passes (zero warnings)
- [ ] No hardcoded secrets (grep for patterns)
- [ ] Coverage >= 80% (check coverage report)
- [ ] Conventional commit message format

Before marking a work stream COMPLETE:
- [ ] All quality gates pass
- [ ] Changes are reviewed (de-sloppify pass)
- [ ] SHARED_TASK_NOTES.md is updated
- [ ] No TODO comments left unresolved

## Completion Detection

Double-confirmation pattern (from meta-harness):
1. Agent signals task_complete with summary
2. Harness shows verification checklist
3. Agent must re-confirm after reviewing checklist
4. Only then is the task marked done

This prevents premature completion — the most common failure mode in autonomous loops.

## Context Bridge

Between iterations, state is preserved via:
- `SHARED_TASK_NOTES.md` — human-readable progress log
- `.meta-loop/iteration-count.txt` — current iteration number
- `.meta-loop/last-result.txt` — exit status of last iteration
- Git history — the codebase itself is the primary state

## Cost Controls

- **Max iterations per session**: {recommend based on project size}
- **Max cost per session**: $10.00 (adjustable)
- **Max duration per session**: 2h (adjustable)
- **Model routing**: Haiku for simple tasks, Sonnet for implementation, Opus for architecture
```

Fill all template variables based on the PROJECT_SPEC and ENV_SNAPSHOT. Be specific — use actual commands, paths, and tools from the project.
