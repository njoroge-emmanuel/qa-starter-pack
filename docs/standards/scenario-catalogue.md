# Scenario catalogue: thinking like a real user

Happy paths prove the product works when everything goes right. Users don't live there. They get calls,
lose signal, press Back, and close the app halfway through a quiz. This catalogue lists the
interruptions and odd moves to consider for **every key flow** (sign-in, sign-up, quiz, lesson progress,
payment, certificate).

Like a five-year-old with a toy: they will press every button, twice, at the wrong time. The product
should still be fine.

## How to use it

1. For each key flow, go down the list and ask: "what should happen if this occurs **mid-flow**?"
2. Write the expected result from the spec or Figma. If nobody knows, raise a concern; don't guess.
3. Rank each by risk (impact × likelihood). Automate high risk at the lowest level that can catch it. Leave the rest to exploratory sessions.
4. **Always assert the interruption really happened** before checking the app's reaction.

## Interruptions mid-flow

| Scenario | What to check | Web (Playwright) | Android (Maestro, emulator) | iOS Simulator | Notes |
|---|---|---|---|---|---|
| Network lost | Clear message, nothing lost, recovers when back | `context.setOffline(true)` | `setAirplaneMode: enabled` | Not possible: the command passes but does nothing | Use a real device or BrowserStack for iOS. On BrowserStack, Maestro's airplane commands aren't supported; use its network-switch script |
| Slow or flaky network | Loading states, no double submits, timeouts handled | Route throttling or delayed responses (`page.route`) | Emulator network speed settings | Network Link Conditioner on the Mac | Good API-level test too |
| App sent to background, then back | Same screen, same answers, timer correct | Switch tab / `visibilitychange` | `pressKey: Home` then `launchApp: {stopApp: false}` | Same as Android | Plain `launchApp` restarts the app: that tests a cold start, not a resume |
| App killed mid-flow | Progress saved or clearly lost, no corrupt state | Close the page, reopen | `stopApp` then `launchApp` | Same | Decide with Product what "saved" means |
| Back button / gesture mid-flow | No lost data without warning, no double charge | `page.goBack()` | `back` | Swipe back (manual) | |
| Refresh mid-flow | Same as back; form not resubmitted | `page.reload()` | n/a | n/a | |
| Incoming phone call | Pauses (audio, video, timer), resumes correctly | n/a | Emulator console `gsm call` (outside Maestro) | Not possible on Simulator: real device only | |
| Incoming SMS or notification | Banner doesn't break the flow; tapping it and returning keeps state | n/a | Emulator console `sms send` | `xcrun simctl push` for notifications | |
| Joining a call or meeting (audio taken) | Video/audio lessons pause, resume, no crash | n/a | Manual on device | Manual on device | Exploratory |
| Screen rotation | Layout and state kept | Viewport change | `setOrientation` | Same | |
| Low battery / power saver | Background sync and timers | n/a | Manual | Manual | Exploratory |
| Session expires mid-flow | Asked to sign in again, work kept or clearly warned | Clear cookies or expire token | Expire token via API | Same | Best at API level |
| Two devices / two tabs | Last write wins or conflict shown; no duplicates | Two pages in one context | Two emulators | Real devices | |
| Double tap / double submit | One action only (one payment, one answer) | `dblclick`, rapid clicks | `tapOn` twice quickly | Same | High risk for payments |
| Time changes | Timers and deadlines correct across time zones and clock changes | `page.clock` | Emulator time settings | Simulator follows the Mac | |

## Odd but normal user behaviour

- Pasting text with spaces, emoji or very long values into every field.
- Leaving a form half-filled and coming back later.
- Changing language or text size mid-flow.
- Using only the keyboard, or a screen reader.
- Opening a deep link while signed out, or into content they no longer have access to.

## Security cases to keep in mind

- Changing ids in URLs or API calls to reach another learner's data.
- Reusing an expired or logged-out session or token.
- Repeating a request (replay) to get double credit or a double refund.
- Error messages that reveal whether an email has an account.
- Sensitive data in logs, screenshots, URLs or notifications.

Security checks only run on systems we own or have permission to test, never on production without the SQA Manager's go-ahead.
