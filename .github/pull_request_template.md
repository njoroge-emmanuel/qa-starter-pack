## What changed

## Why
- Requirement / test IDs: <!-- e.g. REQ-000123, TC-000456 -->
- Ticket: <!-- e.g. ABC-123 -->
- Spec section or Figma frame: <!-- link -->

## How it was tested
- [ ] `make test-pr` passes locally
- [ ] **I proved each new or changed test can fail:** <!-- what you broke, and that it went red -->
- [ ] Tests are at the right level (unit → backend → API → web/E2E → mobile)
- [ ] Negative, edge and interruption cases considered (`docs/standards/test-design.md`, `docs/standards/scenario-catalogue.md`)
- [ ] No fixed waits, no assertions that can be skipped, no swallowed errors
- [ ] Each test creates and cleans up its own data
- [ ] No secrets, tokens, private URLs or customer data in code, files or screenshots

## Risk
- [ ] Shared helpers, Page Objects or config changed: I ran every suite that uses them
- [ ] Any skip, retry, timeout or loosened assertion is explained above with a ticket

## AI assistance
- [ ] AI-generated code was reviewed line by line, and I can explain every line

## Screenshots / reports (if UI changed)
