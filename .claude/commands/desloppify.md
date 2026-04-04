# De-Sloppify Pass

Review all changes in the working tree (git diff). Remove:

1. Tests that verify language/framework behavior rather than business logic
2. Redundant type checks the type system already enforces
3. Over-defensive error handling for impossible states
4. Console.log / print / debug statements left behind
5. Commented-out code blocks
6. Unused imports
7. Overly verbose variable names that add no clarity
8. Unnecessary abstractions (helpers used exactly once)

Keep:
- All business logic tests
- Meaningful error handling at system boundaries
- Type annotations that aid readability
- Comments explaining non-obvious WHY (not WHAT)

After cleanup:
1. Run the full test suite
2. Run the linter
3. Run the type checker (if applicable)
4. If anything breaks, revert just that change and move on

Report what was removed and why.
