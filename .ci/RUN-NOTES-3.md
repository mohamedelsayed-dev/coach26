# Run 3 trigger note

Run 2 (50346237703) compiled and linked the game module, then stopped on my own
filename check, which looked for `UnrealEditor-RematchLike.so` while the linker
writes `libUnrealEditor-RematchLike.so`.

This push exists only to trigger run 3. It changes no workflow logic; the
workflow and verifier on this branch are the versions covered by the offline
fixtures.

What is different in run 3:
- the module check no longer guesses a filename. `ci/.ci/ue_verify_editor.py module`
  requires the engine manifest (`UnrealEditor.modules`) and UBT's receipt
  (`RematchLikeEditor.target`) to name the module, the named file to exist, to be
  an ELF shared object, to be more than a stub, and to contain the module name.
- the editor runs under `strace -f -e trace=openat`, and the verifier accepts the
  load only on an openat that returned a file descriptor. A line ending in
  `-1 ENOENT` is a failed open and fails the check.
- the verifier prints one `EVIDENCE:` line. Without a positive module-init log
  line it says the evidence is editor-open plus module file access, and
  explicitly not a startup callback or gameplay.

Same public characters baseline, no APK, no cook, no package, main untouched.
