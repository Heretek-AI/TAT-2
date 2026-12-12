// HearingLaw2.java - T03-02/T03-03 hearing law via the RESOLVED stub map
// (coordinator Ghidra, docs/loop/cycle5/N1_NATIVE.md):
//   registration table VA 0x1480ccb38: (ReportNoiseEvent name)[stub 0x144f46920]
//   (ReportNoiseEventWithLoudness name)[stub 0x144f46ad0]; both stubs converge
//   on shared native FUN_144f38f20 (size 1105; appends 0x40-byte noise-record
//   at this+0x78 NoiseEvents ring; SpeedOfSoundSq @ this+0x88).
// HearingLaw v1 (string-xref walk) returned budget-used=0: FFunction string
// xrefs are DATA-only registration structs with no containing function.
//
// This script does NOT re-derive the stub map; it decompiles the native body
// and HARVESTS its callees that touch [reg+0x88] (SpeedOfSoundSq travel-time
// leg) or [reg+0x134] (UTATAISettings.DistanceMultiplierWhenPropagating-
// ThroughClosedPortal), then walks the UTATAISettings registration neighbours
// for the +0x134 CDO-default store. Global budget: 8 decompiles TOTAL.
// Also resolves the DAT float globals the native gates on (loudness early-out
// `(float)(param_6 & DAT_146fdc440) <= DAT_146fef0a0`, vector constants).
//
// Shared project ONLY (DoorProject). -noanalysis -readOnly. ONE invocation.
// Run (coordinator serializes; JAVA_TOOL_OPTIONS carries the property -
// headless rejects a bare -D script arg; see docs/loop/dump2/GHIDRA_QUEUE.md
// for the canonical headless invocation form):
//   JAVA_TOOL_OPTIONS='-Dtat.re.logs=/tmp/tat-re-logs' analyzeHeadless \
//     <DoorProject-dir> DoorProject -process TAT-Win64-Shipping.exe \
//     -noanalysis -readOnly -scriptPath tools/re/ghidra_scripts \
//     -postScript HearingLaw2.java
// Output: <tat.re.logs>/hearinglaw2_inv1.txt (default /tmp/tat-re-logs).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class HearingLaw2 extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/hearinglaw2_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int budget = 8;
    int used = 0;
    HashSet<String> done = new HashSet<String>();
    HashSet<String> listed = new HashSet<String>();
    ArrayList<Address> queue = new ArrayList<Address>();
    ArrayList<String> queueLabels = new ArrayList<String>();
    HashSet<String> queued = new HashSet<String>();
    MemoryBlock textBlock = null;

    Address addrOf(long off) {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(off);
    }

    long readLong(Address a) throws Exception {
        byte[] b = new byte[8];
        currentProgram.getMemory().getBytes(a, b);
        long v = 0;
        for (int i = 7; i >= 0; i--) v = (v << 8) | (b[i] & 0xffL);
        return v;
    }

    boolean inText(long v) {
        if (textBlock == null) return false;
        return v >= textBlock.getStart().getOffset() && v <= textBlock.getEnd().getOffset();
    }

    void enqueue(Address a, String label) {
        String k = a.toString();
        if (queued.contains(k)) return;
        queued.add(k);
        queue.add(a);
        queueLabels.add(label);
    }

    // Listing fallback (FullEvidence4ST pattern): disassemble + 40 insns.
    void dumpListing(Address a, String label) {
        String key = a.toString();
        if (listed.contains(key)) return;
        listed.add(key);
        pw.println("  --- listing " + label + " @" + a + " (first 40 insns)");
        try {
            boolean ok = disassemble(a);
            pw.println("  disassemble() -> " + ok);
            Instruction ins = getInstructionAt(a);
            int count = 0;
            while (ins != null && count < 40) {
                pw.println("  > " + ins.getAddress() + " " + ins.getMnemonicString());
                ins = ins.getNext();
                count++;
            }
        } catch (Exception e) {
            pw.println("  LISTING-EX " + e);
        }
    }

    boolean decompileAt(Address a, String label) {
        if (used >= budget) { pw.println("BUDGET-EXHAUSTED at " + label + " " + a); return false; }
        disassemble(a);
        Function f = getFunctionAt(a);
        if (f == null) f = getFunctionContaining(a);
        if (f == null) {
            try { f = createFunction(a, label); } catch (Exception e) {
                pw.println("  CREATEFN-EX " + label + " @" + a + " " + e);
            }
        }
        if (f == null) {
            pw.println("NO-FUNC " + label + " @" + a);
            dumpListing(a, label);
            return false;
        }
        String key = f.getEntryPoint().toString();
        if (done.contains(key)) { pw.println("ALREADY " + label + " -> " + f.getName() + " @" + key); return false; }
        done.add(key);
        used++;
        long n = 0;
        try { n = f.getBody().getNumAddresses(); } catch (Exception ignored) {}
        pw.println("=== DECOMPILE " + label + " func=" + f.getName() + " @" + key + " size=" + n);
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                for (String ln : res.getDecompiledFunction().getC().split("\n")) pw.println("  | " + ln);
            } else {
                pw.println("  DECOMPILE-FAILED");
                dumpListing(f.getEntryPoint(), label + "-listing");
            }
        } catch (Exception e) {
            pw.println("  DECOMPILE-EX " + e);
        }
        return true;
    }

    boolean bodyTouches(Function f, String needles) {
        try {
            InstructionIterator it = currentProgram.getListing().getInstructions(f.getBody(), true);
            while (it.hasNext()) {
                String s = it.next().toString();
                for (String nd : needles.split(",")) if (s.contains(nd.trim())) return true;
            }
        } catch (Exception ignored) {}
        return false;
    }

    // Callees of `entry` whose body touches [reg+0x88] and/or [reg+0x134].
    void harvestCallees(Address entry, String label) {
        Function f = getFunctionAt(entry);
        if (f == null) f = getFunctionContaining(entry);
        if (f == null) return;
        HashSet<String> seen = new HashSet<String>();
        try {
            InstructionIterator iit = currentProgram.getListing().getInstructions(f.getBody(), true);
            while (iit.hasNext()) {
                Instruction ins = iit.next();
                for (Reference r : ins.getReferencesFrom()) {
                    Address to = r.getToAddress();
                    if (to == null) continue;
                    String k = to.toString();
                    if (seen.contains(k)) continue;
                    seen.add(k);
                    Function callee = getFunctionAt(to);
                    if (callee == null) continue;
                    boolean t88 = bodyTouches(callee, "+ 0x88],+ 136]");
                    boolean t134 = bodyTouches(callee, "+ 0x134],+ 308]");
                    if (t88 || t134) {
                        enqueue(to, label + "-callee" + (t88 ? "-t88" : "") + (t134 ? "-t134" : ""));
                        pw.println("  CALLEE-QUEUE " + callee.getName() + " @" + to
                                + (t88 ? " touches+0x88" : "") + (t134 ? " touches+0x134" : ""));
                    }
                }
            }
        } catch (Exception e) {
            pw.println("  HARVEST-EX " + label + " " + e);
        }
    }

    // Dump qwords around a registration-table VA (name/stub pairs + neighbours).
    void dumpTable(long vaHex, String label) {
        Address base = addrOf(vaHex);
        pw.println("--- TABLE " + label + " @" + Long.toHexString(vaHex));
        for (long rel = -0x40; rel <= 0x60; rel += 8) {
            Address nb = base.add(rel);
            long qv;
            try { qv = readLong(nb); } catch (Exception e) { continue; }
            String extra = "";
            if (inText(qv)) extra = " TEXT";
            else {
                try {
                    Address sa = addrOf(qv);
                    byte[] sb = new byte[48];
                    currentProgram.getMemory().getBytes(sa, sb);
                    int len = 0;
                    while (len < sb.length && sb[len] != 0) len++;
                    if (len >= 4) {
                        boolean ok = true;
                        for (int i = 0; i < len; i++) if (sb[i] < 32 || sb[i] > 126) { ok = false; break; }
                        if (ok) extra = " STR=" + new String(sb, 0, len, "UTF-8");
                    }
                } catch (Exception ignored) {}
            }
            pw.println("  rel" + (rel >= 0 ? "+" : "") + String.format("%#x", rel)
                    + " @" + nb + " = " + String.format("%#018x", qv) + extra);
        }
    }

    // Walk a name string's registration neighbours (TEXT qwords +/-0x80).
    void walkNameNeighbours(String nameStr, String label) throws Exception {
        Memory mem = currentProgram.getMemory();
        byte[] pat = (nameStr + "\u0000").getBytes("UTF-8");
        Address hit = mem.findBytes(mem.getMinAddress(), mem.getMaxAddress(), pat, null, true, monitor);
        if (hit == null) { pw.println("WALK " + label + " NONE (string not found)"); return; }
        pw.println("WALK " + label + " string@" + hit);
        byte[] ptr = new byte[8];
        long v = hit.getOffset();
        for (int i = 0; i < 8; i++) { ptr[i] = (byte) (v & 0xff); v >>= 8; }
        Address a = mem.getMinAddress();
        Address end = mem.getMaxAddress();
        int slots = 0;
        while (slots < 8) {
            Address slot = mem.findBytes(a, end, ptr, null, true, monitor);
            if (slot == null) break;
            slots++;
            pw.println("  slot#" + slots + " @" + slot);
            for (long rel = -0x80; rel <= 0x80; rel += 8) {
                if (rel == 0) continue;
                long cand;
                try { cand = readLong(slot.add(rel)); } catch (Exception e) { continue; }
                if (inText(cand)) {
                    pw.println("    CAND rel" + (rel >= 0 ? "+" : "") + String.format("%#x", rel)
                            + " = " + Long.toHexString(cand));
                    enqueue(addrOf(cand), label + "-rel" + String.format("%#x", rel));
                }
            }
            a = slot.add(8);
        }
    }

    void dumpFloatAt(long vaHex, String label) {
        Address a = addrOf(vaHex);
        byte[] b = new byte[4];
        try {
            currentProgram.getMemory().getBytes(a, b);
        } catch (Exception e) {
            pw.println("DAT " + label + " @" + Long.toHexString(vaHex) + " UNREADABLE " + e);
            return;
        }
        int raw = (b[0] & 0xff) | ((b[1] & 0xff) << 8) | ((b[2] & 0xff) << 16) | ((b[3] & 0xff) << 24);
        float fv = Float.intBitsToFloat(raw);
        pw.println("DAT " + label + " @" + Long.toHexString(vaHex) + " raw=" + Integer.toHexString(raw)
                + " float=" + fv + " int=" + raw);
    }

    public void run() throws Exception {
        new File(outPath).getParentFile().mkdirs();
        pw = new PrintWriter(new FileWriter(outPath));
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        pw.println("HearingLaw2 start; program=" + currentProgram.getName()
                + " (targets: native 0x144f38f20, stubs 0x144f46920/0x144f46ad0, table 0x1480ccb38)");
        for (MemoryBlock b : currentProgram.getMemory().getBlocks()) {
            if (b.getName().equals(".text")) textBlock = b;
        }
        pw.println("text block=" + (textBlock == null ? "<none>" : textBlock.getStart() + ".." + textBlock.getEnd()));
        // 0) Registration table neighbours (name/stub pairs, ResetGlobalStimIDForInstigator too).
        dumpTable(0x1480ccb38L, "hearing-reg-table");
        // 1) Native body first (shared implementation), then harvest +0x88/+0x134 callees.
        Address nativeFn = addrOf(0x144f38f20L);
        boolean spent = decompileAt(nativeFn, "native-reportnoise");
        if (spent) harvestCallees(nativeFn, "native-reportnoise");
        // 2) Both stubs (verify convergence + param marshaling).
        decompileAt(addrOf(0x144f46920L), "stub-reportnoise");
        decompileAt(addrOf(0x144f46ad0L), "stub-reportnoise-loud");
        // 3) UTATAISettings registration neighbours (registrar / CDO +0x134 store lives here).
        walkNameNeighbours("UTATAISettings", "utataisettings-reg");
        walkNameNeighbours("DistanceMultiplierWhenPropagatingThroughClosedPortal", "distmult-reg");
        // 4) Drain queue (harvested callees + registrar candidates) to budget.
        int qi = 0;
        while (qi < queue.size() && used < budget) {
            Address a = queue.get(qi);
            String label = queueLabels.get(qi);
            qi++;
            boolean s = decompileAt(a, label);
            if (s) harvestCallees(a, label);
        }
        pw.println("QUEUE left=" + (queue.size() - qi) + " (budget-capped; raise budget to chase)");
        // 5) DAT globals the native gates on + CDO float context around the
        //    DistanceMultiplier / SpeedOfSoundSq property homes.
        pw.println("--- DAT globals");
        dumpFloatAt(0x146fdc440L, "loudness-mask");
        dumpFloatAt(0x146fef0a0L, "loudness-threshold");
        dumpFloatAt(0x146ffd5f0L, "vec-const-f0");
        dumpFloatAt(0x146ffd5f8L, "vec-const-f8");
        dumpFloatAt(0x146ffd610L, "vec-const-610");
        dumpFloatAt(0x146ffd618L, "vec-const-618");
        dumpFloatAt(0x146fdc0d0L, "stub-tag-datum");
        pw.println("--- property-home float context (nonzero sane floats only)");
        String[] homes = { "147d335a0", "1480b06a8", "1480786b0", "148078630" };
        String[] homeNames = { "SpeedOfSoundSq-aimodule", "SpeedOfSoundSq-tat", "DistanceMultiplier", "NoiseStimTraceChannel" };
        for (int hi = 0; hi < homes.length; hi++) {
            Address ha = addrOf(Long.parseLong(homes[hi], 16));
            pw.println("HOME " + homeNames[hi] + " @" + homes[hi]);
            for (long rel = -0x60; rel <= 0x60; rel += 4) {
                Address nb = ha.add(rel);
                byte[] b = new byte[4];
                try { currentProgram.getMemory().getBytes(nb, b); } catch (Exception e) { continue; }
                int raw = (b[0] & 0xff) | ((b[1] & 0xff) << 8) | ((b[2] & 0xff) << 16) | ((b[3] & 0xff) << 24);
                float fv = Float.intBitsToFloat(raw);
                if (fv != 0.0f && Math.abs(fv) < 1e7f && !Float.isNaN(fv) && !Float.isInfinite(fv)) {
                    pw.println("  FLOAT? rel" + (rel >= 0 ? "+" : "") + String.format("%#x", rel)
                            + " @" + nb + " = " + fv + " hex=" + Integer.toHexString(raw));
                }
            }
        }
        pw.println("DONE budget-used=" + used + " queued-total=" + queue.size());
        pw.close();
        decomp.dispose();
        println("HearingLaw2 wrote " + outPath + " used=" + used);
    }
}
