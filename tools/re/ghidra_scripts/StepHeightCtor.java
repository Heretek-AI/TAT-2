// StepHeightCtor.java - locate UCharacterMovementComponent MaxStepHeight default (05-33).
// Shared project ONLY (DoorProject). -noanalysis -readOnly. ONE invocation.
// Strategy: find "MaxStepHeight" string occurrences (UTF-8 + UTF-16LE), take
// referencing functions (property registration sits in the same TU cluster as
// the ctor), decompile <=6, and also list any functions whose analyzed name
// mentions CharacterMovement. Output: <tat.re.logs>/stepheight_inv1.txt
// Run: analyzeHeadless <projdir> <proj> -process TAT-Win64-Shipping.exe
//        -noanalysis -readOnly -Dtat.re.logs=/tmp/tat-re-logs
//        -scriptPath tools/re/ghidra_scripts -postScript StepHeightCtor.java
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class StepHeightCtor extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/stepheight_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int budget = 6;
    int used = 0;
    HashSet<String> done = new HashSet<String>();

    void decompileAt(Address a, String label) {
        if (used >= budget) { pw.println("BUDGET-EXHAUSTED at " + label + " " + a); return; }
        Function f = getFunctionContaining(a);
        if (f == null) { pw.println("NO-FUNC containing " + label + " @" + a); return; }
        String key = f.getEntryPoint().toString();
        if (done.contains(key)) { pw.println("ALREADY " + label + " -> " + f.getName() + " @" + key); return; }
        done.add(key);
        used++;
        pw.println("=== DECOMPILE " + label + " func=" + f.getName() + " @" + key + " size=" + f.getBody().getNumAddresses());
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                // print lines mentioning the MaxStepHeight offset (0x194) or a 45.0 store
                String[] lines = c.split("\n");
                int hits = 0;
                for (String ln : lines) {
                    if (ln.contains("0x194") || ln.contains("45.0") || ln.contains("MaxStep")) {
                        pw.println("  HIT: " + ln.trim());
                        hits++;
                    }
                }
                pw.println("  (hit lines=" + hits + ", total C lines=" + lines.length + ")");
                if (hits == 0 && lines.length <= 120) {
                    for (String ln : lines) pw.println("  | " + ln);
                }
            } else {
                pw.println("  DECOMPILE-FAILED");
            }
        } catch (Exception e) {
            pw.println("  DECOMPILE-EX " + e);
        }
    }

    void scanBytes(byte[] pat, String label) throws Exception {
        Memory mem = currentProgram.getMemory();
        Address a = mem.getMinAddress();
        Address end = mem.getMaxAddress();
        int found = 0;
        while (found < 8) {
            Address hit = mem.findBytes(a, end, pat, null, true, monitor);
            if (hit == null) break;
            found++;
            pw.println("STRING-HIT " + label + " #" + found + " @" + hit);
            int refs = 0;
            for (Reference r : getReferencesTo(hit)) {
                pw.println("  xref from " + r.getFromAddress() + " type=" + r.getReferenceType());
                decompileAt(r.getFromAddress(), label + "-xref");
                refs++;
                if (refs >= 3) break;
            }
            if (refs == 0) pw.println("  (no xrefs)");
            a = hit.add(1);
        }
        if (found == 0) pw.println("STRING-HIT " + label + " NONE");
    }

    public void run() throws Exception {
        new File(outPath).getParentFile().mkdirs();
        pw = new PrintWriter(new FileWriter(outPath));
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        pw.println("StepHeightCtor start; program=" + currentProgram.getName());

        // functions whose analyzed name mentions CharacterMovement (bounded list)
        int listed = 0;
        for (Function f : currentProgram.getFunctionManager().getFunctions(true)) {
            String n = f.getName();
            if (n != null && n.contains("CharacterMovement")) {
                pw.println("NAMED-FUNC " + n + " @" + f.getEntryPoint());
                listed++;
                if (listed >= 25) break;
            }
        }
        pw.println("named CharacterMovement funcs listed=" + listed);

        scanBytes("MaxStepHeight\u0000".getBytes("UTF-8"), "utf8");
        scanBytes("MaxStepHeight\u0000".getBytes("UTF-16LE"), "utf16le");

        pw.println("DONE budget-used=" + used);
        pw.close();
        decomp.dispose();
        println("StepHeightCtor wrote " + outPath + " used=" + used);
    }
}
