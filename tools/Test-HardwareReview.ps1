#Requires -Version 7.4
<#
.SYNOPSIS
Check the hardware review index for a specific build and stage.
.DESCRIPTION
Run from a trusted standards checkout. Supply the actual build manifest and a
separate copy of the review. Only the manifest digest and index are checked.
The evidence itself and the decision remain with the human reviewer.
.EXAMPLE
./tools/Test-HardwareReview.ps1 -ReviewPath review.md -ManifestPath build.txt -Through Power
.EXAMPLE
./tools/Test-HardwareReview.ps1 -SelfTest
#>
[CmdletBinding(DefaultParameterSetName = 'Review')]
param(
   [Parameter(Mandatory, ParameterSetName = 'Review')]
   [ValidateNotNullOrEmpty()]
   [string] $ReviewPath,

   [Parameter(Mandatory, ParameterSetName = 'Review')]
   [ValidateNotNullOrEmpty()]
   [string] $ManifestPath,

   [Parameter(Mandatory, ParameterSetName = 'Review')]
   [ValidateSet('Prototype', 'Power', 'Qualification', 'Production')]
   [string] $Through,

   [Parameter(Mandatory, ParameterSetName = 'Test')]
   [switch] $SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$stages = @('Prototype', 'Power', 'Qualification', 'Production')
$template = Get-Content -LiteralPath "$PSScriptRoot/../templates/hardware/review.md" -Encoding utf8
$expected = @($template -clike '| K22-*')

<#
.SYNOPSIS
Return reasons to hold a review. Take the ID, stage and label from the pinned template.
#>
function Get-ReviewHold
{
   [CmdletBinding()]
   [OutputType([string])]
   param(
      [Parameter(Mandatory)][AllowEmptyString()][string[]] $Lines,
      [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{64}$')][string] $Digest,
      [Parameter(Mandatory)][ValidateSet('Prototype', 'Power', 'Qualification', 'Production')][string] $Stage
   )

   $hashLines = @($Lines -clike 'Manifest SHA-256*')
   if($hashLines.Count -ne 1 -or $hashLines[0] -cne "Manifest SHA-256 = $Digest")
   {
      'Missing, duplicate or stale manifest digest'
   }

   $rows = @($Lines -cmatch '^\s*\|\s*K22-')
   if($rows.Count -ne $expected.Count -or $expected.Count -eq 0)
   {
      'Wrong number of review rows'
      return
   }

   $stageName = @($stages -eq $Stage)[0]
   $due = $stages[0..[array]::IndexOf($stages, $stageName)]
   for($i = 0; $i -lt $expected.Count; $i++)
   {
      $columns = $expected[$i].Split(' | ')
      $id = $columns[0].Substring(2)
      $prefix = ($columns[0..2] -join ' | ') + ' | '
      $row = $rows[$i]
      if(-not $row.StartsWith($prefix, [StringComparison]::Ordinal) -or -not $row.EndsWith(' |', [StringComparison]::Ordinal))
      {
         "$id missing or altered row"
         continue
      }

      $entry = $row.Substring($prefix.Length).Split(' | ')
      if($entry.Count -ne 2 -or $entry[1] -notmatch '^[^|]+ \|$')
      {
         "$id invalid cells"
         continue
      }

      $state = $entry[0]
      $record = $entry[1].TrimEnd('|').Trim()
      if($state -cin 'Open', 'Blocked')
      {
         if($columns[1] -cin $due)
         {
            "$id $state"
         }
      }
      elseif($state -cnotin 'Evidence', 'NA', 'Departure' -or $record -match '^(-|pending|tbd|none)?$')
      {
         "$id invalid state or missing record"
      }
      elseif($state -cne 'Evidence' -and $record -notmatch '^\S+ - \S.*$')
      {
         "$id missing rationale"
      }
   }
}

if($PSCmdlet.ParameterSetName -eq 'Test' -and $SelfTest.IsPresent)
{
   & "$PSScriptRoot/Test-HardwareReview.SelfTest.ps1"
   return
}

if((Get-Item -LiteralPath $ReviewPath).Length -gt 1MB -or (Get-Item -LiteralPath $ManifestPath).Length -eq 0)
{
   throw 'Use a review up to 1 MiB and a nonempty manifest.'
}

$digest = (Get-FileHash -LiteralPath $ManifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
$lines = Get-Content -LiteralPath $ReviewPath -Encoding utf8
$holds = @(Get-ReviewHold -Lines $lines -Digest $digest -Stage $Through)
if($holds.Count -gt 0)
{
   throw ("HOLD through $Through`n" + ($holds -join "`n"))
}

Write-Output "Index complete through $Through. Human review of records and authorization still required."
