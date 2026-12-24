# string-copy-hint

Source of `../index.html`: a nimib page about a local Nim 2.2.4 patch that adds an opt-in `StringCopy` hint.

- `stringcopy.patch`, `build.sh`: the patch and how to build the patched compiler (`sh build.sh <nim-2.2.4 source>`).
- `parrot/`: the two example programs.
- `run.sh <patched nim source>`: writes `data/` (the hints and the programs' output) with the patched compiler.
- Page: `sh deps.sh && nim r -d:nimibQuiet index.nim` (Nim 2.2.4, libpcre3), then the post-build tools of AGENTS.md.
- Artifact: https://claude.ai/artifact/9gKNcKMtQLhsFsSuYR5T1L (slug 46467055-a4f6-4020-a495-a8d0772817bb); republish there.
