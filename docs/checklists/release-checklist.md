# Release checklist

## Before testing starts
- [ ] Release scope agreed (list of stories and fixes)
- [ ] Build deployed to staging; version number noted
- [ ] Smoke suite green on staging

## Automated
- [ ] Regression workflow green on the release commit
- [ ] Nightly mobile runs green on iOS and Android (or failures explained)
- [ ] Accessibility: no serious or critical issues
- [ ] Visual differences reviewed and approved
- [ ] Lighthouse budgets met; k6 load smoke passed
- [ ] ZAP scan: no new high-risk alerts

## Manual
- [ ] Exploratory sessions done on the riskiest changes (see exploratory-session.md)
- [ ] Real-device check: one iPhone, one budget Android phone
- [ ] Upgrade test: previous version upgraded to this one keeps user data
- [ ] VoiceOver and TalkBack spot-check on new screens
- [ ] Analytics events fire as specified

## Sign-off
- [ ] No open critical or high bugs (or each one accepted in writing by the product owner)
- [ ] Release report sent (templates/release-report.md)
- [ ] Rollback plan known

## After release
- [ ] Smoke test against production
- [ ] Crash-free rate and error rates checked after 24 hours
- [ ] Escaped bugs logged and turned into automated tests
