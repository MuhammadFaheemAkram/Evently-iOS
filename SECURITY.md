# Security Policy

## Scope

Evently is an offline-first demo app with **no backend, no accounts, and no network calls** — all data is bundled JSON seeded into a local SwiftData store. As such, the attack surface is limited to the local device.

## Supported Versions

The `main` branch is the only actively maintained version.

| Version | Supported |
|---|---|
| `main` | ✅ |

## Reporting a Vulnerability

If you discover a security issue (for example, unsafe handling of local data, a dependency concern, or a way the app could leak information), please **do not open a public issue**. Instead:

1. Open a private security advisory via GitHub's "Report a vulnerability" flow, or
2. Contact the maintainer directly.

Please include:

- A description of the issue and its impact
- Steps to reproduce
- Any relevant logs, screenshots, or a proof of concept

We will acknowledge the report, investigate, and provide a fix or mitigation timeline as appropriate.

## Data & Privacy

Evently stores only demo data and user-generated demo content (saved events, RSVPs, a single demo profile) locally via SwiftData and `UserDefaults`. It does not collect, transmit, or share any personal data.
