// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence12ST.java - Depth-1 final-evidence lead #11 (engine-module tick anchoring).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. ONE invocation total. Budget <=8.
// Offline-derived anchors (this pass, /tmp/st12):
//  - UStateTreeComponent class-registrar FUN at 0x144c3f9f0 (174 B, pdata-confirmed;
//    guard-cell 0x149673058; nameptr slot 0x147fb6520 -> wide 'UStateTreeComponent' 0x147fb6278;
//    sibling registrar FUN 0x144c3faa0 for UStateTreeAIComponent, same 174 B shape).
//  - Exec thunks: GetStateTreeRunStatus -> FUN 0x144c44d30 (69 B, pdata entry==target);
//    SendStateTreeEvent -> FUN 0x144c44d80 (265 B, pdata entry==target). Both sit in the
//    UStateTreeComponentSchema vtable region (nameptr slots 0x147fb86e0/0x147fb86f0).
//  - Lazy FField getters FUN 0x144c402b0 / 0x144c402e0 (47 B each, pdata entry==target)
//    guard cells 0x1496730f8 / 0x149673100, descriptors 0x14928f8a0 / 0x14928f8e0.
//  - UStateTreeTaskBlueprintBase registrar FUN 0x144c1ad40 (174 B; ReceiveTick/ReceiveLatentTick
//    native side dispatches to BP bytecode - the BP tick leg).
//  - StateTreeModule schema-provider accessor FUN 0x144c43620 (56 B; sole .text xref to the
//    '...StateTreeModule/Public/IStateTreeSchemaProvider.h' source-path string 0x147fb70d0).
//  - Controls (record-only, NOT decompiled): dispatchers FUN 0x144639ca0 / 0x144c43320 /
//    0x144c432a0 (evidence3/5/7: vtable-slot +0x10/+0x18/+0x20 indirect calls, zero static
//    targets); FUN 0x141352640 (evidence6-classified object-init+lock-spin).
// Direct-address only; NO listing API (avoids the evidence4 bare-`listing` failure).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;
import java.util.*;

public class FinalEvidence12ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence12_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 8;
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
        pw.println("FinalEvidence12ST start program="+currentProgram.getName());
        pw.println("FinalEvidence12ST: budget=8 -noanalysis -readOnly (parent-authorized single invocation)");

        // Primary anchor: UStateTreeComponent class registrar (engine module)
        decompile("engtick-registrar-UStateTreeComponent", "144c3f9f0");
        // Exec thunks (engine UFunction bodies, schema-vtable region)
        decompile("engtick-exec-GetStateTreeRunStatus", "144c44d30");
        decompile("engtick-exec-SendStateTreeEvent", "144c44d80");
        // BP-base registrar (native side of ReceiveTick dispatch)
        decompile("engtick-registrar-UStateTreeTaskBlueprintBase", "144c1ad40");
        // Lazy FField getters feeding the exec descriptors
        decompile("engtick-lazygetter-GetStateTreeRunStatus-field", "144c402b0");
        decompile("engtick-lazygetter-SendStateTreeEvent-field", "144c402e0");
        // StateTreeModule schema-provider accessor (sole source-path xref)
        decompile("engtick-schema-provider-accessor", "144c43620");
        // Control: UStateTreeAIComponent registrar (same 174 B shape)
        decompile("engtick-registrar-UStateTreeAIComponent-ctl", "144c3faa0");

        pw.println("RECORD-ONLY (already classified prior passes, NOT decompiled): "
            + "144639ca0(dispatcher +0x10) 144c43320(lookup +0x18) 144c432a0(lookup +0x20) "
            + "141352640(object-init) 14467d9b0(AITask descriptor) 141376980(handle resolver)");
        pw.println("SUMMARY decompOk="+decompOk+" decompFail="+decompFail
            +" distinct="+done.size()+" budget="+budget+" done="+done);
        pw.println("FinalEvidence12ST done");
        pw.close();
        decomp.dispose();
        println("FinalEvidence12ST done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
