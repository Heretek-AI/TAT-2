// TatDump — export UE5.5 package exports + readable Kismet ScriptBytecode.
// Moved into tools/re from the RE-validation scratch workspace (see
// tools/re/README.md). Usage:
//   TatDump <paksDir> <usmap> <outDir> <assetPath1> [assetPath2 ...]
// Writes <outDir>/<sanitized>.json (full exports) and
// <outDir>/<sanitized>.bytecode.txt (expression trees).
using System.Text;
using CUE4Parse.FileProvider;
using CUE4Parse.MappingsProvider.Usmap;
using CUE4Parse.UE4.Assets.Exports;
using CUE4Parse.UE4.Kismet;
using CUE4Parse.UE4.Objects.UObject;
using CUE4Parse.UE4.Versions;
using Newtonsoft.Json;

if (args.Length < 4)
{
    Console.Error.WriteLine("usage: TatDump <paksDir> <usmap> <outDir> <assetPath> [more...]");
    return 2;
}
var paksDir = args[0];
var usmap = args[1];
var outDir = args[2];
Directory.CreateDirectory(outDir);

var provider = new DefaultFileProvider(paksDir, SearchOption.TopDirectoryOnly,
    new VersionContainer(EGame.GAME_UE5_5));
provider.MappingsContainer = new FileUsmapTypeMappingsProvider(usmap);
provider.ReadScriptData = true;
provider.Initialize();
provider.Mount();
Console.Error.WriteLine($"mounted {provider.Files.Count} files");

string Sanitize(string s) => s.Replace('/', '_').Replace('\\', '_');

void DumpExpr(StringBuilder sb, KismetExpression? e, int depth)
{
    if (e == null) { sb.AppendLine(new string(' ', depth) + "<null>"); return; }
    var ind = new string(' ', depth);
    sb.Append(ind).Append(e.GetType().Name).Append(" [").Append(e.Token).Append(']');
    switch (e)
    {
        case EX_FloatConst fc: sb.Append(" Value=").Append(fc.Value.ToString("R")); break;
        case EX_IntConst ic: sb.Append(" Value=").Append(ic.Value); break;
        case EX_Int64Const i64: sb.Append(" Value=").Append(i64.Value); break;
        case EX_ByteConst bc: sb.Append(" Value=").Append(bc.Value); break;
        case EX_DoubleConst dc: sb.Append(" Value=").Append(dc.Value.ToString("R")); break;
        case EX_True: sb.Append(" true"); break;
        case EX_False: sb.Append(" false"); break;
        case EX_StringConst sc: sb.Append(" Value=\"").Append(sc.Value).Append('"'); break;
        case EX_NameConst nc: sb.Append(" Value=").Append(nc.Value); break;

    }
    // Include property pointer / function name hints via ToString of known containers generically:
    sb.AppendLine();
    // Recurse into common child expression fields via reflection over public fields of type KismetExpression / arrays
    foreach (var f in e.GetType().GetFields())
    {
        if (f.FieldType == typeof(KismetExpression) && f.Name != "Value")
        {
            var child = f.GetValue(e) as KismetExpression;
            if (child != null) { sb.Append(ind).Append("  .").Append(f.Name).AppendLine(":"); DumpExpr(sb, child, depth + 4); }
        }
        else if (f.FieldType == typeof(KismetExpression[]))
        {
            var arr = f.GetValue(e) as KismetExpression[];
            if (arr != null) foreach (var c in arr) DumpExpr(sb, c, depth + 4);
        }
    }
}

var fails = 0;
foreach (var asset in args.Skip(3))
{
    var name = Sanitize(asset);
    try
    {
        var pkg = provider.LoadPackage(asset);
        var exports = pkg.GetExports();
        var json = JsonConvert.SerializeObject(exports, Formatting.Indented);
        File.WriteAllText(Path.Combine(outDir, name + ".json"), json);
        Console.Error.WriteLine($"OK {asset} exports={exports.Count()} jsonBytes={json.Length}");
        var sb = new StringBuilder();
        sb.AppendLine($"ASSET {asset} exports={exports.Count()}");
        foreach (var exp in exports)
        {
            sb.AppendLine($"EXPORT {exp.GetType().Name} {exp.Name} class={exp.Class?.Name}");
            if (exp is UStruct st)
            {
                var code = st.ScriptBytecode;
                sb.AppendLine($"  ScriptBytecode: {(code == null ? "<null>" : code.Length + " expressions")}");
                if (code != null) foreach (var e in code) DumpExpr(sb, e, 4);
            }
            if (exp is UClass uc)
            {
                // walk class children
                void Walk(UObject? curObj, int d)
                {
                    if (curObj == null) return;
                    var cur = curObj as UStruct;
                    var prefix = new string(' ', d);
                    sb.AppendLine($"{prefix}CHILD {curObj.GetType().Name} {curObj.Name}");
                    var bc2 = cur?.ScriptBytecode;
                    if (bc2 != null)
                    {
                        sb.AppendLine($"{prefix}  ScriptBytecode: {bc2.Length} expressions");
                        foreach (var e in bc2) DumpExpr(sb, e, d + 4);
                    }
                    if (cur is UClass c2 && c2.Children != null) foreach (var ch in c2.Children) Walk(ch.Load(), d + 2);
                }
                Walk(uc, 2);
            }
        }
        File.WriteAllText(Path.Combine(outDir, name + ".bytecode.txt"), sb.ToString());
    }
    catch (Exception ex)
    {
        fails++;
        Console.Error.WriteLine($"FAIL {asset}: {ex.GetType().Name}: {ex.Message}");
        File.WriteAllText(Path.Combine(outDir, name + ".ERROR.txt"), ex.ToString());
    }
}
// A1-L6-17: never exit 0 after a failed probe — `&&` chains must see failure.
return fails > 0 ? 1 : 0;
