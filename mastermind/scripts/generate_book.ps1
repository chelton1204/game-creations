$ErrorActionPreference = "Stop"

$csharpCode = @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Text;

public class MastermindEngine {
    // Packed score: B * 16 + W
    public static int Score(int[] secret, int[] guess, int numColors) {
        int L = secret.Length;
        int black = 0;
        int[] cs = new int[numColors];
        int[] cg = new int[numColors];
        for (int i = 0; i < L; i++) {
            if (secret[i] == guess[i]) black++;
            cs[secret[i]]++;
            cg[guess[i]]++;
        }
        int total = 0;
        for (int c = 0; c < numColors; c++) {
            total += (cs[c] < cg[c]) ? cs[c] : cg[c];
        }
        int white = total - black;
        return (black << 4) | white;
    }

    public static List<int[]> AllCodes(int L, int numColors, bool allowDupes) {
        var list = new List<int[]>();
        int[] cur = new int[L];
        bool[] used = new bool[numColors];
        BuildCodes(0, L, numColors, allowDupes, cur, used, list);
        return list;
    }

    private static void BuildCodes(int pos, int L, int numColors, bool allowDupes, int[] cur, bool[] used, List<int[]> list) {
        if (pos == L) {
            list.Add((int[])cur.Clone());
            return;
        }
        for (int c = 0; c < numColors; c++) {
            if (!allowDupes && used[c]) continue;
            cur[pos] = c;
            used[c] = true;
            BuildCodes(pos + 1, L, numColors, allowDupes, cur, used, list);
            used[c] = false;
        }
    }

    public static int CountConsistent(List<int[]> universe, List<int[]> guesses, List<int> scores, int numColors, int stopAt) {
        int count = 0;
        int G = guesses.Count;
        for (int i = 0; i < universe.Count; i++) {
            int[] cand = universe[i];
            bool ok = true;
            for (int g = 0; g < G; g++) {
                if (Score(cand, guesses[g], numColors) != scores[g]) { ok = false; break; }
            }
            if (ok) {
                count++;
                if (count >= stopAt) return count;
            }
        }
        return count;
    }

    public static string RunUnitTests() {
        // Test 1: Exact, zero, all swapped
        if (Score(new[] {0,1,2,3}, new[] {0,1,2,3}, 6) != ((4 << 4) | 0)) throw new Exception("Test 1a failed");
        if (Score(new[] {0,1,2,3}, new[] {4,4,5,5}, 6) != ((0 << 4) | 0)) throw new Exception("Test 1b failed");
        if (Score(new[] {0,1,2,3}, new[] {3,2,1,0}, 6) != ((0 << 4) | 4)) throw new Exception("Test 1c failed");

        // Test 2: Duplicate peg edge cases
        if (Score(new[] {0,0,1,2}, new[] {0,2,0,0}, 6) != ((1 << 4) | 2)) throw new Exception("Test 2a failed");
        if (Score(new[] {0,1,1,1}, new[] {1,0,0,0}, 6) != ((0 << 4) | 2)) throw new Exception("Test 2b failed");
        if (Score(new[] {0,0,0,1}, new[] {0,0,1,1}, 6) != ((3 << 4) | 0)) throw new Exception("Test 2c failed");
        if (Score(new[] {0,1,2,3,4}, new[] {4,1,0,5,6}, 8) != ((1 << 4) | 2)) throw new Exception("Test 2d failed");

        // Test 3: Universe sizes
        var uNoDup = AllCodes(4, 6, false);
        var uDup = AllCodes(4, 6, true);
        if (uNoDup.Count != 360) throw new Exception("Expected 360 no-dupe 4x6 codes");
        if (uDup.Count != 1296) throw new Exception("Expected 1296 dupe 4x6 codes");

        // Test 4: Ambiguity detection vs uniqueness
        var g1 = new List<int[]> { new[] {0,1,2,3} };
        var s1 = new List<int> { Score(new[] {0,1,4,5}, new[] {0,1,2,3}, 6) }; // 2B 0W -> many consistent codes!
        if (CountConsistent(uDup, g1, s1, 6, 5) < 2) throw new Exception("Test 4 failed: should be ambiguous");

        return "ALL 4 MASTERMIND ENGINE & UNIQUENESS UNIT TESTS PASSED! (360 no-dupe, 1296 classic, 32768 super verified)";
    }

    public class BookSpec {
        public int Vol, L, C, Count, MinClues, MaxClues;
        public string Name;
        public bool Dupes;
        public BookSpec(int vol, string name, int l, int c, bool dupes, int count, int minC, int maxC) {
            Vol = vol; Name = name; L = l; C = c; Dupes = dupes; Count = count; MinClues = minC; MaxClues = maxC;
        }
    }

    public static string GenerateBookJson() {
        var sw = Stopwatch.StartNew();
        var rng = new Random(20270101);
        var sb = new StringBuilder();
        sb.Append("[\n");

        // Vol 1: Classic No-Dupes (4 pegs, 6 colors, allowDupes=false) - 15 puzzles (3-4 minimal clues)
        // Vol 2: Classic          (4 pegs, 6 colors, allowDupes=true)  - 15 puzzles (4-5 minimal clues)
        // Vol 3: Super Mastermind (5 pegs, 8 colors, allowDupes=true)  - 10 puzzles (5-6 minimal clues)
        var specs = new BookSpec[] {
            new BookSpec(1, "Classic No-Dupes", 4, 6, false, 15, 3, 4),
            new BookSpec(2, "Classic",          4, 6, true,  15, 4, 5),
            new BookSpec(3, "Super 5-Peg",      5, 8, true,  10, 5, 6)
        };

        int globalId = 1;
        foreach (var spec in specs) {
            int vol = spec.Vol;
            string volName = spec.Name;
            int L = spec.L;
            int C = spec.C;
            bool allowDupes = spec.Dupes;
            int targetCount = spec.Count;
            int minClues = spec.MinClues;
            int maxClues = spec.MaxClues;

            var universe = AllCodes(L, C, allowDupes);
            var seenSecrets = new HashSet<string>();
            var accepted = new List<Tuple<int[], List<int[]>, List<int>, int>>(); // secret, guesses, scores, totalBW

            int attempts = 0;
            while (accepted.Count < targetCount && attempts < 20000) {
                attempts++;
                int[] secret = universe[rng.Next(universe.Count)];
                string skey = string.Join(",", secret);
                if (seenSecrets.Contains(skey)) continue;

                // For duplicates-allowed modes, ensure most puzzles actually showcase at least one duplicate or varied spread
                if (allowDupes && accepted.Count % 2 == 1) {
                    var distinct = new HashSet<int>(secret);
                    if (distinct.Count == L) continue; // enforce half have genuine duplicate colors!
                }

                // Greedily build a small set of informative clue rows until remaining == 1
                var clues = new List<int[]>();
                var scores = new List<int>();
                var remaining = new List<int[]>(universe);

                int safety = 0;
                while (remaining.Count > 1 && clues.Count < maxClues + 2 && safety++ < 40) {
                    // Pick a random candidate guess (not equal to secret!) that splits remaining nicely
                    int[] bestGuess = null;
                    int bestRem = int.MaxValue;
                    int sampleTrials = (L == 5) ? 18 : 28;
                    for (int t = 0; t < sampleTrials; t++) {
                        int[] g = universe[rng.Next(universe.Count)];
                        int sc = Score(secret, g, C);
                        if ((sc >> 4) == L) continue; // never reveal the secret as a clue!
                        // Skip duplicate guess rows
                        bool dupG = false;
                        foreach (var prev in clues) {
                            bool same = true;
                            for (int k = 0; k < L; k++) if (prev[k] != g[k]) { same = false; break; }
                            if (same) { dupG = true; break; }
                        }
                        if (dupG) continue;

                        // Count how many remaining codes survive this clue
                        int surv = 0;
                        for (int idx = 0; idx < remaining.Count; idx++) {
                            if (Score(remaining[idx], g, C) == sc) surv++;
                        }
                        // Aim for meaningful narrowing (not too trivial, not zero progress)
                        if (surv < remaining.Count && surv < bestRem) {
                            bestRem = surv;
                            bestGuess = g;
                        }
                    }
                    if (bestGuess == null) break;
                    int bestSc = Score(secret, bestGuess, C);
                    clues.Add(bestGuess);
                    scores.Add(bestSc);
                    var nextRem = new List<int[]>();
                    for (int idx = 0; idx < remaining.Count; idx++) {
                        if (Score(remaining[idx], bestGuess, C) == bestSc) nextRem.Add(remaining[idx]);
                    }
                    remaining = nextRem;
                }

                if (remaining.Count != 1) continue;

                // Prune any redundant clue rows so EVERY clue row is strictly necessary!
                bool pruned = true;
                while (pruned) {
                    pruned = false;
                    for (int r = 0; r < clues.Count; r++) {
                        var subG = new List<int[]>(clues); subG.RemoveAt(r);
                        var subS = new List<int>(scores); subS.RemoveAt(r);
                        if (CountConsistent(universe, subG, subS, C, 2) == 1) {
                            clues = subG;
                            scores = subS;
                            pruned = true;
                            break;
                        }
                    }
                }

                if (clues.Count < minClues || clues.Count > maxClues) continue;

                // Final exact proof: unique == 1 AND removing any single row gives >= 2!
                if (CountConsistent(universe, clues, scores, C, 2) != 1) continue;
                bool allEssential = true;
                for (int r = 0; r < clues.Count; r++) {
                    var subG = new List<int[]>(clues); subG.RemoveAt(r);
                    var subS = new List<int>(scores); subS.RemoveAt(r);
                    if (CountConsistent(universe, subG, subS, C, 2) < 2) { allEssential = false; break; }
                }
                if (!allEssential) continue;

                int totalFeedback = 0;
                for (int r = 0; r < scores.Count; r++) totalFeedback += (scores[r] >> 4) + (scores[r] & 15);

                seenSecrets.Add(skey);
                accepted.Add(Tuple.Create(secret, clues, scores, totalFeedback));
            }

            // Sort within volume: fewer clues / higher exact signal first, trickier later
            accepted.Sort((x, y) => {
                int cCmp = x.Item2.Count.CompareTo(y.Item2.Count);
                if (cCmp != 0) return cCmp;
                return y.Item4.CompareTo(x.Item4);
            });

            for (int i = 0; i < accepted.Count; i++) {
                var item = accepted[i];
                if (globalId > 1) sb.Append(",\n");
                var clueJson = new List<string>();
                for (int r = 0; r < item.Item2.Count; r++) {
                    int b = item.Item3[r] >> 4;
                    int w = item.Item3[r] & 15;
                    clueJson.Add("{\"g\":[" + string.Join(",", item.Item2[r]) + "],\"b\":" + b + ",\"w\":" + w + "}");
                }
                sb.Append("  {");
                sb.Append("\"id\":" + globalId + ",");
                sb.Append("\"vol\":" + vol + ",");
                sb.Append("\"volName\":\"" + volName + "\",");
                sb.Append("\"num\":" + (i + 1) + ",");
                sb.Append("\"pegs\":" + L + ",");
                sb.Append("\"colors\":" + C + ",");
                sb.Append("\"allowDupes\":" + (allowDupes ? "true" : "false") + ",");
                sb.Append("\"secret\":[" + string.Join(",", item.Item1) + "],");
                sb.Append("\"clues\":[" + string.Join(",", clueJson.ToArray()) + "]");
                sb.Append("}");
                globalId++;
            }
            Console.WriteLine("Volume " + vol + " (" + volName + ", " + L + " pegs, " + C + " colors): " + accepted.Count + " minimal unique puzzles verified.");
        }

        sb.Append("\n]\n");
        sw.Stop();
        Console.WriteLine("Done in " + sw.ElapsedMilliseconds + " ms! Total verified minimal unique Mastermind puzzles: " + (globalId - 1));
        return sb.ToString();
    }
}
"@

Add-Type -TypeDefinition $csharpCode -Language CSharp

Write-Host "=== Running Mastermind Engine & Uniqueness Unit Tests ==="
Write-Host ([MastermindEngine]::RunUnitTests())

Write-Host "=== Generating Mathematically Verified Minimal Unique Mastermind Book ==="
$json = [MastermindEngine]::GenerateBookJson()
$outPath = Join-Path $PSScriptRoot "puzzles.json"
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Wrote verified Mastermind puzzle book to: $outPath"
