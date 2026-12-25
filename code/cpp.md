# C, C++ and shaders

**Set up:** CMake with checked-in presets, an explicit language standard and builds outside the source
tree. Pin the compiler and SDK used in CI. Copy [`.clang-format`](../configs/cpp/.clang-format) and
[`.clang-tidy`](../configs/cpp/.clang-tidy).

**Check:** `cmake --workflow --preset ci`, which configures, builds with warnings as errors, runs
clang-tidy and runs the tests.

## Rules

- The full house layout applies, banner comments included, in headers as well as sources.
- Own everything with RAII: smart pointers, containers, scoped locks. No bare `new` or `delete`.
- A function that takes a buffer takes its size, says whether that counts bytes, elements or frames,
  and says what null and zero mean. Check sizes for overflow before using them.
- Use fixed-width types in files, protocols and public interfaces.
- Run the tests with the address and undefined-behavior sanitizers, and the thread sanitizer where
  there are threads.
- Tests use CTest and cover the optimized build that ships.

## A library other languages call

Expose a small C interface: opaque handles, explicit sizes, status codes. Document who frees what,
which threads may call, and how versions are checked. No C++ exception or standard library type
crosses it.

## Code with a deadline

An audio or driver callback does arithmetic and nothing else. Allocate before it starts, and do no
locking, logging, file work or device lookup inside it. State the time budget. Decide what happens
when it runs late. Test with uneven block sizes and restarts.

## Shaders

- HLSL and Metal follow the same layout, names, headers and comments.
- State the space and unit of every input: pixels, normalized, linear or sRGB.
- Keep structures shared with the CPU in one header, with their padding written out.
- Compile every shader in CI, and compare a rendered test image within a stated tolerance.
