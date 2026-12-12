// HearingFTUE1.java - targeted extraction (cycle6, owner-approved):
// (A) UTATAISettings CDO constructor chain for the +0x134
//     DistanceMultiplierWhenPropagatingThroughClosedPortal default store.
//     Entry: lazy-singleton getter FUN_1432aaa40 (HearingLaw2 candidate);
//     walk its callees (bounded) looking for a store to [reg+0x134]
//     with a float constant, following only small bodies.
// (B) FTUE_P entry hunt: findFunctions by name containing "FTUE" and
//     defined strings; decompile up to 3 heads.
// Budget: 12 decompiles TOTAL. Read-only project, -noanalysis.
// Output: <tat.re.logs>/hearingftue1.txt (default /tmp/tat-re-logs).
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import java.io.*;

public class HearingFTUE1 extends GhidraScript {
    static int budget = 12;
    static PrintWriter out;
    static DecompInterface decomp;

    static String decompile(Address addr, String label) {
        if (budget <= 0) return label + ": BUDGET EXHAUSTED";
        Function f = getFunctionContaining(addr);
        if (f == null) f = getFunctionAt(addr);
        if (f == null) return label + ": no function at " + addr;
        budget--;
        DecompileResults res = decomp.decompileFunction(f, 120, monitor);
        if (res == null || !res.decompileCompleted())
            return label + ": FAIL " + f.getName() + " @" + addr;
        return "===== " + label + " " + f.getName() + " body=" + addr +
               " size=" + f.getBody().getNumAddresses() + " =====\n" +
               res.getDecompiledFunction().getC();
    }

    public void run() throws Exception {
        String dir = System.getProperty("tat.re.logs", "/tmp/tat-re-logs");
        new File(dir).mkdirs();
        out = new PrintWriter(new FileWriter(dir + "/hearingftue1.txt"));
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        AddressFactory af = currentProgram.getAddressFactory();

        // (A) registrar chain
        out.println(decompile(af.getAddress("0x1432aaa40"), "A1 registrar-getter"));
        // callees of A1 harvested manually below via listing walk (bounded):
        Function f1 = getFunctionContaining(af.getAddress("0x1432aaa40"));
        if (f1 != null) {
            java.util.Set<Address> seen = new java.util.HashSet<>();
            for (Function callee : f1.getCalledFunctions(monitor)) {
                Address e = callee.getEntryPoint();
                if (!seen.add(e)) continue;
                long sz = callee.getBody().getNumAddresses();
                out.println("A-callee " + callee.getName() + " @" + e + " size=" + sz);
                if (sz <= 4000 && budget > 4) out.println(decompile(e, "A-callee"));
                if (budget <= 4) break;
            }
        }
        // direct known UTATAISettings neighbours from N1_NATIVE/registration:
        out.println(decompile(af.getAddress("0x144f38f20"), "A2 noise-native(recheck)"));

        // (B) FTUE hunt: symbols containing FTUE
        int ftueCount = 0;
        SymbolIterator it = currentProgram.getSymbolTable().getAllSymbols(true);
        while (it.hasNext() && ftueCount < 40) {
            Symbol s = it.next();
            if (s.getName().toUpperCase().contains("FTUE")) {
                out.println("FTUE symbol: " + s.getName() + " @" + s.getAddress() +
                            " type=" + s.getSymbolType());
                ftueCount++;
            }
        }
        out.println("FTUE symbols listed: " + ftueCount);

        out.println("BUDGET REMAINING: " + budget);
        out.close();
        decomp.dispose();
        println("HearingFTUE1 done -> " + dir + "/hearingftue1.txt");
    }
}
