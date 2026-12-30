# Reviewing automation code

Reviews protect the suite from two opposite mistakes: **approving code that lies** (passes when it shouldn't)
and **rejecting code that helps** because it is written differently from how we would write it.
Approve the idea when it's sound; ask for changes only where something is wrong, risky or unclear.

## The reviewer's checklist

Go through these in order. Stop at the first "no" that matters and ask about it.

1. **Does it test the right thing?** It matches the requirement or ticket in the PR, including the negative case, both sides of each limit and any refused status change (`test-design.md`).
2. **Can it fail?** The author showed it going red when the product is broken. If not, try it yourself.
3. **Can it pass by accident?** Look for empty lists, assertions inside `if`/`try`/loops, swallowed errors, wide skip or demo switches, interruptions that might not have happened.
4. **Is it stable?** No fixed waits, own data, stable selectors, no dependence on order.
5. **Is it safe?** No secrets or customer data, nothing pointing at production, third-party code pinned.
6. **Is it readable?** Clear name, a short guide comment, selectors in Page Objects, no dead code.
7. **Is it the right size?** One topic per PR. Around 400 changed lines is the most anyone reviews well.

## Approve, ask, or block

| Decision | When | What to write |
|---|---|---|
| **Approve** | Checks 1–6 pass. Small style differences are fine. | What you checked and why it's good. |
| **Approve with suggestions** | Sound, with small optional improvements. | Mark each as `suggestion:` or `nit:` so the author knows it's optional. |
| **Request changes** | Any of checks 1–5 fails, or 6 makes it hard for the next person. | The problem, why it matters, and a hint or question, not a rewrite. |
| **Block** | Secrets, production data, or a test that can't fail on a critical flow. | Say so plainly and early. Explain how to fix. |

## Writing comments calmly

Comment on the code, never the person. Ask, explain, suggest. Use a label so the weight is clear:

- `blocking:` must change before merge
- `question:` I don't understand yet; may be fine
- `suggestion:` would be better, author decides
- `nit:` tiny, optional
- `praise:` worth repeating elsewhere

### Templates

**Approving**
> Approved. I checked that the test fails when the price list is empty (broke the selector, saw it go red, restored it). Names and guide comments are clear. `praise:` the count check before sorting is a pattern worth reusing.

**Requesting a change (false pass)**
> `blocking:` This sort check passes when no prices are found, because an empty list is already "sorted". Could we assert at least one price per product before comparing? Happy to pair on it.

**Requesting a change (stability)**
> `blocking:` `waitForTimeout(3000)` will be flaky on slower runners. Could we wait for the result banner instead, e.g. `await expect(page.getByRole('status')).toBeVisible()`?

**Question, not a rejection**
> `question:` Why does this test log in through the UI? If it's not testing login, the API session fixture would make it faster and less flaky. Fine to keep if there's a reason.

**Accepting a different style**
> `nit:` I'd have used a table here, but this reads fine. Not blocking.

**Closing without merging**
> Thanks for this. We're closing it because the same check now lives in the API suite (link), where it runs faster. The negative case you added is great; could you move it there?

## Learning both ways

When you review developers' code (or they review ours), note what works well and why. Some patterns suit product code but not tests: deep abstraction, retries around network calls, and catching errors make product code robust but make tests hide problems. Share what we learn in the PR, with a link, so everyone gets better.
