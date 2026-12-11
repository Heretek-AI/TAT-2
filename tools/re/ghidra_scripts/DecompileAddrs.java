// DecompileAddrs.java - decompile explicit addresses passed as script args.
// Shared project ONLY (DoorProject). -noanalysis -readOnly.
// Usage: -postScript DecompileAddrs.java 0x144f46920 0x144f46ad0 [/tmp/out.txt]
// Output: <tat.re.logs>/decompileaddrs_inv1.txt or argv[2] if given.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import java.io.*;

public class DecompileAddrs extends GhidraScript {
    public void run() throws Exception {
        String[] args = getScriptArgs();
        String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/decompileaddrs_inv1.txt";
        if (args.length >= 2 && args[args.length - 1].endsWith(".txt")) {
            outPath = args[args.length - 1];
            String[] trimmed = new String[args.length - 1];
            System.arraycopy(args, 0, trimmed, 0, trimmed.length);
            args = trimmed;
        }
        new File(outPath).getParentFile().mkdirs();
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        DecompInterface decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        pw.println("DecompileAddrs args=" + String.join(",", args));
        for (String hex : args) {
            Address a = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex.replace("0x", ""));
            Function f = getFunctionAt(a);
            if (f == null) f = getFunctionContaining(a);
            pw.println("=== " + hex + " func=" + (f == null ? "<none>" : f.getName() + " @" + f.getEntryPoint() + " size=" + f.getBody().getNumAddresses()));
            if (f == null) continue;
            try {
                DecompileResults res = decomp.decompileFunction(f, 60, monitor);
                if (res != null && res.getDecompiledFunction() != null) {
                    for (String ln : res.getDecompiledFunction().getC().split("\n")) pw.println("  | " + ln);
                } else pw.println("  DECOMPILE-FAILED");
            } catch (Exception e) {
                pw.println("  DECOMPILE-EX " + e);
            }
        }
        pw.close();
        decomp.dispose();
        println("DecompileAddrs wrote " + outPath);
    }
}
