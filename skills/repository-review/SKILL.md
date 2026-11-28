---
name: repository-review
description: Inspect a Git repository, review proposed changes, plan safe implementation and validate results without assuming permission to commit or deploy.
---

# Repository review

1. Read repository instructions and inspect status, relevant files, branch and diff before editing.
2. Separate observed facts from assumptions and proposals. Keep the smallest coherent scope.
3. Do not disclose credentials, read unrelated sensitive files, change remote resources, or deploy without authorization.
4. If asked to plan only, do not modify files. Otherwise preserve existing work and keep changes reviewable.
5. Run relevant checks; record exact results and unavailable checks. Never claim a test passed if it did not run.
6. Summarize changed files, decisions, risks and remaining verification. Commit or push only when authorized.
