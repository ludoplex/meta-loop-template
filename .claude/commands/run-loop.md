# Run Autonomous Loop

Parse the following from $ARGUMENTS:
1. loop_type — one of: sequential, continuous, nanoclaw, infinite, ralphinho (default: sequential)
2. max_runs — integer (default: 5)

## Execution

1. Read PROJECT_SPEC.md for the current project spec
2. Read HARNESS.md for the harness configuration
3. Read SHARED_TASK_NOTES.md for progress from prior iterations (if exists)
4. Read .meta-loop/iteration-count.txt for current iteration number

Based on the spec's work streams and task notes progress:

5. Identify the NEXT work item that hasn't been completed
6. Execute one iteration of the selected loop pattern:

### Sequential
- Implement the work item with TDD
- Run de-sloppify cleanup pass
- Run all quality gates from HARNESS.md
- Commit with conventional message

### Continuous
- Create branch continuous-loop/iteration-{N}
- Implement the work item
- De-sloppify
- Run quality gates
- Commit and create PR

### NanoClaw
- Report the current state and next work item
- Wait for user direction in the REPL session
- Execute as directed

7. Update SHARED_TASK_NOTES.md with:
   - What was done
   - What succeeded/failed
   - What's next
8. Increment .meta-loop/iteration-count.txt
