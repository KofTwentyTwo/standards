# C and C++ tools

Implements the [native profile](../../standards/coding/cpp.md). Copy [`.clang-format`](.clang-format), [`.clang-tidy`](.clang-tidy) and the shared [`.editorconfig`](../editorconfig/.editorconfig) into the repository root. The configurations were exercised with LLVM 22.1.3 on Windows x64. Record the version used by your project.

## Integration

Format hand-written headers and source files. The formatter uses three spaces, Allman braces, no space before control parentheses and no column limit. It preserves up to three blank lines for member separation. Review placement and banner comments separately.

Analyze each C and C++ translation unit with its actual compile flags. The configuration checks all non-system headers and promotes findings to errors. Prefer a compilation database where supported. On Visual Studio generators, pass the corresponding include directories, definitions, target and language level after `--`. Analyze a public C header from both a C client and the implementation.

```powershell
clang-format --dry-run --Werror include/library.h src/library.cpp tests/client.c
clang-tidy -p out/build src/library.cpp tests/client.c
clang-tidy src/library.cpp -- -Iinclude -DLIBRARY_BUILD -std=c++20
clang-tidy tests/client.c -- -Iinclude -std=c17
```

Use either the compilation database command or the two explicit invocations. Check that new translation units join the same checks. Apply the [warning and generated code rules](../../standards/coding/README.md) to any exceptions.

## Verify the configuration

Run this PowerShell 7 example from the standards root. The first fixture has a layout error. The second is a valid declaration with a redundant nested `sizeof`. The clean sources exercise both language modes. Negative tests check the expected diagnostic so a missing tool or malformed configuration cannot masquerade as success.

```powershell
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$fixture = [IO.Directory]::CreateTempSubdirectory('native-profile-')
Copy-Item -LiteralPath configs/cpp/.clang-format, configs/cpp/.clang-tidy -Destination $fixture.FullName
Push-Location $fixture.FullName
try
{
   "int   value;`n" | Set-Content -NoNewline -LiteralPath check.c
   $result = clang-format --dry-run --Werror check.c 2>&1
   if($LASTEXITCODE -eq 0 -or "$result" -notmatch 'clang-format-violations')
   {
      throw "Layout check failed to detect the fixture. $result"
   }
   "int value = sizeof(sizeof(int));`n" | Set-Content -NoNewline -LiteralPath check.cpp
   $result = clang-tidy check.cpp -- -std=c++20 2>&1
   if($LASTEXITCODE -eq 0 -or "$result" -notmatch 'bugprone-sizeof-expression')
   {
      throw "Analysis failed to detect the fixture. $result"
   }
   $PSNativeCommandUseErrorActionPreference = $true
   "int value;`n" | Set-Content -NoNewline -LiteralPath check.c, check.cpp
   clang-format --dry-run --Werror check.c check.cpp
   clang-tidy check.c -- -std=c17
   clang-tidy check.cpp -- -std=c++20
}
finally
{
   Pop-Location
   foreach($name in 'check.c', 'check.cpp', '.clang-format', '.clang-tidy')
   {
      $path = Join-Path $fixture.FullName $name
      if(Test-Path -LiteralPath $path)
      {
         Remove-Item -LiteralPath $path
      }
   }
   Remove-Item -LiteralPath $fixture.FullName
}
```
