$ErrorActionPreference = "Stop"

$csharpCode = @"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text;

public class BlackBoxEngine {
    public const int HIT = -1;
    public const int REFLECT = -2;

    public static void PortStart(int N, int p, out int r, out int c, out int dr, out int dc) {
        if (p < N) {
            r = -1; c = p; dr = 1; dc = 0;
        } else if (p < 2 * N) {
            r = p - N; c = N; dr = 0; dc = -1;
        } else if (p < 3 * N) {
            r = N; c = N - 1 - (p - 2 * N); dr = -1; dc = 0;
        } else {
            r = N - 1 - (p - 3 * N); c = -1; dr = 0; dc = 1;
        }
    }

    public static int ExitCoordToPort(int N, int r, int c) {
        if (r == -1) return c;
        if (c == N) return N + r;
        if (r == N) return 2 * N + (N - 1 - c);
        if (c == -1) return 3 * N + (N - 1 - r);
        throw new InvalidOperationException("Not an exit coordinate");
    }

    private static bool HasAtom(ulong mask, int N, int r, int c) {
        if ((uint)r >= (uint)N || (uint)c >= (uint)N) return false;
        return ((mask >> (r * N + c)) & 1UL) != 0UL;
    }

    public static int TraceRay(ulong mask, int N, int p, out int bends) {
        bends = 0;
        int r, c, dr, dc;
        PortStart(N, p, out r, out c, out dr, out dc);

        int fr = r + dr, fc = c + dc;
        if (HasAtom(mask, N, fr, fc)) return HIT;
        if (HasAtom(mask, N, fr - dc, fc + dr) || HasAtom(mask, N, fr + dc, fc - dr)) return REFLECT;

        r = fr; c = fc;
        int steps = 0;
        int maxSteps = 4 * N * N + 16;
        while ((uint)r < (uint)N && (uint)c < (uint)N) {
            if (++steps > maxSteps) throw new InvalidOperationException("Infinite loop detected!");
            fr = r + dr; fc = c + dc;
            if (HasAtom(mask, N, fr, fc)) return HIT;
            bool leftAtom = HasAtom(mask, N, fr - dc, fc + dr);
            bool rightAtom = HasAtom(mask, N, fr + dc, fc - dr);
            if (leftAtom && rightAtom) {
                bends += 2;
                return REFLECT;
            } else if (leftAtom) {
                int ndr = dc, ndc = -dr;
                dr = ndr; dc = ndc;
                bends++;
            } else if (rightAtom) {
                int ndr = -dc, ndc = dr;
                dr = ndr; dc = ndc;
                bends++;
            }
            r += dr; c += dc;
        }
        int exitPort = ExitCoordToPort(N, r, c);
        return exitPort == p ? REFLECT : exitPort;
    }

    // Full path tracer that actually reverses on 180-degree double deflection
    public static int TraceRayFullReversal(ulong mask, int N, int p) {
        int r, c, dr, dc;
        PortStart(N, p, out r, out c, out dr, out dc);

        int fr = r + dr, fc = c + dc;
        if (HasAtom(mask, N, fr, fc)) return HIT;
        if (HasAtom(mask, N, fr - dc, fc + dr) || HasAtom(mask, N, fr + dc, fc - dr)) return REFLECT;

        r = fr; c = fc;
        int steps = 0;
        int maxSteps = 8 * N * N + 32;
        while ((uint)r < (uint)N && (uint)c < (uint)N) {
            if (++steps > maxSteps) throw new InvalidOperationException("Infinite loop in full reversal tracer!");
            fr = r + dr; fc = c + dc;
            if (HasAtom(mask, N, fr, fc)) return HIT;
            bool leftAtom = HasAtom(mask, N, fr - dc, fc + dr);
            bool rightAtom = HasAtom(mask, N, fr + dc, fc - dr);
            if (leftAtom && rightAtom) {
                dr = -dr; dc = -dc;
            } else if (leftAtom) {
                int ndr = dc, ndc = -dr;
                dr = ndr; dc = ndc;
            } else if (rightAtom) {
                int ndr = -dc, ndc = dr;
                dr = ndr; dc = ndc;
            }
            r += dr; c += dc;
        }
        int exitPort = ExitCoordToPort(N, r, c);
        return exitPort == p ? REFLECT : exitPort;
    }

    public static int[] ComputeSignature(ulong mask, int N, out int totalBends, out int maxBends, out int hits, out int reflects, out int detours, out int straight) {
        int P = 4 * N;
        int[] sig = new int[P];
        totalBends = 0; maxBends = 0; hits = 0; reflects = 0; detours = 0; straight = 0;
        for (int p = 0; p < P; p++) {
            int b;
            int res = TraceRay(mask, N, p, out b);
            sig[p] = res;
            totalBends += b;
            if (b > maxBends) maxBends = b;
            if (res == HIT) hits++;
            else if (res == REFLECT) reflects++;
            else if (res > p) {
                if (b > 0) detours++;
                else straight++;
            }
        }
        return sig;
    }

    // Fast exact trace without out param
    private static int TraceFast(ulong mask, int N, int p) {
        int r, c, dr, dc;
        if (p < N) { r = -1; c = p; dr = 1; dc = 0; }
        else if (p < 2 * N) { r = p - N; c = N; dr = 0; dc = -1; }
        else if (p < 3 * N) { r = N; c = N - 1 - (p - 2 * N); dr = -1; dc = 0; }
        else { r = N - 1 - (p - 3 * N); c = -1; dr = 0; dc = 1; }

        int fr = r + dr, fc = c + dc;
        if (((mask >> (fr * N + fc)) & 1UL) != 0UL) return HIT;
        int flr = fr - dc, flc = fc + dr;
        if ((uint)flr < (uint)N && (uint)flc < (uint)N && ((mask >> (flr * N + flc)) & 1UL) != 0UL) return REFLECT;
        int frr = fr + dc, frc = fc - dr;
        if ((uint)frr < (uint)N && (uint)frc < (uint)N && ((mask >> (frr * N + frc)) & 1UL) != 0UL) return REFLECT;

        r = fr; c = fc;
        while ((uint)r < (uint)N && (uint)c < (uint)N) {
            fr = r + dr; fc = c + dc;
            if ((uint)fr < (uint)N && (uint)fc < (uint)N && ((mask >> (fr * N + fc)) & 1UL) != 0UL) return HIT;
            flr = fr - dc; flc = fc + dr;
            bool leftAtom = (uint)flr < (uint)N && (uint)flc < (uint)N && ((mask >> (flr * N + flc)) & 1UL) != 0UL;
            frr = fr + dc; frc = fc - dr;
            bool rightAtom = (uint)frr < (uint)N && (uint)frc < (uint)N && ((mask >> (frr * N + frc)) & 1UL) != 0UL;
            if (leftAtom && rightAtom) return REFLECT;
            if (leftAtom) { int t = dr; dr = dc; dc = -t; }
            else if (rightAtom) { int t = dr; dr = -dc; dc = t; }
            r += dr; c += dc;
        }
        int exitPort = (r == -1) ? c : (c == N) ? (N + r) : (r == N) ? (3 * N - 1 - c) : (4 * N - 1 - r);
        return exitPort == p ? REFLECT : exitPort;
    }

    // Exhaustively counts solutions with exactly K atoms matching targetMask's signature.
    // Stops early once count >= maxCount (use maxCount = 2 for exact uniqueness check).
    // Uses ONLY provably sound entry-port cell elimination (never misses a valid solution).
    public static int CountSolutions(ulong targetMask, int N, int K, int maxCount) {
        int P = 4 * N;
        int tb, mb, h, rf, dt, st;
        int[] targetSig = ComputeSignature(targetMask, N, out tb, out mb, out h, out rf, out dt, out st);

        // Compute provably forbidden cells from entry ports
        ulong forbidden = 0UL;
        for (int p = 0; p < P; p++) {
            int r, c, dr, dc;
            PortStart(N, p, out r, out c, out dr, out dc);
            int fr = r + dr, fc = c + dc;
            if (targetSig[p] != HIT) {
                forbidden |= (1UL << (fr * N + fc));
            }
            if (targetSig[p] >= 0) {
                // Exited another port -> entry front_left and front_right MUST be empty
                int flr = fr - dc, flc = fc + dr;
                if ((uint)flr < (uint)N && (uint)flc < (uint)N) forbidden |= (1UL << (flr * N + flc));
                int frr = fr + dc, frc = fc - dr;
                if ((uint)frr < (uint)N && (uint)frc < (uint)N) forbidden |= (1UL << (frr * N + frc));
            }
        }

        // Collect allowed cells
        int[] allowed = new int[N * N];
        int allowedCount = 0;
        for (int idx = 0; idx < N * N; idx++) {
            if (((forbidden >> idx) & 1UL) == 0UL) {
                allowed[allowedCount++] = idx;
            }
        }

        // Order ports for maximum early pruning: HITs first, then REFLECTs, then detours, then straight
        List<int> portOrder = new List<int>(P);
        for (int p = 0; p < P; p++) if (targetSig[p] == HIT) portOrder.Add(p);
        for (int p = 0; p < P; p++) if (targetSig[p] == REFLECT) portOrder.Add(p);
        for (int p = 0; p < P; p++) if (targetSig[p] >= 0 && targetSig[p] > p) portOrder.Add(p);
        // Note: due to ray reversibility, if p -> q matches for all p < q and all HITs/REFLECTs match,
        // wait: we still check ALL P ports for complete safety (no assumption missed!)
        for (int p = 0; p < P; p++) if (targetSig[p] >= 0 && targetSig[p] < p) portOrder.Add(p);
        int[] ports = portOrder.ToArray();
        int[] expected = new int[P];
        for (int i = 0; i < P; i++) expected[i] = targetSig[ports[i]];

        // Precompute bit masks for allowed cells
        ulong[] bits = new ulong[allowedCount];
        for (int i = 0; i < allowedCount; i++) bits[i] = 1UL << allowed[i];

        int found = 0;
        if (K == 3) {
            for (int a = 0; a < allowedCount - 2 && found < maxCount; a++) {
                ulong ma = bits[a];
                for (int b = a + 1; b < allowedCount - 1 && found < maxCount; b++) {
                    ulong mab = ma | bits[b];
                    for (int c = b + 1; c < allowedCount && found < maxCount; c++) {
                        ulong m = mab | bits[c];
                        if (Matches(m, N, ports, expected)) found++;
                    }
                }
            }
        } else if (K == 4) {
            for (int a = 0; a < allowedCount - 3 && found < maxCount; a++) {
                ulong ma = bits[a];
                for (int b = a + 1; b < allowedCount - 2 && found < maxCount; b++) {
                    ulong mab = ma | bits[b];
                    for (int c = b + 1; c < allowedCount - 1 && found < maxCount; c++) {
                        ulong mabc = mab | bits[c];
                        for (int d = c + 1; d < allowedCount && found < maxCount; d++) {
                            ulong m = mabc | bits[d];
                            if (Matches(m, N, ports, expected)) found++;
                        }
                    }
                }
            }
        } else if (K == 5) {
            for (int a = 0; a < allowedCount - 4 && found < maxCount; a++) {
                ulong ma = bits[a];
                for (int b = a + 1; b < allowedCount - 3 && found < maxCount; b++) {
                    ulong mab = ma | bits[b];
                    for (int c = b + 1; c < allowedCount - 2 && found < maxCount; c++) {
                        ulong mabc = mab | bits[c];
                        for (int d = c + 1; d < allowedCount - 1 && found < maxCount; d++) {
                            ulong mabcd = mabc | bits[d];
                            for (int e = d + 1; e < allowedCount && found < maxCount; e++) {
                                ulong m = mabcd | bits[e];
                                if (Matches(m, N, ports, expected)) found++;
                            }
                        }
                    }
                }
            }
        } else if (K == 6) {
            for (int a = 0; a < allowedCount - 5 && found < maxCount; a++) {
                ulong ma = bits[a];
                for (int b = a + 1; b < allowedCount - 4 && found < maxCount; b++) {
                    ulong mab = ma | bits[b];
                    for (int c = b + 1; c < allowedCount - 3 && found < maxCount; c++) {
                        ulong mabc = mab | bits[c];
                        for (int d = c + 1; d < allowedCount - 2 && found < maxCount; d++) {
                            ulong mabcd = mabc | bits[d];
                            for (int e = d + 1; e < allowedCount - 1 && found < maxCount; e++) {
                                ulong mabcde = mabcd | bits[e];
                                for (int f = e + 1; f < allowedCount && found < maxCount; f++) {
                                    ulong m = mabcde | bits[f];
                                    if (Matches(m, N, ports, expected)) found++;
                                }
                            }
                        }
                    }
                }
            }
        }
        return found;
    }

    private static bool Matches(ulong m, int N, int[] ports, int[] expected) {
        for (int i = 0; i < ports.Length; i++) {
            if (TraceFast(m, N, ports[i]) != expected[i]) return false;
        }
        return true;
    }

    public static string RunUnitTests() {
        var log = new StringBuilder();
        int b;

        // Test 1: Direct Hit
        ulong m1 = 1UL << (3 * 8 + 3);
        if (TraceRay(m1, 8, 3, out b) != HIT) throw new Exception("Test 1a failed");
        if (TraceRay(m1, 8, 28, out b) != HIT) throw new Exception("Test 1b failed (Left row 3 is port 28)");

        // Test 2: Single 90-degree deflection
        // Atom at (3, 3): Top col 2 (port 2) goes South -> at (2, 2), front_left=(3, 3) -> turns Right (West) -> exits Left row 2 (port 29)
        int res2 = TraceRay(m1, 8, 2, out b);
        if (res2 != 29 || b != 1) throw new Exception("Test 2 failed: got " + res2 + " bends=" + b);
        // Reversibility: port 29 -> port 2
        if (TraceRay(m1, 8, 29, out b) != 2) throw new Exception("Test 2 reverse failed");

        // Test 3: Edge Reflection
        // Atom at (0, 3): Top col 2 (port 2) -> front=(0,2) empty, front_left=(0,3) atom -> REFLECT
        ulong m3 = 1UL << (0 * 8 + 3);
        if (TraceRay(m3, 8, 2, out b) != REFLECT) throw new Exception("Test 3a failed");
        if (TraceRay(m3, 8, 4, out b) != REFLECT) throw new Exception("Test 3b failed");

        // Test 4: Hit takes precedence over Edge Reflection!
        // Atoms at (0, 2) and (0, 3): Top col 2 (port 2) has front=(0,2) atom AND front_left=(0,3) atom -> MUST BE HIT!
        ulong m4 = (1UL << 2) | (1UL << 3);
        if (TraceRay(m4, 8, 2, out b) != HIT) throw new Exception("Test 4 failed: Hit must override Edge Reflection!");

        // Test 5: Double Deflection (180-degree interior reflection)
        // Atoms at (3, 2) and (3, 4): Top col 3 (port 3) -> at (2, 3), front_left=(3,4) and front_right=(3,2) -> REFLECT
        ulong m5 = (1UL << (3 * 8 + 2)) | (1UL << (3 * 8 + 4));
        if (TraceRay(m5, 8, 3, out b) != REFLECT) throw new Exception("Test 5a failed");
        if (TraceRayFullReversal(m5, 8, 3) != REFLECT) throw new Exception("Test 5b failed");

        // Test 6: Classic 5-atom rectangular shield MUST return 2 indistinguishable solutions!
        // Atoms at (2,2), (2,5), (4,2), (4,5) completely shield BOTH (3,3) and (3,4) from all 32 rays!
        ulong amb5rect = (1UL << (2*8+2)) | (1UL << (2*8+5)) | (1UL << (4*8+2)) | (1UL << (4*8+5)) | (1UL << (3*8+3));
        int cnt5r = CountSolutions(amb5rect, 8, 5, 10);
        if (cnt5r != 2) throw new Exception("Test 6 failed: expected 2 solutions for rectangular shield, got " + cnt5r);

        // Test 7: Classic 5-atom 4x4 hollow box shield MUST return 4 indistinguishable solutions!
        // Atoms at (1,1), (1,4), (4,1), (4,4) completely shield all 4 interior cells (2,2),(2,3),(3,2),(3,3)!
        ulong amb5box = (1UL << (1*8+1)) | (1UL << (1*8+4)) | (1UL << (4*8+1)) | (1UL << (4*8+4)) | (1UL << (2*8+2));
        int cnt5b = CountSolutions(amb5box, 8, 5, 10);
        if (cnt5b != 4) throw new Exception("Test 7 failed: expected 4 solutions for 4x4 hollow box shield, got " + cnt5b);

        // Test 8: 10,000 random boards reversibility + equivalence between fast & full reversal tracers + zero infinite loops
        var rng = new Random(12345);
        for (int t = 0; t < 10000; t++) {
            int N = (t % 3 == 0) ? 6 : 8;
            int K = (N == 6) ? 3 : (4 + (t % 3));
            ulong mask = 0UL;
            int placed = 0;
            while (placed < K) {
                int idx = rng.Next(N * N);
                if (((mask >> idx) & 1UL) == 0UL) {
                    mask |= (1UL << idx);
                    placed++;
                }
            }
            int P = 4 * N;
            int[] sig = new int[P];
            for (int p = 0; p < P; p++) {
                sig[p] = TraceRay(mask, N, p, out b);
                int full = TraceRayFullReversal(mask, N, p);
                if (sig[p] != full) throw new Exception("Mismatch between fast and full tracer!");
                if (TraceFast(mask, N, p) != sig[p]) throw new Exception("Mismatch between TraceFast and TraceRay!");
            }
            for (int p = 0; p < P; p++) {
                if (sig[p] >= 0) {
                    if (sig[sig[p]] != p) throw new Exception("Reversibility violated!");
                }
            }
        }

        log.AppendLine("ALL 8 UNIT & PROPERTY TESTS PASSED!");
        log.AppendLine(" - Classic 5-atom rectangular shield detected: " + cnt5r + " indistinguishable solutions (rejected)");
        log.AppendLine(" - Classic 5-atom 4x4 hollow box shield detected: " + cnt5b + " indistinguishable solutions (rejected)");
        log.AppendLine(" - 10,000 random boards verified for reversibility, zero loops, and tracer equivalence.");
        return log.ToString();
    }

    public static ulong CanonicalSymmetryKey(ulong mask, int N) {
        // Compute minimum mask across all 8 dihedral symmetries (rotations & reflections) to avoid duplicate puzzles!
        ulong best = ulong.MaxValue;
        for (int sym = 0; sym < 8; sym++) {
            ulong m = 0UL;
            for (int r = 0; r < N; r++) {
                for (int c = 0; c < N; c++) {
                    if (((mask >> (r * N + c)) & 1UL) == 0UL) continue;
                    int nr = r, nc = c;
                    if ((sym & 1) != 0) nc = N - 1 - nc;
                    if ((sym & 2) != 0) nr = N - 1 - nr;
                    if ((sym & 4) != 0) { int t = nr; nr = nc; nc = t; }
                    m |= (1UL << (nr * N + nc));
                }
            }
            if (m < best) best = m;
        }
        return best;
    }

    public static string GenerateBookJson() {
        var sw = Stopwatch.StartNew();
        var rng = new Random(20261219);
        var seenCanon = new HashSet<ulong>();
        var sb = new StringBuilder();
        sb.Append("[\n");

        // Volumes:
        // 1: Apprentice (6x6, 3 atoms) - 15 puzzles
        // 2: Classic    (8x8, 4 atoms) - 35 puzzles
        // 3: Master     (8x8, 5 atoms) - 35 puzzles
        // 4: Grandmaster(8x8, 6 atoms) - 15 puzzles
        var specs = new Tuple<int, string, int, int, int>[] {
            Tuple.Create(1, "Apprentice", 6, 3, 15),
            Tuple.Create(2, "Classic",    8, 4, 35),
            Tuple.Create(3, "Master",     8, 5, 35),
            Tuple.Create(4, "Grandmaster",8, 6, 15)
        };

        int globalId = 1;
        int rejectedAmbiguous = 0;
        int totalChecked = 0;

        foreach (var spec in specs) {
            int vol = spec.Item1;
            string volName = spec.Item2;
            int N = spec.Item3;
            int K = spec.Item4;
            int targetCount = spec.Item5;

            var accepted = new List<Tuple<ulong, int, int, int, int, int>>(); // mask, bends, maxBends, hits, reflects, detours
            int attempts = 0;
            while (accepted.Count < targetCount && attempts < 50000) {
                attempts++;
                ulong mask = 0UL;
                int placed = 0;
                while (placed < K) {
                    int idx = rng.Next(N * N);
                    if (((mask >> idx) & 1UL) == 0UL) {
                        mask |= (1UL << idx);
                        placed++;
                    }
                }
                ulong canon = CanonicalSymmetryKey(mask, N);
                if (seenCanon.Contains(canon)) continue;

                int totalBends, maxBends, hits, reflects, detours, straight;
                ComputeSignature(mask, N, out totalBends, out maxBends, out hits, out reflects, out detours, out straight);

                // Quality filter: require interesting ray interactions (deflections/detours, not all boring edge hits)
                int minDetours = (N == 6) ? 2 : (K >= 5 ? 4 : 3);
                if (detours < minDetours) continue;
                if (K >= 4 && reflects < 1) continue;
                if (K >= 5 && maxBends < 2) continue;

                // Ensure not too many atoms jammed on the outer edge (more fun deductions in the interior!)
                int edgeCount = 0;
                for (int r = 0; r < N; r++) {
                    for (int c = 0; c < N; c++) {
                        if (((mask >> (r * N + c)) & 1UL) != 0UL) {
                            if (r == 0 || r == N - 1 || c == 0 || c == N - 1) edgeCount++;
                        }
                    }
                }
                if (edgeCount > (K >= 5 ? 2 : 1)) continue;

                // Ensure every single atom actively affects at least one ray (no completely invisible/passive atom!)
                bool allObservable = true;
                int[] baseSig = ComputeSignature(mask, N, out totalBends, out maxBends, out hits, out reflects, out detours, out straight);
                for (int bit = 0; bit < N * N; bit++) {
                    if (((mask >> bit) & 1UL) == 0UL) continue;
                    ulong subMask = mask ^ (1UL << bit);
                    bool same = true;
                    for (int p = 0; p < 4 * N; p++) {
                        if (TraceFast(subMask, N, p) != baseSig[p]) { same = false; break; }
                    }
                    if (same) { allObservable = false; break; }
                }
                if (!allObservable) continue;

                totalChecked++;
                int sols = CountSolutions(mask, N, K, 2);
                if (sols != 1) {
                    rejectedAmbiguous++;
                    continue;
                }

                seenCanon.Add(canon);
                accepted.Add(Tuple.Create(mask, totalBends, maxBends, hits, reflects, detours));
            }

            // Sort within each volume from gentler to trickier (by detours + totalBends + reflects)
            accepted.Sort((x, y) => {
                int sx = x.Item2 + x.Item3 * 3 + x.Item5 * 2;
                int sy = y.Item2 + y.Item3 * 3 + y.Item5 * 2;
                return sx.CompareTo(sy);
            });

            for (int i = 0; i < accepted.Count; i++) {
                var item = accepted[i];
                ulong mask = item.Item1;
                var atoms = new List<string>();
                for (int r = 0; r < N; r++) {
                    for (int c = 0; c < N; c++) {
                        if (((mask >> (r * N + c)) & 1UL) != 0UL) {
                            atoms.Add("[" + r + "," + c + "]");
                        }
                    }
                }
                if (globalId > 1) sb.Append(",\n");
                sb.Append("  {");
                sb.Append("\"id\":" + globalId + ",");
                sb.Append("\"vol\":" + vol + ",");
                sb.Append("\"volName\":\"" + volName + "\",");
                sb.Append("\"num\":" + (i + 1) + ",");
                sb.Append("\"size\":" + N + ",");
                sb.Append("\"atoms\":[" + string.Join(",", atoms.ToArray()) + "],");
                sb.Append("\"stats\":{\"detours\":" + item.Item6 + ",\"reflects\":" + item.Item5 + ",\"hits\":" + item.Item4 + ",\"maxBends\":" + item.Item3 + "}");
                sb.Append("}");
                globalId++;
            }
            Console.WriteLine("Volume " + vol + " (" + volName + ", " + N + "x" + N + ", " + K + " atoms): " + accepted.Count + " unique puzzles verified.");
        }

        sb.Append("\n]\n");
        sw.Stop();
        Console.WriteLine("Done in " + sw.ElapsedMilliseconds + " ms! Total verified unique: " + (globalId - 1) + ", rejected ambiguous: " + rejectedAmbiguous + " out of " + totalChecked + " solver checks.");
        return sb.ToString();
    }
}
"@

Add-Type -TypeDefinition $csharpCode -Language CSharp

Write-Host "=== Running Ray Physics & Uniqueness Unit Tests ==="
Write-Host ([BlackBoxEngine]::RunUnitTests())

Write-Host "=== Generating Mathematically Verified Unique-Solution Puzzle Book ==="
$json = [BlackBoxEngine]::GenerateBookJson()
$outPath = Join-Path $PSScriptRoot "puzzles.json"
[System.IO.File]::WriteAllText($outPath, $json, [System.Text.Encoding]::UTF8)
Write-Host "Wrote verified puzzle book to: $outPath"
