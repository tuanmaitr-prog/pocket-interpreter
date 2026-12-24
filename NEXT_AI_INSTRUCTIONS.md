# Instructions for the next AI

## Rules
- Continue from the current repository. Do not restart, replace the repo or revert work.
- Ask for the latest repository ZIP first; this package may be behind it. Merge, don't overwrite.
- Do not claim compilation or device behavior without evidence.
- Do not assume Bluetooth + speaker can run independently.
- Near usage limits: start nothing new, save, update the five handoff files, package a versioned ZIP.

## Next steps, in order
0. The pending check is the GitHub Actions run of the v5 source. Ask for its result before changing code.
1. Ask what "running" means: CI build running, IPA built, or app running on the phone.
2. If the build failed: get the `error:` lines and fix only those.
3. If the app runs: get the **Share report** text plus what was actually heard. Run README section 6:
   route names, tone on each device, mic level, 20-switch count and timings, earbud removal, simultaneous test.
4. If switching passes 20/20 with acceptable delay: propose the half-duplex translator (two direction buttons),
   choosing recognition, translation and speech services after checking current Vietnamese and Spanish support.
   Keys must not be hardcoded. Get the user's agreement before building.
5. If it fails: use the fallbacks in README section 7.
