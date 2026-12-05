# Requirement review checklist

Run this on every story before development starts. A story isn't ready until each item is a yes or has a
noted decision.

## Clarity
- [ ] The goal is clear: who the user is, what they want, and why.
- [ ] Acceptance criteria are written as Given / When / Then.
- [ ] Every criterion can be tested with a clear pass or fail.
- [ ] No vague words left: "fast", "easy", "user-friendly", "etc."

## States and edge cases
- [ ] Empty state (no data yet)
- [ ] Loading state
- [ ] Error state (server error, timeout)
- [ ] Offline or poor network
- [ ] No permission or wrong role
- [ ] First-time user and returning user
- [ ] Very long, very short, special-character and non-English input
- [ ] Limits: maximum items, file sizes, character counts
- [ ] Time zones, dates and currencies if relevant

## Rules and data
- [ ] Validation rules for every input field
- [ ] What happens to existing data (migration, backward compatibility)
- [ ] Audit, privacy and data retention needs

## Dependencies
- [ ] API changes are documented (endpoints, fields, errors)
- [ ] Designs are linked and approved
- [ ] Analytics events are listed

## Testability
- [ ] Test data is available, or can be created through the API
- [ ] Elements have test ids or accessibility labels
- [ ] Feature flag and rollout plan noted

**AI prompt (any AI tool):** "Review this story against docs/checklists/requirement-review.md. List gaps, contradictions and
missing edge cases, then draft Given / When / Then acceptance criteria."
