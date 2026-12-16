# C and C++ profile

Apply the [Kingsrook coding standard](README.md) to native programs, libraries and C interfaces used by other languages. The [repository tier](../../policies/README.md#scope) determines which requirements apply. The profile makes the existing formatting, warning, input validation and testing rules concrete. Its additional design recommendations apply where a project uses the corresponding boundary.

## Build and analysis

**K22-CODE-CPP-01 (MUST)** Apply K22-CODE-01 through K22-CODE-09 to hand-written C, C++ and public headers. Run [clang-format and clang-tidy](../../configs/cpp) locally and in CI. Treat compiler warnings and project analyzer findings as errors. Use the production language mode, definitions and include paths when analyzing each translation unit.

*Why:* A permissive analysis build can miss an entire platform-specific branch. Formatting and compilation check different properties.

*Verified by:* A clean build with warnings as errors, `clang-format --dry-run --Werror` and clang-tidy with warnings promoted to errors. Review header comments, three blank lines between members and no repeated blank lines within a function. The formatter can preserve these conventions but cannot infer all three. Follow K22-CODE-02 for narrowly justified suppressions.

**K22-CODE-CPP-02 (SHOULD)** Record the compiler toolset, target architecture, SDK or sysroot, build generator, language levels and LLVM tools used by CI. Pin build inputs and verify downloaded archives against trusted digests. Provide a single build and test command from a clean checkout. For new CMake projects use checked-in presets, explicit standard levels and out-of-source builds.

*Why:* A native build can silently select a different ABI or header set on a second machine.

*Verified by:* Reproduce the build from the documented prerequisites and retain tool versions in the job output. On Windows, a CMake workflow preset can select the Visual Studio generator, x64 toolset, SDK, build configuration and CTest invocation.

## Native library boundaries

**K22-CODE-CPP-03 (SHOULD)** Prefer RAII and explicit ownership inside C++. For a shared library consumed across runtimes, document the calling convention, version negotiation, status values, object lifetime, thread safety and allocator ownership. Use a narrow C interface with opaque handles and explicit widths. Use `size_t` for native buffer sizes when the caller binds it at the target pointer width. Keep C++ exceptions, standard library types and allocation details inside the owning module.

*Why:* A caller built with another compiler or runtime cannot safely assume object layouts, exception handling or heap compatibility.

*Verified by:* Compile a C consumer of the published header and link it to the actual library. Exercise mismatched versions, initialization, normal calls, error paths and teardown. A managed client also tests its real interop declarations. Record incompatible ABI changes in an [architecture decision](../../templates/adr.md).

**K22-CODE-CPP-04 (MUST)** Apply K22-CODE-22 before dereferencing buffers or changing state. Document whether each count means bytes, elements or frames. Define null and zero-length behavior, validate sizes without overflow and specify what remains valid on failure.

*Why:* The expression `frames * channels` can wrap before a capacity check. For a fixed positive channel count, compare `frames` with `capacity_in_samples / channels` first. The caller remains responsible for the actual extent and lifetime of the storage.

*Verified by:* Test empty input, exact fit, one element short, maximum representable counts and sentinel values around valid storage. Check output and state after a rejected call. Never manufacture dangling pointers to test a contract that forbids them.

## Time-sensitive paths

**K22-CODE-CPP-05 (SHOULD)** Separate portable computation from host I/O. For a callback with a deadline, establish the budget, prepare storage before use and keep blocking work, allocation, logging, file access and device enumeration off the callback. Define overload and shutdown behavior.

*Why:* An unpredictable wait can exceed a deadline even when the average processing cost is low.

*Verified by:* Inspect the callback path, exercise an overloaded producer, and report timing, missed deadlines and resource use on target hardware. Where offline computation is promised, test the host without the optional device. Distinguish emulation from native hardware results.

## Test evidence

**K22-CODE-CPP-06 (SHOULD)** Exercise the shipped boundary in addition to unit tests. Use checks that stay active in optimized builds. For deterministic processing, compare the same input across irregular block sizes, resets and independent instances. Use exact comparison when the contract guarantees it and document tolerances otherwise.

*Why:* Single-block tests can miss state leakage, dropped frames and disabled assertions.

*Verified by:* Run the [testing standard](../testing.md) against the actual artifacts. Collect line coverage with symbols and reliable source mapping, preferably in a separate unoptimized build. Fail a required coverage check when its report or expected production module is missing. Report core and adapter coverage separately. Keep [security scanning](../ci-cd.md) and parser fuzzing obligations independent of clang-tidy.
