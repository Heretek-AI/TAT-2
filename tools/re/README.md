# tools/re — custom RE tools/scripts from the UE5.5 validation campaign

Provenance: these sources were built during the fresh RE-validation rounds
(`docs/re_validation/_fresh_final_evidence*.md`) in a scratch workspace and are
now kept in-tree so the results are reproducible without that scratch tree.
All machine-local absolute paths from the scratch copies were replaced with
CLI arguments or environment/property defaults. **Binaries, the Ghidra
project database, extracted game assets, and third-party vendor checkouts are
never committed** (see "Not included" below); `tools/**/bin|obj` stay ignored.

| Path | What it does | Source (scratch original) |
|---|---|---|
| `tat_dump/` | Dump UE5.5 package exports + readable Kismet `ScriptBytecode` for named assets (JSON + `.bytecode.txt`). This recovered the BP graph legs in evidence12. | `TatDump/Program.cs` |
| `shader_archive/entry_slice.py` | Slice raw compressed entries out of a v2 `FSerializedShaderArchive` by entry-table decode (Offset/Size/UncompressedSize/Frequency). | `msky2.py` |
| `shader_archive/oodle_decompress/` | Oodle-Kraken decompress sliced entries to `UncompressedSize` (OodleSharp); verify written length + DXBC magic. | `oodle_test/Program.cs` |
| `shader_archive/cue4parse_probe/` | Probe CUE4Parse-native archive parse/decompress path (documents why it fails on Offset-permuted archives; kept as the negative control). | `msky_harness/Program.cs` |
| `shader_archive/dxbc_walk.py` | Structural walk of a (compressed-slice) shader blob: FourCC scan, DXIL header words, strings, float-candidate scan. | `dxil_leaf2/walk2.py` |
| `shader_archive/dxbc_oracle.py` | Bounded dxv-oracle candidate trials (container/BC reconstruction hypotheses) with a positive control. | `msky8/oracle.py` |
| `shader_archive/rebuild_dxbc.py` | FourCC-span DXBC rebuilds + dxv verdicts per variant. | `msky_extract/dxil4/rebuild.py` |
| `fetch_dxc.sh` | Install pinned Microsoft DXC `v1.10.2611` Linux tarball into gitignored `tools/bin/dxc/`, SHA-256 verified before/after (modelled on `tools/fetch_vgmstream.sh`). | `dxil_tools_pkg/linux_dxc.tar.gz` |
| `native/pe_slots.py` | Offline PE section walk: resolve StateTree vtable-slot roots to distinct targets + first bytes. | `st_slots6/pe_walk.py` |
| `ghidra_scripts/*.java` | Batch-decompile scripts run via one shared `-noanalysis -readOnly` `analyzeHeadless` project (door/StateTree/native closure). Output paths now come from `-Dtat.re.logs=…` (default `/tmp/tat-re-logs`). | `ghidra_door/scripts/*.java` |

## Usage sketches

```bash
# DXC validation/disassembly oracle (dxv + dxc -dumpbin)
tools/re/fetch_dxc.sh   # verifies pins, installs to tools/bin/dxc/

# 1) slice compressed ShaderArchive entries, 2) Oodle-decompress, 3) validate/disassemble
python3 tools/re/shader_archive/entry_slice.py <archive.ushaderbytecode> <outdir> 3297 3299 3300
dotnet run --project tools/re/shader_archive/oodle_decompress -- \
    <outdir>/entry3297.comp 7539 <outdir>/entry3297.dxil   # repeat per entry
# Decompressed stream layout: [UE prefix][DXBC container][reflection tail].
# Slice the container (from the DXBC magic, header-length bytes) before dxv:
python3 -c "import struct,pathlib; b=pathlib.Path('<outdir>/entry3297.dxil').read_bytes(); \
o=b.find(b'DXBC'); n=struct.unpack_from('<I',b,o+24)[0]; \
pathlib.Path('<outdir>/entry3297.dxbc').write_bytes(b[o:o+n])"
tools/bin/dxc/bin/dxv <outdir>/entry3297.dxbc
tools/bin/dxc/bin/dxc -dumpbin <outdir>/entry3297.dxbc    # -Fc needs text input; -dumpbin disassembles

# Export Kismet bytecode for specific assets
dotnet run --project tools/re/tat_dump -- <paksDir> <usmap> <outDir> <assetPath> [...]

# Ghidra batch (single shared project; never parallel full analyses)
analyzeHeadless <projectDir> <projectName> -process TAT-Win64-Shipping.exe \
    -noanalysis -readOnly -Dtat.re.logs=<logDir> \
    -scriptPath tools/re/ghidra_scripts -postScript FinalEvidence12ST.java
```

## Not included (deliberately)

- **CUE4Parse vendor checkout** (scratch tree, ~156 MB): `tat_dump` and
  `cue4parse_probe` reference the pinned NuGet package
  `CUE4Parse 1.2.2.202612`, exactly like `tools/tat-extract/`.
- **DXC binaries** (~35 MB): install via `fetch_dxc.sh` (SHA-256 pinned).
- **Ghidra project database + logs, extracted assets, generated dumps**:
  scratch/`extracted/`-only, gitignored, never committed.
- Ad-hoc recount/render helpers from earlier rounds (`/tmp/opencode/*gen*.py`):
  one-off report generators, superseded by the in-domain counts in
  `docs/re_validation/`; not durable tools.
