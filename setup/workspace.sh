#!/usr/bin/env bash
# setup/workspace.sh — Local workspace preparation
# Sets up everything a professional SE project AND agentic engineering project needs.

setup_workspace() {
    local target_dir="$1"
    local template_dir="$2"
    local mode="$3"
    local project_name="$4"

    # ── Copy template .claude/ structure ──
    echo "  Setting up .claude/ directory..."
    mkdir -p "$target_dir/.claude/commands"
    mkdir -p "$target_dir/.claude/agents"

    # Generate CLAUDE.md from spec + harness
    generate_claude_md "$target_dir" "$template_dir" "$project_name"

    # Copy command templates
    for cmd_file in "$template_dir/.claude/commands/"*.md; do
        [[ -f "$cmd_file" ]] && cp "$cmd_file" "$target_dir/.claude/commands/"
    done

    # Copy agent definitions
    for agent_file in "$template_dir/.claude/agents/"*.md; do
        [[ -f "$agent_file" ]] && cp "$agent_file" "$target_dir/.claude/agents/"
    done

    # Settings
    if [[ ! -f "$target_dir/.claude/settings.json" ]]; then
        cp "$template_dir/.claude/settings.json" "$target_dir/.claude/settings.json"
    fi

    # ── Copy loop scripts ──
    echo "  Installing loop scripts..."
    mkdir -p "$target_dir/loops"
    for loop_file in "$template_dir/loops/"*.sh; do
        [[ -f "$loop_file" ]] && cp "$loop_file" "$target_dir/loops/"
    done
    chmod +x "$target_dir/loops/"*.sh 2>/dev/null || true

    # ── Copy GitHub templates ──
    echo "  Installing GitHub templates..."
    mkdir -p "$target_dir/.github/workflows"
    mkdir -p "$target_dir/.github/ISSUE_TEMPLATE"

    for gh_file in "$template_dir/.github/workflows/"*.yml; do
        [[ -f "$gh_file" ]] && cp "$gh_file" "$target_dir/.github/workflows/"
    done

    for tpl_file in "$template_dir/.github/ISSUE_TEMPLATE/"*.md; do
        [[ -f "$tpl_file" ]] && cp "$tpl_file" "$target_dir/.github/ISSUE_TEMPLATE/"
    done

    if [[ -f "$template_dir/.github/PULL_REQUEST_TEMPLATE.md" ]]; then
        cp "$template_dir/.github/PULL_REQUEST_TEMPLATE.md" "$target_dir/.github/"
    fi

    # ── .gitignore (merge, don't overwrite) ──
    if [[ -f "$target_dir/.gitignore" ]]; then
        echo "  Merging .gitignore entries..."
        while IFS= read -r line; do
            grep -qxF "$line" "$target_dir/.gitignore" 2>/dev/null || echo "$line" >> "$target_dir/.gitignore"
        done < "$template_dir/.gitignore.append"
    else
        cp "$template_dir/.gitignore" "$target_dir/.gitignore"
    fi

    # ── Initialize git if needed ──
    if [[ ! -d "$target_dir/.git" ]]; then
        echo "  Initializing git repository..."
        (cd "$target_dir" && git init -b main && git add -A && git commit -m "chore: initialize project from meta-loop-template" --allow-empty)
    fi

    # ── Create meta-loop state directory ──
    mkdir -p "$target_dir/.meta-loop"
    echo "0" > "$target_dir/.meta-loop/iteration-count.txt"
    echo "none" > "$target_dir/.meta-loop/active-loop.txt"
    date -u +"%Y-%m-%dT%H:%M:%SZ" > "$target_dir/.meta-loop/initialized-at.txt"

    echo -e "  ${GREEN}Workspace setup complete${NC}"
}

generate_claude_md() {
    local target_dir="$1"
    local template_dir="$2"
    local project_name="$3"

    local spec_content=""
    [[ -f "$target_dir/PROJECT_SPEC.md" ]] && spec_content="$(cat "$target_dir/PROJECT_SPEC.md")"

    local harness_content=""
    [[ -f "$target_dir/HARNESS.md" ]] && harness_content="$(cat "$target_dir/HARNESS.md")"

    local project_type
    project_type="$(cat "$target_dir/.meta-loop/project-type.txt" 2>/dev/null || echo 'unknown')"

    # Generate CLAUDE.md using claude itself
    claude -p "You are generating a CLAUDE.md file for a project that will be developed using autonomous agent loops.

PROJECT NAME: $project_name
PROJECT TYPE: $project_type

PROJECT SPEC (if available):
$spec_content

HARNESS CONFIG (if available):
$harness_content

Generate a CLAUDE.md that includes:
1. Project overview (2-3 sentences)
2. Tech stack and dependencies
3. Build/test/lint commands
4. File structure conventions
5. Code style rules specific to this project
6. Agent-specific instructions:
   - What the spec file is and where it lives
   - What the harness config is and where it lives
   - How to use the loop scripts in loops/
   - What .meta-loop/ contains and how to use SHARED_TASK_NOTES.md
   - Quality gates: what must pass before marking work done
7. Security constraints

Keep it concise and actionable. Output ONLY the markdown content." > "$target_dir/.claude/CLAUDE.md"
}
