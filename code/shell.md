# Bash and PowerShell

A script glues commands together. When it passes about 100 lines, or needs real data structures,
rewrite it in Python or the repository's main language.

Both kinds of script:

- Can be run twice with the same result.
- Change nothing until their inputs are checked. Anything destructive has a dry run.
- Never print a secret or pass one on a command line, where every process can read it.
- Start with the license header and a comment that says what the script is for.

## Bash

**Set up:** copy [`.shellcheckrc`](../configs/shell/.shellcheckrc) and merge
[`editorconfig-shfmt.ini`](../configs/shell/editorconfig-shfmt.ini) into `.editorconfig`.

**Check:** `shellcheck <files> && shfmt --diff .`

- Quote every expansion. Use `[[ ... ]]` for tests and arrays for argument lists.
- Function braces go on their own line. `if` and `for` keep the layout shfmt gives them.
- Clean up temporary files with a `trap`.

```bash
#!/usr/bin/env bash
# Copyright (c) 2026 James Maes (KofTwentyTwo)
# SPDX-License-Identifier: MIT
#
# Copies finished backups to the second site.
set -euo pipefail

################################################################################
## Sends one backup, and leaves the original in place if the copy fails.
################################################################################
send_backup()
{
   local backup_file="$1"

   ##########################################################################
   # the link drops during the nightly window, so a partial copy is normal  #
   # and the next run picks up where it stopped.                            #
   ##########################################################################
   rsync --partial --append-verify "${backup_file}" "${BACKUP_TARGET:?}"
}

for backup_file in "${BACKUP_SOURCE:?}"/*.tar.zst; do
   send_backup "${backup_file}"
done
```

## PowerShell

**Set up:** PowerShell 7.4 or later. Copy
[`PSScriptAnalyzerSettings.psd1`](../configs/shell/PSScriptAnalyzerSettings.psd1).

**Check:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings ./PSScriptAnalyzerSettings.psd1 -EnableExit`

- The full house layout applies. The header comment is comment-based help.
- Use approved verbs, full command names and typed, validated parameters.
- Set `$PSNativeCommandUseErrorActionPreference`, so that a program that fails stops the script too.

```powershell
#Requires -Version 7.4
# Copyright (c) 2026 James Maes (KofTwentyTwo)
# SPDX-License-Identifier: MIT
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true



function Get-StaleBackup
{
   <#
   .SYNOPSIS
      Lists backups that are too old to restore from.
   #>
   [CmdletBinding()]
   param(
      [Parameter(Mandatory)]
      [ValidateNotNullOrEmpty()]
      [string] $Path,

      [ValidateRange(1, 365)]
      [int] $MaximumAgeInDays = 2
   )

   $oldestAllowed = (Get-Date).AddDays(-$MaximumAgeInDays)
   Get-ChildItem -LiteralPath $Path -File | Where-Object { $_.LastWriteTime -lt $oldestAllowed }
}
```
