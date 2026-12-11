// Moved into tools/re/ghidra_scripts from the RE-validation scratch
// workspace (see tools/re/README.md). Run via one shared
// -noanalysis -readOnly analyzeHeadless project; pass logs dir with
// -Dtat.re.logs=<dir>.
// FinalEvidence4ST.java - Depth-1 final-evidence lead #4, TASK 2 (StateTree secondary slots).
// Shared project ONLY: DoorProject. -noanalysis -readOnly. Listing dump only, NO decompilation.
// (1) Vtable roots 0x1480ec3c8/8e0/920/950/998 entries 0..16: qword -> function name/address
//     (exact entry, else containing, else NO-function + raw bytes).
// (2) Six NO-function thunk addresses from evidence3: disassemble listing (try existing
//     instruction, else disassemble()) + 32 raw bytes each. No decompilation anywhere.
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import java.io.*;

public class FinalEvidence4ST extends GhidraScript {
    String outPath = System.getProperty("tat.re.logs", "/tmp/tat-re-logs") + "/finalevidence4_inv1.txt";
    PrintWriter pw;

    Address addrOf(long v) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(v);
    }
    Address addrOf(String hex) throws Exception {
        return currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(hex);
    }
    String hexBytes(Address a, int n) {
        try {
            byte[] bs = new byte[n];
            currentProgram.getMemory().getBytes(a, bs);
            StringBuilder sb = new StringBuilder();
            for (byte b : bs) sb.append(String.format("%02x", b & 0xff));
            return sb.toString();
        } catch (Exception e) { return "EXC:"+e; }
    }
    String resolve(Address t) {
        try {
            Function f = getFunctionAt(t);
            if (f != null) return "fn@exact entry="+f.getEntryPoint()+" name="+f.getName()+" size="+f.getBody().getNumAddresses();
            f = getFunctionContaining(t);
            if (f != null) return "fn@containing entry="+f.getEntryPoint()+" name="+f.getName()+" size="+f.getBody().getNumAddresses()+" offset="+(t.getOffset()-f.getEntryPoint().getOffset());
            return "NO-function bytes32="+hexBytes(t, 16);
        } catch (Exception e) { return "EXC:"+e; }
    }
    void dumpThunk(String hex) {
        try {
            Address a = addrOf(hex);
            pw.println("THUNK @"+hex+":");
            Instruction ins = currentProgram.getListing().getInstructionAt(a);
            if (ins == null) {
                boolean ok = disassemble(a);
                pw.println("  disassemble() -> "+ok);
                ins = currentProgram.getListing().getInstructionAt(a);
            }
            if (ins == null) { pw.println("  NO instruction @"+hex+" bytes32="+hexBytes(a,32)); return; }
            int n = 0;
            Instruction cur = ins;
            while (cur != null && n < 6) {
                pw.println("  "+cur.getAddress()+"  "+cur.toString()+"  bytes="+hexBytes(cur.getAddress(), cur.getLength()));
                cur = cur.getNext();
                n++;
            }
            // also report any function now containing the address
            pw.println("  resolve: "+resolve(a));
        } catch (Exception e) { pw.println("THUNK EXC @"+hex+" "+e); }
    }

    @Override
    public void run() throws Exception {
        FileWriter fw = new FileWriter(outPath);
        pw = new PrintWriter(new BufferedWriter(fw));
        pw.println("FinalEvidence4ST start program="+currentProgram.getName()+" NO decompilation this pass");
        String[] roots = {"1480ec3c8","1480ec8e0","1480ec920","1480ec950","1480ec998"};
        for (String r : roots) {
            pw.println("VTABLE ROOT "+r+" entries 0..16:");
            Address base = addrOf(r);
            for (int i = 0; i <= 16; i++) {
                Address slot = base.add(i * 8);
                try {
                    long v = currentProgram.getMemory().getLong(slot);
                    String vs = String.format("0x%016x", v);
                    Address t = addrOf(v);
                    pw.println("  ["+i+"] root+"+(i*8)+" (0x"+Integer.toHexString(i*8)+") @"+slot+" -> "+vs+" : "+resolve(t));
                } catch (Exception e) {
                    pw.println("  ["+i+"] @"+slot+" EXC "+e);
                }
            }
        }
        String[] thunks = {"144f5d824","144f5d830","1442edee0","14463e5e0","144f5d80c","144c44d0c"};
        for (String t : thunks) dumpThunk(t);
        pw.println("FinalEvidence4ST done");
        pw.close();
        println("FinalEvidence4ST done -> "+outPath);
    }
}
