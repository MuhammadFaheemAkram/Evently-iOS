## Summary

Briefly describe what this PR does and why.

## Related issue

Closes #(issue)

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Refactor / cleanup
- [ ] Documentation
- [ ] Tooling / CI

## Changes

- …
- …

## Testing

- [ ] `xcodebuild build` succeeds
- [ ] `xcodebuild test` passes (Swift Testing suite)
- [ ] Verified on the iOS Simulator
- [ ] Added / updated tests for the change

## Screenshots (if UI)

| Before | After |
|---|---|
|  |  |

## Checklist

- [ ] Follows the architecture in [`docs/ARCHITECTURE.md`](../docs/ARCHITECTURE.md)
- [ ] New types live in the correct layer (Domain / Data / Core / Feature)
- [ ] No `UserDefaults` / `UNUserNotificationCenter` / `BGTaskScheduler` calls outside their store/scheduler/coordinator
- [ ] Conventional Commit message (`<type>(<scope>): <message>`)
