// tat-extract: dumps Thick As Thieves content from the user's own Steam install.
// Usage: tat-extract <command> [--game DIR] [--out DIR] [--usmap FILE] [--filter REGEX] [--fail-on-error]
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
        if (args.Length == 0) { Console.WriteLine("usage: tat-extract <probe|list|json|tables|textures|meshes|anims|levels|audio|raw|cubemaps|nav|selftest-face-mean|all> [opts]"); return 1; }
        // No pak mount / Oodle / game access for the pure face-mean regression.
        if (args[0] == "selftest-face-mean") return Exporter.SelfTestFaceMean();
        var opt = Opts.Parse(args.Skip(1).ToArray());
        OodleHelper.Initialize(EnsureOodle());
        var provider = new DefaultFileProvider(Path.Combine(opt.Game, "TAT/Content/Paks"), SearchOption.TopDirectoryOnly,
            new VersionContainer(EGame.GAME_UE5_5));
        if (opt.Usmap != null && File.Exists(opt.Usmap)) provider.MappingsContainer = new FileUsmapTypeMappingsProvider(opt.Usmap);
        else Console.Error.WriteLine("WARNING: no usmap; unversioned packages will fail");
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
                default: Console.Error.WriteLine("unknown " + c); return 1;
            }
        }
        ex.Report();
        // `--fail-on-error`: a command that reports fail>0 (e.g. every package
        // hit a MappingException) must not exit 0. Existing commands keep the
        // old status unless they opt in.
        return opt.FailOnError && ex.FailCount > 0 ? 1 : 0;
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

public sealed class Opts
{
    public string Game = Environment.GetEnvironmentVariable("TAT_GAME") ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".local/share/Steam/steamapps/common/Thick As Thieves");
    public string Out = "extracted";
    public string? Usmap;
    public Regex? Filter;
    public int Threads = Environment.ProcessorCount;
    public bool Overwrite;
    public bool FailOnError;

    public static Opts Parse(string[] a)
    {
        var o = new Opts();
        for (int i = 0; i < a.Length; i++)
        {
            switch (a[i])
            {
                case "--game": o.Game = a[++i]; break;
                case "--out": o.Out = a[++i]; break;
                case "--usmap": o.Usmap = a[++i]; break;
                case "--filter": o.Filter = new Regex(a[++i], RegexOptions.IgnoreCase | RegexOptions.Compiled, TimeSpan.FromSeconds(2)); break;
                case "--threads": o.Threads = int.Parse(a[++i]); break;
                case "--overwrite": o.Overwrite = true; break;
                case "--fail-on-error": o.FailOnError = true; break;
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
