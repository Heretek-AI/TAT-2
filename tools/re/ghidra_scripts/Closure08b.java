// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08b.java - invocation 2: follow inv-1 anchors
// Targets: OSESyncedToggle ctor FUN_1448f85b0, PressurePlate ctor FUN_14514f6a0,
// FOV exec ptr tables 149265540/149265580, turret UTF16 follow-up (refs around hits),
// door ctor tail (PortalBoxTrigger onwards, truncated in inv1 print).
// Output: <tat.re.logs>/closure08_inv2.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;

public class Closure08b extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/closure08_inv2.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    java.util.HashSet<String> doneFuncs = new java.util.HashSet<String>();

    Address addr(String h) throws Exception { return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(h); }

    void decompileFunc(String label, Function f) {
        String key = f.getEntryPoint().toString();
        if (doneFuncs.contains(key)) { pw.println("  (already decompiled this run)"); return; }
        doneFuncs.add(key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 90, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction(). getC();
                decompOk++;
                pw.println("  --- DECOMP OK " + key + " len=" + c.length() + " (first 8000 chars) ---");
                pw.println(c.length() > 8000 ? c.substring(0, 8000) + "\n  ...[truncated len=" + c.length() + "]" : c);
                pw.println("  --- END DECOMP " + key + " ---");
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED/null " + key + " err=" + (res == null ? "null" : res.getErrorMessage()) + " ---");
            }
        } catch (Exception e) {
            decompFail++;
            pw.println("  --- DECOMP EXC " + key + " " + e + " ---");
        }
    }

    void decompileAt(String label, String hexAddr) {
        try {
            Address a = addr(hexAddr);
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            if (f == null) {
                pw.println("[ADDR " + label + " " + hexAddr + "] NO function containing/at");
                decompFail++; return;
            }
            pw.println("[ADDR " + label + " " + hexAddr + "] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
            decompileFunc(label, f);
        } catch (Exception e) {
            pw.println("[ADDR " + label + " " + hexAddr + "] EXC " + e);
            decompFail++;
        }
    }

    void ptrTable(String label, String hexAddr, int n) {
        pw.println("\n=== PTRTABLE " + label + " " + hexAddr + " n=" + n + " ===");
        try {
            Address a = addr(hexAddr);
            Memory mem = currentProgram.getMemory();
            for (int i = 0; i < n; i++) {
                long v = mem.getLong(a.add(i * 8));
                Address tgt = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(String.format("%016x", v));
                Function f = (tgt == null) ? null : getFunctionContaining(tgt);
                pw.println("  [" + i + "] = " + String.format("%016x", v) + " func=" + (f == null ? "<none>" : f.getEntryPoint().toString() + " " + f.getName()));
                if (f != null) decompileFunc(label + "/ptrtable-slot" + i, f);
            }
        } catch (Exception e) { pw.println("  EXC " + e); }
    }

    void utf16RefsAround(String label, String term) throws Exception {
        pw.println("\n=== UTF16-AROUND: " + term + " (" + label + ") ===");
        byte[] pat = term.getBytes("UTF-16LE");
        Memory mem = currentProgram.getMemory();
        Address start = currentProgram.getImageBase();
        Address end = mem.getMaxAddress();
        Address found = mem.findBytes(start, end, pat, null, true, monitor);
        int hits = 0;
        ReferenceManager rm = currentProgram.getReferenceManager();
        while (found != null && hits < 8) {
            hits++;
            pw.println("hit addr=" + found);
            ReferenceIterator refs = rm.getReferencesTo(found);
            int rc = 0;
            java.util.HashSet<String> seenF = new java.util.HashSet<String>();
            while (refs.hasNext()) {
                Reference r = refs.next(); rc++;
                Function f = getFunctionContaining(r.getFromAddress());
                pw.println("  xref from=" + r.getFromAddress() + " type=" + r.getReferenceType() + " func=" + (f == null ? "<none>" : f.getEntryPoint() + " " + f.getName()));
                if (f != null && !seenF.contains(f.getEntryPoint().toString())) {
                    seenF.add(f.getEntryPoint().toString());
                    decompileFunc(label, f);
                }
            }
            if (rc == 0) {
                pw.println("  (no xrefs; dumping surrounding qwords for manual anchor-derivation)");
                try {
                    Address base = found.subtract(0x40);
                    for (int i = 0; i < 16; i++) {
                        long v = mem.getLong(base.add(i * 8));
                        pw.println("    q[-0x40+0x" + Integer.toHexString(i * 8) + "] @" + base.add(i * 8) + " = " + String.format("%016x", v));
                    }
                } catch (Exception e) { pw.println("    dump EXC " + e); }
            }
            found = mem.findBytes(found.add(1), end, pat, null, true, monitor);
        }
        if (hits == 0) pw.println("  (UTF-16 not found)");
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);

        pw.println("\n##### A. Inv-1 derived ctor slots #####");
        decompileAt("OSESyncedToggle-ctor-FUN_1448f85b0(08-27)", "1448f85b0");
        decompileAt("PressurePlate_Old-ctor-FUN_14514f6a0(08-29)", "14514f6a0");

        pw.println("\n##### B. FOV exec pointer tables (08-20) #####");
        ptrTable("UpdateFieldOfViewBoost-execptr", "149265540", 6);
        ptrTable("UpdateFieldOfViewBoostForCamera-execptr", "149265580", 6);

        pw.println("\n##### C. Turret UTF-16 follow-up (08-14) #####");
        utf16RefsAround("turret-bIsOn", "SecurityTurret");

        pw.println("\n##### D. Door ctor full decomp (inv1 truncated at PortalBoxTrigger) #####");
        decompileAt("door-ctor-14502e060-full(08-09/10)", "14502e060");

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk=" + decompOk + " decompFail=" + decompFail + " distinctFuncs=" + doneFuncs.size());
        pw.println("doneFuncs=" + doneFuncs);
        decomp.dispose(); pw.close();
        println("Closure08b done -> " + outPath + " ok=" + decompOk + " fail=" + decompFail);
    }
}
