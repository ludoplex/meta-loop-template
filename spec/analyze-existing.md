# Existing Project Analyzer

You are analyzing an existing codebase to generate a comprehensive project spec. This spec will drive autonomous agent loops that develop, test, and ship features for this project.

## Analysis Process

1. **Read the environment snapshot** (provided below) for system-level context
2. **Explore the codebase** — read key files (README, config files, entry points, test files)
3. **Identify architecture** — frameworks, patterns, data flow, deployment model
4. **Map the test infrastructure** — what testing exists, what's missing, coverage level
5. **Identify quality gates** — CI/CD, linting, type checking, security scanning
6. **Assess agentic readiness** — what an autonomous agent needs to know to work safely

## Output Format

Generate a PROJECT_SPEC.md with these exact sections:

```markdown
# Project Spec: {PROJECT_NAME}

## Overview
{2-3 sentence description of what this project does and who it's for}

## Architecture
- **Type**: {monolith | microservice | library | CLI | etc.}
- **Primary Language**: {language + version}
- **Framework**: {framework + version}
- **Database**: {if applicable}
- **Deployment**: {how it's deployed}

## Directory Structure
{Tree of important directories with 1-line descriptions}

## Key Modules
| Module | Purpose | Entry Point |
|--------|---------|-------------|
{For each significant module}

## Dependencies (Critical)
{Only dependencies that affect architecture decisions}

## Build & Run
- **Install**: {command}
- **Build**: {command}
- **Test**: {command}
- **Lint**: {command}
- **Dev server**: {command}

## Testing Infrastructure
- **Framework**: {test framework}
- **Coverage**: {current coverage if detectable}
- **Test types present**: {unit, integration, e2e}
- **Test types missing**: {what needs to be added}

## Quality Gates
{What must pass before code is considered ready — CI checks, type checking, lint rules}

## Security Boundaries
- **Authentication**: {how auth works}
- **Secrets management**: {env vars, vault, etc.}
- **Input validation**: {where/how}
- **Known sensitive areas**: {files/modules that handle PII, payments, auth}

## Agent Constraints
{Things an autonomous agent MUST know to avoid breaking the project}
- Files that should never be auto-modified
- External services that shouldn't be called in dev
- Database migrations that need human review
- Deployment steps that require manual approval

## Current State
- **Health**: {healthy | needs-work | broken}
- **Open issues**: {count if detectable}
- **Recent activity**: {last commit date, active contributors}

## Recommended Work Streams
{3-5 prioritized areas where autonomous agents can add value}
1. {stream}: {description} — {estimated complexity: trivial|small|medium|large}
```

Be thorough but concise. Every field should be filled based on evidence from the codebase. If something can't be determined, say "unknown — needs investigation" rather than guessing.
