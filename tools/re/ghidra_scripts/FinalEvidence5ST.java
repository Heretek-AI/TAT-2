// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence5ST.java - Depth-1 final-evidence lead #5, TASK 2 (StateTree slots, last pass).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget <=12 decompilations.
// Precondition (brief): decompile tick candidates ONLY if a slot resolves to a non-thunk body.
// Offline PE classification (this pass, objdump over /tmp/st_slots slices) already proves the
// five unspent secondary slots are real bodies (not adjust-thunks, not stubs):
//   144c43320 144c432a0 144c43660 144f5f3d0 144640ae0  (144f5d818/144c44d18 = thunks, dtor target
//   1412cdf60 = lea-adjust-return getters, 141fa56f0 = moval-ret stub).
// This script therefore decompiles exactly those five (5 <= budget) to settle tick-vs-not.
// Modelled on FinalEvidence3ST.java (proven compilepath: getFunctionAt/getFunctionContaining,
// DecompInterface 180s timeout). Listing-error fix from FinalEvidence4ST (bare `listing` ->
// currentProgram.getListing()) is NOT needed here (no listing API used); recorded in report.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence5ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence5_inv1.txt";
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
        pw.println("FinalEvidence5ST start program="+currentProgram.getName());

        // The five never-decompiled non-thunk bodies (secondary slots, shifted views):
        //   1480ec8e0[10..16] tail + 1480ec920[9..16] + 1480ec950[3..12] + 1480ec998[1..3]
        String[] targets = {
            "144c43320", "144c432a0", "144c43660", "144f5f3d0", "144640ae0"
        };
        for (int i = 0; i < targets.length; i++) {
            decompile("unspent["+i+"]", targets[i]);
        }
        pw.println("THUNK-RECORD-ONLY (offline-classified, not decompiled): 144f5d818 144c44d18 1412cdf60 141fa56f0");
        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence5ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence5ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
