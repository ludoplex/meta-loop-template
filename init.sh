#!/usr/bin/env bash
# meta-loop-template/init.sh — Main entry point
# Detects project state, generates spec + harness, sets up workspace, offers loop selection.
#
# Usage:
#   ./init.sh                        # Interactive mode
#   ./init.sh --existing /path/to/project   # Analyze existing project
#   ./init.sh --new "Project description"   # New project from description
#   ./init.sh --skip-github                 # Skip GitHub repo setup
#   ./init.sh --loop sequential             # Auto-select loop pattern

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_DIR="$SCRIPT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# Defaults
PROJECT_PATH=""
PROJECT_DESC=""
MODE=""  # "existing" or "new"
SKIP_GITHUB=false
LOOP_PATTERN=""

usage() {
    echo -e "${BOLD}meta-loop-template${NC} — Spec + Harness + Autonomous Loop bootstrapper"
    echo ""
    echo "Usage:"
    echo "  ./init.sh                                   Interactive mode"
    echo "  ./init.sh --existing /path/to/project       Analyze existing project"
    echo "  ./init.sh --new \"Project description\"       New project from description"
    echo "  ./init.sh --skip-github                     Skip GitHub repo setup"
    echo "  ./init.sh --loop <pattern>                  Auto-select loop pattern"
    echo ""
    echo "Loop patterns: sequential | continuous | nanoclaw | infinite | ralphinho"
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --existing)
            MODE="existing"
            PROJECT_PATH="${2:?'--existing requires a path'}"
            shift 2
            ;;
        --new)
            MODE="new"
            PROJECT_DESC="${2:?'--new requires a description'}"
            shift 2
            ;;
        --skip-github)
            SKIP_GITHUB=true
            shift
            ;;
        --loop)
            LOOP_PATTERN="${2:?'--loop requires a pattern name'}"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            exit 1
            ;;
    esac
done

# ── Phase 0: Detect mode ──────────────────────────────────────────────

if [[ -z "$MODE" ]]; then
    echo -e "${BOLD}${CYAN}meta-loop-template${NC}"
    echo -e "Spec + Harness + Autonomous Loop bootstrapper"
    echo ""
    echo "What are we working with?"
    echo "  1) Existing project (analyze codebase)"
    echo "  2) New project (describe what to build)"
    echo ""
    read -rp "Choice [1/2]: " choice
    case "$choice" in
        1)
            MODE="existing"
            read -rp "Project path: " PROJECT_PATH
            PROJECT_PATH="${PROJECT_PATH/#\~/$HOME}"
            ;;
        2)
            MODE="new"
            read -rp "Describe the project: " PROJECT_DESC
            ;;
        *)
            echo -e "${RED}Invalid choice${NC}"
            exit 1
            ;;
    esac
fi

# Resolve target directory
if [[ "$MODE" == "existing" ]]; then
    PROJECT_PATH="$(cd "$PROJECT_PATH" && pwd)"
    PROJECT_NAME="$(basename "$PROJECT_PATH")"
    TARGET_DIR="$PROJECT_PATH"
elif [[ "$MODE" == "new" ]]; then
    # Derive project name from description
    PROJECT_NAME="$(echo "$PROJECT_DESC" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-//' | sed 's/-$//' | cut -c1-40)"
    read -rp "Project directory name [$PROJECT_NAME]: " custom_name
    PROJECT_NAME="${custom_name:-$PROJECT_NAME}"
    TARGET_DIR="$(pwd)/$PROJECT_NAME"
    mkdir -p "$TARGET_DIR"
fi

echo ""
echo -e "${GREEN}Project:${NC} $PROJECT_NAME"
echo -e "${GREEN}Target:${NC}  $TARGET_DIR"
echo -e "${GREEN}Mode:${NC}    $MODE"
echo ""

# ── Phase 1: Environment Bootstrap ────────────────────────────────────

echo -e "${BOLD}${BLUE}[1/5] Environment Bootstrap${NC}"
source "$TEMPLATE_DIR/setup/bootstrap.sh"
run_bootstrap "$TARGET_DIR"

# ── Phase 2: Generate Spec ────────────────────────────────────────────

echo -e "${BOLD}${BLUE}[2/5] Generating Project Spec${NC}"

SPEC_FILE="$TARGET_DIR/PROJECT_SPEC.md"

if [[ "$MODE" == "existing" ]]; then
    echo "Analyzing existing codebase..."
    claude -p "$(cat "$TEMPLATE_DIR/spec/analyze-existing.md")

PROJECT_PATH: $TARGET_DIR
ENV_SNAPSHOT:
$(cat "$TARGET_DIR/.meta-loop/env-snapshot.txt" 2>/dev/null || echo 'No snapshot available')

Read the codebase thoroughly. Generate a comprehensive project spec following the template structure in this prompt. Output ONLY the spec markdown, no preamble." > "$SPEC_FILE"
else
    echo "Generating spec from description..."
    claude -p "$(cat "$TEMPLATE_DIR/spec/generate-new.md")

PROJECT_DESCRIPTION: $PROJECT_DESC
PROJECT_NAME: $PROJECT_NAME

Generate a comprehensive project spec following the template structure in this prompt. Output ONLY the spec markdown, no preamble." > "$SPEC_FILE"
fi

echo -e "${GREEN}  Spec written to PROJECT_SPEC.md${NC}"

# ── Phase 3: Generate Harness ─────────────────────────────────────────

echo -e "${BOLD}${BLUE}[3/5] Generating Agent Harness Config${NC}"

claude -p "$(cat "$TEMPLATE_DIR/harness/generate.md")

PROJECT_SPEC:
$(cat "$SPEC_FILE")

ENV_SNAPSHOT:
$(cat "$TARGET_DIR/.meta-loop/env-snapshot.txt" 2>/dev/null || echo 'No snapshot available')

Generate the harness configuration. Output ONLY the markdown, no preamble." > "$TARGET_DIR/HARNESS.md"

echo -e "${GREEN}  Harness written to HARNESS.md${NC}"

# ── Phase 4: Workspace Setup ──────────────────────────────────────────

echo -e "${BOLD}${BLUE}[4/5] Setting Up Workspace${NC}"
source "$TEMPLATE_DIR/setup/workspace.sh"
setup_workspace "$TARGET_DIR" "$TEMPLATE_DIR" "$MODE" "$PROJECT_NAME"

if [[ "$SKIP_GITHUB" == false ]]; then
    source "$TEMPLATE_DIR/setup/github-setup.sh"
    setup_github "$TARGET_DIR" "$PROJECT_NAME"
fi

# ── Phase 5: Loop Selection & Launch ──────────────────────────────────

echo -e "${BOLD}${BLUE}[5/5] Loop Selection${NC}"

if [[ -z "$LOOP_PATTERN" ]]; then
    echo ""
    echo "Select autonomous loop pattern:"
    echo ""
    echo "  1) ${BOLD}sequential${NC}    — Chain of claude -p steps (simplest)"
    echo "  2) ${BOLD}continuous${NC}    — PR loop gated on local tests (multi-day)"
    echo "  3) ${BOLD}nanoclaw${NC}      — Interactive REPL as outer loop (recommended)"
    echo "  4) ${BOLD}infinite${NC}      — Parallel spec-driven generation"
    echo "  5) ${BOLD}ralphinho${NC}     — RFC-driven DAG orchestration (most sophisticated)"
    echo "  6) ${BOLD}skip${NC}          — Set up workspace only, launch later"
    echo ""
    read -rp "Choice [1-6]: " loop_choice
    case "$loop_choice" in
        1) LOOP_PATTERN="sequential" ;;
        2) LOOP_PATTERN="continuous" ;;
        3) LOOP_PATTERN="nanoclaw" ;;
        4) LOOP_PATTERN="infinite" ;;
        5) LOOP_PATTERN="ralphinho" ;;
        6) LOOP_PATTERN="skip" ;;
        *) LOOP_PATTERN="skip" ;;
    esac
fi

# Generate loop config
if [[ "$LOOP_PATTERN" != "skip" ]]; then
    source "$TEMPLATE_DIR/loops/controller.sh"
    configure_loop "$TARGET_DIR" "$LOOP_PATTERN" "$SPEC_FILE"
fi

# ── Done ──────────────────────────────────────────────────────────────

echo ""
echo -e "${BOLD}${GREEN}Setup complete.${NC}"
echo ""
echo -e "  ${CYAN}Spec:${NC}     $TARGET_DIR/PROJECT_SPEC.md"
echo -e "  ${CYAN}Harness:${NC}  $TARGET_DIR/HARNESS.md"
echo -e "  ${CYAN}Claude:${NC}   $TARGET_DIR/.claude/CLAUDE.md"

if [[ "$LOOP_PATTERN" != "skip" ]]; then
    echo -e "  ${CYAN}Loop:${NC}     $TARGET_DIR/loops/run.sh"
    echo ""
    echo -e "To start the autonomous loop:"
    echo -e "  ${BOLD}cd $TARGET_DIR && ./loops/run.sh${NC}"
else
    echo ""
    echo -e "To start a loop later:"
    echo -e "  ${BOLD}cd $TARGET_DIR && ./loops/controller.sh${NC}"
fi
