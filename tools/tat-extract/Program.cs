// tat-extract: dumps Thick As Thieves content from the user's own Steam install.
// Usage: tat-extract <command> [--game DIR] [--out DIR] [--usmap FILE] [--filter REGEX] [--threads N] [--overwrite] [--fail-on-error] [--help]
//   probe                 mount + parse a few known assets
//   list                  write file list to OUT/filelist.txt
//   json                  every package matching filter -> OUT/json/<path>.json (property dump)
//   tables                DataTables/CurveTables/DataAssets under Gameplay|AI|Missions|Maps -> json
//   textures              Texture2D -> OUT/assets/<path>.png (allowlisted
//                         UTexture2DArray -> OUT/assets/<path>/slice_NN.png + manifest.json)
//   meshes                StaticMesh/SkeletalMesh (+ materials) -> OUT/assets/<path>.gltf
//   anims                 AnimSequence -> gltf
//   levels                .umap -> OUT/levels/<path>.json (actors + transforms)
//   audio                 WwiseAudio media (.wem) and raw sound -> OUT/audio
//   raw                   non-uasset files (locres, ini, ufont, uproject, AssetRegistry) -> OUT/raw
//   cubemaps              authored sky TextureCube faces -> OUT/assets/TAT/Content/Cubemaps/<id>
//   nav                   ARecastNavMesh tiles (decoded Detour + compressed Recast cache) -> OUT/nav
//   --read-script-data    deserialize Blueprint ScriptBytecode in json/tables dumps (larger JSON; needed for graph constants)
//   --fail-on-error       exit non-zero when any package failed to decode; decoding commands fail closed (exit 2) without a .usmap
using System.IO.Compression;
using System.Net.Http;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using CUE4Parse.Compression;
using CUE4Parse.FileProvider;
using CUE4Parse.MappingsProvider.Usmap;
using CUE4Parse.UE4.Versions;

namespace TatExtract;

public static class Program
{
    /// <summary>
    /// Oodle shared library resolved for this run. The library is Epic's
    /// redistributable: it is never vendored and never trusted on sight.
    /// <see cref="EnsureOodle"/> verifies the SHA-256 pinned in
    /// tools/tat-extract/oodle_pins.json BEFORE the library is handed to
    /// CUE4Parse (i.e. before any NativeLibrary.Load), whether the file was
    /// pre-seeded or just fetched. A mismatch fails closed: the extractor
    /// exits instead of decoding paks with an unpinned native library.
    /// Offline hosts must pre-seed the pinned file (see the pins file).
    /// </summary>
    public static string? OodleLibPath;

    /// <summary>SHA-256 of <see cref="OodleLibPath"/> (lower-case hex).</summary>
    public static string? OodleLibSha256;

    // Oodle supply-chain pins, issue #72 BETA-01. Source of truth is
    // tools/tat-extract/oodle_pins.json; tools/test_toolchain_pins.py asserts
    // these constants agree with that file. Update both together, never one.
    const string OodleRelease = "2026-06-04-1357"; // Oodle 2.9.16
    const string OodleZipUrl =
        "https://github.com/WorkingRobot/OodleUE/releases/download/2026-06-04-1357/gcc-x64-release.zip";
    const string OodleZipSha256 =
        "458c66945ea6124d4f6fcf64cec5601ab230f61f6677a6ecab6cca621a9d0e11";
    const string OodleZipEntry = "lib/liboodle-data-shared.so";
    const string OodleLibSha256Pinned =
        "f21d70299bbe873f63e8aef778b30f4dee6dec1fc09140c185caf1f8d153f771";
    const long OodleLibBytes = 1134304;

    public static int Main(string[] args)
    {
        if (args.Length == 0) { Console.WriteLine("usage: tat-extract <probe|list|json|tables|textures|meshes|anims|levels|audio|raw|cubemaps|nav|census|selftest-face-mean|all> [opts]"); return 1; }
        // No pak mount / Oodle / game access for the pure face-mean regression.
        // Help wins over the early return: `selftest-face-mean --help` prints
        // usage instead of running the regression.
        if (args[0] == "selftest-face-mean")
        {
            if (args.Skip(1).Any(a => a is "--help" or "-h" or "-?" or "help")) { PrintUsage(); return 0; }
            return Exporter.SelfTestFaceMean();
        }
        if (args[0] is "--help" or "-h" or "-?" or "help") { PrintUsage(); return 0; }
        Opts opt;
        try { opt = Opts.Parse(args.Skip(1).ToArray()); }
        catch (UsageException e)
        {
            Console.Error.WriteLine($"error: {e.Message}");
            PrintUsage();
            return e.ExitCode;
        }
        if (opt.ShowHelp) { PrintUsage(); return 0; }
        // Sprint Wave-3 W1 (audit 01), refined by the post-rewrite audit
        // (01 P1, issue #458): a missing usmap used to be a stderr warning
        // followed by a silent partial extraction with exit 0. Every
        // unversioned package then failed to decode and consumers
        // downstream saw invented/default data. Fail closed BEFORE the
        // Oodle/pak setup so the decision needs no game install and is
        // unit-testable: commands that decode unversioned packages require
        // the mapping; list/raw/census only enumerate paths and may run
        // without it. `audio` decodes packages (Exporter.Audio ->
        // LoadPackage) and therefore belongs in the fail-closed set.
        var needsUsmap = new[] { "json", "tables", "textures", "meshes", "anims", "levels", "materials", "cubemaps", "nav", "audio", "probe", "all" };
        var haveUsmap = opt.Usmap != null && File.Exists(opt.Usmap);
        if (!haveUsmap)
        {
            if (needsUsmap.Contains(args[0]))
            {
                Console.Error.WriteLine("ERROR: no .usmap found; unversioned packages cannot decode (pass --usmap <file> or place tools/ue4ss/output/*.usmap in this checkout)");
                return 2;
            }
            Console.Error.WriteLine("WARNING: no usmap (command only enumerates paths; decoding commands require --usmap)");
        }
        OodleHelper.Initialize(EnsureOodle());
        var provider = new DefaultFileProvider(Path.Combine(opt.Game, "TAT/Content/Paks"), SearchOption.TopDirectoryOnly,
            new VersionContainer(EGame.GAME_UE5_5));
        if (haveUsmap) provider.MappingsContainer = new FileUsmapTypeMappingsProvider(opt.Usmap!);
        provider.ReadScriptData = opt.ReadScriptData;
        provider.Initialize();
        provider.Mount();
        Console.Error.WriteLine($"mounted {provider.Files.Count} files");
        // P1-1 sentinel: the mount is a single hard-coded pak dir, so any
        // sibling pak chunk / patch dir / DLC dir placed beside it is
        // invisible to every command. Never silently continue: name each one.
        try
        {
            var pakDir = Path.Combine(opt.Game, "TAT/Content/Paks");
            var parent = Directory.GetParent(pakDir.TrimEnd(Path.DirectorySeparatorChar));
            if (parent != null && Directory.Exists(parent.FullName))
            {
                foreach (var sib in Directory.GetFileSystemEntries(parent.FullName).OrderBy(x => x))
                {
                    var name = Path.GetFileName(sib);
                    if (name.Equals("Paks", StringComparison.OrdinalIgnoreCase)) continue;
                    bool looksPak = name.EndsWith(".pak", StringComparison.OrdinalIgnoreCase)
                        || name.EndsWith(".utoc", StringComparison.OrdinalIgnoreCase)
                        || name.EndsWith(".ucas", StringComparison.OrdinalIgnoreCase)
                        || (Directory.Exists(sib) && Directory.GetFiles(sib, "*.pak").Length > 0);
                    if (looksPak)
                        Console.Error.WriteLine($"WARNING: sibling pak entry NOT mounted (single-pak mount): {sib}");
                }
            }
        }
        catch (Exception e) { Console.Error.WriteLine($"WARNING: sibling-pak scan failed: {e.Message}"); }
        var ex = new Exporter(provider, opt);
        var cmds = args[0] == "all" ? new[] { "list", "raw", "tables", "levels", "textures", "meshes", "audio" } : new[] { args[0] };
        foreach (var c in cmds)
        {
            Console.Error.WriteLine($"== {c}");
            switch (c)
            {
                case "probe": ex.Probe(); break;
                case "list": ex.List(); break;
                case "json": ex.Json(); break;
                case "tables": ex.Tables(); break;
                case "textures": ex.Textures(); break;
                case "meshes": ex.Meshes(); break;
                case "anims": ex.Anims(); break;
                case "levels": ex.Levels(); break;
                case "materials": ex.Materials(); break;
                case "audio": ex.Audio(); break;
                case "raw": ex.Raw(); break;
                case "cubemaps": ex.Cubemaps(); break;
                case "nav": ex.Nav(); break;
                case "census": ex.Census(); break;
                default: Console.Error.WriteLine("unknown " + c); return 1;
            }
        }
        if (args[0] != "census") ex.Report();
        // `--fail-on-error`: a command that reports fail>0 (e.g. every package
        // hit a MappingException) must not exit 0. Existing commands keep the
        // old status unless they opt in.
        return opt.FailOnError && ex.FailCount > 0 ? 1 : 0;
    }

    static void PrintUsage()
    {
        Console.WriteLine("usage: tat-extract <probe|list|json|tables|textures|meshes|anims|levels|audio|raw|cubemaps|nav|census|selftest-face-mean|all> [opts]");
        Console.WriteLine("  probe                 mount + parse a few known assets");
        Console.WriteLine("  list                  write file list to OUT/filelist.txt");
        Console.WriteLine("  json                  every package matching filter -> OUT/json/<path>.json (property dump)");
        Console.WriteLine("  tables                DataTables/CurveTables/DataAssets under Gameplay|AI|Missions|Maps -> json");
        Console.WriteLine("  textures              Texture2D -> OUT/assets/<path>.png (allowlisted UTexture2DArray -> OUT/assets/<path>/slice_NN.png + manifest.json)");
        Console.WriteLine("  meshes                StaticMesh/SkeletalMesh (+ materials) -> OUT/assets/<path>.gltf");
        Console.WriteLine("  anims                 AnimSequence -> gltf");
        Console.WriteLine("  levels                .umap -> OUT/levels/<path>.json (actors + transforms)");
        Console.WriteLine("  audio                 WwiseAudio media (.wem) and raw sound -> OUT/audio");
        Console.WriteLine("  raw                   non-uasset files (locres, ini, ufont, uproject, AssetRegistry) -> OUT/raw");
        Console.WriteLine("  cubemaps              authored sky TextureCube faces -> OUT/assets/TAT/Content/Cubemaps/<id>");
        Console.WriteLine("  nav                   ARecastNavMesh tiles (decoded Detour + compressed Recast cache) -> OUT/nav");
        Console.WriteLine("  census                AssetRegistry package coverage vs extracted JSON (fail-closed) -> OUT/census.json");
        Console.WriteLine("  opts:");
        Console.WriteLine("    --game DIR            game install root (default: $TAT_GAME or ~/.local/share/Steam/steamapps/common/Thick As Thieves)");
        Console.WriteLine("    --out DIR             output root (default: extracted)");
        Console.WriteLine("    --usmap FILE          mappings file (default: first tools/ue4ss/output/*.usmap)");
        Console.WriteLine("    --filter REGEX        only process matching packages");
        Console.WriteLine("    --threads N           max parallelism, positive integer (default: CPU count)");
        Console.WriteLine("    --overwrite           re-export even when the output is up to date");
        Console.WriteLine("    --fail-on-error       exit non-zero when a command reports failures");
        Console.WriteLine("    --help, -h            print this help");
    }

    static string EnsureOodle()
    {
        if (!OperatingSystem.IsLinux())
            throw new InvalidOperationException(
                "Oodle pins cover Linux only (liboodle-data-shared.so); " +
                "refusing to fetch an unpinned library on this OS.");
        var path = Path.Combine(AppContext.BaseDirectory, OodleHelper.OodleFileName);
        // A pre-seeded file is verified BEFORE it is handed to CUE4Parse
        // (before any NativeLibrary.Load). A wrong-byte file fails here,
        // never inside the loader.
        if (File.Exists(path))
        {
            VerifyOodleFileOrThrow(path, preSeeded: true);
        }
        else
        {
            FetchOodleVerified(path);
        }
        OodleLibPath = path;
        OodleLibSha256 = Sha256File(path);
        return path;
    }

    static string Sha256File(string path)
    {
        using var stream = File.OpenRead(path);
        return Convert.ToHexString(SHA256.HashData(stream)).ToLowerInvariant();
    }

    // Fail-closed gate shared by the pre-seeded and freshly-fetched paths.
    static void VerifyOodleFileOrThrow(string path, bool preSeeded)
    {
        var origin = preSeeded ? "pre-seeded" : "fetched";
        long bytes;
        try { bytes = new FileInfo(path).Length; }
        catch (Exception e)
        {
            throw new InvalidOperationException(
                $"could not stat {origin} Oodle lib {path}: {e.Message}");
        }
        if (bytes != OodleLibBytes)
            throw new InvalidOperationException(
                $"Oodle lib size mismatch ({origin} {path}: {bytes} bytes, " +
                $"pinned {OodleLibBytes}); delete it and re-run to fetch the " +
                $"pinned OodleUE {OodleRelease} build, or pre-seed the pinned file.");
        var sha = Sha256File(path);
        if (!sha.Equals(OodleLibSha256Pinned, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException(
                $"Oodle lib sha256 mismatch ({origin} {path}: {sha}, " +
                $"pinned {OodleLibSha256Pinned}); delete it and re-run to fetch " +
                $"the pinned OodleUE {OodleRelease} build, or pre-seed the pinned file.");
    }

    // Download the pinned release zip to a private temp file, verify the zip
    // hash BEFORE unpacking, extract the single pinned entry to a temp file
    // beside the target, verify the lib, then atomic-rename into place.
    // CUE4Parse's OodleHelper fetch helper is deliberately NOT used: it
    // trusts any pre-existing file and hashes nothing before load.
    static void FetchOodleVerified(string path)
    {
        var dir = Path.GetDirectoryName(path) ?? AppContext.BaseDirectory;
        // Sonar S5445: Path.GetTempFileName() is predictable and races with
        // concurrent creators. Use an unguessable name and CreateNew (which
        // fails instead of following a planted file/symlink) so a hostile
        // temp dir fails closed instead of redirecting the download.
        var tmpZip = Path.Combine(Path.GetTempPath(), Path.GetRandomFileName());
        try
        {
            byte[] zipBytes;
            // Bounded, timed fetch: a redirect/error page must fail here with
            // a status error, not flow into the hash gate as a confusing
            // mismatch, and a hostile endpoint cannot balloon the download
            // past the cap before the zip hash rejects it.
            using (var http = new HttpClient { Timeout = TimeSpan.FromMinutes(2) })
            {
                http.MaxResponseContentBufferSize = 32 * 1024 * 1024;
                zipBytes = http.GetByteArrayAsync(OodleZipUrl).GetAwaiter().GetResult();
            }
            using (var fs = new FileStream(tmpZip, FileMode.CreateNew, FileAccess.Write, FileShare.None))
            {
                fs.Write(zipBytes, 0, zipBytes.Length);
            }
            var zipSha = Sha256File(tmpZip);
            if (!zipSha.Equals(OodleZipSha256, StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException(
                    $"Oodle zip sha256 mismatch ({OodleZipUrl}: {zipSha}, " +
                    $"pinned {OodleZipSha256}); refusing to unpack.");
            var tmpLib = Path.Combine(dir, ".oodle-fetch-" + Guid.NewGuid().ToString("N") + ".tmp");
            try
            {
                using (var zip = ZipFile.OpenRead(tmpZip))
                {
                    var entry = zip.GetEntry(OodleZipEntry)
                        ?? throw new InvalidOperationException(
                            $"Oodle zip has no entry {OodleZipEntry}; refusing to unpack.");
                    entry.ExtractToFile(tmpLib);
                }
                VerifyOodleFileOrThrow(tmpLib, preSeeded: false);
                // Fails if `path` appeared concurrently: never overwrite blindly.
                // A lost install race (destination now exists) falls through to
                // the final re-verification below, which fails closed if the
                // winner's file is NOT the pinned lib; other move errors throw.
                try { File.Move(tmpLib, path); }
                catch (IOException) when (File.Exists(path))
                {
                    try { if (File.Exists(tmpLib)) File.Delete(tmpLib); } catch { }
                }
            }
            catch
            {
                try { if (File.Exists(tmpLib)) File.Delete(tmpLib); } catch { }
                throw;
            }
        }
        finally
        {
            try { if (File.Exists(tmpZip)) File.Delete(tmpZip); } catch { }
        }
        // Re-hash the final path: the rename target is what gets loaded.
        VerifyOodleFileOrThrow(path, preSeeded: false);
    }
}

/// <summary>
/// Structured CLI usage failure (issue #132). Thrown by
/// <see cref="Opts.Parse"/> for a missing option value, a non-numeric or
/// non-positive <c>--threads</c>, an invalid <c>--filter</c> regex, or an
/// unknown flag; <see cref="Program.Main"/> prints the message plus usage
/// and exits non-zero. A mistyped flag must never crash (no
/// IndexOutOfRange, no FormatException) and must never be silently ignored.
/// </summary>
public sealed class UsageException : Exception
{
    public int ExitCode;
    public UsageException(string message, int exitCode = 2) : base(message) { ExitCode = exitCode; }
}

public sealed class Opts
{
    public string Game = Environment.GetEnvironmentVariable("TAT_GAME") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".local/share/Steam/steamapps/common/Thick As Thieves");
    public string Out = "extracted";
    public string? Usmap;
    public Regex? Filter;
    public int Threads = Environment.ProcessorCount;
    public bool Overwrite;
    public bool FailOnError;
    public bool ShowHelp;
    // Sprint Wave-3 W1: Blueprint ScriptBytecode is only deserialized when
    // the provider's ReadScriptData is set (CUE4Parse UStruct). The stock
    // extractor left it off, so every BP graph constant (turret flicker,
    // stamina costs, FOVBoost, ...) needed a separate TatDump pass.
    // --read-script-data opts the json/tables dumps into it; the JSON is
    // larger but consumers that read Properties are unaffected.
    public bool ReadScriptData;

    public static Opts Parse(string[] a)
    {
        var o = new Opts();
        string Take(int i, string flag, bool rejectFlagLike = false)
        {
            // Path options must not swallow the next flag as their value:
            // `probe --out --overwrite` is a missing value, not an output
            // root named "--overwrite", and `probe --out -h` must report a
            // missing value instead of sailing past help into Oodle init.
            // --filter is exempt: a regex can legitimately begin with a
            // hyphen. Anything else -- including other hyphen-prefixed
            // paths -- stays a valid value (`./-h` names that directory).
            if (i + 1 >= a.Length
                || (rejectFlagLike && IsFlagLike(a[i + 1])))
                throw new UsageException($"missing value for {flag}");
            return a[i + 1];
        }
        static bool IsFlagLike(string value) =>
            value.StartsWith("--", StringComparison.Ordinal) || value is "-h" or "-?";
        for (int i = 0; i < a.Length; i++)
        {
            switch (a[i])
            {
                case "--game": o.Game = Take(i, "--game", rejectFlagLike: true); i++; break;
                case "--out": o.Out = Take(i, "--out", rejectFlagLike: true); i++; break;
                case "--usmap": o.Usmap = Take(i, "--usmap", rejectFlagLike: true); i++; break;
                case "--filter":
                    var pattern = Take(i, "--filter"); i++;
                    try { o.Filter = new Regex(pattern, RegexOptions.IgnoreCase | RegexOptions.Compiled, TimeSpan.FromSeconds(2)); }
                    catch (ArgumentException e) { throw new UsageException($"invalid value for --filter: '{pattern}' ({e.Message})"); }
                    break;
                case "--threads":
                    var raw = Take(i, "--threads"); i++;
                    if (!int.TryParse(raw, out var n) || n < 1)
                        throw new UsageException($"invalid value for --threads: '{raw}' (expected a positive integer)");
                    o.Threads = n;
                    break;
                case "--overwrite": o.Overwrite = true; break;
                case "--fail-on-error": o.FailOnError = true; break;
                case "--read-script-data": o.ReadScriptData = true; break;
                case "--help":
                case "-h":
                case "-?":
                case "help": o.ShowHelp = true; break;
                default: throw new UsageException($"unknown option '{a[i]}'");
            }
        }
        o.Usmap ??= FindUsmap();
        return o;
    }

    static string? FindUsmap()
    {
        foreach (var d in new[] { "tools/ue4ss/output", "../ue4ss/output", "../../tools/ue4ss/output" })
            if (Directory.Exists(d)) { var f = Directory.GetFiles(d, "*.usmap").FirstOrDefault(); if (f != null) return f; }
        return null;
    }
}
