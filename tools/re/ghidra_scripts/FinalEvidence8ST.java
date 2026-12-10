// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence8ST.java - Depth-1 final-evidence lead #7 (evidence8).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. ONE invocation total.
// Goal (TASK2): jump-table / indirect-dispatch resolution behind FUN_144639ca0
// (warn 0x144639cec), FUN_144c43320 (warn 0x144c43385), FUN_144c432a0 (warn 0x144c4330d).
// Offline PE walk (this pass, FREE) already byte-decoded all three warn sites:
//   each is  ff 60 <disp8>  = jmp [rax+disp8]  (indirect through instance vtable slot),
//   preceded by ff 01 / mov rax,[rcx] - NO constant jumptable, NO kept-data targets.
// So remaining static truth to harvest in the ONE invocation:
//   (a) re-decompile the 3 dispatchers (confirm offline decode, grab fallback paths);
//   (b) decompile the two context getters FUN_14467d9b0 / FUN_141376980 (guard + resolver);
//   (c) ONE hop further: callees of the getters that could be tick-adjacent
//       (AITask class registrar FUN_144681f90 / FUN_1442e9b90 / FUN_141199490 args seen
//        in evidence7) + vtable homes (xrefs-to) of all five.
// Budget: <=12 decompilations. Direct-address only; NO bare listing API.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence8ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence8_inv1.txt";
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

    void warnSite(String hex) {
        try {
            Address a = addrOf(hex);
            Function f = getFunctionContaining(a);
            pw.println("WARNSITE "+hex+" containing="+(f==null?"<none>":f.getEntryPoint()+" "+f.getName()));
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
        } catch (Exception e) { pw.println("WARNSITE "+hex+" EXC "+e); }
    }

    @Override
    public void run() throws Exception {
        FileWriter fw = new FileWriter(outPath);
        pw = new PrintWriter(new BufferedWriter(fw));
        decomp = new DecompInterface();
        decomp.toggleCCode(true);
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        pw.println("FinalEvidence8ST start program="+currentProgram.getName());

        // (a) three guarded dispatchers
        String[] dispatchers = { "144639ca0", "144c43320", "144c432a0" };
        for (int i = 0; i < dispatchers.length; i++) decompile("dispatcher["+i+"]", dispatchers[i]);
        // (b) context getters
        String[] getters = { "14467d9b0", "141376980" };
        for (int i = 0; i < getters.length; i++) decompile("ctxgetter["+i+"]", getters[i]);
        // (c) one hop: AITask registrar callbacks observed in evidence7 getter body
        String[] hop = { "144681f90", "1442e9b90", "141199490", "1412243b0" };
        for (int i = 0; i < hop.length; i++) decompile("hop["+i+"]", hop[i]);
        // warn sites: reference enumeration only (no decompile budget spent)
        for (String w : new String[] { "144639cec", "144c43385", "144c4330d" }) warnSite(w);
        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence8ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence8ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
