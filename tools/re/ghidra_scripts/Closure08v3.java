// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08v3.java - v3 ctor-body pass per parent brief.
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget 4 decompilations.
// Targets (ctor slots revealed by v2 registration stubs FUN_144f10270 /
// thunk_FUN_14503b9a0, docs/re_validation/_fresh_closure_08_v2.md):
//   144f3ad50 = ATATSecurityTurret ctor candidate (class size 0x5a0)
//   145042c50 = ATATVisionPerceptionDevice base ctor (class size 0x4a8,
//               base getter FUN_1448f2f60 = AOSESyncedToggle reg stub)
//   1448f85b0 = AOSESyncedToggle ctor CONTROL (decompiled prior pass, inv2,
//               34 bytes; re-decompiled here only as same-log shape control)
// Method: resolve function at/containing each target, print size/entry,
// decompile in full, dump instruction listing (immediate hunting), callees.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.regex.*;

public class Closure08v3 extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/closure08v3_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 4;
    java.util.HashSet<String> done = new java.util.HashSet<String>();
    Pattern funPat = Pattern.compile("FUN_([0-9a-fA-F]+)");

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
            DecompileResults res = decomp.decompileFunction(f, 120, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK "+key+" len="+c.length()+" label="+label
                    +" name="+f.getName()+" size="+f.getBody().getNumAddresses()+" ---");
                pw.println(c);
                pw.println("  --- END "+key+" ---");
                Matcher m = funPat.matcher(c);
                java.util.HashSet<String> callees = new java.util.HashSet<String>();
                while (m.find()) callees.add(m.group(1).toLowerCase());
                pw.println("  callees="+callees);
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED "+key+" err="+(res==null?"null":res.getErrorMessage())+" ---");
            }
        } catch (Exception e) { decompFail++; pw.println("  --- DECOMP EXC "+key+" "+e+" ---"); }
    }

    void dumpListing(String label, Function f) {
        pw.println("  --- LISTING "+f.getEntryPoint()+" label="+label+" ---");
        try {
            InstructionIterator it = currentProgram.getListing().getInstructions(f.getBody(), true);
            int n = 0;
            while (it.hasNext()) {
                Instruction ins = it.next();
                pw.println("    "+ins.getAddress()+"  "+ins.toString());
                n++;
            }
            pw.println("  --- LISTING END n="+n+" ---");
        } catch (Exception e) { pw.println("  listing EXC "+e); }
    }

    void probeCtor(String label, String addrHex) {
        pw.println("\n##### CTOR "+label+" @ "+addrHex+" #####");
        try {
            Address a = addrOf(addrHex);
            Function at = getFunctionAt(a);
            Function cf = getFunctionContaining(a);
            pw.println("  functionAt="+(at==null?"<none>":at.getEntryPoint()+" "+at.getName()
                +" size="+at.getBody().getNumAddresses()));
            pw.println("  containingFunc="+(cf==null?"<none>":cf.getEntryPoint()+" "+cf.getName()
                +" size="+cf.getBody().getNumAddresses()));
            Function f = (at != null) ? at : cf;
            if (f == null) { pw.println("  NO function at/containing target"); decompFail++; return; }
            pw.println("  entry==target: "+f.getEntryPoint().equals(a));
            pw.println("  signature="+f.getSignature());
            decompile(label, f);
            dumpListing(label, f);
        } catch (Exception e) { pw.println("  EXC "+e); }
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: "+currentProgram.getName()+" imageBase="+currentProgram.getImageBase());
        pw.println("Closure08v3: budget="+budget+" -noanalysis -readOnly (parent-authorized single invocation)");
        decomp = new DecompInterface(); decomp.openProgram(currentProgram);

        probeCtor("turret-ctor-144f3ad50", "144f3ad50");
        probeCtor("base-ctor-145042c50", "145042c50");
        probeCtor("toggle-ctor-control-1448f85b0", "1448f85b0");

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk="+decompOk+" decompFail="+decompFail+" distinct="+done.size()+" budget="+budget);
        pw.println("done="+done);
        decomp.dispose(); pw.close();
        println("Closure08v3 done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
