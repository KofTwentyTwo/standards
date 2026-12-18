#Requires -Version 7.4
<#
.SYNOPSIS
Check the published hardware index and exercise the review command on temporary files.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

<#
.SYNOPSIS
Verify each rule has a reason, evidence and exactly one open row at the documented stage.
#>
function Test-ProfileCoverage
{
   [CmdletBinding()]
   param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string[]] $Index)

   $seen = @{}
   foreach($profileName in 'README', 'pcb', 'electrical', 'industrial-design')
   {
      $section = ''
      $lines = @(Get-Content -LiteralPath "$PSScriptRoot/../standards/hardware/$profileName.md")
      for($i = 0; $i -lt $lines.Count; $i++)
      {
         if($lines[$i].StartsWith('## '))
         {
            $section = $lines[$i].Substring(3)
         }

         if(-not $lines[$i].StartsWith('**K22-'))
         {
            continue
         }

         if($lines[$i] -cnotmatch '^\*\*(K22-(?:HW|PCB|EE|ID)-\d{2}) \(SHOULD\)\*\* \S' -or
            $lines[$i + 1] -cnotmatch '^\*Why:\* \S' -or
            $lines[$i + 2] -cnotmatch '^\*Verified by:\* \S')
         {
            throw "Incomplete requirement in $profileName at line $($i + 1)"
         }

         $id = $lines[$i].Split(' ')[0].TrimStart('*')
         $seen.Add($id, $section)
         if($section -cnotin 'Prototype', 'Power', 'Qualification', 'Production' -or
            @($Index -clike "| $id | $section | * | Open | - |").Count -ne 1)
         {
            throw "Missing or incorrect review row for $id"
         }
      }
   }

   if($seen.Count -ne $Index.Count -or $seen.Count -eq 0)
   {
      throw 'Unexpected review rows'
   }

   Write-Output "PASS coverage of $($seen.Count) hardware requirements"
}



<#
.SYNOPSIS
Require the checker to accept a fixture or reject it for the specified reason.
#>
function Test-ReviewResult
{
   [CmdletBinding()]
   param(
      [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string] $Document,
      [ValidateNotNullOrEmpty()][string] $Stage = 'Production',
      [string] $Reason = ''
   )

   Set-Content -LiteralPath $reviewFile -Value $Document -Encoding utf8NoBOM
   try
   {
      & "$PSScriptRoot/Test-HardwareReview.ps1" -ManifestPath $manifestFile -ReviewPath $reviewFile -Through $Stage | Out-Null
   }
   catch
   {
      if($Reason -eq '' -or -not $_.Exception.Message.Contains($Reason))
      {
         throw
      }
      return
   }

   if($Reason -ne '')
   {
      throw "Expected a hold for $Reason"
   }
}

$starter = Get-Content -LiteralPath "$PSScriptRoot/../templates/hardware/review.md" -Raw
$index = @($starter -split '\r?\n' -clike '| K22-*')
Test-ProfileCoverage -Index $index
$checker = (Resolve-Path -LiteralPath "$PSScriptRoot/Test-HardwareReview.ps1").Path
$tree = (Get-Command $checker).ScriptBlock.Ast
$statements = $tree.FindAll({
      param($node)
      $node -is [System.Management.Automation.Language.StatementAst] -and
      $node -isnot [System.Management.Automation.Language.FunctionDefinitionAst]
   }, $true)
$locations = $statements.Extent.StartLineNumber | Sort-Object -Unique
$points = Set-PSBreakpoint -Script $checker -Line $locations -Action { continue }
$fixture = [System.IO.Directory]::CreateTempSubdirectory('hardware-review-')
$manifestFile = Join-Path $fixture.FullName 'build.txt'
$reviewFile = Join-Path $fixture.FullName 'review.md'
try
{
   Set-Content -LiteralPath $manifestFile -Value 'Fixture revision A'
   $hash = (Get-FileHash -LiteralPath $manifestFile -Algorithm SHA256).Hash.ToLowerInvariant()
   $review = $starter.Replace('Manifest SHA-256 = -', "Manifest SHA-256 = $hash")
   $complete = $review.Replace('| Open | - |', '| Evidence | REF-1 |')
   Test-ReviewResult -Document $complete
   Test-ReviewResult -Document $review -Stage Prototype -Reason 'K22-HW-01 Open'
   Test-ReviewResult -Document $starter -Reason 'manifest digest'
   Test-ReviewResult -Document "$complete`nManifest SHA-256 = $hash" -Reason 'manifest digest'
   Test-ReviewResult -Document "$complete`n$($index[0])" -Reason 'number of review rows'
   Test-ReviewResult -Document ($complete.Replace('K22-ID-01', 'K22-EE-01')) -Reason 'altered row'
   Test-ReviewResult -Document ($complete.Replace('Prototype |', 'Production |')) -Reason 'altered row'
   Test-ReviewResult -Document ($complete.Replace('REF-1 |', 'REF-1 | extra |')) -Reason 'invalid cells'
   Test-ReviewResult -Document ($complete.Replace('REF-1 |', '- |')) -Reason 'missing record'
   Test-ReviewResult -Document ($complete.Replace('| Evidence |', '| PASS |')) -Reason 'invalid state'
   Test-ReviewResult -Document ($complete.Replace('| Evidence |', '| NA |')) -Reason 'missing rationale'
   Test-ReviewResult -Document ($complete.Replace('Evidence | REF-1', 'NA | E1 - absent'))
   Test-ReviewResult -Document ($complete.Replace('Evidence | REF-1', 'Departure | ADR-1 - justified'))

   $previous = @{
      Power         = 'Prototype'
      Qualification = 'Power'
      Production    = 'Qualification'
   }
   foreach($row in $index)
   {
      $cells = $row.Split(' | ')
      $due = $cells[1]
      $filled = $row.Replace('Open | -', 'Evidence | REF-1')
      $blocked = $complete.Replace($filled, $row.Replace('Open | -', 'Blocked | TEST-1'))
      Test-ReviewResult -Document $blocked -Stage $due -Reason "$($cells[0].Substring(2)) Blocked"
      Test-ReviewResult -Document ($complete.Replace($filled, '')) -Reason 'number of review rows'
      if($previous.ContainsKey($due))
      {
         Test-ReviewResult -Document $blocked -Stage $previous[$due]
      }
      if($due -ne 'Production')
      {
         Test-ReviewResult -Document $blocked -Reason 'Blocked'
      }
   }

   Test-ReviewResult -Document ('x' * 1048577) -Reason '1 MiB'
   Test-ReviewResult -Document ($complete.Replace('| Evidence | REF-1', '| Departure | ADR-2')) -Reason 'missing rationale'
   Test-ReviewResult -Document ($complete.Replace('K22-ID-01', 'K22-ID-99')) -Reason 'altered row'
   Test-ReviewResult -Document ($complete.Replace('REF-1 |', 'pending |')) -Reason 'missing record'
   Set-Content -LiteralPath $manifestFile -Value 'Fixture revision B'
   Test-ReviewResult -Document $complete -Reason 'manifest digest'
   Clear-Content -LiteralPath $manifestFile
   Test-ReviewResult -Document $complete -Reason 'nonempty manifest'
   Write-Output 'PASS review stages, evidence, omissions, mutations and manifest changes'

   $missed = @($points | Where-Object HitCount -EQ 0)
   $covered = $points.Count - $missed.Count
   $logic = $tree.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Get-ReviewHold' }, $true)
   $logicLines = $logic.Extent.StartLineNumber..$logic.Extent.EndLineNumber
   if($covered -lt 0.8 * $points.Count -or ($missed | Where-Object { $_.Line -in $logicLines }))
   {
      throw "Hardware review coverage below threshold. Uncovered statement lines $($missed.Line -join ', ')"
   }
   Write-Output "PASS hardware checker statement lines $covered/$($points.Count), all decision logic covered"
}
finally
{
   $points | Remove-PSBreakpoint
   Remove-Item -LiteralPath $manifestFile, $reviewFile -ErrorAction SilentlyContinue
   Remove-Item -LiteralPath $fixture.FullName
}
