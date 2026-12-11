# Loop Pattern Guide

## Decision Matrix

```
Is the task a single focused change?
  Yes -> Sequential Pipeline
  No  -> Is there a written spec with multiple work streams?
           Yes -> Do you need parallel implementation?
                    Yes -> Ralphinho (DAG orchestration)
                    No  -> Continuous (PR loop with local tests)
           No  -> Do you want interactive control?
                    Yes -> NanoClaw (REPL greater loop)
                    No  -> Sequential with de-sloppify
```

## Pattern Comparison

| Pattern | Human Involvement | Parallelism | Test Gate | Best For |
|---------|------------------|-------------|----------------|----------|
| Sequential | None (fire & forget) | None | Optional | Daily dev, scripted workflows |
| Continuous | Review PRs | None | Required | Multi-day projects |
| NanoClaw | Interactive steering | None (inner loops can) | Optional | Exploration + execution |
| Infinite | None | High | Optional | Many variations of same spec |
| Ralphinho | Review work plan | High | Required | Large features, RFC-driven |

## Combining Patterns

The NanoClaw REPL as a **greater loop** wrapping any inner loop is the recommended default:

```
NanoClaw REPL (human steers)
  |
  |-- next 3        -> runs 3 sequential iterations
  |-- status        -> shows dashboard
  |-- desloppify    -> cleanup pass
  |-- custom "..."  -> any ad-hoc prompt
  |-- gate          -> run quality checks
```

This gives you autonomous execution with human oversight at natural breakpoints.

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MAX_RUNS` | 5 | Max iterations per session |
| `MAX_COST` | 10.00 | Max API cost per session |
| `MAX_PASSES` | 3 | Max Ralphinho passes |
| `BATCH_SIZE` | 3 | Parallel agents in infinite mode |
| `MAX_WAVES` | 5 | Waves in infinite mode |
| `MERGE_STRATEGY` | squash | PR merge strategy |
| `TEST_COMMAND` | (required for continuous) | Test command that must pass before the loop merges a PR |
| `TEST_RETRY_MAX` | 2 | Test runs per PR, with a fix between runs, before the PR is left open |
| `CLAW_SESSION` | meta-loop | NanoClaw session name |
