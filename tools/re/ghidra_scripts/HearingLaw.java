// HearingLaw.java - anchor UTATAISense_Hearing loudness law (F06-58/F06-139).
// Shared project ONLY (DoorProject). -noanalysis -readOnly. ONE invocation.
// Strategy: find "ReportNoiseEventWithLoudness" string hits (UTF-8/16), take
// CODE xrefs into containing functions, decompile <=6. Output:
// <tat.re.logs>/hearinglaw_inv1.txt (default /tmp/tat-re-logs).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.mem.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class HearingLaw extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/hearinglaw_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int budget = 6;
    int used = 0;
    HashSet<String> done = new HashSet<String>();

    void decompileAt(Address a, String label) {
        if (used >= budget) { pw.println("BUDGET-EXHAUSTED at " + label + " " + a); return; }
        Function f = getFunctionContaining(a);
        if (f == null) { pw.println("NO-FUNC " + label + " @" + a); return; }
        String key = f.getEntryPoint().toString();
        if (done.contains(key)) { pw.println("ALREADY " + label + " -> " + f.getName() + " @" + key); return; }
        done.add(key);
        used++;
        pw.println("=== DECOMPILE " + label + " func=" + f.getName() + " @" + key + " size=" + f.getBody().getNumAddresses());
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                String[] lines = c.split("\n");
                for (String ln : lines) pw.println("  | " + ln);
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
        while (found < 6) {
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
        pw.println("HearingLaw start; program=" + currentProgram.getName());
        scanBytes("ReportNoiseEventWithLoudness\u0000".getBytes("UTF-8"), "utf8-reportloud");
        scanBytes("ReportNoiseEventWithLoudness\u0000".getBytes("UTF-16LE"), "utf16-reportloud");
        scanBytes("SpeedOfSoundSq\u0000".getBytes("UTF-8"), "utf8-speedsound");
        pw.println("DONE budget-used=" + used);
        pw.close();
        decomp.dispose();
        println("HearingLaw wrote " + outPath + " used=" + used);
    }
}
