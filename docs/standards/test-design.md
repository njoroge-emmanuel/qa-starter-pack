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

A requirement that gives only one case usually hasn't been read closely. "A learner can retake a quiz"
hides a limit on attempts, a waiting time, which score counts, and what happens to the old answers.

## 2. Five techniques that do most of the work

### Groups (equivalence partitioning)
Split each input into groups that behave the same way and test **one value per group**.
For a score field of 0–100: below range, in range, above range, not a number, empty. Five cases, not fifty.

### Edges (boundary values)
Bugs live where `<` and `<=` get mixed up, so test **both sides of every edge**.
For a pass mark of 70: test 69, 70 and 71. A suite with only 69 and 71 never proves that exactly 70 passes.
The same goes for time: a retake allowed after 24 hours needs 23 h 59 min, 24 h and 24 h 1 min.

### Combinations (decision tables)
When the outcome depends on several conditions, write the combinations down instead of reasoning in prose.
You rarely need every combination: test **all conditions true**, then **one case per condition being the only false one**,
each with its own expected message. Add more only where the spec says the errors interact.

> Certificate issued = course complete AND final quiz passed AND account in good standing.
> That's 4 cases: all true, plus one case for each single condition failing.

### Status changes (state transitions)
When something moves through states, test the allowed moves **and the moves that must be refused**.
If an enrolment goes `invited → active → completed`, prove it **cannot** jump from `invited` to `completed`.
Refused moves are where progress, money and certificates go missing.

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
| **One behaviour per case.** If the title needs "and", it's two cases. | "Quiz: a score of exactly 70 passes" | "Quiz scoring and retakes work" |
| **Independent.** It sets up its own data and doesn't need another case to run first. | "Given a learner with 2 failed attempts" | "Continue from the previous case" |
| **One exact expected result, never a choice.** | "Error: *Enter a number between 0 and 100*" | "Rejected or an error appears" |
| **Real data.** | "Score: 101" | "A score that is too high" |
| **Steps are actions.** Checks go in the expected result. | "Tap Submit" | "Tap Submit and check it worked" |
| **Observable result with values.** | "Progress shows 3 of 10 lessons" | "Progress updates correctly" |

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
