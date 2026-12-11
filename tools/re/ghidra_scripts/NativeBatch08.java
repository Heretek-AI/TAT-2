// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// NativeBatch08.java - batched read-only probe for ticket 08 (native_cpp_ghidra)
// For each target string: find hits, list xref functions + decompile first func containing xref.
// Output: <tat.re.logs>/native_batch08.txt
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.mem.Memory;
import java.io.*;

public class NativeBatch08 extends GhidraScript {
    String[] targets = {
        // door natives (runtime readers, not just descriptors)
        "_closedAngle","_openFrontAngle","_openBackAngle","_secondaryAngleOffset",
        "_swingDuration","_brokenSwingSpeedMultiplier","_swingAxis","_frontDirection",
        "_secondaryPivot","_portalBoxTrigger","_visualBounds","_lockDirection",
        "_lockdownAllowedDirections","_lockedDown","AllowedOpenDirection","_state",
        // turret natives
        "ETATVisionPerceptionDeviceState","_deviceState","bIsOn","is_on",
        "_targetLeadingAmount","_trackingRestrictions","_trackingAngleRestrictionYaw",
        "_difficultyToSwivelSettingsMap","_swivelSeconds","_significanceThresholds",
        // FOV natives
        "UpdateFieldOfViewBoost","UpdateFieldOfViewBoostForCamera","FOVBoostSettings",
        "CurrentFOVBoost","GetFOVBoostSettings","SetFOVBoostSettings",
        // scramble / slide / replication natives
        "_scrambleSettings","_scrambleEnabled","SlidingEnabled","_respawnPointActor",
        "_thiefVisionIndicators","_authorityViewingActors","_cachedPlayerStateTeam",
        "TATSecurityTurretDifficultySettings","_usableInEscapeSpawner","LimitSlotsUsedForSpawning"
    };
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/native_batch08.txt";
    @Override public void run() throws Exception {
        PrintWriter pw = new PrintWriter(new FileWriter(outPath));
        Memory mem = currentProgram.getMemory();
        Listing listing = currentProgram.getListing();
        ReferenceManager rm = currentProgram.getReferenceManager();
        pw.println("Program: " + currentProgram.getName() + " imageBase=" + currentProgram.getImageBase());
        pw.println("targets=" + targets.length);
        DecompInterface decomp = new DecompInterface();
        decomp.openProgram(currentProgram);
        for (String t : targets) {
            pw.println("\n=== STRING: " + t + " ===");
            byte[] pat = t.getBytes("UTF-8");
            Address start = currentProgram.getImageBase();
            Address end = mem.getMaxAddress();
            Address found = mem.findBytes(start, end, pat, null, true, monitor);
            int hits = 0;
            while (found != null && hits < 4) {
                hits++;
                pw.println("hit addr=" + found + " (off base " + found.subtract(currentProgram.getImageBase()) + ")");
                ReferenceIterator refs = rm.getReferencesTo(found);
                int rc = 0; int decompDone = 0;
                while (refs.hasNext()) {
                    Reference r = refs.next(); rc++;
                    Address from = r.getFromAddress();
                    Function f = getFunctionContaining(from);
                    pw.println("  xref from=" + from + " type=" + r.getReferenceType() + " func=" + (f==null?"<none>":f.getEntryPoint()+" "+f.getName()));
                    if (f != null && decompDone < 1) {
                        decompDone++;
                        try {
                            DecompileResults res = decomp.decompileFunction(f, 60, monitor);
                            if (res != null && res.getDecompiledFunction() != null) {
                                String c = res.getDecompiledFunction().getC();
                                pw.println("    --- decomp " + f.getEntryPoint() + " (first 3000 chars) ---");
                                pw.println(c.length() > 3000 ? c.substring(0,3000)+"\n    ...[truncated len="+c.length()+"]" : c);
                                pw.println("    --- end decomp ---");
                            } else pw.println("    --- decomp FAILED/null ---");
                        } catch (Exception e) { pw.println("    --- decomp EXC " + e + " ---"); }
                    }
                }
                if (rc == 0) pw.println("  (no xrefs)");
                found = mem.findBytes(found.add(1), end, pat, null, true, monitor);
            }
            if (hits == 0) pw.println("  (string not found in memory)");
        }
        // Functions whose names contain key terms (stripped binary: expect few)
        pw.println("\n=== FUNCTIONS containing key terms ===");
        String[] terms = {"FOVBoost","Swing","Turret","StateTree","Scramble","Sliding","Lifetime","Replicat"};
        FunctionIterator it = listing.getFunctions(true);
        int n = 0;
        while (it.hasNext()) { Function f = it.next(); String nm = f.getName(); boolean m=false; for(String tm:terms) if(nm.contains(tm)) m=true; if(m){ pw.println(f.getEntryPoint()+"  "+nm+"  size="+f.getBody().getNumAddresses()); n++; if(n>120) break; } }
        pw.println("(funcs shown "+n+")");
        decomp.dispose(); pw.close();
        println("NativeBatch08 done -> " + outPath);
    }
}
