# Run 2 trigger note

Run 1 (50337590924) streamed all 331,432 members and proved the exec-bit fix on the
real archive, then stopped at the tool gate because the gate looked for the Linux
toolchain at a UE 5.4-era path.

This push exists only to trigger run 2, which uses the corrected extractor and the
corrected canary. The workflow file itself is unchanged by this commit, so what runs
is byte-identical to the tested workflow.

What changed since run 1:
- the tool gate now looks for clang and ld.lld at the path the archive actually
  carries: Engine/Extras/ThirdPartyNotUE/SDKs/HostLinux/Linux_x64/
  v26_clang-20.1.8-rockylinux8/x86_64-unknown-linux-gnu/bin/
- a missing compiler is fatal again, not a warning
- the canary now extracts ispc plus that toolchain bin directory and spawns all
  three tools before the 44 GB stream starts, so a compiler problem fails in about
  two minutes instead of after the whole download

No APK, no cook, no package, no main-branch change.
