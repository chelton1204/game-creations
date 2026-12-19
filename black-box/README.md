# Black Box — Offline Logic Deduction & Verified Puzzle Book

A 100% self-contained, offline-ready web app for **Black Box**, the classic abstract deduction board game invented by Eric Solomon (1976).

## How to Play (Zero Install, Works Offline Anywhere)

Double-click **`index.html`** to open it in any modern web browser (Edge, Chrome, Firefox, Safari).

### Taking It on Your Laptop / Traveling
Because `index.html` has **zero external dependencies** (all logic, graphics, styles, and all 100 verified puzzles are embedded in that single file):
- Copy `index.html` to your laptop, USB stick, or cloud folder.
- Open it anytime offline—on a plane, train, or hotel without Wi-Fi.
- Use the **💾 Sync / Save** button in the top bar to copy a compact progress code or download/import a `.json` backup to keep your solved Puzzle Book and best scores synced between desktop and laptop.

## What's Inside

- **100-Puzzle Verified Book (4 Volumes):**
  - **Vol I — Apprentice:** 15 puzzles (6×6 grid, 3 atoms)
  - **Vol II — Classic:** 35 puzzles (8×8 grid, 4 atoms)
  - **Vol III — Master:** 35 puzzles (8×8 grid, 5 atoms)
  - **Vol IV — Grandmaster:** 15 puzzles (8×8 grid, 6 atoms)
- **Guaranteed Unique Solutions:** Every single puzzle in the book was exhaustively verified by `scripts/generate_book.ps1` to confirm that:
  1. Exactly **1** atom configuration produces that board's complete port call-and-response signature (eliminating classic ambiguous shields).
  2. Every single atom actively interacts with at least one ray.
  3. No two puzzles are rotations or mirror reflections of each other.
- **Endless Unique Mode:** Generate unlimited brand-new verified-unique puzzles offline right inside the browser.
- **Call & Response Log + Post-Game Ray Replay:** Probe ports by clicking or typing port numbers (`1–32`), place guesses and scratchpad notes (`×` empty, `?` maybe), and inspect the exact animated laser paths after submitting.

## Project Structure

- `index.html` — The standalone, double-clickable offline app (this is the only file you need to play or copy when traveling).
- `src/template.html` — Source HTML/CSS/JS template.
- `scripts/generate_book.ps1` — C# ray-physics test suite + exhaustive uniqueness verifier that generates `scripts/puzzles.json`.
- `scripts/build_app.ps1` — Embeds `scripts/puzzles.json` into `src/template.html` to produce `index.html`.
