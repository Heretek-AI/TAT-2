// Cue4ParseProbe — probe the CUE4Parse-native FShaderCodeArchive parse +
// Oodle decompress path for a v2 .ushaderbytecode archive.
// Moved into tools/re from the RE-validation scratch workspace (see
// tools/re/README.md). Kept as the documented negative control: on the TAT
// archive the sequential ShaderCode[] read is Offset-permuted, so native
// decompress fails for every entry ("Expected: <UncompressedSize>, Result: 0");
// the Offset-correct path is entry_slice.py + oodle_decompress.
//
// Usage:
//   Cue4ParseProbe <archive.ushaderbytecode> <outDir> <entry> [...]
//                  [--entries-base 288448] [--code-start 795682]
using System.Text;
using CUE4Parse.Compression;
using CUE4Parse.UE4.Readers;
using CUE4Parse.UE4.Shaders;
using CUE4Parse.UE4.Versions;

long ArgLong(string[] a, string name, long dflt)
{
    int i = Array.IndexOf(a, name);
    return i >= 0 && i + 1 < a.Length ? long.Parse(a[i + 1]) : dflt;
}

var positional = new List<string>();
for (int i = 0; i < args.Length; i++)
{
    if (args[i].StartsWith("--")) { i++; continue; }
    positional.Add(args[i]);
}
if (positional.Count < 3)
{
    Console.Error.WriteLine("usage: Cue4ParseProbe <archive> <outDir> <entry> [...] [--entries-base N] [--code-start N]");
    return 2;
}
string archivePath = positional[0];
string outDir = positional[1];
int[] targets = positional.Skip(2).Select(int.Parse).ToArray();
long baseOff = ArgLong(args, "--entries-base", 288448);
long codeStart = ArgLong(args, "--code-start", 795682);

Directory.CreateDirectory(outDir);

byte[] fileBytes;
using (var fs = new FileStream(archivePath, FileMode.Open, FileAccess.Read, FileShare.Read))
{
    fileBytes = new byte[fs.Length];
    fs.ReadExactly(fileBytes);
}
Console.WriteLine($"archive bytes={fileBytes.Length}");

// Try CUE4Parse-native feature probe (informational)
try {
    bool avail = CUE4Parse.Utils.CUE4ParseNatives.IsFeatureAvailable("Oodle");
    Console.WriteLine($"CUE4ParseNatives Oodle available={avail}");
} catch (Exception e) { Console.WriteLine($"CUE4ParseNatives probe error: {e.GetType().Name}: {e.Message}"); }

// Parse via FShaderCodeArchive (version 2 serialized path). It reads ShaderCode[i] = raw Size bytes (compressed).
// Need GAME_UE5_5-ish versions so FSHAHash is 20B (not UE5.8 8B).
FShaderCodeArchive? archive = null;
try {
    var versions = new VersionContainer(EGame.GAME_UE5_5);
    using var ar = new FByteArchive("ShaderArchive", fileBytes, versions);
    archive = new FShaderCodeArchive(ar);
    Console.WriteLine($"FShaderCodeArchive parsed OK, entries={archive!.SerializedShaders}");
} catch (Exception e) {
    Console.WriteLine($"FShaderCodeArchive parse FAILED: {e.GetType().FullName}: {e.Message}");
    if (e.InnerException != null) Console.WriteLine($" inner: {e.InnerException.GetType().Name}: {e.InnerException.Message}");
}

if (archive != null && archive.SerializedShaders is FSerializedShaderArchive ser)
{
    Console.WriteLine($"ShaderEntries={ser.ShaderEntries.Length} ShaderMapHashes={ser.ShaderMapHashes.Length} ShaderHashes={ser.ShaderHashes.Length} Maps={ser.ShaderMapEntries.Length}");
    Console.WriteLine($"ShaderCode.Length={archive.ShaderCode?.Length}");
    for (int i=0;i<Math.Min(2, ser.ShaderEntries.Length); i++)
    {
        var en = ser.ShaderEntries[i];
        Console.WriteLine($" entry[{i}] Offset={en.Offset} Size={en.Size} Uncomp={en.UncompressedSize} Freq={en.Frequency}");
    }
    foreach (int idx in targets)
    {
        var en = ser.ShaderEntries[idx];
        byte[] comp = archive.ShaderCode[idx];
        Console.WriteLine($"\n=== idx {idx}: Offset={en.Offset} Size={en.Size} Uncomp={en.UncompressedSize} Freq={en.Frequency} compLen={comp.Length} first16={Convert.ToHexString(comp.AsSpan(0, Math.Min(16, comp.Length)))}");
        File.WriteAllBytes(Path.Combine(outDir, $"entry{idx}.comp_{en.Size}b"), comp);
        try {
            var decomp = Compression.Decompress(comp, 0, comp.Length, (int)en.UncompressedSize, CompressionMethod.Oodle);
            string p = Path.Combine(outDir, $"entry{idx}.dxil");
            File.WriteAllBytes(p, decomp);
            string magic = decomp.Length>=4 ? Encoding.ASCII.GetString(decomp,0,4) : "";
            Console.WriteLine($" DECOMP OK len={decomp.Length} expected={en.UncompressedSize} magic='{magic}' first32={Convert.ToHexString(decomp.AsSpan(0, Math.Min(32,decomp.Length)))} -> {p}");
        } catch (Exception ex) {
            Console.WriteLine($" DECOMP FAILED idx {idx}: {ex.GetType().FullName}: {ex.Message}");
            if (ex.InnerException!=null) Console.WriteLine($"  inner: {ex.InnerException.Message}");
        }
    }
}
else {
    Console.WriteLine("No archive; falling back to manual offsets via Compression on raw slices.");
    foreach (int idx in targets)
    {
        long recPos = baseOff + idx*17L;
        ulong off = BitConverter.ToUInt64(fileBytes, (int)recPos);
        uint size = BitConverter.ToUInt32(fileBytes, (int)recPos+8);
        uint uncomp = BitConverter.ToUInt32(fileBytes, (int)recPos+12);
        byte freq = fileBytes[recPos+16];
        long abs = codeStart + (long)off;
        Console.WriteLine($"\n=== idx {idx}: Offset={off} Size={size} Uncomp={uncomp} Freq={freq} abs={abs}");
        byte[] comp = new byte[size];
        Array.Copy(fileBytes, abs, comp, 0, size);
        File.WriteAllBytes(Path.Combine(outDir, $"entry{idx}.comp_{size}b.bin"), comp);
        try {
            var decomp = Compression.Decompress(comp, 0, comp.Length, (int)uncomp, CompressionMethod.Oodle);
            string magic = decomp.Length>=4 ? Encoding.ASCII.GetString(decomp,0,4) : "";
            Console.WriteLine($" DECOMP OK len={decomp.Length} expected={uncomp} magic='{magic}' first32={Convert.ToHexString(decomp.AsSpan(0, Math.Min(32,decomp.Length)))}");
            File.WriteAllBytes(Path.Combine(outDir, $"entry{idx}.dxil"), decomp);
        } catch (Exception ex) {
            Console.WriteLine($" DECOMP FAILED idx {idx}: {ex.GetType().FullName}: {ex.Message}");
        }
    }
}
Console.WriteLine("\nDONE");
return 0;
