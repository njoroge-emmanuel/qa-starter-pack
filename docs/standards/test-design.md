# Test design: deciding which cases are worth writing

The automation standards say how a test must be written. This page says **which tests to write in the
first place**, so a suite catches bugs instead of repeating the happy path ten times.

Think of checking a new oven. Baking one cake at the normal temperature proves very little. You learn
much more from the lowest and highest settings, from opening the door mid-bake, and from what happens
when someone sets it to 1,000 degrees.

## 1. Start from the requirement, not the screen

For each requirement, ask three questions in this order:

1. **What must be true when it works?** That gives the positive case.
2. **What can the user, or the system, do wrong?** Those are the negative cases.
3. **Where are the edges of what's allowed?** Those are the boundary cases.

A requirement that gives only one case usually hasn't been read closely. "A customer can apply a discount code"
hides an expiry date, a minimum order value, one use per customer, and what happens when an item is removed.

## 2. Five techniques that do most of the work

### Groups (equivalence partitioning)
Split each input into groups that behave the same way and test **one value per group**.
For a quantity field of 1–10: below range, in range, above range, not a number, empty. Five cases, not fifty.

### Edges (boundary values)
Bugs live where `<` and `<=` get mixed up, so test **both sides of every edge**.
For free delivery from $50: test $49.99, $50.00 and $50.01. A suite with only $49.99 and $50.01 never proves that
exactly $50 qualifies. The same goes for time: returns accepted within 30 days need day 29, day 30 and day 31.

### Combinations (decision tables)
When the outcome depends on several conditions, write the combinations down instead of reasoning in prose.
You rarely need every combination: test **all conditions true**, then **one case per condition being the only false one**,
each with its own expected message. Add more only where the spec says the errors interact.

> Order placed = item in stock AND payment approved AND delivery address valid.
> That's 4 cases: all true, plus one case for each single condition failing.

### Status changes (state transitions)
When something moves through states, test the allowed moves **and the moves that must be refused**.
If an order goes `placed → paid → shipped`, prove it **cannot** jump from `placed` to `shipped`.
Refused moves are where money and stock go missing.

### Educated guesses (error guessing)
Run this list against every feature, even when the spec says nothing:

- Empty, spaces only, and maximum-length input
- Zero, negative and decimal numbers where whole positive numbers are expected
- Special characters, emoji, right-to-left text, text that looks like HTML or SQL
- Double submit, Back after submit, refresh mid-flow
- Session expiry or lost permission mid-flow
- The same item changed from two devices or tabs at once
- The network dropping between the request and the reply: does the action half-happen?

Interruptions such as calls, backgrounding and lost signal are listed in `scenario-catalogue.md`.

## 3. The quality bar for one test case

A case is finished when someone who has never seen the feature could run it and reach the same verdict.

| Rule | Good | Not good enough |
|---|---|---|
| **One behaviour per case.** If the title needs "and", it's two cases. | "Cart: a quantity of exactly 10 is accepted" | "Cart quantities and checkout work" |
| **Independent.** It sets up its own data and doesn't need another case to run first. | "Given a cart with 2 items" | "Continue from the previous case" |
| **One exact expected result, never a choice.** | "Error: *Enter a quantity between 1 and 10*" | "Rejected or an error appears" |
| **Real data.** | "Quantity: 11" | "A quantity that is too high" |
| **Steps are actions.** Checks go in the expected result. | "Tap Submit" | "Tap Submit and check it worked" |
| **Observable result with values.** | "Total shows $59.98 for 2 items" | "Total updates correctly" |

If the spec doesn't say what should happen, don't guess. Write the case against a stated assumption and raise
the gap (section 4).

## 4. Spotting gaps in the requirement

While reading, note anything a tester can't turn into a pass/fail check:

- **Not measurable:** "loads quickly", "user-friendly", "secure".
- **Contradictions:** a limit in one section that an example in another breaks.
- **Undefined words:** a status, role or rule used as a gate but never explained.
- **Missing numbers:** a fee, limit, timeout or count with no value.
- **Missing failure behaviour:** nothing says what happens when a service is down or slow.

Each gap becomes a question for whoever owns the requirement, with the exact section and a concrete question.
Count and size of the suite don't measure quality. **Gaps found and edges covered do.**

## 5. Plan first, then write

For anything bigger than a few cases:

1. List the requirements in scope and the risk of each (impact × likelihood).
2. Write a short plan: which techniques apply where, the gaps found, and an estimated number of cases.
3. **Get the plan approved before writing the cases.** Changing a plan costs minutes; rewriting fifty cases costs a day.
4. Write the cases, marked as drafts until a second person reviews them.

This applies to cases written by people and by AI alike.
