# Design History — Game Creations

Top-level design and iteration log for the offline logical deduction web apps in this repository. All apps are built as **100% self-contained single-file offline HTML apps** (zero servers, zero external CDN dependencies) so they can be played anywhere on a desktop or travel laptop.

---

## 1. Black Box (`black-box/`)

Inspired by Eric Solomon's classic 1976 abstract deduction board game and its vintage call-and-response puzzle booklet.

### Core Design & Decisions
- **Exact Ray Physics & Automated Verification:** Implemented the full classic ray-tracing rules (direct hits taking priority over deflections/reflections, 90° diagonal deflections, edge reflections, 180° double-deflection reversals, and reversibility invariants), verified via a C# test suite (8 unit tests + 10,000-board reversibility & zero-loop property checks).
- **Mathematically Verified Unique-Solution Puzzle Book (100 Puzzles):** Because arbitrary Black Box layouts can suffer from shielded/ambiguous atoms, built an exhaustive C# solver (`scripts/generate_book.ps1`) to pre-verify 100 puzzles across 4 volumes (Apprentice 6×6 3-atom, Classic 8×8 4-atom, Master 8×8 5-atom, Grandmaster 8×8 6-atom) with:
  - Strictly **1** valid solution matching the full port call-and-response signature,
  - Every atom actively interacting with at least one ray,
  - Zero rotational/mirror duplicates.
- **Endless Offline Generator:** Ported the bitmask uniqueness verifier to in-browser JavaScript for unlimited verified unique puzzles offline.
- **Tactile Board & Post-Game Replay:** Interactive clockwise numbered ports (`1–32`), Call & Response Log with hover pairing and numeric input, scratchpad markers (`●`, `×`, `?`) with optional Field Halo, classic lower-is-better scoring (`+1` H/R, `+2` detour, `+5` wrong atom), animated post-game SVG ray-path reveal, Light/Dark themes, and offline save-code / `.json` progress sync.

---

## 2. The Search for Planet X (`planet-x/`)

An offline observatory, verified Sky Book, Rival Bot, and interactive Digital Deduction Sheet for *The Search for Planet X* (Standard 12-sector and Expert 18-sector modes).

### Core Design & Decisions
- **Three Modes in One Self-Contained App:**
  - **Vs. Bot:** Full offline solo race against a built-in Rival Astronomer Bot (`Casual` / `Sharp`) on the time track with visible sky window, Surveys, Targets, Research (`A–F`), Conferences (`X1`/`X2`), Theory Phases & Peer Review, and Locate Planet X.
  - **Pure Solo:** The full game loop without a rival bot for relaxed deduction or efficiency runs.
  - **Companion Sheet:** Blank 12- or 18-sector digital deduction pad for physical tabletop play alongside the official phone app.
- **40-Sky Verified Unambiguous Book (+ Endless 12 & 18 Generators):**
  - Built a C# sky validator and uniqueness verifier (`scripts/generate_book.ps1`) generating 24 Standard (12-sector) and 16 Expert (18-sector) skies where universal rules alone leave Planet X ambiguous among Truly Empty sectors, while the Conference clues (`X1` + `X2`) uniquely pinpoint a single Planet X sector.
- **Digital Deduction Sheet Upgrades Over Paper:**
  - Interactive Circular SVG Sky Wheel synchronized with a Sector × Object Deduction Matrix (non-prime Comet slots pre-locked, live object quotas, visible sky arc, and Survey hover arcs).
  - Full **Undo / Redo** (`Ctrl+Z` / `Ctrl+Y`), **Auto-✕** convenience toggle, and **What-If Hypothesis Branching** (test assumptions in cyan and either Keep or Discard cleanly).
  - **Optional Rule & Contradiction Coach (Default OFF):** Non-spoiler educational guidance flagging universal-rule slips (Planet X adjacent to Dwarf Planet, isolated Asteroid, Gas Cloud with no adjacent Truly Empty, Expert Dwarf Planet band violations) and contradictions against logged Surveys, Targets, Starting Info, Peer Reviews, Research, and Conference clues.

### Playtesting Refinements & Rule Corrections
1. **Expert Dwarf Planet Exact Band of 6 (`D · · · · D`):**
   - Tightened both sky generators, unit tests, and the Rule Coach from `≤ 6` to **exact span of 6 with a Dwarf Planet at each end** (6 legal patterns; rejecting 4-adjacent `D D D D` and 5-wide clusters).
   - Added a visual 6-pattern reference card directly below the Sky Wheel in Expert Mode (and in the Rules modal), matching the physical Expert player board.
2. **Always-Open Research Topics Pane:**
   - Moved Research Topics (`A–F`) and Conference unlock pills (`X1`/`X2`) into a dedicated always-visible card between Observatory Actions and the Clue Notebook, revealing each unlocked logic rule directly inside its topic card.
3. **Theory Status Visuals on Grid & Sky Wheel:**
   - Added a `Theories / Review` column on the Deduction Grid with color-coded Player (gold) and Bot (violet) status pills (`1/3`, `2/3`, `✓` confirmed + `★` first-submit bonus, `✕` rejected) and matching radial Peer Review tokens on the Circular Sky Wheel.
4. **Synchronized Theory Phase & Peer Review Rules:**
   - Fixed Theory Phase ordering so both Player and Bot submit *before* all unresolved theories advance together (`1/3` → `2/3` → Peer Review).
   - Implemented two-pass Peer Review advancement with **Peer Cascade**: when a sector is Peer Confirmed, any other unresolved theory on that sector immediately resolves (confirmed or rejected), while Peer Rejections do not cascade.
   - Closed Peer-Confirmed sectors to any further theory submissions for both Player and Bot.
   - Tagged all Peer Review notebook entries with a dedicated `PEER` badge (integrated into Rule Coach checks).
   - Added a visual **Available Theory Tokens** tray inside the Theory Phase banner (crossing out placed tokens with their sector labels) and clarified button labels (`Skip Phase (Submit 0)` vs. `Pass 2nd Theory & Advance →`).
5. **Bot & Scoring Fidelity:**
   - Enforced the no-consecutive-Research rule for the Bot (`botLastWasResearch`).
   - Corrected Dwarf Planet theory scoring to **4 pts** in Standard (12-sector) mode and **2 pts each** in Expert (18-sector) mode.

---

## 3. Logic Games Arcade & Offline iOS PWA (`index.html`, `sw.js`, `manifest.webmanifest`, `icons/`)

Added unified GitHub Pages hosting + offline Progressive Web App (PWA) support so all current and future games run smoothly on iPhone/iPad (where iOS Quick Look disables JavaScript on local `.html` files) as well as laptops and desktops:
- **Top-Level Arcade Launcher (`index.html`):** Displays cards for all games with live offline `localStorage` book progress bars, Light/Dark theme, and an iOS "Add to Home Screen" install hint (hidden automatically in standalone mode).
- **Offline Service Worker (`sw.js`) & Web App Manifest (`manifest.webmanifest`):** Pre-caches the launcher, icons (`180×180`, `192×192`, `512×512` PNGs), Black Box, and Planet X using relative GitHub Pages paths and a network-first + offline cache fallback strategy. Skips registration quietly when opened locally via `file://`.
- **iPhone / Mobile Polish:** Added `apple-touch-icon`, `viewport-fit=cover` safe-area padding, `touch-action: manipulation` (no double-tap zoom delay), responsive narrow-screen grids, and `← Games` navigation back to the launcher in both games.

---

## 4. Mastermind (`mastermind/`)

Classic code-breaking deduction game combining free play across Classic/Super/Custom presets with a verified minimal-clue static Puzzle Book.

### Core Design & Decisions
- **Canonical Duplicate-Safe Scoring & Automated Verification:** Implemented exact Mastermind Exact (`●`) and Misplaced (`○`) peg scoring (handling duplicate colors accurately via frequency minimums minus exact hits), verified with C# unit tests across 360 (No-Dupes), 1,296 (Classic), and 32,768 (Super 5-Peg) code spaces.
- **35-Puzzle Verified Minimal Unique Book (`scripts/generate_book.ps1`):**
  - **Vol I — Classic No-Dupes (`4×6`):** 15 puzzles (3–4 clues)
  - **Vol II — Classic Duplicates (`4×6`):** 10 puzzles (4–5 clues)
  - **Vol III — Super 5-Peg (`5×8`):** 10 puzzles (5–6 clues)
  - Every puzzle is exhaustively verified to have **strictly 1 unique consistent code** AND **minimal clues** (removing any single clue row leaves ≥ 2 consistent codes), rewarding one-shot deductions (`★`).
- **Free Play & Post-Game Narrowing Analysis:** Supports Classic (`4×6`), No-Dupes (`4×6`), Super (`5×8`), and Custom rules (`4–5` pegs, `6–8` colors, `8–12` guesses, duplicates ON/OFF). Upon game completion, every guess row displays the exact number of consistent codes remaining after that guess.
- **Deduction Scratchpad, Accessibility & Opt-In Logic Coach (Default OFF):**
  - Interactive Color × Slot elimination matrix (`· → ✕ → ✓`) plus 1-tap Color In/Out marking, optional `123` peg numbers for colorblind clarity, and desktop keyboard shortcuts (`1–8`, `Backspace`, `Enter`).
  - Opt-in **Logic Coach** shows live consistent-code counts and warns before submission if a draft contradicts any prior row's feedback.
- **Arcade & Offline PWA Integration:** Added Mastermind card to root `index.html`, bumped `sw.js` cache to `game-creations-v2`, and precached `./mastermind/index.html` for seamless iPhone offline play.


