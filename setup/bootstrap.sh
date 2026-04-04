#!/usr/bin/env bash
# setup/bootstrap.sh — Environment detection and snapshot
# Inspired by meta-harness-tbench2-artifact's environment bootstrapping.
# Captures project state, available tools, and runtime constraints
# before any agent work begins — saving 2-5 exploration turns.

run_bootstrap() {
    local target_dir="$1"
    local meta_dir="$target_dir/.meta-loop"
    mkdir -p "$meta_dir"

    echo "  Capturing environment snapshot..."

    # ── System snapshot ──
    local snapshot=""

    snapshot+="@@PLATFORM@@"$'\n'
    snapshot+="$(uname -srm 2>/dev/null || echo 'unknown')"$'\n'
    snapshot+="Shell: $(basename "${SHELL:-unknown}")"$'\n'

    snapshot+=$'\n'"@@PWD@@"$'\n'
    snapshot+="$(cd "$target_dir" && pwd)"$'\n'

    snapshot+=$'\n'"@@DIRECTORY@@"$'\n'
    snapshot+="$(ls -la "$target_dir/" 2>/dev/null | head -50)"$'\n'

    # ── Git state ──
    snapshot+=$'\n'"@@GIT@@"$'\n'
    if [[ -d "$target_dir/.git" ]]; then
        snapshot+="Branch: $(cd "$target_dir" && git branch --show-current 2>/dev/null || echo 'detached')"$'\n'
        snapshot+="Remote: $(cd "$target_dir" && git remote get-url origin 2>/dev/null || echo 'none')"$'\n'
        snapshot+="Status: $(cd "$target_dir" && git status --porcelain 2>/dev/null | wc -l | tr -d ' ') modified files"$'\n'
        snapshot+="Last commit: $(cd "$target_dir" && git log --oneline -1 2>/dev/null || echo 'none')"$'\n'
    else
        snapshot+="Not a git repository"$'\n'
    fi

    # ── Languages & runtimes ──
    snapshot+=$'\n'"@@LANGUAGES@@"$'\n'
    for cmd in python3 python node npm bun deno go rustc cargo java javac gcc g++ ruby php swift dotnet; do
        local ver
        ver="$($cmd --version 2>&1 | head -1)" && snapshot+="$cmd: $ver"$'\n' || true
    done

    # ── Package managers ──
    snapshot+=$'\n'"@@PACKAGE_MANAGERS@@"$'\n'
    for pm in pip pip3 npm yarn pnpm bun cargo gem composer pod brew apt dnf; do
        command -v "$pm" &>/dev/null && snapshot+="$pm: $(command -v "$pm")"$'\n' || true
    done

    # ── Project indicators ──
    snapshot+=$'\n'"@@PROJECT_FILES@@"$'\n'
    for f in package.json pyproject.toml Cargo.toml go.mod Gemfile composer.json build.gradle pom.xml Makefile CMakeLists.txt Dockerfile docker-compose.yml .env.example requirements.txt setup.py setup.cfg; do
        [[ -f "$target_dir/$f" ]] && snapshot+="$f"$'\n'
    done

    # ── Claude Code indicators ──
    snapshot+=$'\n'"@@CLAUDE_CONFIG@@"$'\n'
    [[ -f "$target_dir/.claude/CLAUDE.md" ]] && snapshot+="Has .claude/CLAUDE.md"$'\n' || snapshot+="No .claude/CLAUDE.md"$'\n'
    [[ -d "$target_dir/.claude/commands" ]] && snapshot+="Has .claude/commands/"$'\n'
    [[ -f "$target_dir/.claude/settings.json" ]] && snapshot+="Has .claude/settings.json"$'\n'

    # ── CI/CD indicators ──
    snapshot+=$'\n'"@@CI_CD@@"$'\n'
    [[ -d "$target_dir/.github/workflows" ]] && snapshot+="GitHub Actions: $(ls "$target_dir/.github/workflows/" 2>/dev/null | wc -l | tr -d ' ') workflows"$'\n'
    [[ -f "$target_dir/.gitlab-ci.yml" ]] && snapshot+="GitLab CI"$'\n'
    [[ -f "$target_dir/Jenkinsfile" ]] && snapshot+="Jenkins"$'\n'
    [[ -f "$target_dir/.circleci/config.yml" ]] && snapshot+="CircleCI"$'\n'

    # ── Memory & disk ──
    snapshot+=$'\n'"@@RESOURCES@@"$'\n'
    if [[ "$(uname)" == "Darwin" ]]; then
        snapshot+="Memory: $(sysctl -n hw.memsize 2>/dev/null | awk '{printf "%.1f GB", $1/1073741824}')"$'\n'
        snapshot+="Disk: $(df -h "$target_dir" 2>/dev/null | tail -1 | awk '{print $4 " available"}')"$'\n'
    else
        snapshot+="$(free -h 2>/dev/null | head -2 || echo 'unknown')"$'\n'
        snapshot+="Disk: $(df -h "$target_dir" 2>/dev/null | tail -1 | awk '{print $4 " available"}')"$'\n'
    fi

    # ── Claude Code availability ──
    snapshot+=$'\n'"@@CLAUDE_CODE@@"$'\n'
    if command -v claude &>/dev/null; then
        snapshot+="claude: $(claude --version 2>/dev/null || echo 'available')"$'\n'
    else
        snapshot+="claude: NOT FOUND — required for autonomous loops"$'\n'
    fi

    # Write snapshot
    echo "$snapshot" > "$meta_dir/env-snapshot.txt"
    echo -e "  ${GREEN}Environment snapshot saved${NC}"

    # ── Detect project type for downstream decisions ──
    local project_type="unknown"
    if [[ -f "$target_dir/package.json" ]]; then
        project_type="node"
    elif [[ -f "$target_dir/pyproject.toml" ]] || [[ -f "$target_dir/setup.py" ]] || [[ -f "$target_dir/requirements.txt" ]]; then
        project_type="python"
    elif [[ -f "$target_dir/Cargo.toml" ]]; then
        project_type="rust"
    elif [[ -f "$target_dir/go.mod" ]]; then
        project_type="go"
    elif [[ -f "$target_dir/build.gradle" ]] || [[ -f "$target_dir/pom.xml" ]]; then
        project_type="java"
    fi

    echo "$project_type" > "$meta_dir/project-type.txt"
    echo -e "  ${GREEN}Detected project type: $project_type${NC}"
}
