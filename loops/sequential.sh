#!/usr/bin/env bash
# loops/sequential.sh — Standalone sequential pipeline
# Can be called by controller or run directly.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
META_DIR="$PROJECT_DIR/.meta-loop"

MAX_RUNS="${MAX_RUNS:-5}"

cd "$PROJECT_DIR"

iteration=$(cat "$META_DIR/iteration-count.txt" 2>/dev/null || echo "0")

for ((i=1; i<=MAX_RUNS; i++)); do
    iteration=$((iteration + 1))
    echo ""
    echo "══════════════════════════════════════════════"
    echo " Sequential Iteration $iteration (run $i of $MAX_RUNS)"
    echo "══════════════════════════════════════════════"

    # Snapshot
    source "$SCRIPT_DIR/snapshot.sh"
    take_snapshot "$PROJECT_DIR"

    # Implement
    echo "[1/4] Implementing next work item..."
    claude -p "Read PROJECT_SPEC.md, HARNESS.md, SHARED_TASK_NOTES.md (if exists), .meta-loop/env-snapshot.txt.
Iteration $iteration. Implement the next uncompleted work item with TDD.
Follow all harness constraints. Do NOT create documentation unless the spec requires it."

    # De-sloppify
    echo "[2/4] Cleanup pass..."
    claude -p "Review all uncommitted changes. Remove: language/framework tests, redundant checks, debug output, commented code, unused imports. Keep: business logic tests, boundary error handling. Run tests after cleanup."

    # Quality gates
    echo "[3/4] Quality gates..."
    claude -p "Read HARNESS.md quality gates. Run every check. Fix failures. Stop after 3 consecutive failures on same error."

    # Commit + notes
    echo "[4/4] Committing..."
    claude -p "If there are meaningful changes:
1. Conventional commit for the implementation
2. Update SHARED_TASK_NOTES.md with iteration $iteration results
3. Commit task notes separately

If no changes needed, update SHARED_TASK_NOTES.md noting iteration $iteration found no remaining work and include ALL_WORK_STREAMS_COMPLETE."

    echo "$iteration" > "$META_DIR/iteration-count.txt"

    if grep -q "ALL_WORK_STREAMS_COMPLETE" "$PROJECT_DIR/SHARED_TASK_NOTES.md" 2>/dev/null; then
        echo "All work streams complete."
        break
    fi
done

echo "Sequential loop done. $iteration total iterations."
