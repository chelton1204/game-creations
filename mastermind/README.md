# Mastermind — Classic Code-Breaker & Verified Puzzle Book

A 100% self-contained, offline web app for **Mastermind**, built for both iPhone/iPad (via Logic Games Arcade PWA) and desktop/laptop offline play.

## Modes Included

1. **🎯 Classic Play (Code-Breaker):**
   - **Classic (4 pegs · 6 colors · Duplicates Allowed · 10 guesses)** — 1,296 codes
   - **No-Dupes (4 pegs · 6 colors · No Duplicates · 10 guesses)** — 360 codes
   - **Super Mastermind (5 pegs · 8 colors · Duplicates Allowed · 12 guesses)** — 32,768 codes
   - **Custom** — Configure 4–5 pegs, 6–8 colors, 8–12 guesses, and duplicates ON/OFF
   - Includes **Post-Game Narrowing Analysis** showing exactly how many consistent codes remained after every guess.
2. **📖 Verified Minimal Unique-Solution Puzzle Book (35 Puzzles):**
   - **Vol I — Classic No-Dupes:** 15 puzzles (3–4 clues)
   - **Vol II — Classic Duplicates:** 10 puzzles (4–5 clues)
   - **Vol III — Super 5-Peg (8 Colors):** 10 puzzles (5–6 clues)
   - Every puzzle is verified by `scripts/generate_book.ps1` so its clues force **exactly 1 unique secret code** AND **every clue row is strictly essential** (removing any single clue breaks uniqueness).
3. **📝 Deduction Scratchpad & Optional 🎓 Logic Coach (Default OFF):**
   - Interactive Color × Slot elimination matrix (`· → ✕ → ✓`) plus 1-tap Color In/Out toggles.
   - Toggle **🎓 Coach: ON** to see the live count of remaining consistent codes and catch drafts that contradict an earlier row before submitting.
   - Toggle **`123`** peg labels anytime for colorblind-friendly clarity; keyboard shortcuts `1–8`, `Backspace`, `Enter` supported on desktop.
