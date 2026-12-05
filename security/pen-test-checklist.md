# Manual penetration test checklist

Automated scanners (Stage 9) find common, well-known problems. A person thinking like an attacker finds
the rest: broken business logic, access control gaps and chained weaknesses. Work through this list on a
**staging** environment before major releases.

> Only test systems you own or have **written permission** to test. Never test production without an
> agreed plan, time window and rollback contact.

Based on the [OWASP Web Security Testing Guide](https://owasp.org/www-project-web-security-testing-guide/),
the [OWASP API Security Top 10](https://owasp.org/API-Security/) and the
[OWASP Mobile Application Security (MASVS/MASTG)](https://mas.owasp.org/).

## 1. Authentication
- [ ] Wrong passwords are rate-limited or locked out after several tries
- [ ] Error messages don't reveal whether an email exists ("invalid email or password")
- [ ] Password reset links expire and can only be used once
- [ ] Sessions end on logout, and old tokens stop working
- [ ] Tokens expire; refresh tokens can't be reused after logout

## 2. Access control (the most common serious API flaw)
- [ ] User A can't read, change or delete user B's data by changing an id in the URL or body
- [ ] A normal user can't call admin endpoints, even if they guess the URL
- [ ] Hidden or disabled buttons are also blocked on the server, not only in the UI
- [ ] Extra fields like `"role":"admin"` or `"isAdmin":true` are ignored or rejected

## 3. Input handling
- [ ] Text fields reject or safely display `<script>alert(1)</script>` (cross-site scripting)
- [ ] Search and filters handle `' OR 1=1 --` safely (injection)
- [ ] File uploads check type and size; uploaded files can't be run on the server
- [ ] Very large requests are rejected (the sample API returns 413 over 1 MB)

## 4. Data exposure
- [ ] API responses contain only the fields the screen needs (no password hashes, internal ids, other users' data)
- [ ] Error responses don't show stack traces, SQL or server versions
- [ ] HTTPS everywhere; no sensitive data in URLs (they end up in logs)

## 5. Business logic
- [ ] Prices, totals and discounts are calculated on the server, not trusted from the app
- [ ] Steps can't be skipped (e.g. jumping straight to "order complete")
- [ ] Sending the same request twice quickly doesn't double-charge or double-create
- [ ] Negative quantities, zero amounts and huge numbers are rejected

## 6. Mobile-specific
- [ ] No API keys, secrets or test credentials inside the app build (check with MobSF)
- [ ] Tokens stored in Keychain (iOS) / Keystore (Android), not plain files or shared preferences
- [ ] Sensitive screens hidden in the app switcher snapshot
- [ ] App works only over HTTPS; consider certificate pinning for high-risk apps
- [ ] Deep links can't open protected screens without login

## 7. Record findings
Log each finding with the bug template, severity, steps, evidence and the OWASP category. Retest after the fix,
and add an automated test where possible so it can't come back.
