# Project status (2026-12-23) — v5

**Phase:** 1, audio-routing feasibility prototype. Translation is not built.

| Item | State |
|---|---|
| Prototype source (4 Swift files) | Written; syntax check passed; not type-checked or compiled by the AI |
| XcodeGen project generation | v5 source passed on Linux (2.45.4) |
| `channelAssignments` line | Verified: old and new forms are both type-correct |
| ToneFactory | Compiled and run on Linux; valid 2.3 s mono WAV |
| Apple SDK compile | **Not done by any AI.** The AI cannot run the user's GitHub Actions |
| GitHub Actions / IPA | User reports the project is "already running"; no log or result shared with the AI |
| AltStore install | Not confirmed |
| Device audio tests (iPhone XS Max, iOS 18, Liberty 5) | No results received |
| Simultaneous independent output | Not expected; unverified on device |
| Turn-by-turn route switching | Expected to work; unverified on device |

**Source of truth:** the user's GitHub repository. The AI has not seen it. This package is the AI's latest copy
(based on the user's `PocketInterpreter-v4-reviewed.zip`). Where they differ, the repository wins.

**Do not start** the translation app until the device test results are in.
