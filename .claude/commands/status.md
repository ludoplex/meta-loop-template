# Loop Status

Report the current state of the autonomous development loop:

1. Read PROJECT_SPEC.md — summarize project and total work streams
2. Read SHARED_TASK_NOTES.md — summarize completed vs remaining work
3. Read .meta-loop/iteration-count.txt — show iteration count
4. Read .meta-loop/active-loop.txt — show active loop type
5. Run git log --oneline -10 — show recent commits
6. Run the project's test command — show test status
7. Run the project's build command — show build status

Present a concise dashboard:

```
Project:     {name}
Loop:        {type} — iteration {N}
Progress:    {completed}/{total} work items
Build:       {pass/fail}
Tests:       {pass/fail} ({coverage}%)
Last commit: {message} ({time ago})

Completed:
  - {item 1}
  - {item 2}

In Progress:
  - {current item}

Remaining:
  - {item N}
  - {item N+1}
```
