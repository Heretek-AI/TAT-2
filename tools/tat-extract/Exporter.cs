using System.Collections.Concurrent;
using System.Diagnostics;
using System.Security.Cryptography;
using System.Text;
using CUE4Parse.FileProvider;
using CUE4Parse.FileProvider.Objects;
using CUE4Parse.UE4.Assets;
using CUE4Parse.UE4.Assets.Exports;
using CUE4Parse.UE4.Assets.Exports.Animation;
using CUE4Parse.UE4.Assets.Exports.Engine;
using CUE4Parse.UE4.Assets.Exports.NavigationSystem;
using CUE4Parse.UE4.Assets.Exports.SkeletalMesh;
using CUE4Parse.UE4.Assets.Exports.StaticMesh;
using CUE4Parse.UE4.Assets.Exports.Texture;
using CUE4Parse.UE4.Assets.Objects;
using CUE4Parse.UE4.Assets.Objects.Properties;
using CUE4Parse_Conversion;
using CUE4Parse_Conversion.Exporters;
using CUE4Parse_Conversion.Options;
using CUE4Parse_Conversion.Textures;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace TatExtract;

public sealed class Exporter
{
    readonly DefaultFileProvider _p;
    readonly Opts _o;
    readonly ConcurrentDictionary<string, int> _ok = new();
    readonly ConcurrentDictionary<string, int> _fail = new();
    readonly ConcurrentDictionary<string, int> _skip = new();
    readonly ConcurrentQueue<string> _errors = new();
    // A1-L6-08: audio-pkg destinations already written this run.
    readonly ConcurrentDictionary<string, bool> _audioPkgSeen = new();
    // A1-L6-08: texture destinations already written this run (non-umap).
    readonly ConcurrentDictionary<string, bool> _texturePkgSeen = new();
    // A1-L6-08: mesh-material sidecar destinations already written this run.
    readonly ConcurrentDictionary<string, bool> _meshPkgSeen = new();

    public Exporter(DefaultFileProvider p, Opts o) { _p = p; _o = o; }

    /// <summary>Counted per-operation failures (`fail=` in Report).</summary>
    public int FailCount => _fail.Values.Sum();

    // Sprint Wave-3 W1 (audit 01): the mount filter must cover every mount
    // Census() enumerates (/Game, /OSECore, /UltraDynamicSky, /Wwise). The
    // on-disk layout maps those mounts under TAT/Content and TAT/Plugins/
    // respectively, so the TAT/ prefix below already admits them; the
    // explicit plugin prefixes document that alignment and keep it true if
    // the TAT/ blanket ever narrows. Census() maps /OSECore/ ->
    // TAT/Plugins/OSECore/Content/, /UltraDynamicSky/ ->
    // TAT/Plugins/UltraDynamicSky/Content/, /Wwise/ ->
    // TAT/Plugins/Wwise/Wwise/Content/ (verified against filelist.txt).
    IEnumerable<GameFile> Packages(Func<string, bool>? pathPred = null) =>
        _p.Files.Values.Where(f => (f.Extension == "uasset" || f.Extension == "umap")
                                   && (f.Path.StartsWith("TAT/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("TAT/Plugins/OSECore/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("TAT/Plugins/UltraDynamicSky/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("TAT/Plugins/Wwise/", StringComparison.OrdinalIgnoreCase)
                                       // task-p1 (P1-1 mesh/material repair): Engine primitives AND
                                       // Engine material/mesh carriers live outside TAT/ but are
                                       // referenced by shipped levels (VFX_SkySearchLight_Mesh binds
                                       // /Engine/EngineMaterials/WorldGridMaterial). Anything else
                                       // under Engine/ is still excluded and counted per-command.
                                       || f.Path.StartsWith("Engine/Content/BasicShapes/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("Engine/Content/EngineMaterials/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("Engine/Content/EngineMeshes/", StringComparison.OrdinalIgnoreCase)
                                       // Two engine templates are referenced by the shipped developer
                                       // maps that only became visible once every .umap was emitted.
                                       || f.Path.StartsWith("Engine/Content/MapTemplates/", StringComparison.OrdinalIgnoreCase)
                                       || f.Path.StartsWith("Engine/Content/EngineSky/", StringComparison.OrdinalIgnoreCase))
                                   && (_o.Filter == null || _o.Filter.IsMatch(f.Path))
                                   && (pathPred == null || pathPred(f.Path)))
                       .OrderBy(f => f.Path);

    // B8-01: pak-controlled paths must never escape the output root.
    // Canonicalize with GetFullPath and require the resolved path to stay
    // under the canonical sub-root; an escaping entry is a counted,
    // fail-closed error (thrown, caught by ForEach / the meshes loop).
    internal static string ContainedPath(string root, params string[] parts)
    {
        var fullRoot = Path.GetFullPath(root);
        var full = Path.GetFullPath(Path.Combine(fullRoot, Path.Combine(parts)));
        var prefix = fullRoot.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar)
            + Path.DirectorySeparatorChar;
        if (!full.StartsWith(prefix, StringComparison.Ordinal))
            throw new InvalidOperationException($"path '{string.Join("/", parts)}' escapes output root '{fullRoot}'");
        return full;
    }

    string ContainedOut(string sub, params string[] relParts) =>
        ContainedPath(Path.Combine(_o.Out, sub), relParts);

    string OutPath(string sub, string gamePath, string ext)
    {
        var rel = gamePath.StartsWith("TAT/Content/") ? gamePath["TAT/Content/".Length..] : gamePath;
        rel = Path.ChangeExtension(rel, ext);
        var full = ContainedOut(sub, rel);
        Directory.CreateDirectory(Path.GetDirectoryName(full)!);
        return full;
    }

    // Real mesh output path: the export session writes under <out>/assets
    // preserving the FULL game path (assets/TAT/Content/<rel>.glb), while
    // OutPath() strips the TAT/Content/ prefix. The old skip check tested the
    // stripped path that is never written, so it never hit: every run
    // re-exported everything and counted it ok.
    string RealMeshPath(GameFile f) => ContainedOut("assets", Path.ChangeExtension(f.Path, ".glb")!);

    void Count(string kind, bool ok, string? err = null)
    {
        (ok ? _ok : _fail).AddOrUpdate(kind, 1, (_, v) => v + 1);
        if (!ok && err != null) _errors.Enqueue($"{kind}: {err}");
    }

    // Overwrite-skips and allowlist drops are honest non-work: counted here,
    // never in ok/fail, so ok= means "exported now" and fail= means "errored".
    void CountSkip(string kind, int n = 1)
    {
        if (n <= 0) return;
        _skip.AddOrUpdate(kind, n, (_, v) => v + n);
    }

    void ForEach(IEnumerable<GameFile> files, string kind, Action<GameFile> act)
    {
        var list = files.ToList();
        var sw = Stopwatch.StartNew(); int done = 0;
        Parallel.ForEach(list, new ParallelOptions { MaxDegreeOfParallelism = _o.Threads }, f =>
        {
            try { act(f); }
            catch (Exception e) { Count(kind, false, $"{f.Path}: {e.GetType().Name}: {e.Message}"); }
            var d = Interlocked.Increment(ref done);
            if (d % 500 == 0) Console.Error.WriteLine($"  {kind} {d}/{list.Count} ({sw.Elapsed.TotalSeconds:F0}s)");
        });
        Console.Error.WriteLine($"  {kind} finished {list.Count} in {sw.Elapsed.TotalSeconds:F0}s");
    }

    // ------------------------------------------------------------------ commands
    public void Probe()
    {
        foreach (var t in new[] {
            "TAT/Content/Gameplay/Quests/DT_Contracts_1_to_16.uasset",
            "TAT/Content/Gameplay/Tuning/CT_PlayerStats.uasset",
            "TAT/Content/Character/Player/BP_Player_Thief_Spider.uasset",
            "TAT/Content/Maps/OldManor/OldManor_P.umap" })
        {
            try
            {
                var pkg = _p.LoadPackage(t);
                var exps = pkg.GetExports().ToList();
                Console.WriteLine($"{t}: {exps.Count} exports; types: {string.Join(",", exps.Select(e => e.ExportType).Distinct().Take(10))}");
                var js = JsonConvert.SerializeObject(exps.Take(2), Formatting.Indented);
                Console.WriteLine(js.Length > 1500 ? js[..1500] + "..." : js);
            }
            catch (Exception e) { Console.WriteLine($"{t}: {e.GetType().Name}: {e.Message}"); }
        }
    }

    public void List()
    {
        Directory.CreateDirectory(_o.Out);
        File.WriteAllLines(Path.Combine(_o.Out, "filelist.txt"), _p.Files.Values.Select(f => $"{f.Path}\t{f.Size}").OrderBy(x => x));
        Console.Error.WriteLine($"  {_p.Files.Count} entries");
    }

    public void Raw()
    {
        var exts = new HashSet<string> { "locres", "locmeta", "ini", "ufont", "uproject", "bin", "uplugin", "upluginmanifest", "udic", "wem", "bnk", "json", "txt" };
        var files = _p.Files.Values.Where(f => exts.Contains(f.Extension) && f.Path.StartsWith("TAT/") && (_o.Filter == null || _o.Filter.IsMatch(f.Path))).ToList();
        // A1-L6-12: extension-allowlist drops are counted, never silent.
        CountSkip("raw-filtered", _p.Files.Values.Count(f => f.Path.StartsWith("TAT/") && !exts.Contains(f.Extension)));
        ForEach(files, "raw", f =>
        {
            var full = ContainedOut("raw", f.Path);
            Directory.CreateDirectory(Path.GetDirectoryName(full)!);
            File.WriteAllBytes(full, f.Read());
            Count("raw", true);
        });
    }

    public void Json() => ForEach(Packages(), "json", f => DumpJson(f, "json"));

    public void Tables()
    {
        // Deny-list (documented): only the roots below are queued; any .uasset
        // outside them is dropped before the parsers see it and is counted as
        // tables-filtered. Keep/skip intent is recorded per directory (#39) so a
        // future edit can see why a root exists; tools/manifest_audit.py prints
        // a WARN-only census of top-level TAT/Content dirs outside this list.
        //
        //   keep Gameplay/       DataTables/CurveTables/DataAssets for gameplay
        //   keep AI/             guard behaviour + StateTree DataAssets
        //   keep Missions/       contract/objective tables and mission data
        //   keep Character/      character Blueprint defaults and DataAssets
        //   keep Core/           project-wide gameplay DataTables
        //   keep StringTables/   authored localisation source tables
        //   keep Maps/           map packages + level blueprint templates
        //   keep UI/             UI DataAssets (contract table, widgets)
        //   keep Audio/          Wwise/audio control assets
        //   keep Art/            blanket root; DataAsset/VFX/material packages live here
        //   keep ThirdParty/     authored third-party DataAssets
        //   keep Developers/     developer-authored table assets
        //   keep WwiseAudio/     Wwise event/bank metadata assets
        //   keep MaterialLibrary/ authored material-parameter DataAssets
        //   keep Destructibles/  GeometryCollection packages (GC_ChestTrunkALid)
        //
        // Deliberate skips (no table parser consumes them; the census is WARN-only):
        //   skip Camera/         1 package, no table consumer
        //   skip ClothSimulation/ 7 packages, cloth assets only
        //   skip Editor/         editor-only content
        //   skip Graphics/       renderer/graphics assets
        //   keep Matchmaking/    T04-06: C_Ranking_EscapeOrderBonus is real
        //                        shipped content (static_gaps REAL-CONTENT-
        //                        UNEXTRACTED), not a stub — dump it so
        //                        parse_curves.py stops synthesising probed keys
        //   skip Movies/         movie-wrapper assets; videos come from raw/BK2
        //   skip Test/           test/QA assets
        //   skip VFX/            top-level packages; effects live under Art/Effects
        var roots = new[]
        {
            "TAT/Content/Gameplay/",       // keep: gameplay DataTables/DataAssets
            "TAT/Content/AI/",             // keep: guard/StateTree data assets
            "TAT/Content/Missions/",       // keep: contracts/objectives
            "TAT/Content/Character/",      // keep: character defaults/data
            "TAT/Content/Core/",           // keep: project-wide DataTables
            "TAT/Content/StringTables/",   // keep: localisation source tables
            "TAT/Content/Maps/",           // keep: map packages + level templates
            "TAT/Content/Matchmaking/",    // keep: T04-06 ranking curve asset
            "TAT/Content/UI/",             // keep: UI data assets
            "TAT/Content/Audio/",          // keep: audio-control assets
            "TAT/Content/Art/",            // keep: blanket table/material/VFX root
            "TAT/Content/ThirdParty/",     // keep: authored third-party data
            "TAT/Content/Developers/",     // keep: developer-authored tables
            "TAT/Content/WwiseAudio/",     // keep: Wwise event/bank metadata
            "TAT/Content/MaterialLibrary/",// keep: material-parameter assets
            "TAT/Content/Destructibles/",  // keep: GeometryCollection tables
            // Sprint Wave-3 W1 (audit 01): plugin mounts Census() counts.
            // OSECore material functions, UltraDynamicSky weather materials
            // and the Wwise AkComponent structs are table-class content the
            // old TAT/Content-only root list dropped silently.
            "TAT/Plugins/OSECore/Content/",       // /OSECore mount
            "TAT/Plugins/UltraDynamicSky/Content/", // /UltraDynamicSky mount
            "TAT/Plugins/Wwise/Wwise/Content/",   // /Wwise mount
        };
        var candidates = Packages(p => p.EndsWith(".uasset")).ToList();
        var queued = candidates.Where(f => roots.Any(f.Path.StartsWith)).ToList();
        CountSkip("tables-filtered", candidates.Count - queued.Count);
        // Sentinel: log the first skipped table candidates so a future table
        // outside the roots is a visible line, not a silent hole.
        foreach (var s in candidates.Where(f => !roots.Any(f.Path.StartsWith)).Take(20))
            Console.Error.WriteLine($"[tables-filtered] skipped outside roots: {s.Path}");
        ForEach(queued, "tables", f => DumpJson(f, "tables"));
    }

    void DumpJson(GameFile f, string kind)
    {
        var dst = OutPath("json", f.Path, ".json");
        if (!_o.Overwrite && File.Exists(dst)) { CountSkip(kind); return; }
        var pkg = _p.LoadPackage(f);
        var exps = pkg.GetExports().ToList();
        File.WriteAllText(dst, JsonConvert.SerializeObject(exps, Formatting.Indented));
        Count(kind, true);
    }

    public void Levels()
    {
        // Two domains, one dump: every .umap (map files) plus BPP_/SV_/S_/
        // SS_/QG_/LS_ blueprint dumps (packed-actor templates re-consumed by
        // parse_tables as actor templates, not levels). LS_ is the authored
        // LevelSequence prefix (e.g. LS_Airship_Launch); it was previously only
        // reachable through the tables root's blanket Art/ dump.
        // The S_ prefix also
        // matches unrelated S_* blueprints (sound/state blueprints); they
        // are dumped, never parsed as levels, and counted below so a future
        // genuine sublevel outside both domains shows as levels-filtered.
        var candidates = Packages().ToList();
        var queued = candidates.Where(f => f.Path.EndsWith(".umap") || Path.GetFileName(f.Path).StartsWith("BPP_") || Path.GetFileName(f.Path).StartsWith("SV_") || Path.GetFileName(f.Path).StartsWith("S_") || Path.GetFileName(f.Path).StartsWith("SS_") || Path.GetFileName(f.Path).StartsWith("QG_") || Path.GetFileName(f.Path).StartsWith("LS_")).ToList();
        CountSkip("levels-filtered", candidates.Count - queued.Count);
        Console.Error.WriteLine($"  levels domains: {queued.Count(f => f.Path.EndsWith(".umap"))} umap + {queued.Count(f => !f.Path.EndsWith(".umap"))} blueprint");
        ForEach(queued, "levels", f => DumpJson(f, "levels"));
    }

    // Material packages referenced by mesh sidecars (*.materials.json). The
    // name-based filter alone missed authored materials such as CobwebFogy,
    // BaseMaterial, Mi_Blackjack (lowercase i) and T_LightSm_SconceA_Brass
    // (T_ prefix). Sidecars are written by the meshes command, so the Makefile
    // runs meshes before materials; a missing sidecar tree simply yields an
    // empty set and the path/name filters still apply.
    HashSet<string> SidecarMaterialPackages()
    {
        var set = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var assets = Path.Combine(_o.Out, "assets");
        if (!Directory.Exists(assets)) return set;
        foreach (var mf in Directory.EnumerateFiles(assets, "*.materials.json", SearchOption.AllDirectories))
        {
            try
            {
                var arr = JArray.Parse(File.ReadAllText(mf));
                foreach (var item in arr.OfType<JObject>())
                {
                    var mat = item["material"]?.ToString();
                    if (string.IsNullOrEmpty(mat)) continue;
                    var pkg = mat.Split('.')[0];
                    if (pkg.StartsWith("/Game/", StringComparison.OrdinalIgnoreCase))
                        set.Add("TAT/Content/" + pkg["/Game/".Length..] + ".uasset");
                    else if (pkg.StartsWith("/Engine/", StringComparison.OrdinalIgnoreCase))
                        set.Add("Engine/Content/" + pkg["/Engine/".Length..] + ".uasset");
                }
            }
            catch (Exception e) { Count("materials-sidecar", false, $"{mf}: {e.GetType().Name}: {e.Message}"); }
        }
        return set;
    }

    static string RelJsonPath(GameFile f)
    {
        var rel = f.Path.StartsWith("TAT/Content/", StringComparison.OrdinalIgnoreCase)
            ? f.Path["TAT/Content/".Length..]
            : f.Path;
        return Path.ChangeExtension(rel, ".json").Replace('\\', '/');
    }

    public void Materials()
    {
        // Queued: MI_/M_ names (case-insensitive, catches Mi_Blackjack),
        // every /Materials/ and /MaterialLibrary/ package (CobwebFogy,
        // BaseMaterial), /Developers/, Engine material carriers, BasicShapes,
        // and every material referenced by a mesh sidecar (T_LightSm_*).
        // Other material assets never reach parse_materials: materials-filtered.
        var refs = SidecarMaterialPackages();
        var candidates = Packages(p => p.EndsWith(".uasset")).ToList();
        var queued = candidates.Where(f =>
        {
            var name = Path.GetFileNameWithoutExtension(f.Path);
            return name.StartsWith("MI_", StringComparison.OrdinalIgnoreCase)
                || name.StartsWith("M_", StringComparison.OrdinalIgnoreCase)
                || f.Path.Contains("/Materials/", StringComparison.OrdinalIgnoreCase)
                || f.Path.Contains("/MaterialLibrary/", StringComparison.OrdinalIgnoreCase)
                || f.Path.Contains("/Developers/", StringComparison.OrdinalIgnoreCase)
                || f.Path.StartsWith("Engine/Content/EngineMaterials/", StringComparison.OrdinalIgnoreCase)
                || f.Path.StartsWith("Engine/Content/BasicShapes/", StringComparison.OrdinalIgnoreCase)
                || refs.Contains(f.Path);
        }).ToList();
        CountSkip("materials-filtered", candidates.Count - queued.Count);
        ForEach(queued, "materials", f => DumpJson(f, "materials"));
        // Explicit index so parse_materials never has to guess which JSON files
        // are material dumps (and never parses a huge level/table by mistake).
        var index = queued.Select(RelJsonPath).OrderBy(x => x, StringComparer.Ordinal).ToList();
        File.WriteAllText(Path.Combine(_o.Out, "materials_index.json"), JsonConvert.SerializeObject(index, Formatting.Indented));
        Console.Error.WriteLine($"  materials index: {index.Count} packages");
    }

    ExportOptions DefaultOpts() => new(
        meshFormat: EMeshFormat.Gltf2,
        naniteMeshFormat: ENaniteMeshFormat.NaniteFirst,
        meshQuality: EMeshQuality.Highest,
        texturePlatform: ETexturePlatform.DesktopMobile,
        textureFormat: ETextureFormat.Png,
        textureQuality: 100,
        exportHdrTexturesAsHdr: false,
        exportAllTextureMips: false,
        materialDepth: default,
        exportMaterials: false,
        exportMorphTargets: true,
        socketFormat: ESocketFormat.Bone,
        compressionFormat: CUE4Parse_Conversion.Writers.UEFormat.Enums.EFileCompressionFormat.None
    );

    ExportOptions AnimOpts() => new(
        meshFormat: EMeshFormat.USD,
        naniteMeshFormat: ENaniteMeshFormat.NaniteFirst,
        meshQuality: EMeshQuality.Highest,
        texturePlatform: ETexturePlatform.DesktopMobile,
        textureFormat: ETextureFormat.Png,
        textureQuality: 100,
        exportHdrTexturesAsHdr: false,
        exportAllTextureMips: false,
        materialDepth: default,
        exportMaterials: false,
        exportMorphTargets: true,
        socketFormat: ESocketFormat.Bone,
        compressionFormat: CUE4Parse_Conversion.Writers.UEFormat.Enums.EFileCompressionFormat.None
    );

    // P3-3A.4: HDR only for the authored sky cubemaps. The 8-bit PNG path
    // clamps a 1e-4..1e-3 HDR sky to 0 or 1/255 (the measured 0.00005 ambient
    // floor), so the six cube faces are written as Radiance .hdr with their
    // linear values intact. Every other texture command keeps DefaultOpts /
    // AnimOpts (exportHdrTexturesAsHdr: false); do not promote this globally.
    static ExportOptions CubemapOpts() => new(
        meshFormat: EMeshFormat.Gltf2,
        naniteMeshFormat: ENaniteMeshFormat.NaniteFirst,
        meshQuality: EMeshQuality.Highest,
        texturePlatform: ETexturePlatform.DesktopMobile,
        textureFormat: ETextureFormat.Png,
        textureQuality: 100,
        exportHdrTexturesAsHdr: true,
        exportAllTextureMips: false,
        materialDepth: default,
        exportMaterials: false,
        exportMorphTargets: true,
        socketFormat: ESocketFormat.Bone,
        compressionFormat: CUE4Parse_Conversion.Writers.UEFormat.Enums.EFileCompressionFormat.None
    );

    // Textures referenced by material dumps that the T_/path filter misses.
    // Example: MI_WoodBoardsOld streams WoodBoardsOld_D/N/ORM, which live under
    // a non-Textures folder and have no T_ prefix. Read the material index and
    // honour both explicit texture parameters and CachedExpressionData refs.
    HashSet<string> ReferencedTexturePackages()
    {
        var set = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var indexPath = Path.Combine(_o.Out, "materials_index.json");
        if (!File.Exists(indexPath)) return set;
        var byStem = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        var ambiguous = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (var f in _p.Files.Values)
        {
            if (!f.Path.EndsWith(".uasset", StringComparison.OrdinalIgnoreCase)) continue;
            var stem = Path.GetFileNameWithoutExtension(f.Path);
            if (byStem.TryGetValue(stem, out var existing) && !string.Equals(existing, f.Path, StringComparison.OrdinalIgnoreCase))
            {
                ambiguous.Add(stem);
                byStem.Remove(stem);
            }
            else if (!ambiguous.Contains(stem))
            {
                byStem[stem] = f.Path;
            }
        }

        void AddObjectPath(string? objPath)
        {
            if (string.IsNullOrEmpty(objPath)) return;
            var pkg = objPath.Split('.')[0];
            if (pkg.StartsWith("/Game/", StringComparison.OrdinalIgnoreCase))
                set.Add("TAT/Content/" + pkg["/Game/".Length..] + ".uasset");
            else if (pkg.StartsWith("/Engine/", StringComparison.OrdinalIgnoreCase))
                set.Add("Engine/Content/" + pkg["/Engine/".Length..] + ".uasset");
        }

        JArray index;
        try { index = JArray.Parse(File.ReadAllText(indexPath)); }
        catch (Exception e) { Count("textures-refindex", false, $"{indexPath}: {e.GetType().Name}: {e.Message}"); return set; }
        foreach (var rel in index.OfType<JValue>())
        {
            string jf;
            try { jf = ContainedOut("json", rel.ToString()!); }
            catch (InvalidOperationException e) { Count("textures-refindex", false, $"{rel}: {e.Message}"); continue; }
            if (!File.Exists(jf)) continue;
            JArray exps;
            try { exps = JArray.Parse(File.ReadAllText(jf)); }
            catch (Exception e) { Count("textures-refdump", false, $"{jf}: {e.GetType().Name}: {e.Message}"); continue; }
            foreach (var exp in exps.OfType<JObject>())
            {
                var props = exp["Properties"] as JObject;
                if (props != null)
                {
                    foreach (var tv in (props["TextureParameterValues"] as JArray)?.OfType<JObject>() ?? Enumerable.Empty<JObject>())
                        AddObjectPath((tv["ParameterValue"] as JObject)?["ObjectPath"]?.ToString());
                    foreach (var tsd in (props["TextureStreamingData"] as JArray)?.OfType<JObject>() ?? Enumerable.Empty<JObject>())
                    {
                        var name = tsd["TextureName"]?.ToString();
                        if (!string.IsNullOrEmpty(name) && byStem.TryGetValue(name, out var pth))
                            set.Add(pth);
                    }
                }
                var cached = exp["CachedExpressionData"] as JObject;
                if (cached != null)
                {
                    foreach (var rt in (cached["ReferencedTextures"] as JArray)?.OfType<JObject>() ?? Enumerable.Empty<JObject>())
                        AddObjectPath(rt["ObjectPath"]?.ToString());
                }
            }
        }
        return set;
    }

    public void Textures()
    {
        var opts = DefaultOpts();
        var refTextures = ReferencedTexturePackages();
        // Deny-list (documented, unchanged): T_ prefix / /Textures/ / /UI/ /
        // Icon / 4 hardcoded stems for .uasset, 3 hardcoded sources for .umap.
        // Anything else never reaches the decoder: textures-filtered.
        // Sprint Wave-3 W1 (audit 01): the /UltraDynamicSky mount's three
        // weather brush textures (DLWE_Radial_Brush, Brush_Circle,
        // Brush_Radial) match none of those predicates and were the only
        // non-test packages Census() counted missing. Queue the whole
        // UltraDynamicSky texture subtree explicitly.
        bool TextureQueued(string p) => (p.EndsWith(".uasset") && (refTextures.Contains(p) || Path.GetFileName(p).StartsWith("T_") || p.Contains("/Textures/") || p.Contains("/UI/") || p.Contains("Icon") || p.Contains("TAT/Plugins/UltraDynamicSky/Content/Textures/") || p.Contains("WindowPanels_Oldmanor")
                || Path.GetFileName(p).StartsWith("WindowPanel_", StringComparison.Ordinal)
                || Path.GetFileName(p).StartsWith("StorefrontWoodTile_", StringComparison.Ordinal)
                || Path.GetFileName(p).StartsWith("TrimFabricFancyA_", StringComparison.Ordinal)
                || Path.GetFileName(p).StartsWith("OldBricksB_", StringComparison.Ordinal))) || (p.EndsWith(".umap") && (p.Contains("Landscape")
                    || p.Contains("BeautifulCorner_Startscreen_P")
                    || Path.GetFileNameWithoutExtension(p).Equals("OldManor_P", StringComparison.OrdinalIgnoreCase)));
        var textureCandidates = Packages().ToList();
        var textureQueued = textureCandidates.Where(f => TextureQueued(f.Path)).ToList();
        CountSkip("textures-filtered", textureCandidates.Count - textureQueued.Count);
        ForEach(textureQueued, "textures", f =>
        {
            var pkg = _p.LoadPackage(f);
            bool isUmap = f.Path.EndsWith(".umap", StringComparison.OrdinalIgnoreCase);
            foreach (var e in pkg.GetExports())
            {
                if (e is UTexture2DArray arr)
                {
                    // U-4: the UI gem array. The UTexture2D loop below skips it
                    // (a Texture2DArray is not a Texture2D), which is why the
                    // 21-slice T_stealthball_Array payload had no PNGs at all.
                    // Only allowlisted arrays are decoded: each one is a set of
                    // full-size slices with no consumer yet, so an unlisted
                    // array is counted, never silently dumped or dropped.
                    if (isUmap) { CountSkip("textures-array-umap"); continue; }
                    if (!ArrayAllowlist.Contains(Path.GetFileNameWithoutExtension(f.Path)))
                    {
                        CountSkip("textures-array-unlisted");
                        continue;
                    }
                    ExportTextureArray(f, arr, opts);
                    continue;
                }
                if (e is not UTexture2D tex) continue;
                // A1-L6-08: non-umap packages with >1 Texture2D export now
                // land per-export (<pkg>/<Name>.png once a second collides);
                // single-texture packages keep the legacy flat <pkg>.png.
                var dst = isUmap
                    ? ContainedOut("assets", Path.ChangeExtension(Path.ChangeExtension(f.Path.StartsWith("TAT/Content/") ? f.Path["TAT/Content/".Length..] : f.Path, ".png"), null)! + "/" + e.Name + ".png")
                    : OutPath("assets", f.Path, ".png");
                if (!isUmap && _texturePkgSeen.TryRemove(dst, out _))
                {
                    dst = Path.ChangeExtension(dst, null) + "/" + e.Name + ".png";
                }
                else if (!isUmap)
                {
                    _texturePkgSeen[dst] = true;
                }
                if (isUmap || dst.Contains('/')) Directory.CreateDirectory(Path.GetDirectoryName(dst)!);
                if (!_o.Overwrite && File.Exists(dst)) { CountSkip("textures"); continue; }
                var decoded = TextureDecoder.Decode(tex, opts);
                if (decoded == null) { Count("textures", false, f.Path + ": decode null"); continue; }
                var bytes = TextureEncoder.Encode(decoded, opts, out var ext);
                if (bytes == null) { Count("textures", false, f.Path + ": encode null"); continue; }
                File.WriteAllBytes(Path.ChangeExtension(dst, ext), bytes);
                Count("textures", true);
            }
        });
    }

    // U-4 scope: only arrays with a runtime consumer are decoded. The gem
    // array is `T_stealthball_Array` (21 x 256x256 PF_DXT5, 1,376,256 bytes of
    // bulk data). Add a stem here only together with its consumer.
    static readonly HashSet<string> ArrayAllowlist = new(StringComparer.Ordinal)
    {
        "T_stealthball_Array",
    };

    /// <summary>
    /// Decode a UTexture2DArray into one PNG per slice plus a manifest that
    /// records the authored shape and a sha256 per written PNG. The runtime
    /// (`game/src/ui/hud.gd`) reads the manifest; `tools/parse_stealthball_array.py`
    /// derives the slice stats from these PNGs. Kept next to the frame art
    /// (`assets/&lt;package&gt;/slice_NN.png`) so one directory holds the array.
    /// </summary>
    void ExportTextureArray(GameFile f, UTexture2DArray arr, ExportOptions opts)
    {
        var rel = f.Path.StartsWith("TAT/Content/") ? f.Path["TAT/Content/".Length..] : f.Path;
        var stem = Path.GetFileNameWithoutExtension(rel);
        var relDir = (Path.GetDirectoryName(rel) ?? "").Replace('\\', '/');
        var outDir = ContainedOut("assets", Path.Combine(Path.GetDirectoryName(rel) ?? "", stem));
        var manifestPath = Path.Combine(outDir, "manifest.json");
        if (!_o.Overwrite && File.Exists(manifestPath)) { CountSkip("textures-array"); return; }
        Directory.CreateDirectory(outDir);

        var pd = arr.PlatformData;
        var expected = pd?.GetNumSlices() ?? 0;
        var files = new List<object>();
        var failures = new List<string>();
        try
        {
            var parts = TextureDecoder.DecodeTextureArray(arr, opts);
            if (parts == null || parts.Length == 0)
                throw new Exception("DecodeTextureArray returned no slices");
            for (int i = 0; i < parts.Length; i++)
            {
                var bytes = TextureEncoder.Encode(parts[i], opts, out var ext);
                if (bytes == null) { failures.Add($"slice {i}: encode null"); continue; }
                var name = $"slice_{i:00}{(ext.StartsWith(".") ? ext : "." + ext)}";
                File.WriteAllBytes(Path.Combine(outDir, name), bytes);
                files.Add(new
                {
                    index = i,
                    file = name,
                    width = parts[i].Width,
                    height = parts[i].Height,
                    bytes = bytes.Length,
                    sha256 = Convert.ToHexString(SHA256.HashData(bytes)).ToLowerInvariant(),
                });
            }
            if (expected > 0 && files.Count != expected)
                failures.Add($"slice count {files.Count} != PlatformData.GetNumSlices() {expected}");
        }
        catch (Exception ex)
        {
            failures.Add($"{ex.GetType().Name}: {ex.Message}");
        }

        var mip = pd?.Mips is { Length: > 0 } mips ? mips[0] : null;
        var manifest = new
        {
            schema = "tat2.texture2darray/1",
            asset = stem,
            source_package = f.Path,
            export_path = string.IsNullOrEmpty(relDir) ? stem : relDir + "/" + stem,
            width = pd?.SizeX ?? 0,
            height = pd?.SizeY ?? 0,
            slices = expected,
            pixel_format = pd?.PixelFormat ?? "",
            packed_data = pd?.PackedData ?? 0,
            first_mip_to_serialize = pd?.FirstMipToSerialize ?? 0,
            source_mip = mip == null ? null : new
            {
                size_x = mip.SizeX,
                size_y = mip.SizeY,
                size_z = mip.SizeZ,
                flags = mip.BulkData?.BulkDataFlags.ToString(),
                bytes = mip.BulkData?.Header.SizeOnDisk,
            },
            decode = new
            {
                slice_files = files.Count,
                failures,
            },
            slice_files = files,
        };
        File.WriteAllText(manifestPath, JsonConvert.SerializeObject(manifest, Formatting.Indented));
        Count("textures-array", failures.Count == 0 && files.Count > 0,
            failures.Count == 0 ? null : $"{f.Path}: {string.Join("; ", failures)}");
    }

    public void Meshes()
    {
        var opts = DefaultOpts();
        var outDir = Path.Combine(_o.Out, "assets");
        Directory.CreateDirectory(outDir);
        // Godot scans res://assets/ue/Raw/TAT/** and res://assets/ue/Content/** for the
        // same physical TAT tree (Raw -> extracted/assets, Content -> .../TAT/Content),
        // producing a duplicate UID for every mesh. The ignore must live at the
        // physical TAT root (never under Content/, which would hide the whole tree).
        // Writing it here keeps it alive across `make extract` and clean rebuilds.
        Directory.CreateDirectory(Path.Combine(outDir, "TAT"));
        File.WriteAllText(Path.Combine(outDir, "TAT", ".gdignore"), "");
        var session = new ExportSession { MaxDegreeOfParallelism = _o.Threads };
        // task-1 (round-2 mesh repair): also queue VFX_*/Coin_* meshes and Engine
        // BasicShapes primitives dropped by the SM_/SK_/SKM_/GB_ allowlist.
        // P1-1: also queue /_GENERATED/ baked level merges (OldManor gjasp
        // Box_*/Cylinder_*/Combined_* are real mounted .uasset files cited by
        // shipped tatlevels; Box_/Cylinder_ prefixes match nothing else).
        // Allowlist (documented, unchanged): 6 name prefixes + 9 path
        // substrings; --filter bypasses it (everything matching the regex is
        // queued). Anything else never reaches the session: meshes-filtered.
        bool MeshQueued(string p) => _o.Filter != null || Path.GetFileName(p).StartsWith("SM_") || Path.GetFileName(p).StartsWith("SK_") || Path.GetFileName(p).StartsWith("SKM_") || Path.GetFileName(p).StartsWith("GB_") || Path.GetFileName(p).StartsWith("VFX_") || Path.GetFileName(p).StartsWith("Coin_") || p.Contains("/Meshes/") || p.Contains("/Mesh/") || p.Contains("/Test/LevelKits/") || p.Contains("/GasLamps/") || p.Contains("/Furniture/Tables/") || p.Contains("/Levers/") || p.Contains("/GeneratedMeshes/") || p.Contains("/BasicShapes/") || p.Contains("/Developers/") || p.Contains("/_GENERATED/");
        var meshCandidates = Packages(p => p.EndsWith(".uasset")).ToList();
        var files = meshCandidates.Where(f => MeshQueued(f.Path)).ToList();
        CountSkip("meshes-filtered", meshCandidates.Count - files.Count);
        Console.Error.WriteLine($"  queuing {files.Count} mesh packages...");
        foreach (var f in files)
        {
            try
            {
                if (!_o.Overwrite && File.Exists(RealMeshPath(f))) { CountSkip("meshes"); continue; }
            }
            catch (InvalidOperationException e) { Count("meshes", false, $"{f.Path}: {e.Message}"); continue; }
            try
            {
                var pkg = _p.LoadPackage(f);
                foreach (var e in pkg.GetExports())
                {
                    if (e is UStaticMesh sm)
                    {
                        session.Add(new StaticMeshExporter(sm));
                        var mats = (sm.StaticMaterials ?? Array.Empty<FStaticMaterial>()).Select(m => new { slot = m.MaterialSlotName?.Text.ToString() ?? "", material = m.MaterialInterface?.ResolvedObject?.GetPathName() }).ToList();
                        // A1-L6-08: per-mesh sidecar (was per-package path —
                        // a second mesh export overwrote the first's slots).
                        var meshDst = OutPath("assets", f.Path, ".materials.json");
                        if (_meshPkgSeen.ContainsKey(meshDst))
                            meshDst = Path.ChangeExtension(meshDst, null) + "__" + e.Name + ".materials.json";
                        _meshPkgSeen[meshDst] = true;
                        File.WriteAllText(meshDst, JsonConvert.SerializeObject(mats, Formatting.Indented));
                    }
                    else if (e is USkeletalMesh sk)
                    {
                        session.Add(new SkinnedAssetExporter(sk));
                        var mats = (sk.SkeletalMaterials ?? Array.Empty<FSkeletalMaterial>()).Select(m => new { slot = m.MaterialSlotName?.Text.ToString() ?? "", material = m.MaterialInterface?.ResolvedObject?.GetPathName() }).ToList();
                        var meshDst = OutPath("assets", f.Path, ".materials.json");
                        if (_meshPkgSeen.ContainsKey(meshDst))
                            meshDst = Path.ChangeExtension(meshDst, null) + "__" + e.Name + ".materials.json";
                        _meshPkgSeen[meshDst] = true;
                        File.WriteAllText(meshDst, JsonConvert.SerializeObject(mats, Formatting.Indented));
                    }
                }
            }
            catch (Exception e) { Count("meshes", false, $"{f.Path}: {e.GetType().Name}: {e.Message}"); }
        }
        var results = session.RunAsync(outDir, opts).GetAwaiter().GetResult();
        foreach (var r in results)
        {
            FixBackslashPaths(r.DiskFilePaths);
            Count("meshes", r.Success && (r.DiskFilePaths?.Count ?? 0) > 0, r.Error != null ? $"{r.ObjectPath}: {r.Error.Message}" : null);
        }
    }

    static void FixBackslashPaths(IReadOnlyList<string>? paths)
    {
        if (paths == null) return;
        foreach (var p in paths)
        {
            if (!p.Contains('\\')) continue;
            var fixedPath = "/" + p.Replace('\\', '/').TrimStart('/');
            if (File.Exists(p))
            {
                Directory.CreateDirectory(Path.GetDirectoryName(fixedPath)!);
                File.Move(p, fixedPath, true);
            }
        }
    }

    public void Anims()
    {
        // Queued: AN_/A_/AS_ name prefixes plus any asset under an
        // /Animation/ path. The bare A_ prefix is over-broad (matches any
        // A_* asset, not just animation) and AN_* misses unprefixed montages
        // outside /Animation/ paths; both directions are documented here and
        // the drop side is counted as anims-filtered so drift is visible.
        // Narrowing A_ is deliberately NOT done: it could silently drop
        // shipped clips (P2-1).
        var opts = AnimOpts();
        var outDir = Path.Combine(_o.Out, "anims", "usd");
        Directory.CreateDirectory(outDir);
        var session = new ExportSession { MaxDegreeOfParallelism = _o.Threads };
        var animCandidates = Packages(p => p.EndsWith(".uasset")).ToList();
        var animQueued = animCandidates.Where(f => Path.GetFileName(f.Path).StartsWith("AN_") || Path.GetFileName(f.Path).StartsWith("A_") || Path.GetFileName(f.Path).StartsWith("AS_") || f.Path.Contains("/Animation/")).ToList();
        CountSkip("anims-filtered", animCandidates.Count - animQueued.Count);
        foreach (var f in animQueued)
        {
            try
            {
                var pkg = _p.LoadPackage(f);
                foreach (var e in pkg.GetExports())
                {
                    // Blendspace-family assets (BlendSpace, BlendSpace1D,
                    // AimOffsetBlendSpace) are UAnimationAssets, so they used
                    // to be queued here and counted as anims failures
                    // ("Animation asset type 'UBlendSpace' is not supported
                    // for conversion") — CUE4Parse's AnimationExporter/USD
                    // cannot convert blendspaces. The tables-stage JSON dumps
                    // (extracted/json/**) are the blendspace source of truth
                    // (SampleData/BlendParameters/Skeleton field data), so
                    // these are counted skips, never queued and never silent.
                    // ExportType has no U prefix ("BlendSpace" etc.), matching
                    // the tables dumps' Type field.
                    if (e.ExportType.Contains("BlendSpace")) { CountSkip("anims-blendspace"); continue; }
                    if (e is UAnimationAsset anim) session.Add(new AnimationExporter(anim));
                }
            }
            catch (Exception e) { Count("anims", false, $"{f.Path}: {e.GetType().Name}: {e.Message}"); }
        }
        var results = session.RunAsync(outDir, opts).GetAwaiter().GetResult();
        foreach (var r in results)
        {
            FixBackslashPaths(r.DiskFilePaths);
            Count("anims", r.Success && (r.DiskFilePaths?.Count ?? 0) > 0, r.Error != null ? $"{r.ObjectPath}: {r.Error.Message}" : null);
        }
    }

    public void Audio()
    {
        var raw = _p.Files.Values.Where(f => (f.Extension is "wem" or "bnk" or "ubulk") && f.Path.Contains("Wwise", StringComparison.OrdinalIgnoreCase));
        ForEach(raw, "audio-raw", f =>
        {
            var dst = ContainedOut("audio", f.Path);
            Directory.CreateDirectory(Path.GetDirectoryName(dst)!);
            File.WriteAllBytes(dst, f.Read());
            Count("audio-raw", true);
        });
        ForEach(Packages(p => p.EndsWith(".uasset") && (p.Contains("/WwiseAudio/") || p.Contains("/Audio/"))), "audio-pkg", f =>
        {
            var pkg = _p.LoadPackage(f);
            foreach (var e in pkg.GetExports())
            {
                // Non-Ak exports inside audio packages (helpers, tooltips,
                // editor-only objects) carry no audio and are skipped —
                // counted, never silent (P2-1).
                if (!e.ExportType.StartsWith("Ak")) { CountSkip("audio-pkg-skipped"); continue; }
                // A1-L6-08: per-EXPORT file (was per-package OutPath — a
                // multi-Ak-export package overwrote itself, ok>files).
                // Single-export packages keep the legacy name; extra exports
                // get __<Name> suffix. Consumers accept dict or list payloads
                // (parse_wwise load_events normalises both).
                var dst = OutPath("audio-meta", f.Path, ".json");
                if (_audioPkgSeen.ContainsKey(dst))
                {
                    var stem = Path.ChangeExtension(dst, null);
                    dst = stem + "__" + e.Name + ".json";
                }
                _audioPkgSeen[dst] = true;
                File.WriteAllText(dst, JsonConvert.SerializeObject(e, Formatting.Indented));
                Count("audio-pkg", true);
            }
        });
    }

    // ------------------------------------------------------------------ cubemaps
    // Authored sky TextureCubes referenced by the shipped weather presets:
    //   Gloomy / MidnightClear* -> /Game/MaterialLibrary/Utility/Cubemap_GroundFloor_01
    //   DenseFog_OldManor      -> /Engine/MapTemplates/daylight
    //   Base / Example*        -> /Game/ThirdParty/.../T_FakeSpecular1
    // None of them can reach Textures(): Cubemap_GroundFloor_01 has no T_
    // prefix and is not under /Textures/, T_FakeSpecular1 lives under a
    // ThirdParty use-case folder, and daylight is an Engine template. The
    // allowlist is therefore by exact package, counted as cubemaps-filtered.
    static readonly string[] AuthoredCubePackages =
    {
        "TAT/Content/MaterialLibrary/Utility/Cubemap_GroundFloor_01.uasset",
        "TAT/Content/ThirdParty/FluidNinjaLive/UseCases/007_SmallWater/T_FakeSpecular1.uasset",
        "Engine/Content/MapTemplates/daylight.uasset",
    };

    // UE ECubeFace order in the cooked TextureCube slice data (the six faces
    // are stacked vertically in one decoded image).
    static readonly string[] CubeFaceNames = { "px", "nx", "py", "ny", "pz", "nz" };

    static string CubeId(string name)
    {
        var sb = new StringBuilder(name.Length + 4);
        for (int i = 0; i < name.Length; i++)
        {
            char c = name[i];
            if (char.IsUpper(c) && i > 0 && (char.IsLower(name[i - 1]) || char.IsDigit(name[i - 1])))
                sb.Append('_');
            sb.Append(char.ToLowerInvariant(c));
        }
        return sb.ToString();
    }

    // A cube id becomes a directory name below Cubemaps/. Restrict it to the
    // safe set so a crafted export name cannot introduce a separator or `..`;
    // the caller also asserts the resolved path stays under the root.
    static string SafeCubeId(string id)
    {
        var sb = new StringBuilder(id.Length);
        foreach (char c in id)
            sb.Append((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == '-' ? c : '_');
        return sb.Length == 0 ? "cubemap" : sb.ToString();
    }

    // Cheap orientation gauge for the integrator: an 8-bit face mean over a
    // strided sample. The sky cube's +Y face should read brighter than -Y.
    static double[]? FaceMean(CUE4Parse_Conversion.Textures.CTexture face)
    {
        try
        {
            using var bmp = face.ToSkBitmap();
            int step = Math.Max(1, Math.Max(bmp.Width, bmp.Height) / 32);
            long r = 0, g = 0, b = 0, n = 0;
            for (int y = 0; y < bmp.Height; y += step)
            {
                for (int x = 0; x < bmp.Width; x += step)
                {
                    var px = bmp.GetPixel(x, y);
                    r += px.Red; g += px.Green; b += px.Blue; n++;
                }
            }
            if (n == 0) return null;
            return new[] { Math.Round(r / (double) n / 255.0, 5), Math.Round(g / (double) n / 255.0, 5), Math.Round(b / (double) n / 255.0, 5) };
        }
        catch
        {
            return null; // diagnostics only; never fail the cube export for it
        }
    }

    // The raw half/float layouts this code can read, limited to formats the
    // pinned CUE4Parse 1.2.2.202612 can actually decode and the writer can
    // encode. This is deliberately an explicit set, NOT
    // `PixelFormatUtils.IsHDR`: that predicate is false for PF_FloatRGB and
    // PF_R32G32B32F, and those cannot be claimed anyway (PF_FloatRGB is
    // R11G11B10_FLOAT in 4 bytes, PF_R32G32B32F is Supported=false so Decode
    // throws). `selftest-face-mean` iterates this array, so every member is
    // checked for Supported + encodability.
    static readonly EPixelFormat[] RawHdrMeanFormats =
    {
        EPixelFormat.PF_FloatRGBA,
        EPixelFormat.PF_A32B32G32R32F,
        EPixelFormat.PF_R32_FLOAT,
        EPixelFormat.PF_R16F,
    };

    static bool HasRawHdrMean(EPixelFormat f) => Array.IndexOf(RawHdrMeanFormats, f) >= 0;

    // Linear face energy for the HDR path: the loader needs the real
    // irradiance scale (the authored sky cube is ~1e-4..1e-3), which the 8-bit
    // FaceMean clamps to zero. Only the raw half/float layouts above are read;
    // anything else is reported as null, never guessed. Returns RGB means
    // without any gamma transform.
    static double[]? FaceMeanLinear(CTexture face)
    {
        if (!HasRawHdrMean(face.PixelFormat)) return null;
        int w = face.Width, h = face.Height;
        if (w <= 0 || h <= 0) return null;
        int step = Math.Max(1, Math.Max(w, h) / 32);
        var data = face.Data;
        int pixelBytes;
        switch (face.PixelFormat)
        {
            case EPixelFormat.PF_FloatRGBA: pixelBytes = 8; break;       // 4 x half
            case EPixelFormat.PF_A32B32G32R32F: pixelBytes = 16; break;  // 4 x float
            case EPixelFormat.PF_R32_FLOAT: pixelBytes = 4; break;       // 1 x float
            case EPixelFormat.PF_R16F: pixelBytes = 2; break;            // 1 x half
            default: return null;
        }
        if ((long) w * h * pixelBytes > data.LongLength) return null;
        static float HalfAt(byte[] d, int o) =>
            (float) BitConverter.UInt16BitsToHalf((ushort) (d[o] | (d[o + 1] << 8)));
        double r = 0, g = 0, b = 0; long n = 0;
        for (int y = 0; y < h; y += step)
        {
            for (int x = 0; x < w; x += step)
            {
                int o = (y * w + x) * pixelBytes;
                float fr, fg, fb;
                if (face.PixelFormat == EPixelFormat.PF_FloatRGBA)
                {
                    fr = HalfAt(data, o);
                    fg = HalfAt(data, o + 2);
                    fb = HalfAt(data, o + 4);
                }
                else if (face.PixelFormat == EPixelFormat.PF_A32B32G32R32F)
                {
                    // Match CUE4Parse's ToHdrBitmap: A32B32G32R32F is converted
                    // with flipOrder=true, so the exported R/G/B come from
                    // components 3/2/1 (bytes 12/8/4), not 0/1/2. The mean must
                    // describe the exported face.
                    fr = BitConverter.ToSingle(data, o + 12);
                    fg = BitConverter.ToSingle(data, o + 8);
                    fb = BitConverter.ToSingle(data, o + 4);
                }
                else if (face.PixelFormat == EPixelFormat.PF_R16F)
                {
                    fr = fg = fb = HalfAt(data, o);
                }
                else
                {
                    fr = fg = fb = BitConverter.ToSingle(data, o);
                }
                if (!float.IsFinite(fr) || !float.IsFinite(fg) || !float.IsFinite(fb)) continue;
                r += fr; g += fg; b += fb; n++;
            }
        }
        if (n == 0) return null;
        return new[] { Math.Round(r / n, 6), Math.Round(g / n, 6), Math.Round(b / n, 6) };
    }

    // ------------------------------------------------- face-mean self-test
    // Executed regression for FaceMeanLinear: a source-text assertion cannot
    // see a dead branch (the round-2 bug gated it on IsHDR, which is false for
    // PF_FloatRGB/PF_R32G32B32F). The set is also checked against the pinned
    // library: every member must be Supported and encodable by the writer.
    // `tat-extract selftest-face-mean` runs this before any pak mount.
    static byte[] MeanFixtureBytes(EPixelFormat fmt, int w, int h, out int components)
    {
        if (!PixelFormatUtils.PixelFormats.TryGetValue(fmt, out var info))
            throw new ArgumentException($"no library layout for {fmt}");
        components = info.NumComponents;
        int bpp = info.BlockBytes / (info.BlockSizeX * info.BlockSizeY * info.BlockSizeZ);
        if (bpp <= 0) throw new ArgumentException($"no whole-byte layout for {fmt}");
        var data = new byte[w * h * bpp];
        static void PutHalf(byte[] d, int o, float v)
        {
            ushort bits = BitConverter.HalfToUInt16Bits((Half) v);
            d[o] = (byte) bits; d[o + 1] = (byte) (bits >> 8);
        }
        static void PutSingle(byte[] d, int o, float v) => BitConverter.TryWriteBytes(d.AsSpan(o), v);
        for (int i = 0; i < w * h; i++)
        {
            int o = i * bpp;
            switch (fmt)
            {
                case EPixelFormat.PF_FloatRGBA:
                    PutHalf(data, o, 0.25f); PutHalf(data, o + 2, 0.5f); PutHalf(data, o + 4, 0.75f); PutHalf(data, o + 6, 1f);
                    break;
                case EPixelFormat.PF_A32B32G32R32F:
                    // Component order as stored; ToHdrBitmap flips it, so the
                    // exported R/G/B read components 3/2/1 = 0.25/0.5/0.75.
                    PutSingle(data, o, 1f); PutSingle(data, o + 4, 0.75f); PutSingle(data, o + 8, 0.5f); PutSingle(data, o + 12, 0.25f);
                    break;
                case EPixelFormat.PF_R32_FLOAT:
                    PutSingle(data, o, 0.5f);
                    break;
                case EPixelFormat.PF_R16F:
                    PutHalf(data, o, 0.5f);
                    break;
                default:
                    throw new ArgumentException($"no fixture writer for {fmt}");
            }
        }
        return data;
    }

    public static int SelfTestFaceMean()
    {
        // One expectation per declared set member. Iterating the declared array
        // (not a hand-copied case list) means adding a format to the set
        // without a fixture/expectation fails the self-test.
        var expected = new Dictionary<EPixelFormat, (double R, double G, double B)>
        {
            [EPixelFormat.PF_FloatRGBA] = (0.25, 0.5, 0.75),
            [EPixelFormat.PF_A32B32G32R32F] = (0.25, 0.5, 0.75),
            [EPixelFormat.PF_R32_FLOAT] = (0.5, 0.5, 0.5),
            [EPixelFormat.PF_R16F] = (0.5, 0.5, 0.5),
        };
        int fails = 0;
        var opts = CubemapOpts();
        foreach (var fmt in RawHdrMeanFormats)
        {
            if (!expected.TryGetValue(fmt, out var c))
            {
                Console.WriteLine($"FACE_MEAN_LAYOUT format={fmt} missing_expectation=true");
                fails++;
                continue;
            }
            bool found = PixelFormatUtils.PixelFormats.TryGetValue(fmt, out var info);
            string supported = (found && info != null && info.Supported).ToString().ToLowerInvariant();
            Console.WriteLine(
                $"FACE_MEAN_LAYOUT format={fmt} block_bytes={(found && info != null ? info.BlockBytes : -1)} "
                + $"components={(found && info != null ? info.NumComponents : -1)} supported={supported}");
            if (!found || info == null || !info.Supported)
            {
                Console.WriteLine($"FACE_MEAN format={fmt} null=true ok=false reason=unsupported");
                fails++;
                continue;
            }
            CTexture tex;
            try
            {
                tex = new CTexture(4, 4, fmt, MeanFixtureBytes(fmt, 4, 4, out _));
            }
            catch (ArgumentException e)
            {
                Console.WriteLine($"FACE_MEAN_LAYOUT format={fmt} fixture_error={e.Message}");
                fails++;
                continue;
            }
            var mean = FaceMeanLinear(tex);
            if (mean == null || mean.Length != 3)
            {
                Console.WriteLine($"FACE_MEAN format={fmt} null=true ok=false");
                fails++;
                continue;
            }
            bool ok = Math.Abs(mean[0] - c.R) < 1e-3
                && Math.Abs(mean[1] - c.G) < 1e-3
                && Math.Abs(mean[2] - c.B) < 1e-3;
            Console.WriteLine($"FACE_MEAN format={fmt} r={mean[0]} g={mean[1]} b={mean[2]} null=false ok={ok.ToString().ToLowerInvariant()}");
            if (!ok) fails++;
            // Writer check: the same ExportOptions the cubemaps pass uses.
            var encoded = tex.Encode(opts, out var ext);
            bool encOk = encoded != null && encoded.Length > 0;
            Console.WriteLine($"FACE_MEAN_ENCODE format={fmt} ext={ext} bytes={encoded?.Length ?? 0} ok={encOk.ToString().ToLowerInvariant()}");
            if (!encOk) fails++;
        }
        // Negative control: a non-float layout is reported as null, not read
        // with the wrong stride.
        var ldr = new CTexture(2, 2, EPixelFormat.PF_B8G8R8A8, new byte[2 * 2 * 4]);
        bool ldrNull = FaceMeanLinear(ldr) == null;
        Console.WriteLine($"FACE_MEAN_UNSUPPORTED format=PF_B8G8R8A8 null={ldrNull.ToString().ToLowerInvariant()}");
        if (!ldrNull) fails++;
        // Excluded formats are not claimed: PF_FloatRGB is R11G11B10 (4 bytes,
        // not 3xhalf) and PF_R32G32B32F is Supported=false (Decode throws).
        foreach (var excl in new[] { EPixelFormat.PF_FloatRGB, EPixelFormat.PF_R32G32B32F })
        {
            bool inSet = HasRawHdrMean(excl);
            bool found = PixelFormatUtils.PixelFormats.TryGetValue(excl, out var info);
            Console.WriteLine(
                $"FACE_MEAN_EXCLUDED format={excl} in_set={inSet.ToString().ToLowerInvariant()} "
                + $"library_supported={(found && info != null && info.Supported).ToString().ToLowerInvariant()} "
                + $"block_bytes={(found && info != null ? info.BlockBytes : -1)}");
            if (inSet) fails++;
        }
        // B8-01: pak-path containment negative/positive controls.
        var root = Path.Combine(Path.GetTempPath(), "tat2-containment-selftest");
        bool escapeRejected = false;
        try { ContainedPath(root, "..", "evil.txt"); }
        catch (InvalidOperationException) { escapeRejected = true; }
        bool absRejected = false;
        try { ContainedPath(root, "/etc/passwd"); }
        catch (InvalidOperationException) { absRejected = true; }
        bool insideOk = ContainedPath(root, "sub", "ok.txt")
            .StartsWith(Path.GetFullPath(root) + Path.DirectorySeparatorChar, StringComparison.Ordinal);
        Console.WriteLine($"CONTAINMENT escape_rejected={escapeRejected.ToString().ToLowerInvariant()} abs_rejected={absRejected.ToString().ToLowerInvariant()} inside_ok={insideOk.ToString().ToLowerInvariant()}");
        if (!escapeRejected || !absRejected || !insideOk) fails++;
        if (fails == 0)
        {
            Console.WriteLine($"FACE_MEAN_SELFTEST PASS formats={RawHdrMeanFormats.Length}");
            return 0;
        }
        Console.WriteLine($"FACE_MEAN_SELFTEST FAIL fails={fails}");
        return 1;
    }

    static string UePath(string path)
    {
        var rel = path.Replace('\\', '/');
        if (rel.StartsWith("TAT/Content/", StringComparison.OrdinalIgnoreCase))
            return "/Game/" + Path.ChangeExtension(rel["TAT/Content/".Length..], null);
        if (rel.StartsWith("Engine/Content/", StringComparison.OrdinalIgnoreCase))
            return "/Engine/" + Path.ChangeExtension(rel["Engine/Content/".Length..], null);
        return "/" + Path.ChangeExtension(rel, null);
    }

    // The pinned CUE4Parse-Conversion 1.2.2.202612 decodes a UTextureCube as one
    // tall CTexture (TextureDecoder.Decode stacks GetNumSlices() faces:
    // sizeY *= 6). CTexture has no Crop() in that assembly, so slice the raw
    // decoded bytes by row: every decoded format here is raw (block formats are
    // expanded by DecodeBytes), so face i is the contiguous run
    // [i * faceH * rowBytes, (i+1) * faceH * rowBytes).
    static CTexture SliceCubeFace(CTexture src, int index, int faceHeight)
    {
        if (!PixelFormatUtils.PixelFormats.TryGetValue(src.PixelFormat, out var info) || info.BlockBytes <= 0)
            throw new InvalidOperationException($"cube face slice: unsupported pixel format {src.PixelFormat}");
        int bpp = info.BlockBytes / (info.BlockSizeX * info.BlockSizeY * info.BlockSizeZ);
        if (bpp <= 0)
            throw new InvalidOperationException($"cube face slice: {src.PixelFormat} has no whole bytes per pixel");
        int rowBytes = src.Width * bpp;
        int faceBytes = rowBytes * faceHeight;
        int offset = faceBytes * index;
        if (index < 0 || offset < 0 || faceBytes <= 0 || offset + faceBytes > src.Data.Length)
            throw new InvalidOperationException(
                $"cube face {index} out of range ({src.Width}x{src.Height}, {src.PixelFormat}, bpp={bpp}, data={src.Data.Length})");
        var slice = new byte[faceBytes];
        Buffer.BlockCopy(src.Data, offset, slice, 0, faceBytes);
        return new CTexture(src.Width, faceHeight, src.PixelFormat, slice);
    }

    public void Cubemaps()
    {
        // HDR face export is scoped to this pass only: .hdr for HDR source
        // formats, unchanged PNG for the 8-bit cubes (daylight / fake specular).
        var opts = CubemapOpts();
        var candidates = Packages(p => p.EndsWith(".uasset")).ToList();
        var wanted = candidates.Where(f => AuthoredCubePackages.Contains(f.Path, StringComparer.OrdinalIgnoreCase)).ToList();
        CountSkip("cubemaps-filtered", candidates.Count - wanted.Count);
        foreach (var missing in AuthoredCubePackages.Where(p => !wanted.Any(f => string.Equals(f.Path, p, StringComparison.OrdinalIgnoreCase))))
            Count("cubemaps", false, missing + ": not in the mount");
        foreach (var f in wanted)
        {
            try
            {
                var pkg = _p.LoadPackage(f);
                int cubes = 0;
                foreach (var e in pkg.GetExports())
                {
                    if (e is not UTextureCube cube) continue;
                    cubes++;
                    var id = SafeCubeId(CubeId(cube.Name));
                    var cubesRoot = Path.GetFullPath(Path.Combine(_o.Out, "assets", "TAT", "Content", "Cubemaps"));
                    var dir = Path.GetFullPath(Path.Combine(cubesRoot, id));
                    var rootPrefix = cubesRoot.TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
                    if (!dir.StartsWith(rootPrefix, StringComparison.Ordinal))
                        throw new InvalidOperationException($"cube id '{id}' escapes {cubesRoot}");
                    var manifest = Path.Combine(dir, "cubemap.json");
                    Directory.CreateDirectory(dir);
                    if (!_o.Overwrite && File.Exists(manifest)) { CountSkip("cubemaps"); continue; }
                    var decoded = TextureDecoder.Decode(cube, opts);
                    if (decoded == null) { Count("cubemaps", false, f.Path + ": decode null"); continue; }
                    if (decoded.Height % 6 != 0)
                    {
                        Count("cubemaps", false, $"{f.Path}: decoded {decoded.Width}x{decoded.Height} is not six stacked faces");
                        continue;
                    }
                    int faceH = decoded.Height / 6;
                    if (decoded.Width != faceH)
                    {
                        Count("cubemaps", false, $"{f.Path}: decoded {decoded.Width}x{decoded.Height} is not six square {faceH}px faces");
                        continue;
                    }
                    // Encode all six faces in memory first. No face file or
                    // manifest is touched until every encode succeeds, so a
                    // failed re-encode cannot leave a half-written cube.
                    var faces = new Dictionary<string, string>();
                    var means = new Dictionary<string, double[]>();
                    var meansLinear = new Dictionary<string, double[]>();
                    var encoded = new List<(string File, byte[] Bytes)>();
                    bool hdrEncoded = PixelFormatUtils.IsHDR(decoded.PixelFormat);
                    bool ok = true;
                    for (int i = 0; i < 6; i++)
                    {
                        var face = SliceCubeFace(decoded, i, faceH);
                        var mean = FaceMean(face);
                        if (mean != null) means[CubeFaceNames[i]] = mean;
                        var meanLinear = FaceMeanLinear(face);
                        if (meanLinear != null) meansLinear[CubeFaceNames[i]] = meanLinear;
                        var bytes = face.Encode(opts, out var ext);
                        if (bytes == null) { ok = false; break; }
                        if (ext != "hdr") hdrEncoded = false;
                        var file = $"face_{CubeFaceNames[i]}.{ext}";
                        encoded.Add((file, bytes));
                        faces[CubeFaceNames[i]] = file;
                    }
                    if (!ok) { Count("cubemaps", false, f.Path + ": face encode failed"); continue; }
                    // Swap: drop the other encoding only now, write the new
                    // faces, then move the manifest into place last so readers
                    // never see a manifest that names missing files.
                    if (_o.Overwrite)
                        foreach (var stale in Directory.GetFiles(dir, "face_*"))
                            File.Delete(stale);
                    foreach (var (file, bytes) in encoded)
                        File.WriteAllBytes(Path.Combine(dir, file), bytes);
                    var doc = new Dictionary<string, object?>
                    {
                        ["schema"] = "tat2.cubemap/1",
                        ["id"] = id,
                        ["ue_path"] = UePath(f.Path),
                        ["source_package"] = f.Path,
                        ["width"] = decoded.Width,
                        ["height"] = faceH,
                        ["pixel_format"] = cube.Format.ToString(),
                        ["srgb"] = cube.SRGB,
                        // HDR faces are linear by construction; never label
                        // them srgb even if the source flag is set, or the
                        // loader would apply a second gamma transform.
                        ["hdr"] = hdrEncoded,
                        ["encoding"] = hdrEncoded ? "hdr" : "png",
                        ["transfer"] = hdrEncoded ? "linear" : (cube.SRGB ? "srgb" : "linear"),
                        ["slices"] = 6,
                        ["face_order"] = CubeFaceNames,
                        ["ue_face_order"] = new[] { "PosX", "NegX", "PosY", "NegY", "PosZ", "NegZ" },
                        ["faces"] = faces,
                        ["face_mean_8bit"] = means,
                    };
                    // Real (unclamped) linear face energy for the loader.
                    if (meansLinear.Count > 0) doc["face_mean_linear"] = meansLinear;
                    var tmpManifest = manifest + ".tmp";
                    File.WriteAllText(tmpManifest, JsonConvert.SerializeObject(doc, Formatting.Indented));
                    File.Move(tmpManifest, manifest, true);
                    Count("cubemaps", true);
                    Console.Error.WriteLine($"  cubemap {cube.Name}: {decoded.Width}x{faceH} {decoded.PixelFormat} srgb={cube.SRGB} hdr={hdrEncoded} -> {dir}");
                }
                if (cubes == 0) Count("cubemaps", false, f.Path + ": no UTextureCube export");
            }
            catch (Exception e) { Count("cubemaps", false, $"{f.Path}: {e.GetType().Name}: {e.Message}"); }
        }
    }

    // ------------------------------------------------------------------- navmesh
    // The JSON dump loses every tile payload twice over: DetourMeshTile.Tile and
    // FCompressedTileCacheData.CompressedData are both [JsonIgnore], so a property
    // dump keeps only SizeInfo + the Recast layer header. This command re-emits
    // what the serializer dropped:
    //   * the decoded Detour tile (vertices / convex polys / off-mesh links), and
    //   * the exact Oodle-compressed Recast layer payload (concatenated to
    //     <map>.cache.bin) plus its decompressed SHA-256.
    // It never re-serialises raw archive bytes: TileDataSize is recorded but the
    // decoded structure is what a Godot NavigationMesh consumer can use.
    public void Nav()
    {
        var files = Packages(p => p.EndsWith(".umap", StringComparison.OrdinalIgnoreCase)).ToList();
        Console.Error.WriteLine($"  nav: {files.Count} map package(s) after filter");
        ForEach(files, "nav", f =>
        {
            var pkg = _p.LoadPackage(f);
            int navMeshes = 0;
            foreach (var e in pkg.GetExports())
            {
                if (e is not ARecastNavMesh nm || nm.RecastNavMeshImpl == null) continue;
                navMeshes++;
                var dst = OutPath("nav", f.Path, ".json");
                if (!_o.Overwrite && File.Exists(dst)) { CountSkip("nav"); continue; }
                var sw = Stopwatch.StartNew();
                // Fail closed on a re-run too: delete the previous JSON before
                // decoding so a 7+ vertex refusal cannot leave stale tiles for
                // parse_nav to consume.
                if (File.Exists(dst)) File.Delete(dst);
                // Keep the JSON deterministic: timings go to stderr, never into
                // the data file (the next lane may hash/diff the artifact).
                var doc = NavDoc(f.Path, e.Name, nm, nm.RecastNavMeshImpl, dst);
                File.WriteAllText(dst, JsonConvert.SerializeObject(doc));
                Count("nav", true);
                var impl = nm.RecastNavMeshImpl;
                Console.Error.WriteLine($"  nav {f.Path}:{e.Name} tiles={impl.DetourMeshTiles.Length} polys={doc["poly_count_total"]} verts={doc["vert_count_total"]} offmesh={doc["offmesh_connection_total"]} max_poly_verts={doc["max_poly_verts"]} cache_bytes={doc["cache_compressed_bytes"]} decompress_fail={doc["cache_decompress_fail"]} in {sw.Elapsed.TotalSeconds:F1}s -> {dst}");
            }
            if (navMeshes == 0) CountSkip("nav-nonavmesh");
        });
    }

    static float R2(float v) => MathF.Round(v, 2);

    static float[] Vec3(CUE4Parse.UE4.Objects.Core.Math.FVector v) => new[] { R2(v.X), R2(v.Y), R2(v.Z) };

    // ------------------------------------------------------- property helpers
    // ARecastNavMesh exposes no typed SupportedAreas/NavDataConfig members in
    // CUE4Parse 1.2.2 (reflection shows only the base UObject properties), so
    // the authored area table and agent config are read from the generic
    // property tags. A missing tag is emitted as an empty value, never guessed.
    static FPropertyTag? FindProp(UObject o, string name) =>
        o.Properties?.FirstOrDefault(p => p.Name.Text == name);

    static IEnumerable<FPropertyTag> StructProps(StructProperty? st)
    {
        if (st?.Value == null) return Enumerable.Empty<FPropertyTag>();
        return st.Value.StructType is FStructFallback fb ? fb.Properties : Enumerable.Empty<FPropertyTag>();
    }

    static IEnumerable<FPropertyTag> StructProps(FPropertyTag? tag) =>
        tag?.Tag is StructProperty st ? StructProps(st) : Enumerable.Empty<FPropertyTag>();

    static double? NumOf(FPropertyTag? tag) => tag?.Tag switch
    {
        Int8Property p => p.Value,
        Int16Property p => p.Value,
        IntProperty p => p.Value,
        Int64Property p => p.Value,
        UInt16Property p => p.Value,
        UInt32Property p => p.Value,
        UInt64Property p => p.Value,
        FloatProperty p => p.Value,
        _ => null,
    };

    Dictionary<string, object?> NavDoc(string mapPath, string exportName, ARecastNavMesh nm, FPImplRecastNavMesh impl, string jsonPath)
    {
        var cachePath = Path.ChangeExtension(jsonPath, null) + ".cache.bin";
        Directory.CreateDirectory(Path.GetDirectoryName(cachePath)!);
        using var cacheOut = new FileStream(cachePath, FileMode.Create, FileAccess.Write);
        long cachePos = 0;
        int cacheTiles = 0, decompressOk = 0, decompressFail = 0;
        long compressedBytes = 0, uncompressedBytes = 0;
        int polyTotal = 0, vertTotal = 0, offmeshTotal = 0, offmeshSegTotal = 0;
        int maxPolyVerts = 0;
        var tileDocs = new List<Dictionary<string, object?>>(impl.DetourMeshTiles.Length);
        var areaHistogram = new SortedDictionary<int, int>();
        var flagHistogram = new SortedDictionary<int, int>();
        var supportedAreas = new List<Dictionary<string, object?>>();
        var areaTag = FindProp(nm, "SupportedAreas");
        if (areaTag?.Tag is ArrayProperty areaArray && areaArray.Value != null)
        {
            foreach (var item in areaArray.Value.Properties)
            {
                if (item is not StructProperty st) continue;
                var fields = new Dictionary<string, FPropertyTag>();
                foreach (var f in StructProps(st)) fields[f.Name.Text] = f;
                string className = "";
                if (fields.TryGetValue("AreaClassName", out var cn))
                {
                    // The typed FNavAgentSelectorSupportedAreas serializer emits
                    // the class name as FString (StrProperty), not FName.
                    className = cn.Tag switch
                    {
                        StrProperty sp => sp.Value ?? "",
                        NameProperty np => np.Value.Text ?? "",
                        _ => "",
                    };
                }
                double? areaId = fields.TryGetValue("AreaID", out var aid) ? NumOf(aid) : null;
                if (className == "" || areaId == null) continue;
                supportedAreas.Add(new Dictionary<string, object?>
                {
                    ["id"] = (int)areaId.Value,
                    ["class"] = className,
                });
            }
        }
        var navDataConfig = new Dictionary<string, object?>();
        foreach (var f in StructProps(FindProp(nm, "NavDataConfig")))
        {
            double? value = NumOf(f);
            if (value == null) continue;
            switch (f.Name.Text)
            {
                case "AgentRadius": navDataConfig["agent_radius_cm"] = R2((float)value.Value); break;
                case "AgentHeight": navDataConfig["agent_height_cm"] = R2((float)value.Value); break;
                case "AgentStepHeight": navDataConfig["agent_step_height_cm"] = R2((float)value.Value); break;
            }
        }

        foreach (var t in impl.DetourMeshTiles)
        {
            if (t == null || t.Tile == null || t.SizeInfo == null) continue;
            var tile = t.Tile;
            var size = t.SizeInfo;
            var h = tile.Header;
            polyTotal += size.PolyCount;
            vertTotal += size.VertCount;
            offmeshTotal += size.OffMeshConCount;
            offmeshSegTotal += size.OffMeshSegConCount;
            // A1-L6-05: do NOT also add tile.OffMeshSegments.Length below —
            // OffMeshSegConCount counts the same segments (header count), so
            // the old double-add inflated offmesh_segment_total 2x.

            var verts = new float[tile.Vertices.Length * 3];
            for (int i = 0; i < tile.Vertices.Length; i++)
            {
                verts[i * 3] = R2(tile.Vertices[i].X);
                verts[i * 3 + 1] = R2(tile.Vertices[i].Y);
                verts[i * 3 + 2] = R2(tile.Vertices[i].Z);
            }

            // Off-mesh polys occupy [OffMeshBase, PolyCount) and carry two verts;
            // they are emitted through OffMeshConnections instead.
            int groundPolys = Math.Min(size.OffMeshBase, tile.Polys.Length);
            var polys = new List<int[]>(groundPolys);
            var polyFlags = new List<int>(groundPolys);
            var polyAreas = new List<int>(groundPolys);
            var polyTypes = new List<int>(groundPolys);
            for (int i = 0; i < groundPolys; i++)
            {
                var poly = tile.Polys[i];
                // Detour stores at most 6 verts per convex poly (RC_MESH_NULL_IDX
                // beyond VertCount). The old Math.Min(…, 6) silently truncated a
                // malformed authored poly; fail closed instead so a 7+ vert poly
                // can never produce a plausible-looking navmesh.
                int n = (int)poly.VertCount;
                if (n > 6)
                    throw new InvalidDataException(
                        $"tile {h.X},{h.Y} layer {h.Layer} poly {i} has {n} verts; Detour max is 6 (refusing to clamp)");
                if (n < 3) continue;
                maxPolyVerts = Math.Max(maxPolyVerts, n);
                var idx = new int[n];
                for (int k = 0; k < n; k++) idx[k] = poly.Verts[k];
                polys.Add(idx);
                polyFlags.Add(poly.Flags);
                int area = poly.AreaAndType & 0x3f;
                polyAreas.Add(area);
                polyTypes.Add((poly.AreaAndType >> 6) & 0x3);
                areaHistogram[area] = areaHistogram.GetValueOrDefault(area) + 1;
                flagHistogram[poly.Flags] = flagHistogram.GetValueOrDefault(poly.Flags) + 1;
            }

            var offmesh = new List<Dictionary<string, object?>>(tile.OffMeshConnections.Length);
            foreach (var c in tile.OffMeshConnections)
            {
                offmesh.Add(new Dictionary<string, object?>
                {
                    ["a"] = Vec3(c.Positiona),
                    ["b"] = Vec3(c.Positionb),
                    ["radius"] = R2(c.Radius),
                    ["height"] = R2(c.Height),
                    ["poly"] = (int)c.Poly,
                    ["flags"] = (int)c.Flags,
                });
            }
            // A1-L6-05: segment total owned by OffMeshSegConCount above.

            Dictionary<string, object?>? cache = null;
            var ccd = t.CompressedTileCacheData;
            if (ccd != null && ccd.CompressedData.Length > 0)
            {
                cacheTiles++;
                compressedBytes += ccd.CompressedData.Length;
                uncompressedBytes += ccd.UncompressedSize;
                cacheOut.Write(ccd.CompressedData);
                var compressedSha = Convert.ToHexString(SHA256.HashData(ccd.CompressedData)).ToLowerInvariant();
                string rawSha = "";
                bool ok = false;
                try
                {
                    var raw = ccd.DecompressData();
                    if (raw.Length == ccd.UncompressedSize)
                    {
                        rawSha = Convert.ToHexString(SHA256.HashData(raw)).ToLowerInvariant();
                        ok = true;
                        decompressOk++;
                    }
                    else decompressFail++;
                }
                catch { decompressFail++; }
                cache = new Dictionary<string, object?>
                {
                    ["offset"] = cachePos,
                    ["compressed_size"] = ccd.CompressedData.Length,
                    ["uncompressed_size"] = ccd.UncompressedSize,
                    ["sha256"] = compressedSha,
                    ["raw_sha256"] = rawSha,
                    ["decompress_ok"] = ok,
                    ["header"] = ccd.Header.HasValue ? new Dictionary<string, object?>
                    {
                        ["version"] = ccd.Header.Value.Version,
                        ["tx"] = ccd.Header.Value.Tx,
                        ["ty"] = ccd.Header.Value.Ty,
                        ["tlayer"] = ccd.Header.Value.TLayer,
                        ["bmin"] = Vec3(ccd.Header.Value.BMin),
                        ["bmax"] = Vec3(ccd.Header.Value.BMax),
                        ["width"] = (int)ccd.Header.Value.Width,
                        ["height"] = (int)ccd.Header.Value.Height,
                        ["min_height"] = (int)ccd.Header.Value.MinHeight,
                        ["max_height"] = (int)ccd.Header.Value.MaxHeight,
                    } : null,
                };
                cachePos += ccd.CompressedData.Length;
            }

            tileDocs.Add(new Dictionary<string, object?>
            {
                ["tx"] = h.X,
                ["ty"] = h.Y,
                ["layer"] = h.Layer,
                ["version"] = h.Version,
                ["resolution"] = (int)h.Resolution,
                ["tile_data_size"] = t.TileDataSize,
                ["poly_count"] = size.PolyCount,
                ["vert_count"] = size.VertCount,
                ["max_link_count"] = size.MaxLinkCount,
                ["detail_tri_count"] = size.DetailTriCount,
                ["bv_node_count"] = size.BvNodeCount,
                ["offmesh_base"] = size.OffMeshBase,
                ["offmesh_count"] = size.OffMeshConCount,
                ["offmesh_segment_count"] = size.OffMeshSegConCount,
                ["cluster_count"] = size.ClusterCount,
                ["bmin"] = Vec3(h.BMin),
                ["bmax"] = Vec3(h.BMax),
                ["verts"] = verts,
                ["polys"] = polys.ToArray(),
                ["poly_flags"] = polyFlags.ToArray(),
                ["poly_areas"] = polyAreas.ToArray(),
                ["poly_types"] = polyTypes.ToArray(),
                ["offmesh"] = offmesh.ToArray(),
                ["cache"] = cache,
            });
        }
        cacheOut.Flush();

        var p = impl.DetourNavMeshParams;
        double? cfgRadius = navDataConfig.TryGetValue("agent_radius_cm", out var cr) ? Convert.ToDouble(cr) : null;
        double? cfgHeight = navDataConfig.TryGetValue("agent_height_cm", out var ch) ? Convert.ToDouble(ch) : null;
        return new Dictionary<string, object?>
        {
            ["schema"] = "tat2.nav_tiles/1",
            ["map"] = mapPath,
            ["export"] = exportName,
            ["nav_mesh_version"] = nm.NavMeshVersion.ToString(),
            // The typed AgentHeight/AgentRadius read as 0 in CUE4Parse 1.2.2;
            // prefer the authored NavDataConfig, then the Detour params.
            ["agent_height_cm"] = R2((float)(cfgHeight ?? p.WalkableHeight)),
            ["agent_radius_cm"] = R2((float)(cfgRadius ?? p.WalkableRadius)),
            ["nav_data_config"] = navDataConfig,
            ["supported_areas"] = supportedAreas,
            ["nav_mesh_resolution_params"] = nm.NavMeshResolutionParams?.Select(r => new Dictionary<string, object?>
            {
                ["cell_size"] = R2(r.CellSize),
                ["cell_height"] = R2(r.CellHeight),
                ["agent_max_step_height"] = R2(r.AgentMaxStepHeight),
            }).ToArray(),
            ["tile_width_cm"] = R2(p.TileWidth),
            ["tile_height_cm"] = R2(p.TileHeight),
            ["max_tiles"] = p.MaxTiles,
            ["walkable_height_cm"] = R2(p.WalkableHeight),
            ["walkable_radius_cm"] = R2(p.WalkableRadius),
            ["walkable_climb_cm"] = R2(p.WalkableClimb),
            ["bv_quant_factor"] = p.ResolutionParams?.Select(r => (double)r.BvQuantFactor).ToArray(),
            ["tile_count"] = tileDocs.Count,
            ["poly_count_total"] = polyTotal,
            ["vert_count_total"] = vertTotal,
            ["offmesh_connection_total"] = offmeshTotal,
            ["offmesh_segment_total"] = offmeshSegTotal,
            ["max_poly_verts"] = maxPolyVerts,
            ["poly_area_histogram"] = areaHistogram.ToDictionary(kv => kv.Key.ToString(), kv => kv.Value),
            ["poly_flag_histogram"] = flagHistogram.ToDictionary(kv => kv.Key.ToString(), kv => kv.Value),
            ["cache_tiles"] = cacheTiles,
            ["cache_compressed_bytes"] = compressedBytes,
            ["cache_uncompressed_bytes"] = uncompressedBytes,
            ["cache_decompress_ok"] = decompressOk,
            ["cache_decompress_fail"] = decompressFail,
            ["cache_bin"] = Path.GetFileName(cachePath),
            ["tiles"] = tileDocs.ToArray(),
        };
    }


    public void Census()
    {
        var arFile = _p.Files.Values.FirstOrDefault(f =>
            f.Path.Equals("TAT/AssetRegistry.bin", StringComparison.OrdinalIgnoreCase));
        if (arFile == null)
        {
            Console.Error.WriteLine("census: AssetRegistry.bin not found in mount");
            Count("census", false, "missing AssetRegistry.bin");
            return;
        }
        var bytes = arFile.Read();
        var fa = new CUE4Parse.UE4.Readers.FByteArchive("AssetRegistry.bin", bytes);
        fa.Game = CUE4Parse.UE4.Versions.EGame.GAME_UE5_5;
        var state = new CUE4Parse.UE4.AssetRegistry.FAssetRegistryState(fa);
        var field = state.GetType().GetField("PreallocatedAssetDataBuffers");
        if (field == null)
        {
            Console.Error.WriteLine("census: reflection field 'PreallocatedAssetDataBuffers' not found on FAssetRegistryState");
            Count("census", false, "missing reflection field PreallocatedAssetDataBuffers");
            return;
        }
        var raw = field.GetValue(state);
        if (raw is not CUE4Parse.UE4.AssetRegistry.Objects.FAssetData[] arr)
        {
            Console.Error.WriteLine($"census: 'PreallocatedAssetDataBuffers' is null or wrong type ({raw?.GetType().FullName ?? "null"})");
            Count("census", false, "bad reflection value PreallocatedAssetDataBuffers");
            return;
        }
        var tatMounts = new[] { "/Game", "/OSECore", "/UltraDynamicSky", "/Wwise" };
        var groups = arr.Where(a => tatMounts.Any(m =>
            a.PackagePath.ToString().StartsWith(m, StringComparison.Ordinal)))
            .GroupBy(a => a.PackageName.ToString()).ToList();
        var primary = new Dictionary<string, string>();
        foreach (var g in groups)
        {
            var classes = g.Select(a => a.AssetClass.ToString()).Distinct().ToList();
            string cls = classes.Count == 1 ? classes[0]
                : (classes.FirstOrDefault(c => c != "BlueprintGeneratedClass") ?? classes[0]);
            primary[g.Key] = cls;
        }

        // Case-insensitive index of every JSON dump already on disk (the extractor
        // writes paths verbatim, but the pak/AssetRegistry may differ in case).
        var existingJson = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var jsonRoot = Path.Combine(_o.Out, "json");
        if (Directory.Exists(jsonRoot))
        {
            foreach (var f in Directory.EnumerateFiles(jsonRoot, "*.json", SearchOption.AllDirectories))
            {
                var rel = Path.GetRelativePath(jsonRoot, f);
                existingJson.Add(rel);
            }
        }
        int dumped = 0;
        var missing = new List<Dictionary<string, object?>>();
        foreach (var kv in primary.OrderBy(x => x.Key))
        {
            var pkg = kv.Key;
            string jsonRel;
            if (pkg.StartsWith("/Game/", StringComparison.Ordinal))
                jsonRel = pkg.Substring("/Game/".Length);
            else if (pkg.StartsWith("/OSECore/", StringComparison.Ordinal))
                jsonRel = "TAT/Plugins/OSECore/Content/" + pkg.Substring("/OSECore/".Length);
            else if (pkg.StartsWith("/UltraDynamicSky/", StringComparison.Ordinal))
                jsonRel = "TAT/Plugins/UltraDynamicSky/Content/" + pkg.Substring("/UltraDynamicSky/".Length);
            else if (pkg.StartsWith("/Wwise/", StringComparison.Ordinal))
                jsonRel = "TAT/Plugins/Wwise/Wwise/Content/" + pkg.Substring("/Wwise/".Length);
            else
                jsonRel = pkg.TrimStart('/');
            var relJson = jsonRel + ".json";
            bool exists = existingJson.Contains(relJson);
            if (exists) dumped++;
            else
            {
                bool isTest = pkg.Contains("/Test/", StringComparison.OrdinalIgnoreCase)
                    || pkg.StartsWith("/Game/Test/", StringComparison.OrdinalIgnoreCase);
                missing.Add(new Dictionary<string, object?>
                {
                    ["package"] = pkg,
                    ["class"] = kv.Value,
                    ["is_test"] = isTest,
                });
            }
        }

        var classStats = primary.GroupBy(kv => kv.Value)
            .ToDictionary(g => g.Key, g => new Dictionary<string, int>
            {
                ["total"] = g.Count(),
                ["dumped"] = g.Count(kv =>
                {
                    string jr;
                    var pk = kv.Key;
                    if (pk.StartsWith("/Game/", StringComparison.Ordinal)) jr = pk.Substring("/Game/".Length);
                    else if (pk.StartsWith("/OSECore/", StringComparison.Ordinal)) jr = "TAT/Plugins/OSECore/Content/" + pk.Substring("/OSECore/".Length);
                    else if (pk.StartsWith("/UltraDynamicSky/", StringComparison.Ordinal)) jr = "TAT/Plugins/UltraDynamicSky/Content/" + pk.Substring("/UltraDynamicSky/".Length);
                    else if (pk.StartsWith("/Wwise/", StringComparison.Ordinal)) jr = "TAT/Plugins/Wwise/Wwise/Content/" + pk.Substring("/Wwise/".Length);
                    else jr = pk.TrimStart('/');
                    return existingJson.Contains(jr + ".json");
                }),
            });

        Directory.CreateDirectory(_o.Out);
        var report = new Dictionary<string, object?>
        {
            ["schema"] = "tat2.census/1",
            ["total_packages"] = primary.Count,
            ["dumped_packages"] = dumped,
            ["missing_packages"] = missing.Count,
            ["missing_non_test"] = missing.Count(m => !(bool)(m["is_test"] ?? false)),
            ["missing"] = missing,
            ["classes"] = classStats,
            ["mounts"] = tatMounts.ToDictionary(m => m, m => primary.Count(kv =>
                kv.Key.StartsWith(m, StringComparison.Ordinal))),
        };
        var outPath = Path.Combine(_o.Out, "census.json");
        File.WriteAllText(outPath, JsonConvert.SerializeObject(report, Formatting.Indented));
        Console.Error.WriteLine($"census: total={primary.Count} dumped={dumped} missing={missing.Count} classes={classStats.Count}");
        Count("census", true);
    }

    public void Report()
    {
        foreach (var k in _ok.Keys.Union(_fail.Keys).Union(_skip.Keys).OrderBy(x => x))
            Console.Error.WriteLine($"[{k}] ok={_ok.GetValueOrDefault(k)} skip={_skip.GetValueOrDefault(k)} fail={_fail.GetValueOrDefault(k)}");
        // Oodle is pinned: the extractor verifies the SHA-256 in
        // tools/tat-extract/oodle_pins.json before the library loads
        // (pre-seeded or freshly fetched), so the report records which
        // pinned build decoded the paks. The file itself stays machine-local.
        Console.Error.WriteLine($"[oodle] lib={Path.GetFileName(Program.OodleLibPath ?? "-")} sha256={Program.OodleLibSha256 ?? "-"}");
        // Per-run log: always created/truncated (never appended), headed by a
        // marker binding it to this filelist. The audit gate rejects a missing
        // log, a bare zero-byte log, and a marker whose filelist hash differs.
        var log = Path.Combine(_o.Out, "errors.log");
        Directory.CreateDirectory(_o.Out);
        var filelistPath = Path.Combine(_o.Out, "filelist.txt");
        var filelistSha = File.Exists(filelistPath)
            ? Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(filelistPath))).ToLowerInvariant()
            : "none";
        var lines = new List<string>
        {
            $"# run {DateTime.UtcNow:yyyy-MM-ddTHH:mm:ssZ} filelist {filelistSha} errors {_errors.Count}"
        };
        lines.AddRange(_errors);
        File.WriteAllLines(log, lines);
        Console.Error.WriteLine($"errors -> {log} ({_errors.Count} entries, this run only)");

        // Machine-readable run report (JSON, not the line-structured errors.log):
        // the resolved Oodle lib/version/hash and the host runtime make a run
        // reproducible; the host SDK update itself is machine-local, never pinned.
        var oodle = new Dictionary<string, object?>
        {
            ["path"] = Program.OodleLibPath,
            ["name"] = Program.OodleLibPath == null ? null : Path.GetFileName(Program.OodleLibPath),
            ["bytes"] = Program.OodleLibPath != null && File.Exists(Program.OodleLibPath)
                ? new FileInfo(Program.OodleLibPath).Length
                : 0,
            ["sha256"] = Program.OodleLibSha256,
            ["source"] = "pinned OodleUE 2026-06-04-1357 build (oodle_pins.json): SHA-256 verified before load; pre-seed the pinned file for offline hosts",
        };
        var counts = new Dictionary<string, object>
        {
            ["ok"] = _ok,
            ["skip"] = _skip,
            ["fail"] = _fail,
        };
        var report = new Dictionary<string, object?>
        {
            ["tool"] = "tat-extract",
            ["utc"] = DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ"),
            ["game"] = _o.Game,
            ["out"] = _o.Out,
            ["host_runtime"] = System.Runtime.InteropServices.RuntimeInformation.FrameworkDescription,
            ["host_sdk_note"] = "machine-local; tools/tat-extract/global.json pins the exact .NET SDK with rollForward=disable",
            ["oodle"] = oodle,
            ["counts"] = counts,
            // Sprint Wave-3 W1 (audit 01): filtered-class census. Every
            // allowlist drop is machine-readable so check_census.py can
            // assert the filtered set has no consumer instead of relying on
            // a stderr line for the first 20 tables skips.
            ["filtered"] = new Dictionary<string, object>
            {
                ["tables"] = _skip.GetValueOrDefault("tables-filtered"),
                ["materials"] = _skip.GetValueOrDefault("materials-filtered"),
                ["textures"] = _skip.GetValueOrDefault("textures-filtered"),
                ["texture_arrays_unlisted"] = _skip.GetValueOrDefault("textures-array-unlisted"),
                ["meshes"] = _skip.GetValueOrDefault("meshes-filtered"),
                ["anims"] = _skip.GetValueOrDefault("anims-filtered"),
            },
            ["read_script_data"] = _o.ReadScriptData,
            ["usmap"] = _o.Usmap,
            ["errors"] = _errors.Count,
        };
        var reportPath = Path.Combine(_o.Out, "extract_report.json");
        File.WriteAllText(reportPath, JsonConvert.SerializeObject(report, Formatting.Indented));
        Console.Error.WriteLine($"extract report -> {reportPath}");
    }
}
