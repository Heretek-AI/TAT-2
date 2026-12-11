// FindClassSlots.java - locate UClass registration slots for runtime filtering.
// Shared project ONLY (DoorProject). -noanalysis -readOnly. ONE invocation.
// Finds wide-string hits for class names, decompiles referencing functions
// (registrars reveal the _DAT_ guard slot holding the live UClass*),
// budget <=6 decompiles. Output: <tat.re.logs>/classslots_inv1.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FindClassSlots extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/classslots_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int budget = 6;
    int used = 0;
    HashSet<String> done = new HashSet<String>();

    void decompileAt(Address a, String label) {
        if (used >= budget) { pw.println("BUDGET-EXHAUSTED " + label); return; }
        Function f = getFunctionContaining(a);
        if (f == null) { pw.println("NO-FUNC " + label + " @" + a); return; }
        String key = f.getEntryPoint().toString();
        if (done.contains(key)) return;
        done.add(key);
        used++;
        pw.println("=== DECOMPILE " + label + " func=" + f.getName() + " @" + key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                for (String ln : res.getDecompiledFunction().getC().split("\n")) pw.println("  | " + ln);
            } else pw.println("  FAILED");
        } catch (Exception e) { pw.println("  EX " + e); }
    }

    void scanWide(String needle) throws Exception {
        Memory mem = currentProgram.getMemory();
        byte[] pat = (needle + "\u0000").getBytes("UTF-16LE");
        Address a = mem.getMinAddress();
        Address end = mem.getMaxAddress();
        int found = 0;
        while (found < 4) {
            Address hit = mem.findBytes(a, end, pat, null, true, monitor);
            if (hit == null) break;
            found++;
            pw.println("WIDE-HIT " + needle + " @" + hit);
            int refs = 0;
            for (Reference r : getReferencesTo(hit)) {
                pw.println("  xref from " + r.getFromAddress() + " type=" + r.getReferenceType());
                decompileAt(r.getFromAddress(), needle);
                refs++;
                if (refs >= 2) break;
            }
            a = hit.add(1);
        }
        if (found == 0) pw.println("WIDE-HIT " + needle + " NONE");
    }

    public void run() throws Exception {
        new File(outPath).getParentFile().mkdirs();
        pw = new PrintWriter(new FileWriter(outPath));
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        pw.println("FindClassSlots start");
        for (String n : getScriptArgs()) scanWide(n);
        pw.println("DONE used=" + used);
        pw.close();
        decomp.dispose();
        println("FindClassSlots wrote " + outPath + " used=" + used);
    }
}
