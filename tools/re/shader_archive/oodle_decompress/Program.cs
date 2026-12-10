// OodleDecompress — decompress sliced UE shader-archive entries (Oodle Kraken).
// Moved into tools/re from the RE-validation scratch workspace (see
// tools/re/README.md). Usage (one or more triples):
//   OodleDecompress <in.comp> <expectedUncompressedLen> <out.dxil> [...]
// Fails (exit 1) unless written == expected for every triple, so a wrong
// entry-table decode is loud instead of silently truncated.
using System.Text;
using OodleSharp;

if (args.Length == 0 || args.Length % 3 != 0)
{
    Console.Error.WriteLine("usage: OodleDecompress <in.comp> <expectedLen> <out> [<in.comp> <expectedLen> <out> ...]");
    return 2;
}
int failures = 0;
for (int i = 0; i < args.Length; i += 3)
{
    string file = args[i], outp = args[i + 2];
    int uncomp = int.Parse(args[i + 1]);
    byte[] comp = File.ReadAllBytes(file);
    try
    {
        var dst = new byte[uncomp];
        bool ok = OodleDecompressor.TryDecompress(comp, dst, out int written);
        string magic = written >= 4 ? Encoding.ASCII.GetString(dst, 0, 4) : "";
        Console.WriteLine($"{file}: TryDecompress ok={ok} written={written} expected={uncomp} magic='{magic}' first16={Convert.ToHexString(dst.AsSpan(0, Math.Min(16, written)))}");
        if (ok && written == uncomp)
        {
            File.WriteAllBytes(outp, dst);
            Console.WriteLine($"  -> wrote {outp}");
        }
        else failures++;
    }
    catch (Exception e)
    {
        Console.WriteLine($"{file}: TryDecompress EX {e.GetType().FullName}: {e.Message}");
        failures++;
    }
}
Console.WriteLine(failures == 0 ? "DONE ok" : $"DONE failures={failures}");
return failures == 0 ? 0 : 1;
