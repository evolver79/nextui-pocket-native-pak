# Kickoff prompt

Paste everything below into the first agent, on the main worktree.

---

You are taking over an early-stage project: a NextUI pak that launches Pocket Native (recompiled 3DS games) on TrimUI Brick and Anbernic H700 handhelds. The goal is a reliable, releasable community pak.

Start by reading `AGENTS.md`, `docs/FINDINGS.md`, `docs/STATUS.md` and `src/launch.sh`. Then run `sh scripts/check.sh` and confirm it passes on this machine. I am on a Mac, and the scripts have only been run on Linux so far, so fix portability problems first, without weakening the tests.

Nothing has run on real hardware yet. I have access to a TrimUI Brick, and someone on Discord has offered to test on an RG35XX SP. You cannot test on a device yourself: prepare builds, tell me exactly what to try, and work from the logs I bring back.

Your first task is to get ready for M1 in `docs/STATUS.md`:
1. Verify the claims in `docs/FINDINGS.md` that `launch.sh` depends on, against current Pocket Native and NextUI source. Clone them outside this repo. Correct anything wrong or outdated.
2. Review `src/launch.sh` for ways it can fail on BusyBox, on a FAT/exFAT card, or leave the device in a bad state after a crash.
3. Make the log good enough that one failed run tells us why: which bash, EGL and GLES were used, input devices, framebuffer size, free memory, exit status. Log no personal data.
4. Build, and give me a short test request for each device, ready to send.

Then stop, and show me what you changed, what you are still unsure about, and a proposed split of M2 into tasks that can run in parallel worktrees without touching the same files. Do not start M2 before we have device logs.

Ask me before publishing, pushing, opening issues or contacting upstream. Reply in Norwegian or English; keep it short and practical. Code, commits and docs in English.
