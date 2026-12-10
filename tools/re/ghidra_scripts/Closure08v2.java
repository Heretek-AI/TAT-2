// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08v2.java - v2 single-invocation anchor hunt per parent brief.
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Budget 12 decompilations.
// Targets (offline UTF-16LE byte-pattern derived this pass, exe VA):
//   ATATSecurityTurret name 0x1480a46b0 (1 hit) -> DATA ptr-record 0x1480a5460
//     preceding qwords 0x144f0f4b0 (0x1480a5450), 0x144f10270 (0x1480a5458),
//     lazy obj 0x14967df68 (0x1480a5468)
//   ATATVisionPerceptionDevice name 0x1481812c0 (1 hit) -> DATA ptr-record 0x1481830a0
//     preceding qwords 0x145021a40 (0x148183090), 0x144f3ac80 (0x148183098),
//     lazy obj 0x149684ee0 (0x1481830a8)
//   TATSecurityTurretDifficultySettings name 0x1480a2900 (1 hit) -> ptr-record 0x1480a5438
//     preceding qwords 0x144f100f0 (known, 55B stub), 0x144f0f5b0 (0x1480a5430),
//     lazy obj 0x14967dc98 (0x1480a5440)
//   name-adjacent candidates after turret name terminator (0x1480a46d8..):
//     0x1446cde00, 0x144ee9930(pkg), 0x144f0fe70, 0x144f199d0
// Method: for each DATA pointer-record address, list Ghidra references FROM that
// address (containing function if any). Decompile any candidate function that
// Ghidra assigns (func != none), at most 12. No thunk-following, no guessing.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;
import java.util.regex.*;

public class Closure08v2 extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/closure08v2_inv1.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int budget = 12;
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
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK "+key+" len="+c.length()+" label="+label+" name="+f.getName()+" size="+f.getBody().getNumAddresses()+" ---");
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

    void probeRecord(String label, String addrHex) {
        pw.println("\n##### RECORD "+label+" @ "+addrHex+" #####");
        try {
            Address a = addrOf(addrHex);
            Reference[] refs = getReferencesFrom(a);
            pw.println("  referencesFrom count="+(refs==null?0:refs.length));
            if (refs != null) for (Reference r : refs) {
                pw.println("    REF from="+r.getFromAddress()+" type="+r.getReferenceType()+" to="+r.getToAddress());
            }
            Function cf = getFunctionContaining(a);
            pw.println("  containingFunc="+(cf==null?"<none>":cf.getEntryPoint()+" "+cf.getName()+" size="+cf.getBody().getNumAddresses()));
            Function af = getFunctionAt(a);
            pw.println("  functionAt="+(af==null?"<none>":af.getEntryPoint()+" "+af.getName()));
            // memory bytes at record (8 qwords)
            try {
                Memory mem = currentProgram.getMemory();
                byte[] buf = new byte[64];
                mem.getBytes(a.subtract(16), buf, 0, 64);
                StringBuilder sb = new StringBuilder("  bytes[-16..+48]: ");
                for (int i=0;i<buf.length;i++) sb.append(String.format("%02x",buf[i]&0xff));
                pw.println(sb.toString());
            } catch (Exception e) { pw.println("  memread EXC "+e); }
        } catch (Exception e) { pw.println("  EXC "+e); }
    }

    void probeAddr(String label, String addrHex, boolean decompileIfFunc) {
        pw.println("\n##### ADDR "+label+" @ "+addrHex+" #####");
        try {
            Address a = addrOf(addrHex);
            Function cf = getFunctionContaining(a);
            if (cf==null) cf = getFunctionAt(a);
            pw.println("  func="+(cf==null?"<none>":cf.getEntryPoint()+" "+cf.getName()+" size="+cf.getBody().getNumAddresses()));
            if (cf!=null && decompileIfFunc) decompile(label, cf);
        } catch (Exception e) { pw.println("  EXC "+e); }
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: "+currentProgram.getName()+" imageBase="+currentProgram.getImageBase());
        pw.println("Closure08v2: budget="+budget+" -noanalysis -readOnly (parent-authorized single invocation)");
        decomp = new DecompInterface(); decomp.openProgram(currentProgram);

        // A. DATA pointer-record addresses (UTF-16 name ptr locations derived offline)
        probeRecord("turret-name-ptr-record", "1480a5460");
        probeRecord("base-name-ptr-record", "1481830a0");
        probeRecord("struct-name-ptr-record", "1480a5438");
        // surrounding records (the two preceding qwords are at -16/-8 from each)
        probeRecord("turret-precursor1", "1480a5450");
        probeRecord("turret-precursor2", "1480a5458");
        probeRecord("base-precursor1", "148183090");
        probeRecord("base-precursor2", "148183098");
        probeRecord("struct-precursor2", "1480a5430");

        // B. Precursor function-candidates (decompile only if Ghidra assigns a function)
        probeAddr("turret-precursor-a-144f0f4b0", "144f0f4b0", true);
        probeAddr("turret-precursor-b-144f10270", "144f10270", true);
        probeAddr("base-precursor-a-145021a40", "145021a40", true);
        probeAddr("base-precursor-b-144f3ac80", "144f3ac80", true);
        probeAddr("struct-precursor-144f0f5b0", "144f0f5b0", true);

        // C. Name-adjacent qword candidates (already partly known; confirm containing func here)
        probeAddr("turret-adj1-1446cde00", "1446cde00", true);
        probeAddr("turret-adj3-144f0fe70", "144f0fe70", true);
        probeAddr("turret-adj4-144f199d0", "144f199d0", true);

        // D. Known struct reg stub + lazy target (confirm, decompile if budget remains)
        probeAddr("struct-reg-144f100f0", "144f100f0", true);
        probeAddr("struct-lazy-144f0f500", "144f0f500", true);

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk="+decompOk+" decompFail="+decompFail+" distinct="+done.size()+" budget="+budget);
        pw.println("done="+done);
        decomp.dispose(); pw.close();
        println("Closure08v2 done -> "+outPath+" ok="+decompOk+" fail="+decompFail);
    }
}
