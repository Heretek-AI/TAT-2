// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence2ST.java - Depth-1 final-evidence lead #2, TASK 2 (StateTree tick call graph).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget 12 decompilations.
// Anchors (from docs/re_validation/_fresh_final_evidence.md Task 2, live prior pass):
//   UTATStateTreeAIComponent registration stub FUN_144f51e40: class size 0x180,
//   ctor slot FUN_144f6cc60, base getter FUN_144f5b6e0; _OnPawnChanged handler
//   FUN_144f60df0 (399 B); descriptor 0x1480dd900, name 0x1480dd498.
// Method: (1) decompile ctor FUN_144f6cc60 exactly; (2) one hop: collect its callees
//   (calls) + xrefs-to + any vtable-slot addresses stored in ctor body; decompile
//   first-hop candidates up to budget 12 (excluding already-known stubs 1448c9710,
//   144ee9930, 144f4e600, 144f51e40, 144f4a150, 144f60df0 — record them, do not spend);
//   (3) xref reports for ctor + base-getter + name (record-only).
//   Tick semantics: ctor may store vtable ptr built by a base ctor — report all
//   FUN_ callees in order with sizes; flag names containing Tick if any surface.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence2ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence2_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 12;
    HashSet<String> done = new HashSet<String>();
    HashSet<String> knownStubs = new HashSet<String>(Arrays.asList(
        "1448c9710","144ee9930","144f4e600","144f51e40","144f4a150","144f60df0"));

    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }
    boolean left() { return (decompOk + decompFail) < budget; }

    void decompile(String label, Function f) {
        if (f == null) { pw.println("  ["+label+"] NO function"); decompFail++; return; }
        String key = f.getEntryPoint().toString();
        if (knownStubs.contains(key)) { pw.println("  ["+label+"] KNOWN-STUB (prior pass, not re-spent) "+key); return; }
        if (done.contains(key)) { pw.println("  ["+label+"] already decompiled "+key); return; }
        if (!left()) { pw.println("  ["+label+"] BUDGET-EXHAUSTED skip "+key); return; }
        done.add(key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 180, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK "+key+" len="+c.length()+" label="+label
                    +" name="+f.getName()+" size="+f.getBody().getNumAddresses()+" ---");
                pw.println(c);
                pw.println("  --- END "+key+" ---");
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED "+key+" err="+(res==null?"null":res.getErrorMessage())+" ---");
            }
        } catch (Exception e) { decompFail++; pw.println("  --- DECOMP EXC "+key+" "+e+" ---"); }
    }

    Function fnAt(String hex) throws Exception {
        Address a = addrOf(hex);
        Function f = getFunctionAt(a);
        if (f == null) f = getFunctionContaining(a);
        return f;
    }

    void reportXrefs(String label, String hex) {
        try {
            Address a = addrOf(hex);
            pw.println("XREFS "+label+" @"+hex+":");
            int n = 0;
            for (Reference r : getReferencesTo(a)) {
                pw.println("  from "+r.getFromAddress()+" type="+r.getReferenceType()+" source="+r.getSource());
                n++;
                if (n >= 25) { pw.println("  ... (truncated at 25)"); break; }
            }
            if (n == 0) pw.println("  (none)");
        } catch (Exception e) { pw.println("XREFS "+label+" @"+hex+" EXC "+e); }
    }

    // collect called function entry points in program order
    List<Function> calleesOf(Function f) {
        List<Function> out = new ArrayList<Function>();
        HashSet<String> seen = new HashSet<String>();
        try {
            for (Function c : f.getCalledFunctions(monitor)) {
                String k = c.getEntryPoint().toString();
                if (!seen.contains(k)) { seen.add(k); out.add(c); }
            }
        } catch (Exception e) { pw.println("CALLEES EXC "+e); }
        return out;
    }

    @Override
    public void run() throws Exception {
        FileWriter fw = new FileWriter(outPath);
        pw = new PrintWriter(new BufferedWriter(fw));
        decomp = new DecompInterface();
        decomp.toggleCCode(true);
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        pw.println("FinalEvidence2ST start program="+currentProgram.getName());

        // (1) ctor itself
        Function ctor = fnAt("144f6cc60");
        pw.println("CTOR @144f6cc60 -> " + (ctor==null ? "NO function"
            : ctor.getEntryPoint()+" name="+ctor.getName()+" size="+ctor.getBody().getNumAddresses()));
        decompile("ctor", ctor);

        // (2) one hop: ctor callees in order
        if (ctor != null) {
            List<Function> cs = calleesOf(ctor);
            pw.println("CTOR-CALLEES count="+cs.size());
            for (Function c : cs) {
                pw.println("  callee "+c.getEntryPoint()+" name="+c.getName()
                    +" size="+c.getBody().getNumAddresses()
                    +(knownStubs.contains(c.getEntryPoint().toString()) ? " KNOWN-STUB" : ""));
            }
            // decompile non-stub callees up to budget (first-hop only)
            for (Function c : cs) {
                if (!left()) { pw.println("ONEHOP BUDGET-EXHAUSTED at "+c.getEntryPoint()); break; }
                if (knownStubs.contains(c.getEntryPoint().toString())) {
                    pw.println("ONEHOP-SKIP known-stub "+c.getEntryPoint());
                    continue;
                }
                decompile("onehop-callee", c);
            }
        }

        // base getter (one hop from registration stub, record + decompile if budget)
        try {
            Function bg = fnAt("144f5b6e0");
            pw.println("BASEGETTER @144f5b6e0 -> " + (bg==null ? "NO function"
                : bg.getEntryPoint()+" name="+bg.getName()+" size="+bg.getBody().getNumAddresses()));
            if (bg != null && left()) {
                List<Function> bcs = calleesOf(bg);
                pw.println("BASEGETTER-CALLEES count="+bcs.size());
                for (Function c : bcs) {
                    pw.println("  callee "+c.getEntryPoint()+" name="+c.getName()
                        +" size="+c.getBody().getNumAddresses());
                }
                decompile("base-getter", bg);
            }
        } catch (Exception e) { pw.println("BASEGETTER EXC "+e); }

        // (3) xrefs record-only
        reportXrefs("ctor", "144f6cc60");
        reportXrefs("base-getter", "144f5b6e0");
        reportXrefs("TATStateTreeAIComponent-name", "1480dd498");
        reportXrefs("TATStateTreeAIComponent-descriptor", "1480dd900");

        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence2ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence2ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
