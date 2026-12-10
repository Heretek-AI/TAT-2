// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08Turret.java - fresh-closure turret-ctor anchor attempt (Depth-1 closure lead 08)
// ONE batched readOnly run against shared DoorProject (prior full analysis, -noanalysis).
// Anchor chain (proven for door/FOV/toggle): UTF16 class-name LEA xref -> reg-stub FUN ->
// ctor argument inside the stub decompilation -> two-hop decompile of the ctor.
// Also: qword candidates stored after the ATATSecurityTurret UTF16 name (inv2-C),
// bIsOn descriptor +0x38 target, ASCII turret-method name xrefs -> descriptor qword follow,
// FOV exec descriptors (08-20), scramble/slide descriptor dumps (08-26, record-only).
// Global decompile budget caps total work. Output:
//   <tat.re.logs>/freshclosure08_inv1.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;
import java.util.regex.*;

public class Closure08Turret extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/freshclosure08_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int decompBudget = 40;
    java.util.HashSet<String> doneFuncs = new java.util.HashSet<String>();
    Pattern funPat = Pattern.compile("FUN_([0-9a-fA-F]+)");

    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }

    boolean budgetLeft() {
        return (decompOk + decompFail) < decompBudget;
    }

    void decompileAt(String label, String hexAddr) {
        decompileAt(label, hexAddr, false);
    }

    void decompileAt(String label, String hexAddr, boolean twoHop) {
        if (!budgetLeft()) {
            pw.println("[ADDR " + label + " " + hexAddr + "] BUDGET-EXHAUSTED skip");
            return;
        }
        try {
            Address a = addrOf(hexAddr);
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            if (f == null) {
                pw.println("[ADDR " + label + " " + hexAddr + "] NO function containing/at (not assigned)");
                decompFail++;
                return;
            }
            pw.println("[ADDR " + label + " " + hexAddr + "] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
            String c = decompileFunc(label, f);
            if (twoHop && c != null) {
                twoHopFromStub(label, c);
            }
        } catch (Exception e) {
            pw.println("[ADDR " + label + " " + hexAddr + "] EXC " + e);
            decompFail++;
        }
    }

    String decompileFunc(String label, Function f) {
        String key = f.getEntryPoint().toString();
        if (doneFuncs.contains(key)) {
            pw.println("  (already decompiled this run: " + key + ")");
            return null;
        }
        if (!budgetLeft()) {
            pw.println("  BUDGET-EXHAUSTED skip " + key);
            return null;
        }
        doneFuncs.add(key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK " + key + " len=" + c.length() + " label=" + label + " (first 6000 chars) ---");
                pw.println(c.length() > 6000 ? c.substring(0, 6000) + "\n  ...[truncated len=" + c.length() + "]" : c);
                pw.println("  --- END DECOMP " + key + " ---");
                return c;
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED/null " + key + " err=" + (res == null ? "null" : res.getErrorMessage()) + " ---");
                return null;
            }
        } catch (Exception e) {
            decompFail++;
            pw.println("  --- DECOMP EXC " + key + " " + e + " ---");
            return null;
        }
    }

    // Two-hop: from a registration-stub decompilation, extract FUN_xxxxxx callees
    // (the ctor argument in the proven pattern) and decompile up to 2 new ones.
    void twoHopFromStub(String label, String stubC) {
        if (!budgetLeft()) return;
        Matcher m = funPat.matcher(stubC);
        java.util.HashSet<String> seen = new java.util.HashSet<String>();
        int hops = 0;
        while (m.find() && hops < 2 && budgetLeft()) {
            String hex = m.group(1).toLowerCase();
            if (seen.contains(hex)) continue;
            seen.add(hex);
            hops++;
            decompileAt(label + "/twohop-FUN_" + hex, hex, false);
        }
        pw.println("  [twohop " + label + ": followed " + hops + " FUN_ references]");
    }

    void utf16Search(String label, String term) throws Exception {
        pw.println("\n=== UTF16: " + term + " (" + label + ") ===");
        byte[] pat = term.getBytes("UTF-16LE");
        Memory mem = currentProgram.getMemory();
        Address start = currentProgram.getImageBase();
        Address end = mem.getMaxAddress();
        Address found = mem.findBytes(start, end, pat, null, true, monitor);
        int hits = 0, decompThis = 0;
        ReferenceManager rm = currentProgram.getReferenceManager();
        while (found != null && hits < 6) {
            hits++;
            pw.println("hit addr=" + found);
            ReferenceIterator refs = rm.getReferencesTo(found);
            int rc = 0;
            java.util.HashSet<String> seenF = new java.util.HashSet<String>();
            while (refs.hasNext()) {
                Reference r = refs.next(); rc++;
                Address from = r.getFromAddress();
                Function f = getFunctionContaining(from);
                pw.println("  xref from=" + from + " type=" + r.getReferenceType() + " func=" + (f == null ? "<none>" : f.getEntryPoint() + " " + f.getName()));
                if (f != null && !seenF.contains(f.getEntryPoint().toString()) && decompThis < 2 && budgetLeft()) {
                    seenF.add(f.getEntryPoint().toString()); decompThis++;
                    String c = decompileFunc(label + "/utf16:" + term, f);
                    if (c != null) twoHopFromStub(label + "/utf16:" + term, c);
                }
            }
            if (rc == 0) pw.println("  (no xrefs)");
            found = mem.findBytes(found.add(1), end, pat, null, true, monitor);
        }
        if (hits == 0) pw.println("  (UTF-16 string not found)");
    }

    void dumpQwordsFollow(String label, String hexAddr, int n, boolean follow) {
        pw.println("\n=== QWORDS " + label + " " + hexAddr + " n=" + n + " follow=" + follow + " ===");
        try {
            Address a = addrOf(hexAddr);
            Memory mem = currentProgram.getMemory();
            Address textLo = addrOf("140001000");
            Address textHi = addrOf("147000000");
            for (int i = 0; i < n; i++) {
                long v = mem.getLong(a.add(i * 8));
                pw.printf("    +%#x = %#018x%n", i * 8, v);
                if (follow && budgetLeft()) {
                    Address tgt = null;
                    try {
                        tgt = addrOf(Long.toHexString(v));
                    } catch (Exception e) {
                        tgt = null;
                    }
                    if (tgt != null && tgt.compareTo(textLo) >= 0 && tgt.compareTo(textHi) < 0) {
                        Function f = getFunctionContaining(tgt);
                        pw.println("      -> .text target " + tgt + " func=" + (f == null ? "<none-at>" : f.getEntryPoint().toString()));
                        if (f != null) decompileFunc(label + "/qword@+" + Integer.toHexString(i * 8), f);
                    }
                }
            }
        } catch (Exception e) {
            pw.println("  EXC " + e);
        }
    }

    void refsToFollow(String label, String hexAddr) {
        pw.println("\n=== REFS-TO " + label + " " + hexAddr + " ===");
        try {
            Address a = addrOf(hexAddr);
            ReferenceIterator refs = currentProgram.getReferenceManager().getReferencesTo(a);
            int rc = 0;
            while (refs.hasNext()) {
                Reference r = refs.next(); rc++;
                Address from = r.getFromAddress();
                Function f = getFunctionContaining(from);
                pw.println("  xref from=" + from + " type=" + r.getReferenceType() + " func=" + (f == null ? "<none>" : f.getEntryPoint() + " " + f.getName()));
                if (f == null) {
                    // DATA descriptor: dump qwords around the from-address (record-only;
                    // .text follows are reserved for the 08-20 FOV exec descriptors in section D)
                    try {
                        dumpQwordsFollow(label + "/desc@" + from, from.toString(), 16, false);
                    } catch (Exception e) {
                        pw.println("    (desc dump EXC " + e + ")");
                    }
                }
            }
            if (rc == 0) pw.println("  (no xrefs)");
        } catch (Exception e) {
            pw.println("  EXC " + e);
        }
    }

    void symbolSearch(String term) {
        pw.println("\n=== SYMBOLS containing: " + term + " ===");
        try {
            SymbolIterator it = currentProgram.getSymbolTable().getSymbolIterator();
            int shown = 0;
            while (it.hasNext() && shown < 50) {
                Symbol s = it.next();
                if (s.getName().contains(term)) {
                    pw.println("  " + s.getAddress() + " " + s.getName() + " type=" + s.getSymbolType());
                    shown++;
                }
            }
            pw.println("  (shown " + shown + ")");
        } catch (Exception e) {
            pw.println("  EXC " + e);
        }
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);

        pw.println("\n##### A. Qword candidates after ATATSecurityTurret UTF16 name + bIsOn desc+0x38 #####");
        decompileAt("turret-after-name-q60-1446cde00", "1446cde00", true);
        decompileAt("turret-after-name-q68-144ee9930", "144ee9930", true);
        decompileAt("turret-after-name-q70-144f0fe70", "144f0fe70", true);
        decompileAt("turret-after-name-q78-144f199d0", "144f199d0", true);
        decompileAt("bIsOn-desc+0x38-1414088f0", "1414088f0", true);

        pw.println("\n##### B. UTF-16 class-name anchors (door method; stubs + two-hop ctor) #####");
        utf16Search("turret-class", "ATATSecurityTurret");
        utf16Search("vision-device-class", "ATATVisionPerceptionDevice");
        utf16Search("vision-device-short", "VisionPerceptionDevice");
        utf16Search("turret-struct", "TATSecurityTurretDifficultySettings");
        utf16Search("fov-getboost", "GetFieldOfViewBoost");

        pw.println("\n##### C. ASCII name-string refs -> descriptor dump (record-only) #####");
        refsToFollow("GetFiringPosition", "1480a2e48");
        refsToFollow("GetProjectileType", "1480a3030");
        refsToFollow("GetProjectileVelocityForTarget", "1480a3468");
        refsToFollow("GetTargetForFiring", "1480a39d8");
        refsToFollow("UseMultiplierInsteadOfSeconds", "1480a2998");
        refsToFollow("TATSecurityTurretDifficultySettings-ascii", "1480a2bc0");

        pw.println("\n##### D. FOV exec descriptors (batch08 xref-froms) + scramble/slide descriptors #####");
        dumpQwordsFollow("UpdateFieldOfViewBoost-desc", "147ddfd30", 16, true);
        dumpQwordsFollow("UpdateFieldOfViewBoostForCamera-desc", "147ddfd40", 16, true);
        dumpQwordsFollow("_scrambleSettings-desc", "147dba590", 12, false);
        dumpQwordsFollow("_scrambleEnabled-desc", "147dba550", 12, false);
        dumpQwordsFollow("SlidingEnabled-desc", "147dba330", 12, false);
        dumpQwordsFollow("bIsOn-desc", "147e7e3c0", 12, false);

        pw.println("\n##### E. Symbol-table probe (vtable/RTTI/symbol anchoring) #####");
        symbolSearch("SecurityTurret");
        symbolSearch("VisionPerception");
        symbolSearch("TATSwingingDoor");

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk=" + decompOk + " decompFail=" + decompFail + " distinctFuncs=" + doneFuncs.size() + " budget=" + decompBudget);
        pw.println("doneFuncs=" + doneFuncs);
        decomp.dispose(); pw.close();
        println("Closure08Turret done -> " + outPath + " ok=" + decompOk + " fail=" + decompFail);
    }
}
