#!/usr/bin/env bash
# loops/controller.sh — Greater loop controller
# Configures and launches the selected loop pattern.
# Can be sourced (configure_loop) or run directly (interactive selection).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

configure_loop() {
    local target_dir="$1"
    local pattern="$2"
    local spec_file="$3"

    local meta_dir="$target_dir/.meta-loop"
    echo "$pattern" > "$meta_dir/active-loop.txt"

    # Generate the run script based on pattern
    local run_script="$target_dir/loops/run.sh"

    case "$pattern" in
        sequential)
            generate_sequential "$target_dir" "$spec_file" "$run_script"
            ;;
        continuous)
            generate_continuous "$target_dir" "$spec_file" "$run_script"
            ;;
        nanoclaw)
            generate_nanoclaw "$target_dir" "$spec_file" "$run_script"
            ;;
        infinite)
            generate_infinite "$target_dir" "$spec_file" "$run_script"
            ;;
        ralphinho)
            generate_ralphinho "$target_dir" "$spec_file" "$run_script"
            ;;
    esac

    chmod +x "$run_script"
    echo -e "  ${GREEN}Loop configured: $pattern${NC}"
    echo -e "  ${GREEN}Run script: $run_script${NC}"
    if [[ "$pattern" == "continuous" ]]; then
        echo -e "  ${YELLOW}Set the test command that gates each merge: TEST_COMMAND=\"make test\" ./loops/run.sh${NC}"
    fi
}

generate_sequential() {
    local target_dir="$1"
    local spec_file="$2"
    local run_script="$3"

    cat > "$run_script" << 'OUTER_EOF'
#!/usr/bin/env bash
# Sequential Pipeline — chain of claude -p steps per iteration
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
META_DIR="$PROJECT_DIR/.meta-loop"

MAX_RUNS="${MAX_RUNS:-5}"
MAX_COST="${MAX_COST:-10.00}"

cd "$PROJECT_DIR"

iteration=$(cat "$META_DIR/iteration-count.txt" 2>/dev/null || echo "0")

for ((i=1; i<=MAX_RUNS; i++)); do
    iteration=$((iteration + 1))
    echo ""
    echo "══════════════════════════════════════════════"
    echo " Iteration $iteration (run $i of $MAX_RUNS)"
    echo "══════════════════════════════════════════════"

    # Step 1: Environment snapshot
    echo "[1/5] Bootstrapping environment..."
    source "$SCRIPT_DIR/snapshot.sh"
    take_snapshot "$PROJECT_DIR"

    # Step 2: Implement
    echo "[2/5] Implementing..."
    claude -p "Read PROJECT_SPEC.md for the project spec.
Read HARNESS.md for harness configuration.
Read SHARED_TASK_NOTES.md for progress (if it exists).
Read .meta-loop/env-snapshot.txt for environment state.

This is iteration $iteration. Identify the next uncompleted work item from the spec's work streams.
Implement it using TDD: write test first, then implement, then verify.
Follow all constraints in HARNESS.md.
Do NOT create documentation files unless the spec requires it."

    # Step 3: De-sloppify
    echo "[3/5] De-sloppifying..."
    claude -p "Review all uncommitted changes (git diff).
Remove: tests that test language features, redundant type checks, debug statements, commented-out code, unused imports.
Keep: all business logic tests, meaningful error handling.
Run the test suite after cleanup. Fix anything that breaks."

    # Step 4: Quality gates
    echo "[4/5] Running quality gates..."
    claude -p "Read HARNESS.md for the quality gate checklist.
Run every check listed. Fix any failures.
If a check fails 3 times on the same error, stop and report the blocker.
Do not add new features — only fix quality issues."

    # Step 5: Commit + update notes
    echo "[5/5] Committing..."
    claude -p "If there are meaningful changes:
1. Create a conventional commit (feat/fix/refactor/test/chore)
2. Update SHARED_TASK_NOTES.md with:
   - What was done in iteration $iteration
   - What succeeded and failed
   - What the next iteration should focus on
3. Stage and commit SHARED_TASK_NOTES.md separately as 'chore: update task notes'

If there are no changes, update SHARED_TASK_NOTES.md noting that iteration $iteration found no remaining work."

    echo "$iteration" > "$META_DIR/iteration-count.txt"

    # Check for completion signal
    if grep -q "ALL_WORK_STREAMS_COMPLETE" "$PROJECT_DIR/SHARED_TASK_NOTES.md" 2>/dev/null; then
        echo ""
        echo "All work streams complete. Stopping loop."
        break
    fi
done

echo ""
echo "Sequential loop finished after $iteration iterations."
OUTER_EOF
}

generate_continuous() {
    local target_dir="$1"
    local spec_file="$2"
    local run_script="$3"

    cat > "$run_script" << 'OUTER_EOF'
#!/usr/bin/env bash
# Continuous PR Loop — one PR per iteration, merged only if local tests pass
# Usage: TEST_COMMAND="make test" ./loops/run.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
META_DIR="$PROJECT_DIR/.meta-loop"

MAX_RUNS="${MAX_RUNS:-10}"
MERGE_STRATEGY="${MERGE_STRATEGY:-squash}"
TEST_COMMAND="${TEST_COMMAND:-}"
TEST_RETRY_MAX="${TEST_RETRY_MAX:-2}"
TEST_LOG="$META_DIR/test-output.log"

if [[ -z "$TEST_COMMAND" ]]; then
    echo "TEST_COMMAND is not set. This loop merges PRs, so it needs a test command." >&2
    echo "Example: TEST_COMMAND=\"make test\" ./loops/run.sh" >&2
    exit 2
fi

cd "$PROJECT_DIR"

# Run the tests on exactly what is committed. Output goes to $TEST_LOG.
tests_pass() {
    local dirty
    dirty="$(git status --porcelain -- . ':!.meta-loop')"   # .meta-loop holds this loop's own state
    if [[ -n "$dirty" ]]; then
        printf 'Uncommitted files, so the PR is not what would be tested:\n%s\n' "$dirty" | tee "$TEST_LOG"
        return 1
    fi
    bash -c "$TEST_COMMAND" 2>&1 | tee "$TEST_LOG"
}

BASE_BRANCH="$(git branch --show-current)"
iteration=$(cat "$META_DIR/iteration-count.txt" 2>/dev/null || echo "0")

for ((i=1; i<=MAX_RUNS; i++)); do
    iteration=$((iteration + 1))
    BRANCH="continuous-loop/iteration-$iteration"

    echo ""
    echo "══════════════════════════════════════════════"
    echo " Iteration $iteration — branch: $BRANCH"
    echo "══════════════════════════════════════════════"

    # Ensure we're on base branch and up to date
    git checkout "$BASE_BRANCH"
    git pull --ff-only origin "$BASE_BRANCH" 2>/dev/null || true
    git checkout -b "$BRANCH"

    # Snapshot
    source "$SCRIPT_DIR/snapshot.sh"
    take_snapshot "$PROJECT_DIR"

    # Implement
    echo "[1/4] Implementing..."
    claude -p "Read PROJECT_SPEC.md, HARNESS.md, SHARED_TASK_NOTES.md, .meta-loop/env-snapshot.txt.
Iteration $iteration. Implement the next uncompleted work item with TDD.
Follow all harness constraints."

    # De-sloppify + quality gates
    echo "[2/4] Cleaning up..."
    claude -p "De-sloppify all changes. Then run every quality gate from HARNESS.md. Fix failures."

    # Commit and push
    echo "[3/4] Committing and pushing..."
    claude -p "Create a conventional commit with every change, so that git status is clean. Push to origin with: git push -u origin $BRANCH"

    # Create PR
    echo "[4/4] Creating PR..."
    PR_URL="$(gh pr create --base "$BASE_BRANCH" --head "$BRANCH" \
        --title "loop: iteration $iteration" \
        --body "Autonomous loop iteration $iteration. See SHARED_TASK_NOTES.md for details." \
        --label "loop:iteration" 2>/dev/null || echo '')"

    if [[ -n "$PR_URL" ]]; then
        echo "PR created: $PR_URL"

        # Local test gate. No hosted CI runs.
        test_attempts=0
        while [[ $test_attempts -lt $TEST_RETRY_MAX ]]; do
            echo "Running tests: $TEST_COMMAND"
            tested_commit="$(git rev-parse HEAD)"
            if tests_pass; then
                echo "Tests passed. Merging $tested_commit..."
                # Refuses to merge if the PR head is not the commit that was tested
                gh pr merge "$BRANCH" --"$MERGE_STRATEGY" --delete-branch --match-head-commit "$tested_commit"
                break
            else
                test_attempts=$((test_attempts + 1))
                if [[ $test_attempts -lt $TEST_RETRY_MAX ]]; then
                    echo "Tests failed. Auto-fix attempt $test_attempts..."
                    claude -p "The local test gate failed for this PR. Read .meta-loop/test-output.log for the output.
The test command is: $TEST_COMMAND
Fix the issues, commit every change, and push."
                else
                    echo "Tests still fail after $test_attempts runs. Not merged: $PR_URL"
                fi
            fi
        done
    fi

    # Update notes
    claude -p "Update SHARED_TASK_NOTES.md with iteration $iteration results."
    git add SHARED_TASK_NOTES.md && git commit -m "chore: update task notes" && git push 2>/dev/null || true

    echo "$iteration" > "$META_DIR/iteration-count.txt"

    # Return to base
    git checkout "$BASE_BRANCH"
    git pull --ff-only origin "$BASE_BRANCH" 2>/dev/null || true

    # Completion check
    if grep -q "ALL_WORK_STREAMS_COMPLETE" "$PROJECT_DIR/SHARED_TASK_NOTES.md" 2>/dev/null; then
        echo "All work streams complete."
        break
    fi
done

echo "Continuous loop finished after $iteration iterations."
OUTER_EOF
}

generate_nanoclaw() {
    local target_dir="$1"
    local spec_file="$2"
    local run_script="$3"

    cat > "$run_script" << 'OUTER_EOF'
#!/usr/bin/env bash
# NanoClaw Greater Loop — interactive REPL wrapping autonomous inner loops
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
META_DIR="$PROJECT_DIR/.meta-loop"
SESSION_NAME="${CLAW_SESSION:-meta-loop}"

cd "$PROJECT_DIR"

echo "══════════════════════════════════════════════"
echo " NanoClaw Greater Loop"
echo " Session: $SESSION_NAME"
echo "══════════════════════════════════════════════"
echo ""
echo "Commands:"
echo "  next         — Run next sequential iteration"
echo "  next N       — Run N sequential iterations"
echo "  status       — Show loop status dashboard"
echo "  desloppify   — Run cleanup pass on current changes"
echo "  spec         — Review/edit project spec"
echo "  harness      — Review/edit harness config"
echo "  notes        — View/edit SHARED_TASK_NOTES.md"
echo "  gate         — Run quality gates manually"
echo "  commit       — Commit current changes"
echo "  pr           — Create PR from current branch"
echo "  custom       — Enter a custom prompt for claude -p"
echo "  exit         — Exit the greater loop"
echo ""

# Pre-load context
CONTEXT="You are operating within a NanoClaw greater loop session for project at $PROJECT_DIR.
Read PROJECT_SPEC.md for the spec. Read HARNESS.md for harness config. Read SHARED_TASK_NOTES.md for progress."

while true; do
    read -rp "meta-loop> " cmd args

    case "$cmd" in
        next)
            runs="${args:-1}"
            echo "Running $runs sequential iteration(s)..."
            MAX_RUNS="$runs" bash "$SCRIPT_DIR/sequential.sh" 2>&1
            ;;
        status)
            claude -p "$CONTEXT
Show a concise status dashboard: project name, iteration count, completed/remaining work items, build status, test status, last commit."
            ;;
        desloppify)
            claude -p "Review all uncommitted changes in $PROJECT_DIR.
Remove test slop, debug statements, commented code, unused imports. Keep business logic. Run tests after."
            ;;
        spec)
            ${EDITOR:-vi} "$PROJECT_DIR/PROJECT_SPEC.md"
            ;;
        harness)
            ${EDITOR:-vi} "$PROJECT_DIR/HARNESS.md"
            ;;
        notes)
            ${EDITOR:-vi} "$PROJECT_DIR/SHARED_TASK_NOTES.md"
            ;;
        gate)
            claude -p "$CONTEXT
Run every quality gate from HARNESS.md. Report pass/fail for each. Fix nothing — report only."
            ;;
        commit)
            claude -p "Create a conventional commit for all staged and unstaged changes in $PROJECT_DIR. Update SHARED_TASK_NOTES.md."
            ;;
        pr)
            claude -p "Create a PR from the current branch. Use gh pr create. Include summary from SHARED_TASK_NOTES.md."
            ;;
        custom)
            read -rp "prompt> " custom_prompt
            claude -p "$CONTEXT
$custom_prompt"
            ;;
        exit|quit|q)
            echo "Exiting greater loop."
            break
            ;;
        "")
            continue
            ;;
        *)
            echo "Unknown command: $cmd"
            echo "Commands: next, status, desloppify, spec, harness, notes, gate, commit, pr, custom, exit"
            ;;
    esac
    echo ""
done
OUTER_EOF
}

generate_infinite() {
    local target_dir="$1"
    local spec_file="$2"
    local run_script="$3"

    cat > "$run_script" << 'OUTER_EOF'
#!/usr/bin/env bash
# Infinite Agentic Loop — parallel spec-driven generation
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

BATCH_SIZE="${BATCH_SIZE:-3}"
MAX_WAVES="${MAX_WAVES:-5}"

cd "$PROJECT_DIR"

echo "Infinite Agentic Loop — batch size: $BATCH_SIZE, max waves: $MAX_WAVES"

claude -p "You are an orchestrator running an infinite agentic loop.

Read PROJECT_SPEC.md for the full specification.
Read HARNESS.md for agent constraints.
Read SHARED_TASK_NOTES.md for progress.

Deploy up to $BATCH_SIZE parallel sub-agents (using the Agent tool). Each agent should:
1. Receive the full spec
2. Get a unique work assignment (different work stream or different aspect)
3. Get a unique iteration number to prevent conflicts
4. Follow all harness constraints

Run up to $MAX_WAVES waves. After each wave, update SHARED_TASK_NOTES.md.
Stop when all work streams are complete or context is low."
OUTER_EOF
}

generate_ralphinho() {
    local target_dir="$1"
    local spec_file="$2"
    local run_script="$3"

    cat > "$run_script" << 'OUTER_EOF'
#!/usr/bin/env bash
# Ralphinho — RFC-driven DAG orchestration
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

MAX_PASSES="${MAX_PASSES:-3}"

cd "$PROJECT_DIR"

echo "Ralphinho DAG Orchestration — max passes: $MAX_PASSES"

claude -p "You are a Ralphinho-style orchestrator running RFC-driven DAG orchestration.

Read PROJECT_SPEC.md as the RFC document.
Read HARNESS.md for agent constraints and quality gates.
Read SHARED_TASK_NOTES.md for progress.

PHASE 1 — DECOMPOSITION:
Break the spec into work units with:
- id (kebab-case)
- name
- description
- dependencies (other unit IDs)
- acceptance criteria
- tier: trivial | small | medium | large

PHASE 2 — DAG EXECUTION:
For each DAG layer (units with resolved dependencies):
- Launch parallel agents per unit (using Agent tool with isolation: worktree)
- Each unit goes through a quality pipeline based on its tier:
  - trivial: implement → test
  - small: implement → test → review
  - medium: research → plan → implement → test → review
  - large: research → plan → implement → test → review → final-review

PHASE 3 — MERGE QUEUE:
For completed units:
- Rebase onto main
- Run all quality gates
- If conflict: capture context, re-queue for next pass
- If pass: fast-forward main

Run up to $MAX_PASSES passes to handle evicted units.
Update SHARED_TASK_NOTES.md after each pass."
OUTER_EOF
}

# ── Direct execution mode ──
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo -e "${BOLD}Loop Controller${NC}"
    echo ""
    echo "Select loop pattern:"
    echo "  1) sequential    2) continuous    3) nanoclaw"
    echo "  4) infinite      5) ralphinho"
    echo ""
    read -rp "Choice [1-5]: " choice
    case "$choice" in
        1) pattern="sequential" ;;
        2) pattern="continuous" ;;
        3) pattern="nanoclaw" ;;
        4) pattern="infinite" ;;
        5) pattern="ralphinho" ;;
        *) echo "Invalid"; exit 1 ;;
    esac

    configure_loop "$PROJECT_DIR" "$pattern" "$PROJECT_DIR/PROJECT_SPEC.md"
    echo ""
    echo -e "Run: ${BOLD}./loops/run.sh${NC}"
fi
