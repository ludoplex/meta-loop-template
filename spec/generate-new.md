# New Project Spec Generator

You are generating a comprehensive project spec from a description. This spec will drive autonomous agent loops that build this project from scratch.

## Process

1. **Parse the project description** for goals, constraints, and implied requirements
2. **Choose appropriate technology** based on the description and modern best practices
3. **Design the architecture** — keep it as simple as possible while meeting requirements
4. **Define quality gates** that autonomous agents must satisfy
5. **Plan work streams** as ordered phases

## Output Format

Generate a PROJECT_SPEC.md with these exact sections:

```markdown
# Project Spec: {PROJECT_NAME}

## Overview
{2-3 sentence description based on the provided description}

## Goals
1. {Primary goal}
2. {Secondary goals}

## Non-Goals
{What this project explicitly does NOT do — prevents scope creep}

## Architecture
- **Type**: {monolith | microservice | library | CLI | etc.}
- **Primary Language**: {language + version}
- **Framework**: {framework + version}
- **Database**: {if applicable}
- **Deployment**: {target deployment model}

## Directory Structure (Planned)
```
{Planned directory tree with 1-line descriptions}
```

## Key Modules (Planned)
| Module | Purpose | Priority |
|--------|---------|----------|
{For each planned module}

## Build & Run (Planned)
- **Install**: {command}
- **Build**: {command}
- **Test**: {command}
- **Lint**: {command}
- **Dev server**: {command}

## Testing Strategy
- **Framework**: {chosen test framework}
- **Coverage target**: 80% minimum
- **Test types required**: unit, integration, e2e
- **TDD enforced**: yes

## Quality Gates
- All tests pass
- Type checking passes (if typed language)
- Linter passes with zero warnings
- No hardcoded secrets
- Build succeeds
- Coverage >= 80%

## Security Requirements
- **Authentication**: {planned auth approach}
- **Secrets management**: environment variables via .env (never committed)
- **Input validation**: at all system boundaries
- **OWASP Top 10**: addressed by default

## Agent Constraints
- Never commit .env or secret files
- Never modify CI/CD without human approval
- Never deploy to production automatically
- Always run full test suite before committing
- Always use conventional commit messages

## Acceptance Criteria
{Concrete, testable criteria for project completion}
1. {criterion}
2. {criterion}

## Work Streams (Ordered Phases)
{Phases that autonomous agents will execute in order}

### Phase 1: Foundation
- {task}: {description} — {complexity}

### Phase 2: Core Features
- {task}: {description} — {complexity}

### Phase 3: Polish & Deployment
- {task}: {description} — {complexity}
```

Choose modern, well-supported technologies. Prefer simplicity over sophistication. Every decision should be justified by the project description.
