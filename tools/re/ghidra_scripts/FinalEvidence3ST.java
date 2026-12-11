// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence3ST.java - Depth-1 final-evidence lead #3, TASK 2 (StateTree tick call graph).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget <=12 decompilations.
// Targets (per brief + _fresh_final_evidence2.md offline vtable walk):
//   FUN_144f6cc60 (ctor slot - named last round as registration helper; decompile to confirm,
//     counts against budget; also collect its callees/xrefs record-only),
//   FUN_144f5f660 (root slot0 of vtable 0x1480ec3c8 - primary tick candidate),
//   up to 10 of 17 secondary TAT slots from table 0x1480ec8e0:
//     0x144f5d824, 0x144f5d830, 0x1442edee0, 0x14463e690, 0x144632e50,
//     0x144639480, 0x14463e5e0, 0x144f5d80c, 0x144c44d0c, 0x144639ca0
//   (remaining 7 recorded unspent: 0x144c43320, 0x144c432a0, 0x144640ae0,
//    0x144f5d818, 0x144c44d18, 0x144c43660, 0x144f5f3d0).
// Total planned: 1 + 1 + 10 = 12. Per decomp: entry, size, name, C body (truncated print
// in this file at 12000 chars to keep log bounded; full C in log file via pw), callees list,
// callers/xrefs-to (record-only). Goal: identify tick/evaluate body or prove registration-only shape.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence3ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence3_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 12;
    HashSet<String> done = new HashSet<String>();

    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }
    boolean left() { return (decompOk + decompFail) < budget; }

    Function fnAt(String hex) throws Exception {
        Address a = addrOf(hex);
        Function f = getFunctionAt(a);
        if (f == null) f = getFunctionContaining(a);
        return f;
    }

    void reportXrefs(String label, String hex) {
        try {
            Address a = addrOf(hex);
            pw.println("XREFS-TO "+label+" @"+hex+":");
            int n = 0;
            for (Reference r : getReferencesTo(a)) {
                pw.println("  from "+r.getFromAddress()+" type="+r.getReferenceType()+" source="+r.getSource());
                n++;
                if (n >= 25) { pw.println("  ... (truncated at 25)"); break; }
            }
            if (n == 0) pw.println("  (none)");
        } catch (Exception e) { pw.println("XREFS-TO "+label+" @"+hex+" EXC "+e); }
    }

    void reportCallees(String label, Function f) {
        try {
            pw.println("CALLEES "+label+" @"+f.getEntryPoint()+":");
            int n = 0;
            for (Function c : f.getCalledFunctions(monitor)) {
                pw.println("  -> "+c.getEntryPoint()+" name="+c.getName()+" size="+c.getBody().getNumAddresses());
                n++;
                if (n >= 40) { pw.println("  ... (truncated at 40)"); break; }
            }
            if (n == 0) pw.println("  (none)");
        } catch (Exception e) { pw.println("CALLEES "+label+" EXC "+e); }
    }

    void decompile(String label, String hex) {
        try {
            Function f = fnAt(hex);
            if (f == null) { pw.println("  ["+label+"] NO function @"+hex); decompFail++; return; }
            String key = f.getEntryPoint().toString();
            pw.println("TARGET "+label+" requested="+hex+" entry="+key+" name="+f.getName()+" size="+f.getBody().getNumAddresses());
            reportCallees(label, f);
            if (done.contains(key)) { pw.println("  ["+label+"] already decompiled "+key); return; }
            if (!left()) { pw.println("  ["+label+"] BUDGET-EXHAUSTED skip "+key); return; }
            done.add(key);
            DecompileResults res = decomp.decompileFunction(f, 180, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK "+key+" len="+c.length()+" label="+label+" ---");
                pw.println(c);
                pw.println("  --- END "+key+" ---");
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED "+key+" err="+(res==null?"null":res.getErrorMessage())+" ---");
            }
            reportXrefs(label, key);
        } catch (Exception e) { decompFail++; pw.println("  DECOMP EXC "+hex+" "+e); }
    }

    @Override
    public void run() throws Exception {
        FileWriter fw = new FileWriter(outPath);
        pw = new PrintWriter(new BufferedWriter(fw));
        decomp = new DecompInterface();
        decomp.toggleCCode(true);
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        pw.println("FinalEvidence3ST start program="+currentProgram.getName());

        // (1) ctor slot (was registration helper last round; confirm verbatim, 1 budget)
        decompile("ctor-slot", "144f6cc60");

        // (2) root slot0 from base-getter root table 0x1480ec3c8
        decompile("root-slot0-1480ec3c8", "144f5f660");

        // (3) first 10 of 17 secondary TAT slots from table 0x1480ec8e0 (instance +0x28)
        String[] secondary = {
            "144f5d824", "144f5d830", "1442edee0", "14463e690", "144632e50",
            "144639480", "14463e5e0", "144f5d80c", "144c44d0c", "144639ca0"
        };
        for (int i = 0; i < secondary.length; i++) {
            decompile("secondary["+i+"]-1480ec8e0", secondary[i]);
        }
        pw.println("UNSPENT-SECONDARY (record-only, budget held): 144c43320 144c432a0 144640ae0 144f5d818 144c44d18 144c43660 144f5f3d0");

        // record-only xrefs for vtable roots themselves
        reportXrefs("vtable-root-1480ec3c8", "1480ec3c8");
        reportXrefs("vtable-secondary-1480ec8e0", "1480ec8e0");
        reportXrefs("vtable-1480ec920", "1480ec920");
        reportXrefs("vtable-1480ec950", "1480ec950");
        reportXrefs("vtable-1480ec998", "1480ec998");

        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence3ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence3ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
