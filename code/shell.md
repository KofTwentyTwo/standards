# Bash and PowerShell

A script glues commands together. When it passes about 100 lines, or needs real data structures,
rewrite it in Python or the repository's main language.

## Which shell

People type in zsh. **Scripts and agents use bash.** The two look alike and behave differently: zsh doesn't
split an unquoted variable, stops when a wildcard matches nothing, counts arrays from 1, and refuses to
set a variable called `status`.

- Start every script with `#!/usr/bin/env bash` and run it as a program: `./tools/send.sh`. Never run it
  with `zsh`, and never `source` it from a zsh prompt.
- On an agent host, bash is the login shell of the agent's account. Where an agent runs under a person's
  account, set the shell in the agent's own settings. For Claude Code that is `CLAUDE_CODE_SHELL`.
- If a tool still starts zsh, hand bash anything longer than one plain command: `bash -c '...'`, or
  `bash <<'EOF'` for several lines.
- The bash that comes with a Mac is version 3.2, from 2007. Install bash 5 and put it first in the path.
- A script never depends on anybody's `.zshrc`.

On Windows, scripts are PowerShell 7. Bash there is only for a script shared with Linux or a Mac.

## Every script

- Can be run twice with the same result.
- Change nothing until their inputs are checked. Anything destructive has a dry run.
- Never print a secret or pass one on a command line, where every process can read it.
- Start with the license header and a box that says what the script is for.

## Bash

**Set up:** copy [`.shellcheckrc`](../configs/shell/.shellcheckrc) and merge
[`editorconfig-shfmt.ini`](../configs/shell/editorconfig-shfmt.ini) into `.editorconfig`.

**Check:** `shellcheck <files> && shfmt --diff .`

- Quote every expansion. Use `[[ ... ]]` for tests and arrays for argument lists.
- Function braces go on their own line. `if` and `for` keep the layout shfmt gives them.
- Clean up temporary files with a `trap`.

```bash
#!/usr/bin/env bash
################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################

###############################################
# Copies finished backups to the second site. #
###############################################
set -euo pipefail

#########################################################################
# Sends one backup, and leaves the original in place if the copy fails. #
#########################################################################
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

- The full house layout applies. Header comments are flower boxes, not comment-based help.
- Use approved verbs, full command names and typed, validated parameters.
- Set `$PSNativeCommandUseErrorActionPreference`, so that a program that fails stops the script too.

```powershell
#Requires -Version 7.4
################################################
# Copyright (c) 2026 James Maes (KofTwentyTwo) #
# SPDX-License-Identifier: MIT                 #
################################################
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true



###################################################
# Lists backups that are too old to restore from. #
###################################################
function Get-StaleBackup
{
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
