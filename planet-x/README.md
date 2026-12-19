# The Search for Planet X — Offline Observatory & Digital Deduction Sheet

A 100% self-contained, offline web app for **The Search for Planet X** combining a verified unambiguous Sky Book, playable Solo Bot & Pure Solo modes, and a Digital Deduction Sheet (plus a blank Companion Mode for physical tabletop play).

## How to Play (Zero Install, Works Offline Anywhere)

Double-click **`index.html`** to open it in any modern browser. Copy that single file to your laptop or USB drive to play completely offline while traveling.

## Three Modes in One App

1. **🤖 Vs. Bot:** Full offline solo game against a built-in Rival Astronomer Bot (Casual or Sharp). Includes the visible sky window, time track, Surveys, Targets, Research (A–F), Planet X Conferences (X1/X2), Theory Phases & Peer Review, and Locate Planet X.
2. **🔭 Pure Solo:** The full game loop with no Bot racing you—great for learning or chasing personal-best efficiency.
3. **📝 Companion Sheet:** A blank 12-sector (Standard) or 18-sector (Expert) digital deduction sheet for use alongside the physical board game & official phone app.

## Key Features

- **40-Sky Verified Unambiguous Book (+ Endless Generator):**
  - **24 Standard skies (12 sectors)** and **16 Expert skies (18 sectors)** verified by `scripts/generate_book.ps1` so that universal rules + Conferences `X1`/`X2` uniquely pinpoint Planet X with zero ambiguity.
- **Interactive Circular Sky Wheel + Synced Deduction Grid:**
  - Pre-locks non-prime Comet slots automatically, shows live object quotas, highlights the current visible half of the sky, and lights up Survey arcs on hover.
  - Full **Undo / Redo** (`Ctrl+Z` / `Ctrl+Y`) and **🧪 What-If Hypothesis Mode** (branch off to test an assumption in cyan, then keep or discard cleanly).
- **Optional 🎓 Rule & Contradiction Coach (Default OFF):**
  - Toggle ON anytime to receive non-spoiler guidance when a manual mark violates a universal rule (e.g., Planet X adjacent to a Dwarf Planet, isolated Asteroid, Gas Cloud with no adjacent Truly Empty sector, or Expert Dwarf Planets failing to form one of the 6 exact `D · · · · D` band-of-6 patterns) or contradicts a logged Survey, Target, Starting Clue, Research rule, or Conference clue.
  - In Expert (18-sector) mode and the Rules modal, a visual diagram displays all **6 legal Dwarf Planet band arrangements** (`D · · · · D`), just like the physical Expert player board.
- **Offline Sync:** Copy a save code or export/import `.json` backups to keep solved skies synced between your desktop and laptop.
