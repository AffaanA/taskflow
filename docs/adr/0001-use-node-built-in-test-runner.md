# ADR-0001: Use the Node.js built-in test runner

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
The API needs automated integration tests that run locally and in CI.
Vitest was the first choice, but:

- Vitest 4+ depends on a native rolldown binary, and Vitest 3 on a native
  Rollup binary. Windows Smart App Control blocks both unsigned `.node` files
  on developer machines (`ERR_DLOPEN_FAILED`), so tests could not run.
- Vitest 3 (the last version without rolldown) has 7 known vulnerabilities in
  its dependency tree, including 2 critical (tinypool prototype pollution → RCE).
  The fixes are only available in Vitest 5, which is blocked on Windows.

No Vitest version was both secure and runnable on our developer machines.

## Decision
Use the Node.js built-in test runner (`node --test`) with `node:assert`,
running TypeScript through `tsx` and HTTP tests through `supertest`.

## Alternatives considered
- **Vitest 3 + `@rollup/wasm-node` override:** runs on Windows but keeps the
  known critical vulnerabilities. Rejected.
- **Disable Smart App Control:** removes a security control from developer
  machines. Rejected.
- **Jest:** works, but adds a large dependency tree for no benefit over the
  built-in runner at this project's size.
- **Run tests only in Docker/CI:** slows down local feedback. May revisit.

## Consequences
- ✅ Zero test-framework dependencies → smaller attack surface, nothing to patch
- ✅ No native binaries → works on Windows with Smart App Control and on Linux CI
- ⚠️ Coverage uses Node's experimental coverage flag
- ⚠️ Fewer conveniences than Vitest (no snapshots or rich mocking); acceptable
  for API integration tests
