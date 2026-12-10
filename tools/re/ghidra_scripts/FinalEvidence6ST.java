// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence6ST.java - Depth-1 final-evidence lead #6 (StateTree secondary-slot closure).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget <=12 decompilations.
// Direct-address decompilation only (getFunctionAt/getFunctionContaining); NO listing API
// (avoids the FinalEvidence4ST bare-`listing` compile failure entirely).
// Targets: the 11 never-decompiled real-body slot targets shared by roots
// 0x1480ec3c8/8e0/920/950/998 (85 entries -> 35 distinct; 24 already classified in
// evidence2/3/5 or byte-decoded thunks/stubs/getters). Excludes per brief: known audio-lock
// helpers 14463e690/144632e50/144639480, dtors 144f5f660/144f5f3d0, thunk cluster
// 144f5d824/830/80c/818, 1442edee0, 14463e5e0, 144c44d0c, 144c44d18, 144640ae0 (stub),
// getters 1412cdf60 (lea rcx-0x28/0xe0;ret), 141fa56f0 (moval,0x7f;ret), 140fc3040
// (lea rcx+0x50;ret), 141073c60 (this+0x18 copy;ret), stub 140f814e0/140f815e0.
// Plus, as record-only (0 decompilations): the secondary[9] guarded dispatcher 144639ca0
// callees/xrefs are NOT re-decompiled (evidence3 #6) - not in target list.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence6ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence6_inv1.txt";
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
        pw.println("FinalEvidence6ST start program="+currentProgram.getName());

        // 11 never-decompiled real-body targets (all real prologues; objdump-verified this pass).
        // Secondary-root occupants first (8e0[2..7]), then primary-root non-stubs (3c8[2,3,5,6,8,9,10] minus 141073c60 getter handled offline? kept: it is 11 bytes, decompile is cheap and closes the set).
        String[] targets = {
            "1435641c0",  // 8e0[2]
            "143576370",  // 8e0[3]
            "1420dcde0",  // 8e0[4]
            "1420bfa40",  // 8e0[5]
            "14358d350",  // 8e0[7]
            "141352640",  // 3c8[2] / 950[14] / 998[5]
            "141073c60",  // 3c8[3] / 950[15] / 998[6]  (11B copy-ret; included to close set)
            "14134f290",  // 3c8[5] / 998[8]  (guarded vcall +0x28)
            "141351830",  // 3c8[6] / 998[9]  (sub rsp,0x160 frame)
            "1413574f0",  // 3c8[8] / 998[11] (sub rsp,0x60, zeroed locals)
            "14119a360",  // 3c8[9] / 998[12] (lea str; call 140fa3b10)
            "14358a3b0"   // 3c8[10] / 998[13] (call 14135c8f0; jmp 14333a4f0)
        };
        for (int i = 0; i < targets.length; i++) {
            decompile("unclassified["+i+"]", targets[i]);
        }
        pw.println("RECORD-ONLY (already classified prior passes, not decompiled): "
            + "144f6cc60(ctor) 144f5f660(dtor) 144c41910(base-init) 144f5b6e0(base-getter) "
            + "14463e690/144632e50/144639480(audio-lock) 144639ca0(guarded dispatch) "
            + "144c43320/144c432a0(guarded lookup) 144c43660(setter) 144f5f3d0(sibling dtor) "
            + "144640ae0(NO-fn stub) thunks:144f5d824/830/80c/818->144f5f660,1442edee0/144c44d0c/144c44d18->1412cdf60 "
            + "getters:1412cdf60 141fa56f0 140fc3040 141073c60(11B, decompiled above for closure) "
            + "stubs:140f814e0 140f815e0");
        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence6ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence6ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
