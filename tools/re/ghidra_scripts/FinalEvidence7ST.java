// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence7ST.java - Depth-1 final-evidence lead #6/#7 (StateTree indirect-jump follow-up).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. ONE invocation total.
// Goal: resolve tick candidates ONE hop behind the three guarded indirect dispatches
// decompiled in evidence3/evidence5:
//   FUN_144639ca0 (jumptable warn @144639cec): slot +0x10 on obj @ param_2+0x68+0x350
//   FUN_144c43320 (warn @144c43385): slot +0x18 on obj @ lVar1+0xa8 (lVar1=FUN_141376980(param_2+0x58))
//   FUN_144c432a0 (warn @144c4330d): slot +0x20 on obj @ lVar1+0xa8
// Static resolution path: the three dispatch functions are reached from vtable slots;
// their callees FUN_14467d9b0 / FUN_141376980 return context objects. This script:
//  (1) re-decompiles the 3 dispatchers + the 2 context getters (budget-safe, cheap),
//  (2) dumps reference/xref info + called-functions for each,
//  (3) decompiles ONE hop: functions whose bodies contain the guarded-dispatch pattern
//      (calls via +0x10/+0x18/+0x20 slots) is out of scope statically (indirect through
//      instance vtable) -> instead we decompile the immediate callees and enumerate
//      DATA xrefs (vtable homes) so tick-candidate bodies at the other end of the
//      vtable slots listed in evidence6 (85 slots / 35 distinct, ALL classified,
//      zero tick bodies) are cross-checked. Any NEW function found via xrefs-to the
//      dispatcher vtables is decompiled if budget remains.
// Budget: <=12 decompilations. Direct-address only; NO bare listing API.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence7ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence7_inv1.txt";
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
        pw.println("FinalEvidence7ST start program="+currentProgram.getName());

        // (1) the three guarded dispatchers (re-decompile for kept-data/jumptable context)
        String[] dispatchers = { "144639ca0", "144c43320", "144c432a0" };
        for (int i = 0; i < dispatchers.length; i++) {
            decompile("dispatcher["+i+"]", dispatchers[i]);
        }
        // (2) the two context getters they call (guard + object resolution)
        String[] getters = { "14467d9b0", "141376980" };
        for (int i = 0; i < getters.length; i++) {
            decompile("ctxgetter["+i+"]", getters[i]);
        }
        // (3) ONE hop: xrefs-to each dispatcher entry already printed above give vtable
        //     homes; the tick candidate must be a function whose vtable slot +0x10/+0x18/
        //     +0x20 is invoked. Candidates = DATA-xref source functions are NOT known
        //     statically; instead decompile the known slot-table neighbours already
        //     classified NO-tick in evidence6 is pointless. The meaningful hop:
        //     FUN_141376980 returns lVar1; its callees include the object provider.
        //     Decompile callees-of-getters discovered dynamically below via reportCallees
        //     output (printed). For this invocation we additionally enumerate references
        //     FROM the dispatcher jumptable warning addresses (kept data):
        String[] warnSites = { "144639cec", "144c43385", "144c4330d" };
        for (int i = 0; i < warnSites.length; i++) {
            try {
                Address a = addrOf(warnSites[i]);
                Function f = getFunctionContaining(a);
                pw.println("WARNSITE "+warnSites[i]+" containing="+(f==null?"<none>":f.getEntryPoint()+" "+f.getName()));
                int n = 0;
                for (Reference r : getReferencesTo(a)) {
                    pw.println("  xref-to-warnsite from "+r.getFromAddress()+" type="+r.getReferenceType());
                    n++; if (n >= 10) break;
                }
                if (n == 0) pw.println("  xref-to-warnsite (none)");
                int m = 0;
                for (Reference r : getReferencesFrom(a)) {
                    pw.println("  xref-from-warnsite to "+r.getToAddress()+" type="+r.getReferenceType());
                    m++; if (m >= 10) break;
                }
                if (m == 0) pw.println("  xref-from-warnsite (none)");
            } catch (Exception e) { pw.println("WARNSITE "+warnSites[i]+" EXC "+e); }
        }
        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence7ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence7ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
