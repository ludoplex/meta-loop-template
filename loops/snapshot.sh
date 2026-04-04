#!/usr/bin/env bash
# loops/snapshot.sh — Quick project state snapshot between iterations
# Lighter than the full bootstrap — captures just what changed.

take_snapshot() {
    local project_dir="$1"
    local meta_dir="$project_dir/.meta-loop"
    mkdir -p "$meta_dir"

    local snapshot=""

    snapshot+="@@TIMESTAMP@@"$'\n'
    snapshot+="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"$'\n'

    snapshot+=$'\n'"@@GIT_STATUS@@"$'\n'
    snapshot+="$(cd "$project_dir" && git status --porcelain 2>/dev/null | head -30)"$'\n'
    snapshot+="Branch: $(cd "$project_dir" && git branch --show-current 2>/dev/null)"$'\n'

    snapshot+=$'\n'"@@RECENT_COMMITS@@"$'\n'
    snapshot+="$(cd "$project_dir" && git log --oneline -5 2>/dev/null)"$'\n'

    snapshot+=$'\n'"@@BUILD_STATUS@@"$'\n'
    # Try common build commands, capture exit code
    if [[ -f "$project_dir/package.json" ]]; then
        (cd "$project_dir" && npm run build 2>&1 | tail -5) && snapshot+="build: PASS"$'\n' || snapshot+="build: FAIL"$'\n'
    elif [[ -f "$project_dir/Cargo.toml" ]]; then
        (cd "$project_dir" && cargo check 2>&1 | tail -5) && snapshot+="build: PASS"$'\n' || snapshot+="build: FAIL"$'\n'
    elif [[ -f "$project_dir/go.mod" ]]; then
        (cd "$project_dir" && go build ./... 2>&1 | tail -5) && snapshot+="build: PASS"$'\n' || snapshot+="build: FAIL"$'\n'
    else
        snapshot+="build: no build command detected"$'\n'
    fi

    snapshot+=$'\n'"@@TASK_NOTES@@"$'\n'
    if [[ -f "$project_dir/SHARED_TASK_NOTES.md" ]]; then
        snapshot+="$(tail -20 "$project_dir/SHARED_TASK_NOTES.md")"$'\n'
    else
        snapshot+="No task notes yet"$'\n'
    fi

    echo "$snapshot" > "$meta_dir/env-snapshot.txt"
}

# Allow direct execution
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    take_snapshot "${1:-.}"
    echo "Snapshot saved to .meta-loop/env-snapshot.txt"
fi
