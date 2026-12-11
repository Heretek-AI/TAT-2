// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// Closure08Turret2.java - fresh-closure-08 inv2 (TURBINE HALT: LAST permitted batched run)
// Targets ONLY (named new candidates from inv1):
//   FUN_144f0f500 - struct-candidate passed to FUN_141357390 by FUN_144f100f0
//                    (TATSecurityTurretDifficultySettings struct registration).
//                    If reg-stub shape (calls FUN_1412243b0 / lazy-init), two-hop its ctor arg ONCE.
//                    If it references turret-class fields or a class stub, attempt ONE follow
//                    to the ATATSecurityTurret/VisionPerceptionDevice ctor via that path.
//   FUN_1447bae30 - FOV math body called by both exec wrappers FUN_1447c7ec0 / FUN_1447c8040.
// Budget: 12 decompilations max. Read-only, -noanalysis, shared DoorProject.
// Output: <tat.re.logs>/freshclosure08_inv2.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;
import java.util.regex.*;

public class Closure08Turret2 extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/freshclosure08_inv2.txt";
    PrintWriter pw;
    DecompInterface decomp;
    int decompOk = 0, decompFail = 0;
    int decompBudget = 12;
    java.util.HashSet<String> doneFuncs = new java.util.HashSet<String>();
    Pattern funPat = Pattern.compile("FUN_([0-9a-fA-F]+)");

    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }

    boolean budgetLeft() {
        return (decompOk + decompFail) < decompBudget;
    }

    void decompileAt(String label, String hexAddr) {
        if (!budgetLeft()) {
            pw.println("[ADDR " + label + " " + hexAddr + "] BUDGET-EXHAUSTED skip");
            return;
        }
        try {
            Address a = addrOf(hexAddr);
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            if (f == null) {
                pw.println("[ADDR " + label + " " + hexAddr + "] NO function containing/at (not assigned)");
                decompFail++;
                return;
            }
            pw.println("[ADDR " + label + " " + hexAddr + "] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
            decompileFunc(label, f);
        } catch (Exception e) {
            pw.println("[ADDR " + label + " " + hexAddr + "] EXC " + e);
            decompFail++;
        }
    }

    String decompileFunc(String label, Function f) {
        String key = f.getEntryPoint().toString();
        if (doneFuncs.contains(key)) {
            pw.println("  (already decompiled this run: " + key + ")");
            return null;
        }
        if (!budgetLeft()) {
            pw.println("  BUDGET-EXHAUSTED skip " + key);
            return null;
        }
        doneFuncs.add(key);
        try {
            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
            if (res != null && res.getDecompiledFunction() != null) {
                String c = res.getDecompiledFunction().getC();
                decompOk++;
                pw.println("  --- DECOMP OK " + key + " len=" + c.length() + " label=" + label + " (first 6000 chars) ---");
                pw.println(c.length() > 6000 ? c.substring(0, 6000) + "\n  ...[truncated len=" + c.length() + "]" : c);
                pw.println("  --- END DECOMP " + key + " ---");
                return c;
            } else {
                decompFail++;
                pw.println("  --- DECOMP FAILED/null " + key + " err=" + (res == null ? "null" : res.getErrorMessage()) + " ---");
                return null;
            }
        } catch (Exception e) {
            decompFail++;
            pw.println("  --- DECOMP EXC " + key + " " + e + " ---");
            return null;
        }
    }

    // Extract unique FUN_xxxxxxxx callees from a decompilation, in first-appearance order.
    java.util.List<String> funCallees(String c) {
        java.util.List<String> out = new java.util.ArrayList<String>();
        java.util.HashSet<String> seen = new java.util.HashSet<String>();
        Matcher m = funPat.matcher(c);
        while (m.find()) {
            String hex = m.group(1).toLowerCase();
            if (!seen.contains(hex)) {
                seen.add(hex);
                out.add(hex);
            }
        }
        return out;
    }

    boolean isRegStubShape(String c) {
        return c.contains("1412243b0") || c.contains("141350320") || c.contains("141350bd0") || c.contains("141357390");
    }

    @Override public void run() throws Exception {
        pw = new PrintWriter(new FileWriter(outPath));
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        pw.println("Closure08Turret2 inv2: budget=" + decompBudget + " (TURBINE HALT last-batched-run)");
        decomp = new DecompInterface();
        decomp.openProgram(currentProgram);

        // ---- A. FUN_144f0f500 struct candidate (ctor/initializer of TATSecurityTurretDifficultySettings) ----
        pw.println("\n##### A. FUN_144f0f500 struct candidate #####");
        String structC = null;
        try {
            Address a = addrOf("144f0f500");
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            if (f != null) {
                pw.println("[ADDR struct-candidate-144f0f500 144f0f500] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
                structC = decompileFunc("struct-candidate-144f0f500", f);
            } else {
                pw.println("[ADDR struct-candidate-144f0f500 144f0f500] NO function containing/at (not assigned)");
                decompFail++;
            }
        } catch (Exception e) {
            pw.println("  EXC " + e);
            decompFail++;
        }
        boolean structIsStub = structC != null && isRegStubShape(structC);
        pw.println("  [144f0f500 reg-stub-shaped=" + structIsStub + "]");
        if (structC != null) {
            pw.println("  [144f0f500 callees: " + funCallees(structC) + "]");
            // turret-class / vision-device probes: any FUN_ callee whose decompilation mentions a class stub
            boolean mentionsClass = structC.contains("141350320") || structC.contains("141350bd0")
                    || structC.contains("144ee9930") || structC.contains("ATATSecurityTurret")
                    || structC.contains("ATATVisionPerceptionDevice") || structC.contains("1412243b0");
            pw.println("  [144f0f500 mentions turret-class/stub helper=" + mentionsClass + "]");
            if (structIsStub) {
                // two-hop decompile the ctor arg ONCE: first non-self FUN_ callee not in the known helper set
                java.util.HashSet<String> helpers = new java.util.HashSet<String>();
                helpers.add("144f0f500"); helpers.add("1412243b0"); helpers.add("141350320");
                helpers.add("141350bd0"); helpers.add("141357390"); helpers.add("144f100f0");
                for (String hex : funCallees(structC)) {
                    if (!helpers.contains(hex)) {
                        pw.println("  [two-hop ctor-arg follow: FUN_" + hex + "]");
                        decompileAt("struct-candidate/twohop-FUN_" + hex, hex);
                        break;
                    }
                }
            }
        }

        // ---- B. FUN_1447bae30 FOV math body (callee of both exec wrappers) ----
        pw.println("\n##### B. FUN_1447bae30 FOV math body #####");
        String mathC = null;
        try {
            Address a = addrOf("1447bae30");
            Function f = getFunctionContaining(a);
            if (f == null) f = getFunctionAt(a);
            if (f != null) {
                pw.println("[ADDR fov-math-body-1447bae30 1447bae30] func=" + f.getEntryPoint() + " name=" + f.getName() + " size=" + f.getBody().getNumAddresses());
                mathC = decompileFunc("fov-math-body-1447bae30", f);
            } else {
                pw.println("[ADDR fov-math-body-1447bae30 1447bae30] NO function containing/at (not assigned)");
                decompFail++;
            }
        } catch (Exception e) {
            pw.println("  EXC " + e);
            decompFail++;
        }
        if (mathC != null) {
            pw.println("  [1447bae30 callees: " + funCallees(mathC) + "]");
        }

        pw.println("\n##### SUMMARY #####");
        pw.println("decompOk=" + decompOk + " decompFail=" + decompFail + " distinctFuncs=" + doneFuncs.size() + " budget=" + decompBudget);
        pw.println("doneFuncs=" + doneFuncs);
        decomp.dispose(); pw.close();
        println("Closure08Turret2 done -> " + outPath + " ok=" + decompOk + " fail=" + decompFail);
    }
}
