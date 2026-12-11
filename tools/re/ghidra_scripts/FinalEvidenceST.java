// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidenceST.java - Depth-1 final-evidence pass, TASK 2 (StateTree anchors, 08-25 residue).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget 12 decompilations.
// Offline anchor derivation (this pass, python PE scan of TAT-Win64-Shipping.exe):
//   UTATStateTreeAIComponent name string VA 0x1480dd498, sole DATA xref from descriptor
//   0x1480dd900 ([+0x20]=0x1480dd498 namePtr, [+0x28]=0x14967fdf8, TEXT neighbours
//   0x1448c9710/0x144ee9930/0x144f4e600/0x144f51e40 before it, 0x144f4a150 at +0x20).
//   _OnPawnChanged UTF16 string '&UTATStateTreeAIComponent::_OnPawnChanged' VA 0x1480edf10,
//   RIP-relative LEA xref at code VA 0x144f60e57 (offline scan).
//   Engine UStateTreeComponent name VA 0x147fb6278 (descriptor 0x147fb6520),
//   UStateTreeComponentSchema name VA 0x147fb6538 (descriptor 0x147fb6730): no LEA xrefs offline.
// Method: (1) resolve containing function for LEA site 144f60e57 and decompile;
//   (2) resolve+decompile descriptor-neighbour TEXT candidates;
//   (3) xref reports for name/descriptor addresses (record-only, no decomp cost).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.regex.*;

public class FinalEvidenceST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 12;
    java.util.HashSet<String> done = new java.util.HashSet<String>();

    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }
    boolean left() { return (decompOk + decompFail) < budget; }

    void decompile(String label, Function f) {
        if (f == null) { pw.println("  ["+label+"] NO function"); decompFail++; return; }
        String key = f.getEntryPoint().toString();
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

    void reportContaining(String label, String hex) {
        try {
            Address a = addrOf(hex);
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            pw.println("CONTAINING "+label+" @"+hex+" -> "
                + (f==null ? "NO function" : f.getEntryPoint()+" name="+f.getName()
                   +" size="+f.getBody().getNumAddresses()));
            decompile(label, f);
        } catch (Exception e) { pw.println("CONTAINING "+label+" @"+hex+" EXC "+e); }
    }

    void reportXrefs(String label, String hex) {
        try {
            Address a = addrOf(hex);
            pw.println("XREFS "+label+" @"+hex+":");
            int n = 0;
            for (Reference r : getReferencesTo(a)) {
                pw.println("  from "+r.getFromAddress()+" type="+r.getReferenceType()+" source="+r.getSource());
                n++;
                if (n >= 20) { pw.println("  ... (truncated at 20)"); break; }
            }
            if (n == 0) pw.println("  (none)");
        } catch (Exception e) { pw.println("XREFS "+label+" @"+hex+" EXC "+e); }
    }

    @Override
    public void run() throws Exception {
        FileWriter fw = new FileWriter(outPath);
        pw = new PrintWriter(new BufferedWriter(fw));
        decomp = new DecompInterface();
        decomp.toggleCCode(true);
        decomp.setSimplificationStyle("decompile");
        decomp.openProgram(currentProgram);
        pw.println("FinalEvidenceST start program="+currentProgram.getName());

        // (1) _OnPawnChanged LEA site containing function (primary anchor candidate)
        reportContaining("onpawnchanged-lea-site", "144f60e57");
        // also the script's own target resolution at exact site
        reportContaining("onpawnchanged-lea-site-exact", "144f60e57");

        // (2) descriptor-neighbour TEXT candidates (vtable/registration neighbours)
        String[] cands = {"1448c9710", "144f4e600", "144f51e40", "144f4a150", "144ee9930"};
        String[] labels = {"desc-neighbour-a", "desc-neighbour-b", "desc-neighbour-c", "desc-plus20", "pkg-getter-known"};
        for (int i = 0; i < cands.length; i++) {
            reportContaining(labels[i], cands[i]);
        }

        // (3) xref reports (record-only)
        reportXrefs("TATStateTreeAIComponent-name", "1480dd498");
        reportXrefs("TATStateTreeAIComponent-descriptor", "1480dd900");
        reportXrefs("OnPawnChanged-string", "1480edf10");
        reportXrefs("UStateTreeComponent-name", "147fb6278");
        reportXrefs("StateTreeComponentSchema-name", "147fb6538");
        reportXrefs("StateTreeComponentSchema-descriptor", "147fb6730");

        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidenceST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidenceST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
