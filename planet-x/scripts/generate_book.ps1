$ErrorActionPreference = "Stop"

$csharpCode = @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Text;

public class PlanetXEngine {
    // Object codes:
    // C = Comet, A = Asteroid, D = Dwarf Planet, G = Gas Cloud, E = Truly Empty, X = Planet X
    public const int C = 0, A = 1, D = 2, G = 3, E = 4, X = 5;
    public static readonly string[] CODE = { "C", "A", "D", "G", "E", "X" };
    public static readonly string[] SINGULAR = { "Comet", "Asteroid", "Dwarf Planet", "Gas Cloud", "Truly Empty sector", "Planet X" };
    public static readonly string[] PLURAL = { "Comets", "Asteroids", "Dwarf Planets", "Gas Clouds", "Truly Empty sectors", "Planet X" };
    public static string Indef(int t) { return (t == A ? "an " : "a ") + SINGULAR[t]; }

    public static bool IsPrimeSector(int sector1Based) {
        return sector1Based == 2 || sector1Based == 3 || sector1Based == 5 ||
               sector1Based == 7 || sector1Based == 11 || sector1Based == 13 || sector1Based == 17;
    }

    public static int CircDist(int N, int i, int j) {
        int d = Math.Abs(i - j);
        return Math.Min(d, N - d);
    }

    public static int LeftOf(int N, int i) { return (i - 1 + N) % N; }
    public static int RightOf(int N, int i) { return (i + 1) % N; }
    public static int OppOf(int N, int i) { return (i + N / 2) % N; }

    public static bool FitsInBand(int N, List<int> indices, int bandSize) {
        if (indices.Count == 0) return true;
        // Check if there exists a start sector s such that all indices fall in [s, s + bandSize - 1] mod N
        for (int s = 0; s < N; s++) {
            bool ok = true;
            for (int k = 0; k < indices.Count; k++) {
                int off = (indices[k] - s + N) % N;
                if (off >= bandSize) { ok = false; break; }
            }
            if (ok) return true;
        }
        return false;
    }

    public static int MinBandSize(int N, List<int> indices) {
        if (indices.Count <= 1) return indices.Count;
        for (int b = indices.Count; b <= N; b++) {
            if (FitsInBand(N, indices, b)) return b;
        }
        return N;
    }

    public static bool ValidateUniversalRules(int[] sky) {
        int N = sky.Length;
        bool isExpert = (N == 18);
        int[] counts = new int[6];
        var dIdx = new List<int>();
        for (int i = 0; i < N; i++) {
            int t = sky[i];
            if (t < 0 || t > 5) return false;
            counts[t]++;
            if (t == C && !IsPrimeSector(i + 1)) return false;
            if (t == D) dIdx.Add(i);
        }
        // Check exact counts
        if (counts[C] != 2 || counts[A] != 4 || counts[G] != 2 || counts[X] != 1) return false;
        if (isExpert) {
            if (counts[D] != 4 || counts[E] != 5) return false;
            // Official Expert Rule: All 4 Dwarf Planets must span a band of EXACTLY 6 sectors
            // with a Dwarf Planet at each end (D _ _ _ _ D -> 6 possible arrangements).
            if (MinBandSize(N, dIdx) != 6) return false;
        } else {
            if (counts[D] != 1 || counts[E] != 2) return false;
        }

        for (int i = 0; i < N; i++) {
            int t = sky[i];
            int l = sky[LeftOf(N, i)];
            int r = sky[RightOf(N, i)];
            if (t == A) {
                // Every asteroid must be adjacent to at least one other asteroid
                if (l != A && r != A) return false;
            } else if (t == G) {
                // Every gas cloud must be adjacent to at least one Truly Empty sector
                if (l != E && r != E) return false;
            } else if (t == X) {
                // Planet X cannot be adjacent to a Dwarf Planet
                if (l == D || r == D) return false;
            }
        }
        return true;
    }

    public class Clue {
        public string Kind;   // predicate kind
        public int T1;
        public int T2;
        public int Param;
        public string Topic;  // short label for Research button (e.g. "Comets & Asteroids")
        public string Text;   // human-readable text
    }

    public static bool EvalClue(int[] sky, Clue c) {
        int N = sky.Length;
        var pos1 = new List<int>();
        var pos2 = new List<int>();
        for (int i = 0; i < N; i++) {
            if (sky[i] == c.T1) pos1.Add(i);
            if (c.T2 >= 0 && sky[i] == c.T2) pos2.Add(i);
        }

        switch (c.Kind) {
            case "ALL_ADJ":
                foreach (int i in pos1) {
                    if (sky[LeftOf(N, i)] != c.T2 && sky[RightOf(N, i)] != c.T2) return false;
                }
                return pos1.Count > 0;
            case "NONE_ADJ":
                foreach (int i in pos1) {
                    if (sky[LeftOf(N, i)] == c.T2 || sky[RightOf(N, i)] == c.T2) return false;
                }
                return true;
            case "SOME_ADJ":
                foreach (int i in pos1) {
                    if (sky[LeftOf(N, i)] == c.T2 || sky[RightOf(N, i)] == c.T2) return true;
                }
                return false;
            case "ALL_OPP":
                foreach (int i in pos1) {
                    if (sky[OppOf(N, i)] != c.T2) return false;
                }
                return pos1.Count > 0;
            case "NONE_OPP":
                foreach (int i in pos1) {
                    if (sky[OppOf(N, i)] == c.T2) return false;
                }
                return true;
            case "SOME_OPP":
                foreach (int i in pos1) {
                    if (sky[OppOf(N, i)] == c.T2) return true;
                }
                return false;
            case "WITHIN_BAND":
                return FitsInBand(N, pos1, c.Param);
            case "ALL_WITHIN_DIST":
                foreach (int i in pos1) {
                    bool ok = false;
                    foreach (int j in pos2) {
                        if (CircDist(N, i, j) <= c.Param) { ok = true; break; }
                    }
                    if (!ok) return false;
                }
                return pos1.Count > 0;
            case "NONE_WITHIN_DIST":
                foreach (int i in pos1) {
                    foreach (int j in pos2) {
                        if (CircDist(N, i, j) <= c.Param) return false;
                    }
                }
                return true;
            case "X_ADJ": {
                int xi = pos1[0];
                return sky[LeftOf(N, xi)] == c.T2 || sky[RightOf(N, xi)] == c.T2;
            }
            case "X_NOT_ADJ": {
                int xi = pos1[0];
                return sky[LeftOf(N, xi)] != c.T2 && sky[RightOf(N, xi)] != c.T2;
            }
            case "X_OPP": {
                int xi = pos1[0];
                return sky[OppOf(N, xi)] == c.T2;
            }
            case "X_NOT_OPP": {
                int xi = pos1[0];
                return sky[OppOf(N, xi)] != c.T2;
            }
            case "X_WITHIN_DIST": {
                int xi = pos1[0];
                foreach (int j in pos2) if (CircDist(N, xi, j) <= c.Param) return true;
                return false;
            }
            case "X_NOT_WITHIN_DIST": {
                int xi = pos1[0];
                foreach (int j in pos2) if (CircDist(N, xi, j) <= c.Param) return false;
                return true;
            }
            default:
                throw new Exception("Unknown clue kind: " + c.Kind);
        }
    }

    // Count how many candidate positions among {X, E, ...} can validly be Planet X
    // given all visible objects (C, A, D, G) fixed and the supplied list of clues.
    public static int CountValidXPositions(int[] sky, List<Clue> clues) {
        int N = sky.Length;
        var xeSpots = new List<int>();
        for (int i = 0; i < N; i++) {
            if (sky[i] == X || sky[i] == E) xeSpots.Add(i);
        }
        int[] testSky = (int[])sky.Clone();
        int valid = 0;
        foreach (int cand in xeSpots) {
            foreach (int p in xeSpots) testSky[p] = E;
            testSky[cand] = X;
            if (!ValidateUniversalRules(testSky)) continue;
            bool ok = true;
            if (clues != null) {
                for (int k = 0; k < clues.Count; k++) {
                    if (!EvalClue(testSky, clues[k])) { ok = false; break; }
                }
            }
            if (ok) valid++;
        }
        return valid;
    }

    public static int[] GenerateRandomValidSky(int N, Random rng) {
        bool isExpert = (N == 18);
        int[] primes = isExpert ? new int[] { 1, 2, 4, 6, 10, 12, 16 } : new int[] { 1, 2, 4, 6, 10 };

        for (int attempt = 0; attempt < 10000; attempt++) {
            int[] sky = new int[N];
            for (int i = 0; i < N; i++) sky[i] = -1;

            // 1. Place 2 Comets on distinct prime sectors
            int p1 = primes[rng.Next(primes.Length)];
            int p2 = primes[rng.Next(primes.Length)];
            if (p1 == p2) continue;
            sky[p1] = C;
            sky[p2] = C;

            // 2. Place 4 Asteroids (either two pairs or one block of 4)
            bool block4 = (rng.Next(4) == 0);
            bool okA = true;
            if (block4) {
                int s = rng.Next(N);
                for (int k = 0; k < 4; k++) {
                    int idx = (s + k) % N;
                    if (sky[idx] != -1) { okA = false; break; }
                    sky[idx] = A;
                }
            } else {
                for (int pair = 0; pair < 2 && okA; pair++) {
                    bool placed = false;
                    for (int t = 0; t < 25; t++) {
                        int s = rng.Next(N);
                        int s2 = (s + 1) % N;
                        if (sky[s] == -1 && sky[s2] == -1) {
                            sky[s] = A; sky[s2] = A;
                            placed = true; break;
                        }
                    }
                    if (!placed) okA = false;
                }
            }
            if (!okA) continue;

            // 3. Place Dwarf Planet(s)
            if (isExpert) {
                // Pick one of the 6 official exact-6-band patterns: D _ _ _ _ D
                int[][] dPatterns = new int[][] {
                    new int[] { 0, 1, 2, 5 },
                    new int[] { 0, 1, 3, 5 },
                    new int[] { 0, 1, 4, 5 },
                    new int[] { 0, 2, 3, 5 },
                    new int[] { 0, 2, 4, 5 },
                    new int[] { 0, 3, 4, 5 }
                };
                int bandStart = rng.Next(N);
                int[] pat = dPatterns[rng.Next(dPatterns.Length)];
                bool okD = true;
                for (int k = 0; k < 4; k++) {
                    int idx = (bandStart + pat[k]) % N;
                    if (sky[idx] != -1) { okD = false; break; }
                }
                if (!okD) continue;
                for (int k = 0; k < 4; k++) sky[(bandStart + pat[k]) % N] = D;
            } else {
                var open = new List<int>();
                for (int i = 0; i < N; i++) if (sky[i] == -1) open.Add(i);
                if (open.Count == 0) continue;
                sky[open[rng.Next(open.Count)]] = D;
            }

            // 4. Place remaining slots: 2 Gas Clouds, 1 Planet X, rest Truly Empty
            var rem = new List<int>();
            for (int i = 0; i < N; i++) if (sky[i] == -1) rem.Add(i);
            for (int i = rem.Count - 1; i > 0; i--) {
                int j = rng.Next(i + 1);
                int tmp = rem[i]; rem[i] = rem[j]; rem[j] = tmp;
            }
            sky[rem[0]] = G;
            sky[rem[1]] = G;
            sky[rem[2]] = X;
            for (int k = 3; k < rem.Count; k++) sky[rem[k]] = E;

            if (ValidateUniversalRules(sky)) return sky;
        }
        return null;
    }

    public static List<Clue> CandidateXClues(int[] sky) {
        int N = sky.Length;
        var list = new List<Clue>();
        int[] targets = { C, A, D, G };
        foreach (int t in targets) {
            // Skip X_NOT_ADJ D (already universal rule!)
            if (t != D) {
                var c1 = new Clue { Kind = "X_ADJ", T1 = X, T2 = t, Param = 0, Topic = "Planet X", Text = "Planet X is adjacent to at least one " + SINGULAR[t] + "." };
                if (EvalClue(sky, c1)) list.Add(c1);

                var c2 = new Clue { Kind = "X_NOT_ADJ", T1 = X, T2 = t, Param = 0, Topic = "Planet X", Text = "Planet X is NOT adjacent to any " + SINGULAR[t] + "." };
                if (EvalClue(sky, c2)) list.Add(c2);
            }

            var c3 = new Clue { Kind = "X_OPP", T1 = X, T2 = t, Param = 0, Topic = "Planet X", Text = "Planet X is directly opposite " + Indef(t) + "." };
            if (EvalClue(sky, c3)) list.Add(c3);

            var c4 = new Clue { Kind = "X_NOT_OPP", T1 = X, T2 = t, Param = 0, Topic = "Planet X", Text = "Planet X is NOT directly opposite " + Indef(t) + "." };
            if (EvalClue(sky, c4)) list.Add(c4);

            foreach (int dist in new int[] { 2, 3 }) {
                if (dist == 3 && N == 12 && t == A) continue; // usually trivially true on 12
                var c5 = new Clue { Kind = "X_WITHIN_DIST", T1 = X, T2 = t, Param = dist, Topic = "Planet X", Text = "Planet X is within " + dist + " sectors of " + Indef(t) + "." };
                if (EvalClue(sky, c5)) list.Add(c5);

                var c6 = new Clue { Kind = "X_NOT_WITHIN_DIST", T1 = X, T2 = t, Param = dist, Topic = "Planet X", Text = "Planet X is NOT within " + dist + " sectors of any " + SINGULAR[t] + "." };
                if (EvalClue(sky, c6)) list.Add(c6);
            }
        }
        return list;
    }

    public static List<Clue> CandidateResearchClues(int[] sky) {
        int N = sky.Length;
        bool isExpert = (N == 18);
        var list = new List<Clue>();
        int[] objs = { C, A, D, G };

        // Pairwise adjacency & opposite & distance clues between C, A, D, G (and E where interesting)
        for (int i = 0; i < objs.Length; i++) {
            for (int j = 0; j < objs.Length; j++) {
                if (i == j) continue;
                int t1 = objs[i], t2 = objs[j];
                string topic = PLURAL[t1] + " & " + PLURAL[t2];
                // Normalize topic order for cleaner display
                if (t1 > t2) topic = PLURAL[t2] + " & " + PLURAL[t1];

                var cAllAdj = new Clue { Kind = "ALL_ADJ", T1 = t1, T2 = t2, Param = 0, Topic = topic,
                    Text = (t1 == D && !isExpert)
                        ? ("The Dwarf Planet is adjacent to " + Indef(t2) + ".")
                        : ("Every " + SINGULAR[t1] + " is adjacent to at least one " + SINGULAR[t2] + ".") };
                if (EvalClue(sky, cAllAdj)) list.Add(cAllAdj);

                if (t1 < t2) {
                    var cNoneAdj = new Clue { Kind = "NONE_ADJ", T1 = t1, T2 = t2, Param = 0, Topic = topic,
                        Text = "No " + SINGULAR[t1] + " is adjacent to " + Indef(t2) + "." };
                    if (EvalClue(sky, cNoneAdj)) list.Add(cNoneAdj);

                    var cNoneOpp = new Clue { Kind = "NONE_OPP", T1 = t1, T2 = t2, Param = 0, Topic = topic,
                        Text = "No " + SINGULAR[t1] + " is directly opposite " + Indef(t2) + "." };
                    if (EvalClue(sky, cNoneOpp)) list.Add(cNoneOpp);

                    var cSomeOpp = new Clue { Kind = "SOME_OPP", T1 = t1, T2 = t2, Param = 0, Topic = topic,
                        Text = "At least one " + SINGULAR[t1] + " is directly opposite " + Indef(t2) + "." };
                    if (EvalClue(sky, cSomeOpp)) list.Add(cSomeOpp);
                }

                var cWithin2 = new Clue { Kind = "ALL_WITHIN_DIST", T1 = t1, T2 = t2, Param = 2, Topic = topic,
                    Text = (t1 == D && !isExpert)
                        ? ("The Dwarf Planet is within 2 sectors of " + Indef(t2) + ".")
                        : ("Every " + SINGULAR[t1] + " is within 2 sectors of " + Indef(t2) + ".") };
                if (EvalClue(sky, cWithin2)) list.Add(cWithin2);
            }
        }

        // Same-type band clues (e.g. Comets, Gas Clouds, Asteroids) - skip Dwarf Planets on Expert since band of 6 is universal!
        foreach (int t in new int[] { C, G, A }) {
            var pos = new List<int>();
            for (int i = 0; i < N; i++) if (sky[i] == t) pos.Add(i);
            int minB = MinBandSize(N, pos);
            int maxUseful = isExpert ? 8 : 6;
            if (minB <= maxUseful) {
                int reportB = minB;
                if (reportB == 2 && (t == C || t == G)) {
                    list.Add(new Clue { Kind = "ALL_ADJ", T1 = t, T2 = t, Param = 0, Topic = PLURAL[t],
                        Text = "The two " + PLURAL[t] + " are adjacent to each other." });
                } else {
                    list.Add(new Clue { Kind = "WITHIN_BAND", T1 = t, T2 = -1, Param = reportB, Topic = PLURAL[t],
                        Text = "All " + PLURAL[t] + " are within a band of " + reportB + " sectors or fewer." });
                }
            }
            if ((t == C || t == G) && minB > 2) {
                list.Add(new Clue { Kind = "NONE_ADJ", T1 = t, T2 = t, Param = 0, Topic = PLURAL[t],
                    Text = "The two " + PLURAL[t] + " are NOT adjacent to each other." });
            }
        }

        // Empty-sector relationships (skip G ALL_ADJ E since that's universal!)
        foreach (int t in new int[] { C, A, D }) {
            string topic = PLURAL[t] + " & Empty";
            var cNoneE = new Clue { Kind = "NONE_ADJ", T1 = t, T2 = E, Param = 0, Topic = topic,
                Text = "No " + SINGULAR[t] + " is adjacent to a Truly Empty sector." };
            if (EvalClue(sky, cNoneE)) list.Add(cNoneE);
        }

        return list;
    }

    public static string EscapeJson(string s) {
        return s.Replace("\\", "\\\\").Replace("\"", "\\\"");
    }

    public static string ClueToJson(Clue c) {
        return "{\"kind\":\"" + c.Kind + "\",\"t1\":" + c.T1 + ",\"t2\":" + c.T2 + ",\"param\":" + c.Param +
               ",\"topic\":\"" + EscapeJson(c.Topic) + "\",\"text\":\"" + EscapeJson(c.Text) + "\"}";
    }

    public static string RunUnitTests() {
        var sb = new StringBuilder();

        // Test 1: Standard 12-sector valid sky
        // Sectors 1..12 (0..11):
        // 1:A, 2:A, 3:C(prime), 4:G, 5:E, 6:G, 7:C(prime), 8:A, 9:A, 10:D, 11:E, 12:X
        // Check: X at 12 (idx 11), neighbors 11(E) and 1(A) -> not D! G at 4 adj 5(E); G at 6 adj 5(E). C at 3,7 primes. A pairs (1,2) & (8,9).
        int[] valid12 = { A, A, C, G, E, G, C, A, A, D, E, X };
        if (!ValidateUniversalRules(valid12)) throw new Exception("Test 1 failed: valid12 rejected!");

        // Test 2: Comet on non-prime sector MUST fail
        int[] badComet = { C, A, A, G, E, G, C, A, A, D, E, X }; // sector 1 is not prime
        if (ValidateUniversalRules(badComet)) throw new Exception("Test 2 failed: non-prime Comet accepted!");

        // Test 3: Planet X adjacent to Dwarf Planet MUST fail
        int[] badXD = { A, A, C, G, E, G, C, A, A, E, D, X }; // D at 11 adj X at 12
        if (ValidateUniversalRules(badXD)) throw new Exception("Test 3 failed: X adjacent to D accepted!");

        // Test 4: Isolated Asteroid MUST fail
        int[] badA = { A, E, C, G, A, G, C, A, A, D, E, X }; // A at 1 is isolated
        if (ValidateUniversalRules(badA)) throw new Exception("Test 4 failed: isolated Asteroid accepted!");

        // Test 5: Gas Cloud not adjacent to Truly Empty (adjacent to Planet X does NOT count!) MUST fail
        int[] badG = { A, A, C, G, X, G, C, A, A, D, E, E }; // G at 4 & 6 adj X(5), NOT E!
        if (ValidateUniversalRules(badG)) throw new Exception("Test 5 failed: Gas Cloud adjacent only to Planet X accepted!");

        // Test 6: Ambiguous Planet X detection (universal rules alone allow BOTH sector 5 and sector 12 as X!)
        // In valid12: E at 5 (idx 4), E at 11 (idx 10), X at 12 (idx 11).
        // Can X be at 5? No, both Gas Clouds at 4 and 6 need E at 5!
        // Can X be at 11? No, D is at 10! So valid12 actually has 1 X spot by universal rules.
        // Let's make one where BOTH idx 10 and idx 11 are valid X spots:
        // Move D to idx 8? Wait: { A, A, C, G, E, G, C, D, A, A, E, X } -> G at 4,6 satisfied by E at 5; D at 8 (idx 7) not adj 11(idx 10) or 12(idx 11)!
        int[] ambig12 = { A, A, C, G, E, G, C, D, A, A, E, X };
        if (!ValidateUniversalRules(ambig12)) throw new Exception("Test 6a failed: ambig12 should be valid");
        int baseX = CountValidXPositions(ambig12, null);
        if (baseX != 2) throw new Exception("Test 6b failed: expected 2 valid X spots without clues, got " + baseX);
        // Adding X_ADJ A distinguishes idx 11 (adj idx 0=A) vs idx 10 (adj idx 9=A -> BOTH adj A!), whereas
        // X_ADJ A? Both idx 10 (left=9 is A) and idx 11 (right=0 is A) are adj A!
        // Whereas X_OPP G (idx 11 opp idx 5=G; idx 10 opp idx 4=E) uniquely pins down idx 11!
        var pinClue = new List<Clue> { new Clue { Kind = "X_OPP", T1 = X, T2 = G, Param = 0 } };
        if (CountValidXPositions(ambig12, pinClue) != 1) throw new Exception("Test 6c failed: X_OPP G should uniquely pin down Planet X!");

        // Test 7: Expert 18-sector Dwarf Planet EXACT band-of-6 check (D _ _ _ _ D)
        // Valid 18-sector with 4 D at 0, 1, 3, 5 (exact span 6: D D . D . D!)
        int[] valid18 = { D, D, C, D, E, D, G, E, G, E, C, A, A, X, A, A, E, E };
        if (!ValidateUniversalRules(valid18)) throw new Exception("Test 7a failed: valid18 with exact band of 6 should pass!");

        // Test 7b: Wrapping Planet X adjacent to D at 0 MUST fail!
        int[] badWrap18 = (int[])valid18.Clone();
        badWrap18[13] = E; badWrap18[17] = X;
        if (ValidateUniversalRules(badWrap18)) throw new Exception("Test 7b failed: X at 17 wraps adjacent to D at 0!");

        // Test 7c: Dwarf Planets spanning 7+ sectors MUST fail!
        int[] badWide18 = (int[])valid18.Clone();
        badWide18[5] = E; badWide18[7] = D; // span 0..7 = 8 > 6
        if (ValidateUniversalRules(badWide18)) throw new Exception("Test 7c failed: Dwarf Planets wider than 6 accepted!");

        // Test 7d: Dwarf Planets spanning ONLY 5 sectors (0,1,3,4 -> D D . D D) MUST ALSO fail!
        int[] badTight5 = (int[])valid18.Clone();
        badTight5[5] = E; badTight5[4] = D; // span 0..4 = 5 != 6
        if (ValidateUniversalRules(badTight5)) throw new Exception("Test 7d failed: 5-wide Dwarf Planet band accepted (must be exact 6)!");

        // Test 7e: 4 adjacent Dwarf Planets (D D D D, span 4) MUST fail!
        int[] badTight4 = { D, D, D, D, E, E, G, E, G, E, C, A, A, X, A, A, C, E }; // C at 10(S11), 16(S17) primes
        if (ValidateUniversalRules(badTight4)) throw new Exception("Test 7e failed: 4 adjacent Dwarf Planets accepted (must be exact 6)!");

        sb.AppendLine("ALL 7 PLANET X ENGINE & UNIQUENESS UNIT TESTS PASSED!");
        sb.AppendLine(" - Universal rules verified for Standard (12) & Expert (18) modes.");
        sb.AppendLine(" - Planet X vs Truly Empty ambiguity detector verified (2 spots -> 1 spot with Conference clue).");
        return sb.ToString();
    }

    public static string GenerateBookJson() {
        var sw = Stopwatch.StartNew();
        var rng = new Random(20261219);
        var seenSkies = new HashSet<string>();
        var sb = new StringBuilder();
        sb.Append("[\n");

        // Vol 1: Standard (12 sectors) - 24 verified unambiguous skies
        // Vol 2: Expert   (18 sectors) - 16 verified unambiguous skies
        var specs = new Tuple<int, string, int, int>[] {
            Tuple.Create(1, "Standard", 12, 24),
            Tuple.Create(2, "Expert",   18, 16)
        };

        int globalId = 1;
        int rejectedAmbiguous = 0;

        foreach (var spec in specs) {
            int vol = spec.Item1;
            string volName = spec.Item2;
            int N = spec.Item3;
            int targetCount = spec.Item4;

            int built = 0;
            int attempts = 0;
            while (built < targetCount && attempts < 20000) {
                attempts++;
                int[] sky = GenerateRandomValidSky(N, rng);
                if (sky == null) continue;

                // Deduplicate up to rotation
                string canon = null;
                for (int rot = 0; rot < N; rot++) {
                    var cs = new char[N];
                    for (int i = 0; i < N; i++) cs[i] = CODE[sky[(i + rot) % N]][0];
                    string s = new string(cs);
                    if (canon == null || string.CompareOrdinal(s, canon) < 0) canon = s;
                }
                if (seenSkies.Contains(canon)) continue;

                // Require universal rules alone to leave >= 2 candidate X positions so Conferences genuinely matter!
                int baseX = CountValidXPositions(sky, null);
                if (baseX < 2) continue;

                // Pick 2 distinct Planet X Conference clues (X1, X2) that together UNIQUELY pin down Planet X!
                var xPool = CandidateXClues(sky);
                for (int i = xPool.Count - 1; i > 0; i--) {
                    int j = rng.Next(i + 1);
                    var tmp = xPool[i]; xPool[i] = xPool[j]; xPool[j] = tmp;
                }

                Clue x1 = null, x2 = null;
                // Prefer a pair where neither alone is enough OR both together yield exactly 1 (and involve distinct object types!)
                for (int i = 0; i < xPool.Count && x1 == null; i++) {
                    for (int j = i + 1; j < xPool.Count && x1 == null; j++) {
                        if (xPool[i].T2 == xPool[j].T2) continue;
                        var pair = new List<Clue> { xPool[i], xPool[j] };
                        if (CountValidXPositions(sky, pair) == 1) {
                            // Prefer pairs where X1 alone still leaves >= 2 (makes X2 exciting!)
                            int c1 = CountValidXPositions(sky, new List<Clue> { xPool[i] });
                            int c2 = CountValidXPositions(sky, new List<Clue> { xPool[j] });
                            if (c1 >= 2 && c2 >= 2) {
                                x1 = xPool[i]; x2 = xPool[j];
                            }
                        }
                    }
                }
                // Fallback: any distinct-object pair that yields 1
                if (x1 == null) {
                    for (int i = 0; i < xPool.Count && x1 == null; i++) {
                        for (int j = i + 1; j < xPool.Count && x1 == null; j++) {
                            if (xPool[i].T2 == xPool[j].T2) continue;
                            if (CountValidXPositions(sky, new List<Clue> { xPool[i], xPool[j] }) == 1) {
                                x1 = xPool[i]; x2 = xPool[j];
                            }
                        }
                    }
                }
                if (x1 == null) {
                    rejectedAmbiguous++;
                    continue;
                }

                // Pick 6 distinct, diverse Research clues (A..F)
                var rPool = CandidateResearchClues(sky);
                for (int i = rPool.Count - 1; i > 0; i--) {
                    int j = rng.Next(i + 1);
                    var tmp = rPool[i]; rPool[i] = rPool[j]; rPool[j] = tmp;
                }
                var chosenR = new List<Clue>();
                var usedTopics = new HashSet<string>();
                foreach (var rc in rPool) {
                    if (chosenR.Count >= 6) break;
                    if (usedTopics.Contains(rc.Topic)) continue;
                    usedTopics.Add(rc.Topic);
                    chosenR.Add(rc);
                }
                if (chosenR.Count < 6) continue;

                // Final safety verification: ALL clues (A..F + X1 + X2) evaluate TRUE and leave EXACTLY 1 Planet X position!
                var allClues = new List<Clue>(chosenR);
                allClues.Add(x1); allClues.Add(x2);
                bool allTrue = true;
                foreach (var cl in allClues) if (!EvalClue(sky, cl)) { allTrue = false; break; }
                if (!allTrue || CountValidXPositions(sky, allClues) != 1) {
                    rejectedAmbiguous++;
                    continue;
                }

                // Generate 14 diverse, non-redundant starting negative clues [sector0Based, objectCode]
                // Never eliminate Comets on non-primes (already universal!), never eliminate Planet X directly!
                var startPool = new List<Tuple<int, int>>();
                int[] negObjs = { C, A, D, G, E };
                for (int s = 0; s < N; s++) {
                    foreach (int t in negObjs) {
                        if (sky[s] == t) continue;
                        if (t == C && !IsPrimeSector(s + 1)) continue;
                        startPool.Add(Tuple.Create(s, t));
                    }
                }
                for (int i = startPool.Count - 1; i > 0; i--) {
                    int j = rng.Next(i + 1);
                    var tmp = startPool[i]; startPool[i] = startPool[j]; startPool[j] = tmp;
                }
                // Pick up to 14 spreading across distinct sectors first
                var startClues = new List<Tuple<int, int>>();
                var usedSec = new HashSet<int>();
                foreach (var item in startPool) {
                    if (startClues.Count >= 14) break;
                    if (!usedSec.Contains(item.Item1)) {
                        usedSec.Add(item.Item1);
                        startClues.Add(item);
                    }
                }
                foreach (var item in startPool) {
                    if (startClues.Count >= 14) break;
                    if (!startClues.Contains(item)) startClues.Add(item);
                }

                seenSkies.Add(canon);
                built++;

                if (globalId > 1) sb.Append(",\n");
                sb.Append("  {");
                sb.Append("\"id\":" + globalId + ",");
                sb.Append("\"vol\":" + vol + ",");
                sb.Append("\"volName\":\"" + volName + "\",");
                sb.Append("\"num\":" + built + ",");
                sb.Append("\"sectors\":" + N + ",");
                sb.Append("\"sky\":[" + string.Join(",", sky.Select(v => v.ToString()).ToArray()) + "],");
                sb.Append("\"research\":[" + string.Join(",", chosenR.Select(c => ClueToJson(c)).ToArray()) + "],");
                sb.Append("\"conferences\":[" + ClueToJson(x1) + "," + ClueToJson(x2) + "],");
                sb.Append("\"startClues\":[" + string.Join(",", startClues.Select(sc => "[" + sc.Item1 + "," + sc.Item2 + "]").ToArray()) + "],");
                sb.Append("\"baseAmbiguousX\":" + baseX);
                sb.Append("}");
                globalId++;
            }
            Console.WriteLine("Volume " + vol + " (" + volName + ", " + N + " sectors): " + built + " verified unambiguous skies generated.");
        }

        sb.Append("\n]\n");
        sw.Stop();
        Console.WriteLine("Done in " + sw.ElapsedMilliseconds + " ms! Total verified skies: " + (globalId - 1) + ", rejected ambiguous: " + rejectedAmbiguous);
        return sb.ToString();
    }
}
"@

Add-Type -TypeDefinition $csharpCode -Language CSharp

Write-Host "=== Running Planet X Engine & Uniqueness Unit Tests ==="
Write-Host ([PlanetXEngine]::RunUnitTests())

Write-Host "=== Generating Verified Unambiguous Planet X Puzzle Book ==="
$json = [PlanetXEngine]::GenerateBookJson()
$outPath = Join-Path $PSScriptRoot "puzzles.json"
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Wrote verified puzzle book to: $outPath"
