// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08.java - function-anchored probe (Depth-1 Lead 08 closure pass)
// Anchors: explicit function addresses from prior door/FOV/replication passes,
// UTF-16LE class-name LEA xrefs (door method), descriptor-address xrefs, FOV vtable dump.
// Output: <tat.re.logs>/closure08_inv1.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;

public class Closure08 extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/closure08_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    java.util.HashSet<String> doneFuncs = new java.util.HashSet<String>();

    void decompileAt(String label, String hexAddr) {
        try {
            Address a = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hexAddr);
            Function f = getFunctionContaining(a);
            if (f == null) {
                pw.println("[ADDR " + label + " " + hexAddr + "] NO function containing (not assigned in listing)");
                // try function at exact address
                f = getFunctionAt(a);
                if (f == null) { decompFail++; return; }
            }
            pw.println("[ADDR " + label + " " + hexAddr + "] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
            decompileFunc(label, f);
        } catch (Exception e) {
            pw.println("[ADDR " + label + " " + hexAddr + "] EXC " + e);
            decompFail++;
        }
    }

    void decompileFunc(String label, Function f) {
        String key = f.getEntryPoint().toString();
        if (doneFuncs.contains(key)) { pw.println("  (already decompiled this run)"); return; }
        doneFuncs.add(key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 90, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK " + key + " len=" + c.length() + " (first 6000 chars) ---");
                pw.println(c.length() > 6000 ? c.substring(0, 6000) + "\n  ...[truncated len=" + c.length() + "]" : c);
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

    void utf16Search(String label, String term) throws Exception {
        pw.println("\n=== UTF16: " + term + " (" + label + ") ===");
        byte[] pat = term.getBytes("UTF-16LE");
        Memory mem = currentProgram.getMemory();
        Address start = currentProgram.getImageBase();
        Address end = mem.getMaxAddress();
        Address found = mem.findBytes(start, end, pat, null, true, monitor);
        int hits = 0;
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
                if (f != null && !seenF.contains(f.getEntryPoint().toString())) {
                    seenF.add(f.getEntryPoint().toString());
                    decompileFunc(label + "/utf16:" + term, f);
                }
            }
            if (rc == 0) pw.println("  (no xrefs)");
            found = mem.findBytes(found.add(1), end, pat, null, true, monitor);
        }
        if (hits == 0) pw.println("  (UTF-16 string not found)");
    }

    void refsTo(String label, String hexAddr) {
        pw.println("\n=== REFS-TO descriptor " + label + " " + hexAddr + " ===");
        try {
            Address a = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hexAddr);
            ReferenceManager rm = currentProgram.getReferenceManager();
            ReferenceIterator refs = rm.getReferencesTo(a);
            int rc = 0;
            while (refs.hasNext()) {
                Reference r = refs.next(); rc++;
                Function f = getFunctionContaining(r.getFromAddress());
                pw.println("  xref from=" + r.getFromAddress() + " type=" + r.getReferenceType() + " func=" + (f == null ? "<none>" : f.getEntryPoint() + " " + f.getName()));
            }
            if (rc == 0) pw.println("  (no xrefs)");
            // dump raw qwords at descriptor (flags/offset fields per door method: +0x30 offset-hi16)
            Memory mem = currentProgram.getMemory();
            pw.println("  qwords@desc:");
            for (int i = 0; i < 8; i++) {
                long v = mem.getLong(a.add(i * 8));
                pw.printf("    +%#x = %#018x%n", i * 8, v);
            }
        } catch (Exception e) {
            pw.println("  EXC " + e);
        }
    }

    void vtableDump(String label, String hexAddr, int nslots) {
        pw.println("\n=== VTABLE " + label + " " + hexAddr + " slots=" + nslots + " ===");
        try {
            Address a = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hexAddr);
            Memory mem = currentProgram.getMemory();
            Address textLo = currentProgram.getAddressFactory().getAddress("140001000");
            Address textHi = currentProgram.getAddressFactory().getAddress("147000000");
            for (int i = 0; i < nslots; i++) {
                long v = mem.getLong(a.add(i * 8));
                Address tgt = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(String.format("%016x", v));
                boolean inText = tgt != null && tgt.compareTo(textLo) >= 0 && tgt.compareTo(textHi) < 0;
                Function f = inText ? getFunctionContaining(tgt) : null;
                pw.println("  slot[" + i + "] = " + String.format("%016x", v) + (inText ? " func=" + (f == null ? "<none-at>" : f.getEntryPoint().toString()) : " (non-.text)"));
            }
        } catch (Exception e) {
            pw.println("  EXC " + e);
        }
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);

        pw.println("\n##### A. Explicit function-address anchors (prior-pass pinned) #####");
        decompileAt("door-ctor-containing-0x14502e8b6", "14502e8b6");
        decompileAt("door-pos2angle-0x1450414f0", "1450414f0");
        decompileAt("fov-ctor-0x14478d060", "14478d060");
        decompileAt("fov-regstub-0x1447882f0", "1447882f0");
        decompileAt("fov-execstub-UpdateFieldOfViewBoost-0x144782990", "144782990");
        decompileAt("fov-execstub-ForCamera-0x144782a20", "144782a20");
        decompileAt("repl-slot64-OSEPlayerCharacter-0x1447a2230", "1447a2230");
        decompileAt("repl-slot64-TATCharacterBase-0x144f99660", "144f99660");
        decompileAt("repl-slot64-TATCharacter-0x1450b3f40", "1450b3f40");
        decompileAt("repl-helper-byprop-0x143e213c0", "143e213c0");
        decompileAt("repl-helper-byname-0x143e212b0", "143e212b0");

        pw.println("\n##### B. UTF-16 class-name anchors (door method) #####");
        utf16Search("sanity-door", "SwingingDoor");
        utf16Search("turret-bIsOn-08-14", "SecurityTurret");
        utf16Search("toggle-08-27", "OSESyncedToggle");
        utf16Search("toggle-08-27b", "SyncedToggle");
        utf16Search("fov-08-20", "VelocityFOV");
        utf16Search("plate-08-29", "PressurePlate");

        pw.println("\n##### C. Descriptor-address xrefs #####");
        refsTo("bIsOn-desc(08-14)", "147e7e3c0");
        refsTo("_authorityViewingActors-desc(08-23)", "1481d5a30");
        refsTo("_cachedPlayerStateTeam-desc(08-23)", "1481d5bc0");

        pw.println("\n##### D. Vtable dump #####");
        vtableDump("UOSECameraModifier_VelocityFOV", "147ddebb0", 48);

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk=" + decompOk + " decompFail=" + decompFail + " distinctFuncs=" + doneFuncs.size());
        pw.println("doneFuncs=" + doneFuncs);
        decomp.dispose(); pw.close();
        println("Closure08 done -> " + outPath + " ok=" + decompOk + " fail=" + decompFail);
    }
}
