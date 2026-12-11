// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// DoorRefs.java - find xrefs to ATATSwingingDoor field-name strings, dump referring code
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;

public class DoorRefs extends GhidraScript {
    @Override public void run() throws Exception {
        String[] targets = {
            "_closedAngle", "_openFrontAngle", "_openBackAngle", "_secondaryAngleOffset",
            "_swingDuration", "_brokenSwingSpeedMultiplier", "_swingAxis", "_frontDirection",
            "ESwingingDoorPosition"
        };
        String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/doorrefs.txt";
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        Memory mem = currentProgram.getMemory();
        Listing listing = currentProgram.getListing();
        SymbolTable st = currentProgram.getSymbolTable();
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        for (String t : targets) {
            pw.println("\n=== STRING: " + t + " ===");
            // locate string bytes
            byte[] pat = t.getBytes("UTF-8");
            Address start = currentProgram.getImageBase();
            Address end = mem.getMaxAddress();
            Address found = mem.findBytes(start, end, pat, null, true, monitor);
            int count = 0;
            while (found != null && count < 20) {
                count++;
                pw.println("hit addr=" + found + " (offset from base " + found.subtract(currentProgram.getImageBase()) + ")");
                // xrefs
                ReferenceManager rm = currentProgram.getReferenceManager();
                ReferenceIterator refs = rm.getReferencesTo(found);
                int rc = 0;
                while (refs.hasNext()) {
                    Reference r = refs.next();
                    rc++;
                    Address from = r.getFromAddress();
                    Function f = getFunctionContaining(from);
                    pw.println("  xref from=" + from + " type=" + r.getReferenceType() + " func=" + (f==null?"<none>":f.getEntryPoint()+" "+f.getName()));
                    if (rc <= 3 && f != null) {
                        // dump up to 40 instructions around
                        Instruction ins = listing.getInstructionAt(from);
                        Instruction cur = ins;
                        int shown = 0;
                        // walk back a bit is hard; just forward 25
                        pw.println("    --- disasm forward from xref ---");
                        while (cur != null && shown < 25) {
                            pw.println("      " + cur.getAddress() + "  " + cur);
                            cur = cur.getNext();
                            shown++;
                        }
                    }
                }
                if (rc == 0) pw.println("  (no xrefs)");
                found = mem.findBytes(found.add(1), end, pat, null, true, monitor);
            }
            if (count == 0) pw.println("  (string not found in memory)");
        }
        // Also: list functions with SwingingDoor in name
        pw.println("\n=== FUNCTIONS containing SwingingDoor ===");
        FunctionIterator it = listing.getFunctions(true);
        int n = 0;
        while (it.hasNext()) {
            Function f = it.next();
            String nm = f.getName();
            if (nm.contains("SwingingDoor") || nm.contains("swing")) {
                pw.println(f.getEntryPoint() + "  " + nm + "  size=" + f.getBody().getNumAddresses());
                n++;
            }
        }
        pw.println("(total " + n + ")");
        pw.println("\n=== SYMBOLS containing SwingingDoor ===");
        SymbolIterator sit = st.getAllSymbols(true);
        int s = 0;
        while (sit.hasNext()) {
            Symbol sym = sit.next();
            String nm = sym.getName();
            if (nm.contains("SwingingDoor")) {
                pw.println(sym.getAddress() + "  " + nm + "  type=" + sym.getSymbolType());
                s++;
                if (s > 200) break;
            }
        }
        pw.println("(symbols shown " + s + ")");
        pw.close();
        println("DoorRefs done -> " + outPath);
    }
}
