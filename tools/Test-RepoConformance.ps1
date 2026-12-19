#Requires -Version 7.2
<#
.SYNOPSIS
    Checks a repository against the KofTwentyTwo repository and CI/CD standards.

.DESCRIPTION
    Evaluates automatable requirements in standards/repository.md (K22-REPO-*),
    standards/ci-cd.md (K22-CI-*), and the K22-TEST-25 fuzzing scope record, printing
    one row per requirement:

        PASS      the requirement is met
        FAIL      a MUST is not met (or a SHOULD, reported as WARN instead)
        WARN      a SHOULD is not met, or a MUST needs a human look
        EXCEPTED  the requirement fails but an open exception in
                  exceptions/register.md covers this repository
        N/A       does not apply to this repository
        UNKNOWN   could not be determined (missing token scope, API unavailable,
                  tool not installed); never fails the run but should be resolved
        REVIEW    verified by a person, not by this tool

    The checker is forge-aware. Gitea on git.kof22.com is the canonical forge; GitHub
    stays supported for repositories still hosted there. The forge comes from -Forge
    or, by default, from the local clone's `origin` remote (git.kof22.com is Gitea,
    github.com is GitHub; GitHub when there is no clone to read).

    Static checks read a local clone (-LocalPath) or, without one, the repository
    contents through the forge API. Workflows are read from both `.gitea/workflows/`
    and `.github/workflows/`. GitHub settings checks call the GitHub API through the
    `gh` CLI with your login; Gitea settings checks call the Gitea API with the token
    in the GITEA_TOKEN environment variable. Both are read-only. Without a Gitea token,
    or when the Gitea API cannot be reached, the Gitea settings rows are UNKNOWN (never
    a failure, and never a GitHub `gh api` error). Some settings need admin access to
    the repository; when the token cannot read them the row is UNKNOWN.

    Detected project types (for example Kotlin/Gradle from `*.kt` or
    `build.gradle.kts`) are printed with the results and included in -Json output.

    Exit code: 1 when any MUST requirement fails (EXCEPTED and UNKNOWN do not count),
    otherwise 0.

.PARAMETER Repository
    owner/name on the forge (Gitea or GitHub). Required unless -StaticOnly is used
    with -LocalPath.

.PARAMETER LocalPath
    Path to a local clone. Static checks use it instead of the API.

.PARAMETER StaticOnly
    Skip every forge API call; check only files. Used by CI without admin scope.

.PARAMETER Forge
    Auto (default), Gitea, or GitHub. Auto reads the local clone's origin remote.

.PARAMETER GiteaUrl
    Base HTTPS URL of the Gitea forge. Defaults to https://git.kof22.com. The token
    is read from the GITEA_TOKEN environment variable and is never printed.

.PARAMETER StandardsPath
    Root of the KofTwentyTwo/standards checkout, for the exception register and
    MAINTAINERS.md. Defaults to the repository containing this script.

.PARAMETER Json
    Emit results as JSON instead of a table.

.PARAMETER SelfTest
    Run the checker's own unit tests and exit.

.PARAMETER LoadHelpers
    Load pure parser helpers for the fuzz harness without checking a repository.

.EXAMPLE
    ./tools/Test-RepoConformance.ps1 -Repository KofTwentyTwo/AppKit -LocalPath ../AppKit

.EXAMPLE
    ./tools/Test-RepoConformance.ps1 -LocalPath . -StaticOnly

.EXAMPLE
    $env:GITEA_TOKEN = '<read-only token>'
    ./tools/Test-RepoConformance.ps1 -Repository QRun-IO/qqq-android -LocalPath ../qqq-android -Forge Gitea
#>
[CmdletBinding()]
param(
    [string] $Repository,
    [string] $LocalPath,
    [switch] $StaticOnly,
    [ValidateSet('Auto', 'Gitea', 'GitHub')]
    [string] $Forge = 'Auto',
    [string] $GiteaUrl = 'https://git.kof22.com',
    [string] $StandardsPath = (Split-Path -Parent $PSScriptRoot),
    [switch] $Json,
    [switch] $SelfTest,
    [switch] $LoadHelpers
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------------
# Requirement catalog: ID -> level. Kept in step with standards/repository.md and
# standards/ci-cd.md; the self-test fails if an ID is evaluated but not listed here.
# ---------------------------------------------------------------------------------
$script:Levels = [ordered]@{
    'K22-REPO-01' = 'MUST';   'K22-REPO-02' = 'MUST';   'K22-REPO-03' = 'MUST'
    'K22-REPO-04' = 'MUST';   'K22-REPO-05' = 'MUST';   'K22-REPO-06' = 'MUST'
    'K22-REPO-07' = 'MUST';   'K22-REPO-08' = 'MUST';   'K22-REPO-09' = 'MUST'
    'K22-REPO-10' = 'SHOULD'; 'K22-REPO-11' = 'SHOULD'; 'K22-REPO-12' = 'MUST'
    'K22-REPO-13' = 'SHOULD'
    'K22-TEST-25' = 'MUST';   'K22-REPO-20' = 'MUST'
    'K22-REPO-21' = 'MUST';   'K22-REPO-22' = 'MUST';   'K22-REPO-30' = 'MUST'
    'K22-REPO-31' = 'MUST';   'K22-REPO-32' = 'SHOULD'; 'K22-REPO-40' = 'MUST'
    'K22-REPO-41' = 'SHOULD'; 'K22-REPO-42' = 'MUST'
    'K22-CI-01'   = 'MUST';   'K22-CI-02'   = 'MUST';   'K22-CI-03'   = 'MUST'
    'K22-CI-10'   = 'MUST';   'K22-CI-11'   = 'MUST';   'K22-CI-12'   = 'MUST'
    'K22-CI-13'   = 'MUST';   'K22-CI-14'   = 'MUST';   'K22-CI-15'   = 'MUST'
    'K22-CI-16'   = 'MUST';   'K22-CI-17'   = 'MUST';   'K22-CI-18'   = 'SHOULD'
    'K22-CI-20'   = 'MUST';   'K22-CI-21'   = 'MUST';   'K22-CI-22'   = 'MUST'
    'K22-CI-23'   = 'MUST';   'K22-CI-24'   = 'SHOULD'; 'K22-CI-30'   = 'MUST'
    'K22-CI-31'   = 'MUST'
}

# Status contexts the protect-main ruleset must require (K22-CI-01).
$script:RequiredContexts = @(
    'pr / title', 'pr / dco', 'pr / dependency-review',
    'security / secrets', 'security / sca', 'security / workflows'
)
$script:RequiredContextPrefixes = @('codeql / analyze')

$script:Results = [System.Collections.Generic.List[object]]::new()

function Add-Result
{
    param([string] $Id, [string] $Status, [string] $Detail, [string[]] $Aspects = @())
    if (-not $script:Levels.Contains($Id)) { throw "Unknown requirement ID $Id" }
    $level = $script:Levels[$Id]
    # A failing SHOULD is a warning, never a failure.
    if ($Status -eq 'FAIL' -and $level -eq 'SHOULD') { $Status = 'WARN' }
    # Aspects name the distinct problems behind a FAIL, so an exception scoped to one
    # aspect ("K22-REPO-20 (approval count)") cannot hide the others.
    $script:Results.Add([pscustomobject]@{ Id = $Id; Level = $level; Status = $Status; Detail = $Detail; Aspects = @($Aspects) })
}

# =================================================================================
# Pure helpers (covered by -SelfTest)
# =================================================================================

# First-party shared Gitea workflows: KofTwentyTwo/ci-workflows, called through Gitea's
# `self:` prefix, by its owner/repo path, or by its full git.kof22.com URL.
$script:SharedGiteaWorkflowPattern = '^(?:self:|https://git\.kof22\.com/)?KofTwentyTwo/ci-workflows/\.gitea/workflows/[A-Za-z0-9_.-]+\.ya?ml@'

# Classifies one `uses:` value. Returns PINNED, LOCAL, VERSIONED, or a reason it is not
# pinned. VERSIONED is a protected release tag (vN, vN.N, vN.N.N) of the first-party
# KofTwentyTwo/ci-workflows repository on the canonical Gitea forge (K22-CI-11);
# every other reference needs a full commit SHA or an image digest.
function Get-UsesPinState
{
    param([string] $Uses)
    $value = $Uses.Trim().Trim('"', "'")
    if ($value.StartsWith('./') -or $value -cmatch '^builtin:[a-z0-9-]+$') { return 'LOCAL' }
    if ($value -cmatch $script:SharedGiteaWorkflowPattern)
    {
        $ref = $value.Substring($value.LastIndexOf('@') + 1)
        if ($ref -cmatch '^[0-9a-f]{40}$') { return 'PINNED' }
        if ($ref -cmatch '^v\d{1,4}(?:\.\d{1,4}){0,2}$') { return 'VERSIONED' }
        return 'ref is not a full commit SHA or a ci-workflows release tag'
    }
    # Gitea resolves `self:owner/repo/...` on its own host; any other repository there
    # is held to the same full-SHA rule as a third-party action.
    if ($value.StartsWith('self:')) { $value = $value.Substring(5) }
    if ($value.StartsWith('docker://'))
    {
        if ($value -match '@sha256:[0-9a-f]{64}$') { return 'PINNED' }
        return 'image not pinned by digest'
    }
    if ($value -match '^[^@\s]+@([0-9a-f]{40})$') { return 'PINNED' }
    if ($value -match '@') { return 'ref is not a full commit SHA' }
    return 'no ref'
}

# Returns every `uses:` value in workflow text, with line numbers.
function Get-WorkflowUses
{
    param([string] $Text)
    $lines = $Text -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -match '^\s*(?:-\s+)?uses:\s*([^\s#]+)')
        {
            [pscustomobject]@{ Line = $i + 1; Uses = $Matches[1] }
        }
    }
}

# Returns the top-level `permissions:` value as text ('' when absent).
function Get-TopLevelPermissions
{
    param([string] $Text)
    $lines = $Text -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -match '^permissions:\s*(.*?)\s*(#.*)?$')
        {
            $inline = $Matches[1]
            if ($inline) { return $inline }
            $block = for ($j = $i + 1; $j -lt $lines.Count -and $lines[$j] -match '^\s+\S'; $j++) { $lines[$j].Trim() }
            return ($block -join '; ')
        }
    }
    return ''
}

# Returns `run:` script bodies with their starting line numbers. -IncludeCommands also
# returns `commands:` inputs: the KofTwentyTwo/ci-workflows Gitea workflows run that
# input as a shell script, so it is executed code like a `run:` body.
function Get-RunBlocks
{
    param([string] $Text, [switch] $IncludeCommands)
    $key = if ($IncludeCommands) { '(?:run|commands)' } else { 'run' }
    $lines = $Text -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -match ('^(\s*)(?:-\s+)?' + $key + ':\s*(.*)$'))
        {
            $indent = $Matches[1].Length
            $rest = $Matches[2]
            if ($rest -and $rest -notmatch '^[|>](?:[1-9][+-]?|[+-][1-9]?|[+-]?)\s*(?:#.*)?$')
            {
                [pscustomobject]@{ Line = $i + 1; Body = $rest }
                continue
            }
            $body = [System.Collections.Generic.List[string]]::new()
            for ($j = $i + 1; $j -lt $lines.Count; $j++)
            {
                $line = $lines[$j]
                if ($line.Trim() -eq '') { $body.Add(''); continue }
                if (($line.Length - $line.TrimStart().Length) -le $indent) { break }
                $body.Add($line)
            }
            [pscustomobject]@{ Line = $i + 1; Body = ($body -join "`n") }
        }
    }
}

# Attacker-controllable expressions that must never be interpolated into run:.
$script:UntrustedExpressions = @(
    'github\.event\.(pull_request|issue|comment|review|review_comment|discussion|pages|head_commit|commits|workflow_run)\.',
    'github\.event\.(pull_request|issue)\.(title|body)',
    'github\.head_ref',
    'inputs\.[A-Za-z0-9_-]+'
)

# Returns template-injection findings: untrusted ${{ }} inside run: bodies.
# Workflow inputs are flagged only for workflow_dispatch/issue-driven workflows,
# so callers pass -IncludeInputs when the workflow is triggerable by others.
function Find-TemplateInjection
{
    param([string] $Text, [switch] $IncludeInputs)
    $patterns = if ($IncludeInputs) { $script:UntrustedExpressions } else { $script:UntrustedExpressions[0..2] }
    foreach ($block in Get-RunBlocks -Text $Text -IncludeCommands)
    {
        foreach ($m in [regex]::Matches($block.Body, '\$\{\{(.*?)\}\}'))
        {
            $expr = $m.Groups[1].Value
            foreach ($p in $patterns)
            {
                if ($expr -match $p)
                {
                    [pscustomobject]@{ Line = $block.Line; Expression = $expr.Trim() }
                    break
                }
            }
        }
    }
}

# Returns checkout steps (line numbers) that do not set persist-credentials: false.
function Find-PersistedCheckout
{
    param([string] $Text)
    $lines = $Text -split "`r?`n"
    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -match '^(\s*)(-\s+)?uses:\s*["'']?actions/checkout@')
        {
            $stepIndent = $Matches[1].Length
            $ok = $false
            for ($j = $i + 1; $j -lt $lines.Count; $j++)
            {
                $line = $lines[$j]
                if ($line -match '^\s*-\s' -and ($line.Length - $line.TrimStart().Length) -le $stepIndent) { break }
                if ($line.Trim() -ne '' -and ($line.Length - $line.TrimStart().Length) -lt $stepIndent) { break }
                if ($line -match 'persist-credentials:\s*false') { $ok = $true; break }
            }
            if (-not $ok) { $i + 1 }
        }
    }
}

# Parses the summary table of exceptions/register.md.
function Read-ExceptionRegister
{
    param([string] $Text)
    foreach ($line in ($Text -split "`r?`n"))
    {
        if ($line -notmatch '^\|\s*\[?(EX-\d{4})') { continue }
        $cells = ($line.Trim().Trim('|') -split '\|') | ForEach-Object { $_.Trim() }
        if ($cells.Count -lt 4) { continue }
        $id = $Matches[1]
        $qualifiers = @{}
        foreach ($m in [regex]::Matches($cells[2], '(K22-[A-Z]+(?:-[A-Z]+)?-\d{2})(?:\s*\(([^)]*)\))?'))
        {
            $qualifiers[$m.Groups[1].Value] = $m.Groups[2].Value.Trim()
        }
        [pscustomobject]@{
            Id           = $id
            Status       = $cells[1]
            Requirements = @($qualifiers.Keys)
            Qualifiers   = $qualifiers
            Scope        = $cells[3]
            Expires      = if ($cells.Count -ge 5) { $cells[4] } else { '' }
        }
    }
}

# Returns the open exception covering a requirement for a repository, or $null.
function Find-Exception
{
    param([object[]] $Register, [string] $RequirementId, [string] $RepositoryName, [string[]] $Aspects = @(), [datetime] $Today = [datetime]::UtcNow.Date)
    foreach ($ex in $Register)
    {
        if ($ex.Status -notmatch '^Open$') { continue }
        # Review dates are not expiry dates. Enforce an explicit ISO expiry or an
        # "at the latest" deadline; condition-only expiry still needs human review.
        if ($ex.Expires -match '(?i)(?:^|at (?:the )?latest\s+)(\d{4}-\d{2}-\d{2})')
        {
            $deadline = [datetime]::MinValue
            if (-not [datetime]::TryParseExact($Matches[1], 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref] $deadline)) { continue }
            if ($Today.Date -ge $deadline.Date) { continue }
        }
        if ($ex.Requirements -notcontains $RequirementId) { continue }
        # A qualified exception covers a failure only when every failing aspect is
        # the qualified one.
        $qualifier = $ex.Qualifiers[$RequirementId]
        if ($qualifier)
        {
            $other = @($Aspects | Where-Object { $_ -ine $qualifier })
            if ($Aspects.Count -eq 0 -or $other.Count -gt 0) { continue }
        }
        $short = if ($RepositoryName) { ($RepositoryName -split '/')[-1] } else { '' }
        if ($ex.Scope -match '(?i)^all repositories' -or
            ($RepositoryName -and $ex.Scope -match "(?i)(^|[\s,(])$([regex]::Escape($RepositoryName))($|[\s,)])") -or
            ($short -and $ex.Scope -match "(?i)(^|[\s,(])$([regex]::Escape($short))($|[\s,)])"))
        {
            return $ex
        }
    }
    return $null
}

# Workflow files on either forge: Gitea Actions (canonical) and GitHub Actions.
$script:WorkflowPathPattern = '^\.(?:gitea|github)/workflows/[^/]+\.ya?ml$'

<#
.SYNOPSIS
Validate declared assurance evidence without executing commands or claiming certification.
#>
function Get-AssuranceCheck
{
   param([string] $Text, [string[]] $Paths, [hashtable] $Workflows, [string] $Readme)
   try
   {
      $record = ConvertFrom-Json -InputObject $Text -AsHashtable -ErrorAction Stop
      if ($record -isnot [System.Collections.IDictionary] -or $record['schemaVersion'] -isnot [long] -or $record['schemaVersion'] -ne 1) { throw 'unsupported schema' }
   }
   catch
   {
      foreach ($id in 'K22-REPO-12', 'K22-TEST-25')
      {
         [pscustomobject]@{ Id = $id; Status = 'FAIL'; Detail = 'missing or invalid docs/security/assurance.json (schemaVersion 1)'; Aspects = @('record') }
      }
      return
   }
   foreach ($pair in @(@('badge', 'K22-REPO-12'), @('fuzzing', 'K22-TEST-25')))
   {
      $kind, $id = $pair
      $entry = $record[$kind]
      $status, $detail, $aspect = 'FAIL', 'invalid assurance scope, rationale or evidence path', 'record'
      if ($entry -is [System.Collections.IDictionary] -and
         $entry['applicability'] -in @('required', 'not-applicable') -and
         $entry['reason'] -is [string] -and -not [string]::IsNullOrWhiteSpace($entry['reason']) -and
         $entry['evidence'] -is [string] -and $entry['evidence'] -cmatch '^docs/security/[A-Za-z0-9._/-]+\.md$' -and
         $entry['evidence'] -notmatch '(^|/)\.\.?(/|$)' -and $Paths -ccontains $entry['evidence'])
      {
         if ($entry['applicability'] -eq 'not-applicable')
         {
            $status, $detail = 'REVIEW', "$kind scope declared not applicable; verify rationale and input/public-Product scope in $($entry.evidence)"
         }
         elseif ($kind -eq 'badge')
         {
            # An enrollment exception cannot cover a malformed project URL or
            # a missing badge once the project has a URL.
            $aspect = if ($null -eq $entry['projectUrl']) { 'enrollment' } else { 'badge' }
            $detail = 'badge enrollment missing; register this repository or obtain a dated enrollment exception'
            if ($entry['projectUrl'] -is [string] -and $entry['projectUrl'] -cmatch '^https://www\.bestpractices\.dev/(?:en/)?projects/([1-9][0-9]*)/?$')
            {
               $projectId = $Matches[1]
               $badgePattern = '\[!\[[^\]]*\]\(https://www\.bestpractices\.dev/projects/' + $projectId + '/badge\)\]\(https://www\.bestpractices\.dev/(?:en/)?projects/' + $projectId + '/?\)'
               if ($Readme -cmatch $badgePattern)
               {
                  $status, $detail = 'REVIEW', "badge linked; verify $($entry.projectUrl) belongs to this repository, current answers and 90-day review in $($entry.evidence)"
               }
               else { $detail = 'README lacks the actual linked badge matching the declared project ID' }
            }
         }
         else
         {
            $aspect = 'fuzzing'
            $targets = @($entry['targets'])
            $validTargets = $targets.Count -gt 0 -and @($targets | Where-Object {
                  $_ -isnot [string] -or $_ -match '(^[/\\]|^[A-Za-z]:|(^|[/\\])\.\.?([/\\]|$))' -or $Paths -cnotcontains $_
               }).Count -eq 0
            $validWorkflow = $entry['workflow'] -is [string] -and $entry['workflow'] -cmatch $script:WorkflowPathPattern -and $Workflows.ContainsKey($entry['workflow'])
            $validCommand = $entry['command'] -is [string] -and -not [string]::IsNullOrWhiteSpace($entry['command']) -and $entry['command'] -notmatch '[\r\n]'
            # A Gitea caller passes its commands to a shared ci-workflows job as the
            # `commands:` input, which that job runs line by line.
            $runs = if ($validWorkflow) { @(Get-RunBlocks $Workflows[$entry['workflow']] -IncludeCommands | ForEach-Object Body) -join "`n" } else { '' }
            $commandInRun = $validCommand -and $runs -cmatch ('(?m)^\s*' + [regex]::Escape($entry['command'].Trim()) + '(?:\s|$)')
            if ($validTargets -and $validWorkflow -and $commandInRun)
            {
               $status, $detail = 'REVIEW', "fuzz targets and run command found; verify required PR/main gate, weekly/release budgets, properties and replay in $($entry.evidence)"
            }
            else { $detail = 'declared fuzz targets must exist and the command must begin a run line in the declared workflow' }
         }
      }
      [pscustomobject]@{ Id = $id; Status = $status; Detail = $detail; Aspects = @($aspect) }
   }
}

# Lock files expected for each manifest found (K22-REPO-09).
$script:LockRules = @(
    @{ Manifest = '(^|/)[^/]+\.(cs|fs|vb)proj$|(^|/)Directory\.Packages\.props$'; Locks = 'packages\.lock\.json$'; Name = 'NuGet (packages.lock.json)' }
    @{ Manifest = '(^|/)package\.json$'; Locks = '(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb?)$'; Name = 'npm' }
    @{ Manifest = '(^|/)pyproject\.toml$'; Locks = '(uv\.lock|poetry\.lock|pdm\.lock|pylock\.[^/]*toml)$'; Name = 'Python' }
    @{ Manifest = '(^|/)Cargo\.toml$'; Locks = 'Cargo\.lock$'; Name = 'Cargo' }
    @{ Manifest = '(^|/)go\.mod$'; Locks = 'go\.sum$'; Name = 'Go' }
    @{ Manifest = '(^|/)Package\.swift$'; Locks = 'Package\.resolved$'; Name = 'SwiftPM' }
    @{ Manifest = '(^|/)(build\.gradle(\.kts)?)$'; Locks = '(gradle\.lockfile|verification-metadata\.xml)$'; Name = 'Gradle' }
)

function Get-MissingLocks
{
    param([string[]] $Paths)
    foreach ($rule in $script:LockRules)
    {
        $manifests = @($Paths | Where-Object { $_ -match $rule.Manifest -and $_ -notmatch '(^|/)(samples?|examples?|templates?|tests?/fixtures)/' })
        if ($manifests.Count -eq 0) { continue }
        $locks = @($Paths | Where-Object { $_ -match $rule.Locks })
        if ($locks.Count -eq 0) { $rule.Name }
    }
}

# Any of these makes a repository buildable software rather than documentation (K22-REPO-02).
# True when workflow text calls a KofTwentyTwo/standards reusable release workflow
# pinned to a full commit SHA (K22-CI-30, K22-CI-11), or calls it by local path inside
# the standards repository itself.
# On Gitea the shared release workflows live in KofTwentyTwo/ci-workflows
# (`release-maven.yaml`, `release-node.yaml`, ...) and are pinned by full commit SHA
# or an exact release tag vX.Y.Z (a moving major tag such as v1 is not enough for a
# release build).
function Test-StandardsReleaseCall
{
    param([string] $Text)
    if ($Text -cmatch '(?m)^\s*(?:-\s+)?uses:\s*["'']?(KofTwentyTwo/standards/\.github/workflows/release-[A-Za-z0-9_.-]+\.ya?ml@[0-9a-f]{40}|\./\.github/workflows/release-[A-Za-z0-9_.-]+\.ya?ml)') { return $true }
    return [bool] ($Text -cmatch '(?m)^\s*(?:-\s+)?uses:\s*["'']?(?:self:|https://git\.kof22\.com/)?KofTwentyTwo/ci-workflows/\.gitea/workflows/release-[A-Za-z0-9_.-]+\.ya?ml@(?:[0-9a-f]{40}|v\d{1,4}\.\d{1,4}\.\d{1,4})["'']?(?:\s|$)')
}

# True when workflow text calls the named shared workflow: KofTwentyTwo/standards on
# GitHub (by remote reference or, inside the standards repository, by local path) or
# KofTwentyTwo/ci-workflows on Gitea.
function Test-SharedWorkflowCall
{
    param([string] $Text, [string] $Name)
    $escaped = [regex]::Escape($Name)
    return [bool] ($Text -cmatch "(KofTwentyTwo/standards/\.github/workflows/$escaped\.yml@|uses:\s*\./\.github/workflows/$escaped\.yml|(?:self:|https://git\.kof22\.com/)?KofTwentyTwo/ci-workflows/\.gitea/workflows/$escaped\.ya?ml@)")
}

# Parses a git remote URL. Returns Forge (Gitea, GitHub, or Unknown), Host, and
# Repository (owner/name), or $null when the URL is not a recognizable remote. Any
# user-info (a token in an HTTPS URL) is discarded and never returned.
function Resolve-RemoteRepository
{
    param([string] $Url)
    if ([string]::IsNullOrWhiteSpace($Url)) { return $null }
    $value = $Url.Trim()
    $hostName = $null; $path = $null
    if ($value -match '^(?:https?|ssh|git)://(?:[^@/\s]+@)?(?<host>[A-Za-z0-9.-]+)(?::\d{1,5})?/(?<path>[^\s?#]+?)/?$')
    {
        $hostName = $Matches['host']; $path = $Matches['path']
    }
    elseif ($value -match '^(?:[A-Za-z0-9._-]+@)?(?<host>[A-Za-z0-9.-]+\.[A-Za-z]{2,}):(?<path>[^\s/][^\s?#]*?)/?$')
    {
        $hostName = $Matches['host']; $path = $Matches['path']
    }
    else { return $null }
    $path = $path -replace '\.git$', ''
    if ($path -notmatch '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$' -or $path -match '(^|/)\.\.?($|/)') { return $null }
    $hostName = $hostName.ToLowerInvariant()
    $forgeName = switch -Regex ($hostName)
    {
        '^git\.kof22\.com$' { 'Gitea'; break }
        '^(?:www\.|ssh\.)?github\.com$' { 'GitHub'; break }
        default { 'Unknown' }
    }
    return [pscustomobject]@{ Forge = $forgeName; Host = $hostName; Repository = $path }
}

# Returns the trigger (event) names of a workflow's top-level `on:` key, in any of its
# YAML shapes: a scalar, a flow list, a flow mapping, or a block mapping or list.
function Get-WorkflowTriggers
{
    param([string] $Text)
    $lines = $Text -split "`r?`n"
    $names = [System.Collections.Generic.List[string]]::new()
    for ($i = 0; $i -lt $lines.Count; $i++)
    {
        if ($lines[$i] -notmatch '^["'']?on["'']?:\s*(.*?)\s*(?:#.*)?$') { continue }
        $inline = $Matches[1]
        if ($inline)
        {
            # Scalar, [a, b], or { a: {...}, b: [...] }: split on top-level commas only.
            $inner = $inline
            if ($inner.Length -ge 2 -and (($inner[0] -eq '[' -and $inner[-1] -eq ']') -or ($inner[0] -eq '{' -and $inner[-1] -eq '}')))
            {
                $inner = $inner.Substring(1, $inner.Length - 2)
            }
            $parts = [System.Collections.Generic.List[string]]::new()
            $depth = 0; $current = [System.Text.StringBuilder]::new()
            foreach ($ch in $inner.ToCharArray())
            {
                if ($ch -eq '[' -or $ch -eq '{') { $depth++ }
                elseif ($ch -eq ']' -or $ch -eq '}') { $depth-- }
                if ($ch -eq ',' -and $depth -eq 0) { $parts.Add($current.ToString()); $null = $current.Clear(); continue }
                $null = $current.Append($ch)
            }
            $parts.Add($current.ToString())
            foreach ($part in $parts)
            {
                $name = ($part -split ':')[0].Trim().Trim('"', "'")
                if ($name -match '^[A-Za-z_]+$') { $names.Add($name) }
            }
            break
        }
        $childIndent = -1
        for ($j = $i + 1; $j -lt $lines.Count; $j++)
        {
            $line = $lines[$j]
            if ($line.Trim() -eq '' -or $line.TrimStart().StartsWith('#')) { continue }
            $indent = $line.Length - $line.TrimStart().Length
            if ($indent -eq 0) { break }
            if ($childIndent -lt 0) { $childIndent = $indent }
            if ($indent -ne $childIndent) { continue }
            if ($line -match '^\s*(?:-\s+)?["'']?([A-Za-z_]+)["'']?\s*(?::|$)') { $names.Add($Matches[1]) }
        }
        break
    }
    return $names.ToArray()
}

# Check workflow events independently of Gitea runner registration and host topology.
function Get-GiteaTriggerCheck
{
    param([string[]] $Events)
    if ($Events -contains 'pull_request_target')
    {
        return @{ Status = 'FAIL'; Detail = 'pull_request_target in Gitea workflows' }
    }
    if ($Events -contains 'pull_request')
    {
        return @{ Status = 'WARN'; Detail = 'confirm fork approval and no secrets or write tokens in pull request jobs' }
    }
    if (-not $Events -or @($Events | Where-Object { $_ -notin 'push', 'schedule', 'workflow_dispatch', 'workflow_call' }).Count -gt 0)
    {
        return @{ Status = 'REVIEW'; Detail = 'verify unrecognized or missing Gitea triggers and job permissions' }
    }
    return @{ Status = 'PASS'; Detail = 'Gitea workflows use trusted triggers or reusable workflow calls' }
}

# Dependency-update tools configured in the repository (K22-DEP-20, K22-REPO-30):
# Dependabot on GitHub, Renovate on Gitea (and optionally on GitHub).
$script:RenovateConfigPattern = '^(?:renovate\.json5?|\.renovaterc(?:\.json5?)?|\.(?:gitea|github|gitlab|forgejo)/renovate\.json5?)$'
function Get-DependencyUpdateTools
{
    param([string[]] $Paths)
    $tools = [System.Collections.Generic.List[string]]::new()
    if (@($Paths | Where-Object { $_ -cmatch $script:RenovateConfigPattern }).Count -gt 0) { $tools.Add('Renovate') }
    if (@($Paths | Where-Object { $_ -cmatch '^\.github/dependabot\.ya?ml$' }).Count -gt 0) { $tools.Add('Dependabot') }
    return $tools.ToArray()
}

# Project types detected from tracked paths, for the report header and the language
# profile that applies. Kotlin is recognized from Kotlin sources or the Gradle Kotlin
# DSL; Gradle and Android from their build files.
$script:ProjectTypeRules = [ordered]@{
    '.NET'       = '(^|/)[^/]+\.(slnx?|csproj|fsproj|vbproj)$'
    'Java'       = '(^|/)[^/]+\.java$|(^|/)pom\.xml$'
    'Kotlin'     = '(^|/)[^/]+\.kt$|(^|/)(build|settings)\.gradle\.kts$'
    'Gradle'     = '(^|/)(build|settings)\.gradle(\.kts)?$|(^|/)gradlew$'
    'Android'    = '(^|/)AndroidManifest\.xml$'
    'Maven'      = '(^|/)pom\.xml$'
    'Swift'      = '(^|/)Package\.swift$|(^|/)[^/]+\.swift$|\.xcodeproj/'
    'TypeScript' = '(^|/)tsconfig[^/]*\.json$|(^|/)[^/]+\.tsx?$'
    'JavaScript' = '(^|/)package\.json$'
    'Python'     = '(^|/)pyproject\.toml$|(^|/)[^/]+\.py$'
    'Rust'       = '(^|/)Cargo\.toml$'
    'Go'         = '(^|/)go\.mod$'
    'Terraform'  = '(^|/)[^/]+\.tf$'
}
function Get-ProjectTypes
{
    param([string[]] $Paths)
    $sources = @($Paths | Where-Object { $_ -notmatch '(^|/)(samples?|examples?|templates?|configs|tests?/fixtures|node_modules|vendor|build|\.gradle)/' })
    $found = [System.Collections.Generic.List[string]]::new()
    foreach ($name in $script:ProjectTypeRules.Keys)
    {
        $pattern = $script:ProjectTypeRules[$name]
        if (@($sources | Where-Object { $_ -match $pattern } | Select-Object -First 1).Count -gt 0) { $found.Add($name) }
    }
    return $found.ToArray()
}

# Only the existing QRun Maven repositories on the canonical forge use the
# develop release review. Switching to main restores the normal checks.
function Test-QRunDevelopRepository
{
    param([string] $Site, [System.Collections.IDictionary] $Repo)
    return $Repo -and $Site.TrimEnd('/') -eq 'https://git.kof22.com' -and
        $Repo['default_branch'] -ceq 'develop' -and
        $Repo['full_name'] -in @('QRun-IO/qqq', 'QRun-IO/qbit-assistant', 'QRun-IO/qbit-quick-search', 'QRun-IO/qbit-scripting')
}

# Individual stable version rules still require a match to the proposed tag
# and a maintainer identity check before release. Never call that a PASS.
function Test-IndividualReleaseTags
{
    param([object[]] $Rules)
    if (-not $Rules) { return $false }
    foreach ($rule in $Rules)
    {
        if ($rule -isnot [System.Collections.IDictionary] -or
            $rule['name_pattern'] -cnotmatch '\Av(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}\z') { return $false }
        $users = @($rule['whitelist_usernames'] | Where-Object { $_ -is [string] -and $_.Trim() })
        if ($users.Count -ne 1 -or $rule['whitelist_teams']) { return $false }
    }
    return $true
}

function Get-GiteaSettingStatus
{
    param([bool] $DevelopReview, [bool] $Eligible)
    if ($DevelopReview -and $Eligible) { return 'REVIEW' }
    return 'FAIL'
}

# Gitea branch protection for `main` (K22-REPO-20, K22-CI-01). Takes the parsed
# repository and branch_protections responses (hashtables) and returns the matching
# rule, its problems, the failing aspects, and the required status-check contexts.
function Get-GiteaBranchProtectionFindings
{
    param([object] $Repo, [object[]] $Protections, [int] $ExpectedApprovals)
    $problems = [System.Collections.Generic.List[string]]::new()
    $aspects = [System.Collections.Generic.List[string]]::new()
    $defaultBranch = if ($Repo) { [string] $Repo['default_branch'] } else { '' }
    if ($defaultBranch -cne 'main') { $problems.Add("default branch is '$defaultBranch'") }
    $rule = $null
    foreach ($p in @($Protections))
    {
        if ($p -isnot [System.Collections.IDictionary]) { continue }
        $name = if ($p['rule_name']) { [string] $p['rule_name'] } else { [string] $p['branch_name'] }
        if ($name -ceq 'main') { $rule = $p; break }
    }
    if (-not $rule)
    {
        $problems.Add('no branch protection rule for main')
        return [pscustomobject]@{ Rule = $null; Problems = $problems.ToArray(); Aspects = @($problems); Contexts = @() }
    }
    if ($rule['enable_push'] -eq $true) { $problems.Add('direct pushes to main are allowed') }
    if ($rule['enable_force_push'] -eq $true) { $problems.Add('force pushes to main are allowed') }
    if ($rule['require_signed_commits'] -ne $true) { $problems.Add('signed commits not required') }
    if ($rule['block_on_outdated_branch'] -ne $true) { $problems.Add('branch need not be up to date before merging') }
    if ($rule.Contains('block_admin_merge_override') -and $rule['block_admin_merge_override'] -ne $true) { $problems.Add('administrators can merge without meeting the rule') }
    $contexts = @($rule['status_check_contexts'] | Where-Object { $_ -is [string] -and $_.Trim() })
    if ($rule['enable_status_check'] -ne $true -or $contexts.Count -eq 0) { $problems.Add('no required status checks') }
    $approvals = if ($null -ne $rule['required_approvals']) { [int] $rule['required_approvals'] } else { 0 }
    if ($approvals -ne $ExpectedApprovals) { $problems.Add("approvals = $approvals, expected $ExpectedApprovals") }
    if ($ExpectedApprovals -ge 1 -and $rule['dismiss_stale_approvals'] -ne $true) { $problems.Add('stale approvals are not dismissed') }
    if ($ExpectedApprovals -ge 1 -and $rule['block_on_rejected_reviews'] -ne $true) { $problems.Add('rejected reviews do not block merging') }
    foreach ($problem in $problems)
    {
        if ($problem -match '^approvals = ') { $aspects.Add('approval count') } else { $aspects.Add($problem) }
    }
    return [pscustomobject]@{ Rule = $rule; Problems = $problems.ToArray(); Aspects = $aspects.ToArray(); Contexts = $contexts }
}

# Gitea tag protection for release tags (K22-REPO-21): a `v*` pattern that only named
# maintainers (users or teams) may create.
function Get-GiteaTagProtectionFindings
{
    param([object[]] $TagProtections)
    $problems = [System.Collections.Generic.List[string]]::new()
    $match = $null
    foreach ($t in @($TagProtections))
    {
        if ($t -isnot [System.Collections.IDictionary]) { continue }
        $pattern = [string] $t['name_pattern']
        if ($pattern -ceq 'v*' -or $pattern -ceq 'v*.*.*' -or $pattern -cmatch '^/\^v') { $match = $t; break }
    }
    if (-not $match) { $problems.Add('no tag protection for v* release tags') }
    else
    {
        $allowed = @($match['whitelist_usernames']) + @($match['whitelist_teams']) | Where-Object { $_ -is [string] -and $_.Trim() }
        if (@($allowed).Count -eq 0) { $problems.Add('no maintainer is allowed to create release tags') }
    }
    return $problems.ToArray()
}

# Gitea merge settings (K22-REPO-22): squash only, branches deleted after merge.
function Get-GiteaMergeFindings
{
    param([object] $Repo)
    $problems = [System.Collections.Generic.List[string]]::new()
    if (-not $Repo) { $problems.Add('repository settings unreadable'); return $problems.ToArray() }
    if ($Repo['allow_squash_merge'] -ne $true) { $problems.Add('squash merge disabled') }
    if ($Repo['allow_merge_commits'] -eq $true) { $problems.Add('merge commits allowed') }
    if ($Repo['allow_rebase'] -eq $true) { $problems.Add('rebase merge allowed') }
    if ($Repo['allow_rebase_explicit'] -eq $true) { $problems.Add('rebase with merge commit allowed') }
    if ($Repo['allow_fast_forward_only_merge'] -eq $true) { $problems.Add('fast-forward-only merge allowed') }
    if ($Repo.Contains('default_merge_style') -and $Repo['default_merge_style'] -cne 'squash') { $problems.Add("default merge style is $($Repo['default_merge_style'])") }
    if ($Repo['default_delete_branch_after_merge'] -ne $true) { $problems.Add('head branches not deleted after merge') }
    return $problems.ToArray()
}

# Status contexts the protect-main ruleset must require for a repository with these
# files (K22-CI-01): the shared gates, plus the .NET gates when there is a solution
# or project file.
function Get-RequiredContexts
{
    param([string[]] $Paths)
    $contexts = [System.Collections.Generic.List[string]]::new()
    foreach ($context in $script:RequiredContexts) { $contexts.Add($context) }
    if (@($Paths | Where-Object { $_ -match '(^|/)[^/]+\.(slnx?|csproj)$' }).Count -gt 0)
    {
        $contexts.Add('ci / build-test')
        $contexts.Add('ci / format')
    }
    return , $contexts.ToArray()
}

$script:BuildManifestPattern = '(^|/)([^/]+\.(slnx?|csproj|fsproj|vbproj)|package\.json|pyproject\.toml|Cargo\.toml|go\.mod|pom\.xml|(build|settings)\.gradle(\.kts)?|Package\.swift)$'

$script:BinaryPattern = '\.(exe|dll|so|dylib|a|lib|pdb|o|obj|class|jar|war|ear|pyc|nupkg|snupkg|msi|msix|appx|appxbundle|zip|7z|rar|tar|gz|tgz|bz2|xz|dmg|pkg|deb|rpm|apk|ipa|wasm)$'

# Build-tool wrapper JARs the Java and Kotlin profiles require to be committed
# (K22-CODE-KT-07); CI validates their checksums before running them.
$script:AllowedBinaryPattern = '^(?:(?:[^/]+/)*gradle/wrapper/gradle-wrapper\.jar|(?:[^/]+/)*\.mvn/wrapper/maven-wrapper\.jar)$'

# =================================================================================
# Self-test
# =================================================================================
function Invoke-SelfTest
{
    $failures = [System.Collections.Generic.List[string]]::new()
    function Assert([bool] $Condition, [string] $Name) { if (-not $Condition) { $failures.Add($Name) } }

    Assert ((Get-UsesPinState 'actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1') -eq 'PINNED') 'pin: full sha'
    Assert ((Get-UsesPinState 'actions/checkout@v7') -eq 'ref is not a full commit SHA') 'pin: tag'
    Assert ((Get-UsesPinState 'actions/checkout') -eq 'no ref') 'pin: no ref'
    Assert ((Get-UsesPinState './.github/workflows/pr.yml') -eq 'LOCAL') 'pin: local'
    Assert ((Get-UsesPinState ('docker://ghcr.io/x/y:1@sha256:' + ('a' * 64))) -eq 'PINNED') 'pin: digest'
    Assert ((Get-UsesPinState 'docker://ghcr.io/x/y:1') -eq 'image not pinned by digest') 'pin: image tag'
    Assert ((Get-UsesPinState 'Owner/repo/.github/workflows/x.yml@0123456789abcdef0123456789abcdef01234567') -eq 'PINNED') 'pin: reusable'

    $wf = @"
name: x
on: pull_request
permissions: {}
jobs:
  a:
    permissions:
      contents: write
    steps:
      - uses: actions/checkout@v7
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with:
          persist-credentials: false
      - run: echo "`${{ github.event.pull_request.title }}"
      - name: safe
        env:
          T: `${{ github.event.pull_request.title }}
        run: |
          echo "`$T"
          echo `${{ github.sha }}
      - run: |
          echo `${{ github.head_ref }}
"@
    Assert ((Get-TopLevelPermissions $wf) -eq '{}') 'permissions: inline'
    Assert ((Get-TopLevelPermissions "on: push`npermissions:`n  contents: read`njobs: {}") -eq 'contents: read') 'permissions: block'
    Assert ((Get-TopLevelPermissions "on: push`njobs: {}") -eq '') 'permissions: absent'
    Assert (@(Get-WorkflowUses $wf).Count -eq 2) 'uses: count'
    $inj = @(Find-TemplateInjection $wf)
    Assert ($inj.Count -eq 2) "injection: count ($($inj.Count))"
    Assert ($inj[0].Expression -eq 'github.event.pull_request.title') 'injection: title'
    Assert ($inj[1].Expression -eq 'github.head_ref') 'injection: head_ref'
    $persisted = @(Find-PersistedCheckout $wf)
    Assert ($persisted.Count -eq 1 -and $persisted[0] -eq 9) "checkout: persisted ($($persisted -join ','))"
    Assert (@(Find-PersistedCheckout "jobs:`n  check:`n    steps:`n      - uses: 'actions/checkout@v7'`n        with:`n          persist-credentials: true").Count -eq 1) 'checkout: quoted unsafe action'
    Assert (@(Find-TemplateInjection "jobs:`n  check:`n    steps:`n      - run: |2 # explicit indentation`n          echo `${{ github.head_ref }}").Count -eq 1) 'injection: block scalar indentation and comment'

    $register = @"
| ID | Status | Requirements | Scope | Expires |
| --- | --- | --- | --- | --- |
| [EX-0001](#ex-0001) | Open | K22-REPO-20 (approval count), OSPS-QA-07.01 | All repositories | 2027-10-01 |
| [EX-0002](#ex-0002) | Open | K22-CI-21 | KofTwentyTwo/gclo | 2026-12-31 |
| [EX-0003](#ex-0003) | Closed | K22-REPO-05 | All repositories | 2026-01-01 |
| [EX-0004](#ex-0004) | Open | K22-CODE-CS-03 | AppKit | 2027-01-01 |
"@
    $parsed = @(Read-ExceptionRegister $register)
    Assert ($parsed.Count -eq 4) 'register: rows'
    Assert ($parsed[3].Requirements -contains 'K22-CODE-CS-03') 'register: language IDs'
    Assert ((Find-Exception $parsed 'K22-REPO-20' 'KofTwentyTwo/AppKit' -Aspects @('approval count')).Id -eq 'EX-0001') 'exception: qualified aspect'
    Assert ($null -eq (Find-Exception $parsed 'K22-REPO-20' 'KofTwentyTwo/AppKit' -Aspects @('approval count', 'missing rule required_signatures'))) 'exception: other aspects not covered'
    Assert ($null -eq (Find-Exception $parsed 'K22-REPO-20' 'KofTwentyTwo/AppKit')) 'exception: qualified needs aspects'
    Assert ($parsed[0].Qualifiers['K22-REPO-20'] -eq 'approval count') 'register: qualifier parsed'
    Assert ((Find-Exception $parsed 'K22-CI-21' 'KofTwentyTwo/gclo').Id -eq 'EX-0002') 'exception: named repo'
    Assert ($null -eq (Find-Exception $parsed 'K22-CI-21' 'KofTwentyTwo/AppKit')) 'exception: other repo'
    Assert ($null -eq (Find-Exception $parsed 'K22-REPO-05' 'KofTwentyTwo/AppKit')) 'exception: closed'
    Assert ((Find-Exception $parsed 'K22-CODE-CS-03' 'KofTwentyTwo/AppKit').Id -eq 'EX-0004') 'exception: short name scope'
    Assert ($null -eq (Find-Exception $parsed 'K22-CODE-CS-03' 'KofTwentyTwo/AppKitExtras')) 'exception: no partial name match'
    $expired = @(Read-ExceptionRegister '| [EX-0099](#ex-0099) | Open | K22-REPO-12 | standards | 2026-11-10; review 2026-10-17 |')
    Assert ($null -ne (Find-Exception $expired 'K22-REPO-12' 'standards' -Today ([datetime] '2026-11-09'))) 'exception: valid before deadline'
    Assert ($null -eq (Find-Exception $expired 'K22-REPO-12' 'standards' -Today ([datetime] '2026-11-10'))) 'exception: expiry cannot silently authorize failure'
    $exactScope = @(Read-ExceptionRegister '| [EX-0099](#ex-0099) | Open | K22-REPO-12 | KofTwentyTwo/standards | 2099-01-01 |')
    Assert ($null -eq (Find-Exception $exactScope 'K22-REPO-12' 'AnotherOwner/standards')) 'exception: explicit owner scope cannot match another owner'
    Assert (@(Get-AssuranceCheck '{}' @() @{} '').Count -eq 2) 'assurance: missing schema returns both failures'
    Assert (@(Get-AssuranceCheck '{"schemaVersion":true}' @() @{} '' | Where-Object Status -eq 'FAIL').Count -eq 2) 'assurance: boolean cannot masquerade as schema version 1'
    Assert (@(Get-AssuranceCheck '{"schemaVersion":1,"badge":{},"fuzzing":{}}' @() @{} '' | Where-Object Status -eq 'FAIL').Count -eq 2) 'assurance: incomplete entries fail without crashing'
    $assurance = '{"schemaVersion":1,"badge":{"applicability":"required","reason":"public Product","projectUrl":"https://www.bestpractices.dev/projects/123","evidence":"docs/security/best-practices.md"},"fuzzing":{"applicability":"required","reason":"parser","targets":["tools/parser.ps1"],"command":"./tools/fuzz.ps1","workflow":".github/workflows/ci.yml","evidence":"docs/security/fuzzing.md"}}'
    $assurancePaths = @('tools/parser.ps1', 'docs/security/best-practices.md', 'docs/security/fuzzing.md')
    $assuranceWorkflow = @{ '.github/workflows/ci.yml' = "jobs:`n  tests:`n    steps:`n      - run: ./tools/fuzz.ps1 -Iterations 10" }
    $assuranceReadme = '[![Best Practices](https://www.bestpractices.dev/projects/123/badge)](https://www.bestpractices.dev/projects/123)'
    $badgeOnly = @(Read-ExceptionRegister '| [EX-0099](#ex-0099) | Open | K22-REPO-12 (enrollment) | QRun-IO/qqq, QRun-IO/qbit-studio | 2027-01-18 UTC |')
    $pending = $assurance.Replace('"https://www.bestpractices.dev/projects/123"', 'null')
    $missing = Get-AssuranceCheck $pending $assurancePaths $assuranceWorkflow '' | Where-Object Id -eq 'K22-REPO-12'
    $beforeExpiry = [datetime] '2027-01-17'
    Assert ((Find-Exception $badgeOnly $missing.Id 'QRun-IO/qbit-studio' $missing.Aspects $beforeExpiry).Id -eq 'EX-0099') 'pending enrollment is scoped'
    Assert ($null -eq (Find-Exception $badgeOnly $missing.Id 'QRun-IO/qqq' $missing.Aspects ([datetime] '2027-01-18'))) 'expiry day is excluded'
    Assert ($null -eq (Find-Exception $badgeOnly $missing.Id 'Other/qqq' $missing.Aspects $beforeExpiry)) 'enrollment: exact owner'
    foreach ($bad in $assurance, $assurance.Replace('/123', '/invalid'), '{}')
    {
        $finding = Get-AssuranceCheck $bad $assurancePaths $assuranceWorkflow '' | Where-Object Id -eq 'K22-REPO-12'
        Assert ($null -eq (Find-Exception $badgeOnly $finding.Id 'QRun-IO/qqq' $finding.Aspects $beforeExpiry)) 'declared or invalid badge and missing records cannot claim pending enrollment'
    }
    $assuranceRows = @(Get-AssuranceCheck $assurance $assurancePaths $assuranceWorkflow $assuranceReadme)
    Assert (@($assuranceRows | Where-Object Status -ne 'REVIEW').Count -eq 0) 'assurance: evidence needs human verification, never fabricated certification'
    Assert (@(Get-AssuranceCheck $assurance $assurancePaths $assuranceWorkflow '' | Where-Object { $_.Id -eq 'K22-REPO-12' -and $_.Status -eq 'FAIL' }).Count -eq 1) 'assurance: missing badge fails'
    $assuranceWorkflow['.github/workflows/ci.yml'] = "jobs:`n  tests:`n    steps:`n      - run: |`n          # ./tools/fuzz.ps1"
    Assert (@(Get-AssuranceCheck $assurance $assurancePaths $assuranceWorkflow $assuranceReadme | Where-Object { $_.Id -eq 'K22-TEST-25' -and $_.Status -eq 'FAIL' }).Count -eq 1) 'assurance: comment does not execute a fuzz command'
    Assert (@(Get-AssuranceCheck ($assurance.Replace('tools/parser.ps1', '../parser.ps1')) $assurancePaths $assuranceWorkflow $assuranceReadme | Where-Object { $_.Id -eq 'K22-TEST-25' -and $_.Status -eq 'FAIL' }).Count -eq 1) 'assurance: traversal paths cannot satisfy targets'

    Assert (@(Get-MissingLocks @('src/a/a.csproj', 'README.md')) -contains 'NuGet (packages.lock.json)') 'locks: missing nuget'
    Assert (@(Get-MissingLocks @('src/a/a.csproj', 'src/a/packages.lock.json')).Count -eq 0) 'locks: nuget ok'
    Assert (@(Get-MissingLocks @('samples/x/package.json')).Count -eq 0) 'locks: samples ignored'
    Assert (@(Get-MissingLocks @('Cargo.toml', 'Cargo.lock', 'go.mod')) -contains 'Go') 'locks: go'

    $sha = '0123456789abcdef0123456789abcdef01234567'
    Assert (Test-StandardsReleaseCall "jobs:`n  release:`n    uses: KofTwentyTwo/standards/.github/workflows/release-nuget.yml@$sha # v1.0.0") 'release call: pinned'
    Assert (-not (Test-StandardsReleaseCall "    uses: KofTwentyTwo/standards/.github/workflows/release-nuget.yml@main")) 'release call: branch ref'
    Assert (-not (Test-StandardsReleaseCall "    uses: KofTwentyTwo/standards/.github/workflows/dotnet.yml@$sha")) 'release call: not a release workflow'
    Assert (-not (Test-StandardsReleaseCall "    uses: Someone/standards/.github/workflows/release-nuget.yml@$sha")) 'release call: other owner'
    Assert (Test-StandardsReleaseCall "    uses: ./.github/workflows/release-nuget.yml") 'release call: local in standards'
    Assert ((Get-RequiredContexts @('AppKit.slnx', 'README.md')) -contains 'ci / build-test') 'contexts: dotnet build-test'
    Assert ((Get-RequiredContexts @('src/a/a.csproj')) -contains 'ci / format') 'contexts: dotnet format'
    Assert (-not ((Get-RequiredContexts @('README.md')) -contains 'ci / build-test')) 'contexts: docs repo'
    Assert ((Get-RequiredContexts @('README.md')) -contains 'security / sca') 'contexts: shared'

    Assert ('src/App/App.csproj' -match $script:BuildManifestPattern) 'manifest: csproj'
    Assert ('AppKit.slnx' -match $script:BuildManifestPattern) 'manifest: slnx'
    Assert ('tools/x/package.json' -match $script:BuildManifestPattern) 'manifest: nested package.json'
    Assert (-not ('policies/sdlc.md' -match $script:BuildManifestPattern)) 'manifest: docs file'
    Assert ('bin/app.exe' -match $script:BinaryPattern) 'binary: exe'
    Assert (-not ('Assets/app.ico' -match $script:BinaryPattern)) 'binary: icon allowed'
    Assert ('gradle/wrapper/gradle-wrapper.jar' -cmatch $script:AllowedBinaryPattern) 'binary: gradle wrapper allowed'
    Assert ('build-logic/gradle/wrapper/gradle-wrapper.jar' -cmatch $script:AllowedBinaryPattern) 'binary: nested gradle wrapper allowed'
    Assert ('.mvn/wrapper/maven-wrapper.jar' -cmatch $script:AllowedBinaryPattern) 'binary: maven wrapper allowed'
    Assert (-not ('libs/gradle-wrapper.jar' -cmatch $script:AllowedBinaryPattern)) 'binary: wrapper name elsewhere still flagged'
    Assert (-not ('gradle/wrapper/evil.jar' -cmatch $script:AllowedBinaryPattern)) 'binary: other jar in wrapper dir flagged'

    # ---- Gitea: shared workflow references (K22-CI-11) ----
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml@v1') -eq 'VERSIONED') 'gitea pin: self: major tag'
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows/.gitea/workflows/maven.yaml@v1.4.2') -eq 'VERSIONED') 'gitea pin: self: exact tag'
    Assert ((Get-UsesPinState "self:KofTwentyTwo/ci-workflows/.gitea/workflows/security.yaml@$sha") -eq 'PINNED') 'gitea pin: self: sha'
    Assert ((Get-UsesPinState "KofTwentyTwo/ci-workflows/.gitea/workflows/security.yaml@$sha") -eq 'PINNED') 'gitea pin: owner path sha'
    Assert ((Get-UsesPinState 'https://git.kof22.com/KofTwentyTwo/ci-workflows/.gitea/workflows/node.yaml@v1') -eq 'VERSIONED') 'gitea pin: full URL tag'
    Assert ((Get-UsesPinState '"self:KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml@v1"') -eq 'VERSIONED') 'gitea pin: quoted'
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml@main') -notin 'PINNED', 'VERSIONED') 'gitea pin: branch ref rejected'
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml@v1-rc') -notin 'PINNED', 'VERSIONED') 'gitea pin: tag look-alike rejected'
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml') -notin 'PINNED', 'VERSIONED') 'gitea pin: no ref rejected'
    Assert ((Get-UsesPinState 'self:Someone/ci-workflows/.gitea/workflows/lint.yaml@v1') -notin 'PINNED', 'VERSIONED') 'gitea pin: other owner needs a sha'
    Assert ((Get-UsesPinState 'self:KofTwentyTwo/ci-workflows-fork/.gitea/workflows/lint.yaml@v1') -notin 'PINNED', 'VERSIONED') 'gitea pin: look-alike repository needs a sha'
    Assert ((Get-UsesPinState 'self:koftwentytwo/ci-workflows/.gitea/workflows/lint.yaml@v1') -notin 'PINNED', 'VERSIONED') 'gitea pin: case variant is not first-party'
    Assert ((Get-UsesPinState 'https://evil.example/KofTwentyTwo/ci-workflows/.gitea/workflows/lint.yaml@v1') -notin 'PINNED', 'VERSIONED') 'gitea pin: other host needs a sha'
    Assert ((Get-UsesPinState "self:Someone/tool/.gitea/workflows/x.yaml@$sha") -eq 'PINNED') 'gitea pin: other self: repo by sha'
    Assert ((Get-UsesPinState 'actions/checkout@v1.4.2') -eq 'ref is not a full commit SHA') 'gitea pin: third-party tags still rejected'
    Assert ((Get-UsesPinState "https://github.com/actions/checkout@$sha") -eq 'PINNED') 'gitea pin: third-party URL by sha'
    Assert ((Get-UsesPinState 'builtin:checkout') -eq 'LOCAL') 'gitea pin: builtin action'
    Assert ((Get-UsesPinState 'builtin:') -notin 'PINNED', 'LOCAL', 'VERSIONED') 'gitea pin: empty builtin rejected'

    # ---- Gitea: shared release and gate workflows (K22-CI-30, K22-CI-20..23) ----
    Assert (Test-StandardsReleaseCall "jobs:`n  release:`n    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/release-maven.yaml@$sha # v1.2.0") 'gitea release call: sha'
    Assert (Test-StandardsReleaseCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/release-qqq-all.yaml@v1.2.0") 'gitea release call: exact tag'
    Assert (Test-StandardsReleaseCall "    uses: KofTwentyTwo/ci-workflows/.gitea/workflows/release-mobile.yaml@v2.0.1") 'gitea release call: no self prefix'
    Assert (-not (Test-StandardsReleaseCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/release-node.yaml@v1")) 'gitea release call: moving major tag rejected'
    Assert (-not (Test-StandardsReleaseCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/release-node.yaml@main")) 'gitea release call: branch rejected'
    Assert (-not (Test-StandardsReleaseCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/maven.yaml@$sha")) 'gitea release call: build workflow is not a release workflow'
    Assert (-not (Test-StandardsReleaseCall "    uses: self:Someone/ci-workflows/.gitea/workflows/release-maven.yaml@$sha")) 'gitea release call: other owner'
    Assert (-not (Test-StandardsReleaseCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/release-dotnet.yaml@v1.2.0-evil")) 'gitea release call: tag suffix rejected'
    Assert (Test-SharedWorkflowCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/security.yaml@v1" 'security') 'shared call: gitea security'
    Assert (Test-SharedWorkflowCall "    uses: KofTwentyTwo/standards/.github/workflows/security.yml@$sha" 'security') 'shared call: github security'
    Assert (Test-SharedWorkflowCall "    uses: ./.github/workflows/security.yml" 'security') 'shared call: local security'
    Assert (Test-SharedWorkflowCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/pr-gates.yaml@v1" 'pr-gates') 'shared call: gitea pr-gates'
    Assert (-not (Test-SharedWorkflowCall "    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/security-lite.yaml@v1" 'security')) 'shared call: look-alike name'
    Assert (-not (Test-SharedWorkflowCall "    uses: self:Someone/ci-workflows/.gitea/workflows/security.yaml@v1" 'security')) 'shared call: other owner'

    # ---- Gitea: commands inputs are executed scripts (K22-CI-12, K22-TEST-25) ----
    $giteaCaller = "name: build`non:`n  push:`njobs:`n  build:`n    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/windows.yaml@v1`n    with:`n      commands: |`n        pwsh -File ./tools/fuzz.ps1 -Iterations 10`n        echo `${{ github.head_ref }}"
    $giteaInjection = @(Find-TemplateInjection $giteaCaller)
    Assert ($giteaInjection.Count -eq 1 -and $giteaInjection[0].Expression -eq 'github.head_ref') 'gitea injection: commands input scanned'
    Assert (@(Find-TemplateInjection ($giteaCaller.Replace('github.head_ref', 'github.sha'))).Count -eq 0) 'gitea injection: trusted expression in commands'
    Assert (@(Get-RunBlocks $giteaCaller).Count -eq 0) 'run blocks: commands excluded by default'
    Assert (@(Get-RunBlocks $giteaCaller -IncludeCommands).Count -eq 1) 'run blocks: commands included on request'
    $giteaAssurance = $assurance.Replace('.github/workflows/ci.yml', '.gitea/workflows/build.yaml').Replace('./tools/fuzz.ps1', 'pwsh -File ./tools/fuzz.ps1')
    $giteaWorkflows = @{ '.gitea/workflows/build.yaml' = $giteaCaller }
    Assert (@(Get-AssuranceCheck $giteaAssurance $assurancePaths $giteaWorkflows $assuranceReadme | Where-Object Status -ne 'REVIEW').Count -eq 0) 'assurance: gitea workflow commands input accepted'
    $giteaCommented = @{ '.gitea/workflows/build.yaml' = $giteaCaller.Replace('        pwsh -File', '        # pwsh -File') }
    Assert (@(Get-AssuranceCheck $giteaAssurance $assurancePaths $giteaCommented $assuranceReadme | Where-Object { $_.Id -eq 'K22-TEST-25' -and $_.Status -eq 'FAIL' }).Count -eq 1) 'assurance: commented gitea command fails'
    Assert (@(Get-AssuranceCheck ($giteaAssurance.Replace('.gitea/workflows/build.yaml', '.forgejo/workflows/build.yaml')) $assurancePaths $giteaWorkflows $assuranceReadme | Where-Object { $_.Id -eq 'K22-TEST-25' -and $_.Status -eq 'FAIL' }).Count -eq 1) 'assurance: unknown workflow directory fails'
    Assert ('.gitea/workflows/build.yaml' -cmatch $script:WorkflowPathPattern) 'workflow path: gitea'
    Assert ('.github/workflows/ci.yml' -cmatch $script:WorkflowPathPattern) 'workflow path: github'
    Assert (-not ('.gitea/workflows/sub/x.yaml' -cmatch $script:WorkflowPathPattern)) 'workflow path: nested ignored'

    # ---- Remotes and forge detection (K22-REPO-13) ----
    $remotes = @{
        'ssh://git@git.kof22.com:22/KofTwentyTwo/standards.git'       = 'Gitea|KofTwentyTwo/standards'
        'git@git.kof22.com:QRun-IO/qqq-android.git'                   = 'Gitea|QRun-IO/qqq-android'
        'https://git.kof22.com/QRun-IO/qqq-ios'                       = 'Gitea|QRun-IO/qqq-ios'
        'https://user:secret@git.kof22.com/QRun-IO/qqq-ios.git'       = 'Gitea|QRun-IO/qqq-ios'
        'https://github.com/KofTwentyTwo/AppKit.git'                  = 'GitHub|KofTwentyTwo/AppKit'
        'git@github.com:KofTwentyTwo/AppKit.git'                      = 'GitHub|KofTwentyTwo/AppKit'
        'ssh://git@ssh.github.com:443/KofTwentyTwo/standards.git'     = 'GitHub|KofTwentyTwo/standards'
        'https://gitlab.example.com/group/project.git'                = 'Unknown|group/project'
    }
    foreach ($url in $remotes.Keys)
    {
        $parsed = Resolve-RemoteRepository $url
        Assert ($null -ne $parsed -and "$($parsed.Forge)|$($parsed.Repository)" -eq $remotes[$url]) "remote: $($remotes[$url])"
    }
    Assert (-not ((Resolve-RemoteRepository 'https://user:secret@git.kof22.com/QRun-IO/qqq-ios.git' | Out-String) -match 'secret')) 'remote: credentials never returned'
    foreach ($bad in '', 'C:/Git/repo', '../repo', 'https://git.kof22.com/only-owner', 'https://git.kof22.com/a/b/c', 'https://git.kof22.com/../x', 'file:///tmp/a/b')
    {
        Assert ($null -eq (Resolve-RemoteRepository $bad)) "remote: rejects '$bad'"
    }

    # ---- Workflow triggers (K22-CI-17 on Gitea runners) ----
    Assert ((Get-GiteaTriggerCheck @('push', 'workflow_dispatch', 'schedule', 'workflow_call')).Status -eq 'PASS') 'shared runners accept trusted triggers'
    Assert ((Get-GiteaTriggerCheck @('pull_request', 'push')).Status -eq 'WARN') 'fork approval still requires review'
    Assert ((Get-GiteaTriggerCheck @('pull_request', 'pull_request_target')).Status -eq 'FAIL') 'unsafe trigger takes priority'
    Assert ((Get-GiteaTriggerCheck @('unknown')).Status -eq 'REVIEW') 'unknown trigger needs review'
    Assert ((Get-GiteaTriggerCheck @()).Status -eq 'REVIEW') 'empty workflow needs review'
    Assert (((Get-WorkflowTriggers "name: x`non:`n  push:`n    branches: [main]`n  schedule:`n    - cron: '0 4 * * 1'`njobs: {}") -join ',') -eq 'push,schedule') 'triggers: block mapping'
    Assert (((Get-WorkflowTriggers "on: [push, pull_request]`njobs: {}") -join ',') -eq 'push,pull_request') 'triggers: flow list'
    Assert (((Get-WorkflowTriggers "on: push`njobs: {}") -join ',') -eq 'push') 'triggers: scalar'
    Assert (((Get-WorkflowTriggers "on: { push: { branches: [main, dev] }, pull_request_target: {} }") -join ',') -eq 'push,pull_request_target') 'triggers: nested flow mapping'
    Assert (((Get-WorkflowTriggers "`"on`":`n  - push`n  - workflow_dispatch`njobs: {}") -join ',') -eq 'push,workflow_dispatch') 'triggers: quoted key, block list'
    Assert (@(Get-WorkflowTriggers "name: x`njobs:`n  on:`n    push:").Count -eq 0) 'triggers: nested on key ignored'

    # ---- Renovate alongside Dependabot (K22-REPO-30, K22-DEP-20) ----
    Assert ((Get-DependencyUpdateTools @('renovate.json', 'README.md')) -contains 'Renovate') 'updates: renovate.json'
    Assert ((Get-DependencyUpdateTools @('.gitea/renovate.json')) -contains 'Renovate') 'updates: .gitea/renovate.json'
    Assert ((Get-DependencyUpdateTools @('.renovaterc.json5')) -contains 'Renovate') 'updates: .renovaterc.json5'
    Assert ((Get-DependencyUpdateTools @('.github/dependabot.yml')) -contains 'Dependabot') 'updates: dependabot'
    Assert (@(Get-DependencyUpdateTools @('docs/renovate.json', 'templates/repo/dependabot.yml')).Count -eq 0) 'updates: nested copies ignored'
    Assert (@(Get-DependencyUpdateTools @('renovate.json', '.github/dependabot.yaml')).Count -eq 2) 'updates: both'

    # ---- Project types: Kotlin/Gradle/Android ----
    $android = @('settings.gradle.kts', 'build.gradle.kts', 'app/build.gradle.kts', 'app/src/main/AndroidManifest.xml', 'app/src/main/kotlin/io/qrun/App.kt', 'gradle/libs.versions.toml', 'gradlew', 'gradle.lockfile')
    $types = Get-ProjectTypes $android
    Assert ($types -contains 'Kotlin' -and $types -contains 'Gradle' -and $types -contains 'Android') "types: android kotlin ($($types -join ','))"
    Assert (-not ($types -contains 'Java')) 'types: kotlin is not java'
    Assert ((Get-ProjectTypes @('build.gradle.kts')) -contains 'Kotlin') 'types: gradle kotlin dsl alone is kotlin'
    Assert ((Get-ProjectTypes @('src/Main.kt')) -contains 'Kotlin') 'types: kt source'
    Assert (-not ((Get-ProjectTypes @('samples/demo/Main.kt', 'README.md')) -contains 'Kotlin')) 'types: samples ignored'
    Assert ((Get-ProjectTypes @('pom.xml', 'src/main/java/A.java')) -contains 'Java') 'types: java'
    Assert (@(Get-ProjectTypes @('README.md', 'policies/sdlc.md')).Count -eq 0) 'types: docs only'
    Assert (-not ((Get-ProjectTypes @('configs/java/gradle-checkstyle.gradle.kts', 'configs/typescript/tsconfig.json')) -contains 'Kotlin')) 'types: shared config snippets ignored'
    Assert (-not ((Get-ProjectTypes @('scripts/release.main.kts')) -contains 'Kotlin')) 'types: a lone Kotlin script is not a Kotlin project'
    Assert ('settings.gradle.kts' -match $script:BuildManifestPattern) 'manifest: settings.gradle.kts'
    Assert ('app/build.gradle.kts' -match $script:BuildManifestPattern) 'manifest: module build.gradle.kts'
    Assert (@(Get-MissingLocks @('build.gradle.kts', 'app/build.gradle.kts')) -contains 'Gradle') 'locks: gradle missing'
    Assert (@(Get-MissingLocks $android).Count -eq 0) 'locks: gradle.lockfile ok'
    Assert (@(Get-MissingLocks @('build.gradle.kts', 'settings-gradle.lockfile')).Count -eq 0) 'locks: settings lockfile ok'

    # ---- Gitea settings findings (K22-REPO-20, K22-REPO-21, K22-REPO-22, K22-CI-01) ----
    $giteaRepo = @{ default_branch = 'main'; allow_squash_merge = $true; allow_merge_commits = $false; allow_rebase = $false; allow_rebase_explicit = $false; allow_fast_forward_only_merge = $false; default_merge_style = 'squash'; default_delete_branch_after_merge = $true }
    $goodRule = @{ rule_name = 'main'; enable_push = $false; enable_force_push = $false; require_signed_commits = $true; block_on_outdated_branch = $true; enable_status_check = $true; status_check_contexts = @('build / security*', 'build / pr-gates*'); required_approvals = 0; dismiss_stale_approvals = $true; block_on_rejected_reviews = $true; block_admin_merge_override = $true }
    $exact = @{ name_pattern = 'v4.3.0'; whitelist_usernames = @('maintainer'); whitelist_teams = @() }
    Assert (Test-IndividualReleaseTags @($exact)) 'QRun: exact stable tag for one account'
    Assert (-not (Test-IndividualReleaseTags @())) 'QRun: no protection'
    foreach ($pattern in 'v4.3.*', 'v1.2.3-rc', 'v01.0.0', 'v1x0x0', 'V1.0.0', 'v1.0.0/other')
    {
        $badTag = $exact.Clone()
        $badTag.name_pattern = $pattern
        Assert (-not (Test-IndividualReleaseTags @($exact, $badTag))) "QRun: malformed or mixed tags $pattern"
    }
    $badTag = $exact.Clone()
    $badTag.whitelist_usernames = @('first', 'second')
    Assert (-not (Test-IndividualReleaseTags @($badTag))) 'QRun: multiple users'
    $badTag.whitelist_usernames = @()
    Assert (-not (Test-IndividualReleaseTags @($badTag))) 'QRun: no users'
    $badTag = $exact.Clone()
    $badTag.whitelist_teams = @('additional')
    Assert (-not (Test-IndividualReleaseTags @($badTag))) 'QRun: additional team'
    $profileRepo = @{ full_name = 'QRun-IO/qqq'; default_branch = 'develop'; allow_squash_merge = $true; has_issues = $true }
    $site = 'https://git.kof22.com'
    foreach ($name in 'qqq', 'qbit-assistant', 'qbit-scripting', 'qbit-quick-search')
    {
        $profileRepo.full_name = "QRun-IO/$name"
        Assert (Test-QRunDevelopRepository $site $profileRepo) "QRun: $name uses release evidence"
    }
    foreach ($other in 'Other/qqq', 'QRun-IO/qqq-cli', 'QRun-IO/qbit-studio', 'QRun-IO/qbit-scripting-dev')
    {
        $profileRepo.full_name = $other
        Assert (-not (Test-QRunDevelopRepository $site $profileRepo)) "QRun: exclude $other"
    }
    $profileRepo.full_name = 'QRun-IO/qqq'
    Assert (-not (Test-QRunDevelopRepository 'https://elsewhere.example' $profileRepo)) 'QRun: exclude another forge'
    $profileRepo.default_branch = 'main'
    Assert (-not (Test-QRunDevelopRepository $site $profileRepo)) 'QRun: main keeps every protection'
    Assert (-not (Test-QRunDevelopRepository $site @{})) 'QRun: missing metadata'
    Assert ((Get-GiteaSettingStatus $true $true) -eq 'REVIEW') 'QRun: configuration differences require review'
    Assert ((Get-GiteaSettingStatus $true $false) -eq 'FAIL') 'QRun: no alternative for broken controls'
    Assert ((Get-GiteaSettingStatus $false $true) -eq 'FAIL') 'QRun: no alternative outside scope'
    $good = Get-GiteaBranchProtectionFindings $giteaRepo @($goodRule) 0
    Assert ($good.Problems.Count -eq 0 -and $good.Contexts.Count -eq 2) "gitea protection: complete ($($good.Problems -join '; '))"
    $legacy = $goodRule.Clone(); $legacy.Remove('rule_name'); $legacy['branch_name'] = 'main'; $legacy.Remove('block_admin_merge_override'); $legacy.Remove('enable_force_push')
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @($legacy) 0).Problems.Count -eq 0) 'gitea protection: older server fields'
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @() 0).Problems -contains 'no branch protection rule for main') 'gitea protection: missing'
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @(@{ rule_name = 'main*' }) 0).Problems -contains 'no branch protection rule for main') 'gitea protection: glob is not the main rule'
    $pushRule = $goodRule.Clone(); $pushRule['enable_push'] = $true; $pushRule['require_signed_commits'] = $false
    $push = Get-GiteaBranchProtectionFindings $giteaRepo @($pushRule) 0
    Assert ($push.Problems -contains 'direct pushes to main are allowed' -and $push.Problems -contains 'signed commits not required') 'gitea protection: pushes and signatures'
    $approval = Get-GiteaBranchProtectionFindings $giteaRepo @($goodRule) 1
    Assert ($approval.Aspects -contains 'approval count' -and $approval.Aspects.Count -eq 1) 'gitea protection: approval count is its own aspect'
    $noChecks = $goodRule.Clone(); $noChecks['enable_status_check'] = $false
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @($noChecks) 0).Problems -contains 'no required status checks') 'gitea protection: status checks required'
    $emptyChecks = $goodRule.Clone(); $emptyChecks['status_check_contexts'] = @('  ')
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @($emptyChecks) 0).Problems -contains 'no required status checks') 'gitea protection: blank contexts are not checks'
    $adminOverride = $goodRule.Clone(); $adminOverride['block_admin_merge_override'] = $false
    Assert ((Get-GiteaBranchProtectionFindings $giteaRepo @($adminOverride) 0).Problems -contains 'administrators can merge without meeting the rule') 'gitea protection: admin override'
    $master = $giteaRepo.Clone(); $master['default_branch'] = 'master'
    Assert ((Get-GiteaBranchProtectionFindings $master @($goodRule) 0).Problems -contains "default branch is 'master'") 'gitea protection: default branch'
    Assert (@(Get-GiteaTagProtectionFindings @(@{ name_pattern = 'v*'; whitelist_usernames = @('maintainer'); whitelist_teams = @() })).Count -eq 0) 'gitea tags: protected'
    Assert ((Get-GiteaTagProtectionFindings @()) -contains 'no tag protection for v* release tags') 'gitea tags: missing'
    Assert ((Get-GiteaTagProtectionFindings @(@{ name_pattern = 'release-*'; whitelist_usernames = @('m') })) -contains 'no tag protection for v* release tags') 'gitea tags: other pattern'
    Assert ((Get-GiteaTagProtectionFindings @(@{ name_pattern = 'v*'; whitelist_usernames = $null; whitelist_teams = $null })) -contains 'no maintainer is allowed to create release tags') 'gitea tags: empty allow-list'
    Assert (@(Get-GiteaMergeFindings $giteaRepo).Count -eq 0) 'gitea merge: squash only'
    $mergeRepo = $giteaRepo.Clone(); $mergeRepo['allow_merge_commits'] = $true; $mergeRepo['default_delete_branch_after_merge'] = $false
    $mergeProblems = Get-GiteaMergeFindings $mergeRepo
    Assert ($mergeProblems -contains 'merge commits allowed' -and $mergeProblems -contains 'head branches not deleted after merge') 'gitea merge: problems'
    Assert ((Get-GiteaMergeFindings $null) -contains 'repository settings unreadable') 'gitea merge: unreadable'

    if ($failures.Count -gt 0)
    {
        $failures | ForEach-Object { Write-Host "FAIL  $_" -ForegroundColor Red }
        Write-Host "$($failures.Count) self-test assertion(s) failed." -ForegroundColor Red
        exit 1
    }
    Write-Host 'Self-test passed.' -ForegroundColor Green
    exit 0
}

if ($LoadHelpers) { return }
if ($SelfTest) { Invoke-SelfTest }

# =================================================================================
# Repository access: local clone or GitHub API
# =================================================================================
if (-not $Repository -and -not $LocalPath) { throw 'Give -Repository owner/name, -LocalPath, or both.' }
if (-not $Repository -and -not $StaticOnly) { throw '-Repository is required unless -StaticOnly is used.' }
if ($StaticOnly -and -not $LocalPath) { throw '-StaticOnly needs -LocalPath.' }

function Invoke-GhApi
{
    # Returns @{ Ok; Status; Data }. Never throws for HTTP errors.
    param([string] $Path, [switch] $Paginate)
    $ghArgs = @('api', '-H', 'Accept: application/vnd.github+json', '-H', 'X-GitHub-Api-Version: 2022-11-28')
    if ($Paginate) { $ghArgs += @('--paginate', '--slurp') }
    $ghArgs += $Path
    $output = & gh @ghArgs 2>&1
    $text = ($output | ForEach-Object { "$_" }) -join "`n"
    if ($LASTEXITCODE -eq 0)
    {
        $data = if ($text.Trim()) { try { $text | ConvertFrom-Json -Depth 50 } catch { $text } } else { $null }
        return @{ Ok = $true; Status = 200; Data = $data }
    }
    $status = if ($text -match 'HTTP (\d{3})') { [int] $Matches[1] } else { 0 }
    return @{ Ok = $false; Status = $status; Data = $text }
}

# ---------------------------------------------------------------------------------
# Forge: Gitea (git.kof22.com, canonical) or GitHub
# ---------------------------------------------------------------------------------
$script:Origin = $null
if ($LocalPath)
{
    $originUrl = & git -C $LocalPath remote get-url origin 2>$null
    if ($LASTEXITCODE -eq 0 -and $originUrl) { $script:Origin = Resolve-RemoteRepository ([string] $originUrl) }
}
$script:Forge = switch ($Forge)
{
    'Gitea' { 'Gitea' }
    'GitHub' { 'GitHub' }
    default { if ($script:Origin -and $script:Origin.Forge -eq 'Gitea') { 'Gitea' } else { 'GitHub' } }
}
if ($script:Forge -eq 'Gitea' -and $GiteaUrl -notmatch '^https://[A-Za-z0-9.-]+(?::\d{1,5})?/?$')
{
    throw '-GiteaUrl must be an https:// base URL (the token is never sent over plain HTTP).'
}
$script:GiteaApiBase = $GiteaUrl.TrimEnd('/') + '/api/v1'

function Invoke-GiteaApi
{
    # Returns @{ Ok; Status; Data }. Never throws for HTTP or network errors, and never
    # includes the token in its output.
    param([string] $Path, [switch] $Raw, [switch] $Paginate)
    $headers = @{ Accept = 'application/json' }
    if ($env:GITEA_TOKEN) { $headers['Authorization'] = "token $($env:GITEA_TOKEN)" }
    $items = [System.Collections.Generic.List[object]]::new()
    for ($page = 1; $page -le 20; $page++)
    {
        $uri = "$script:GiteaApiBase/$Path"
        if ($Paginate) { $uri += $(if ($uri.Contains('?')) { '&' } else { '?' }) + "limit=50&page=$page" }
        try
        {
            $response = Invoke-WebRequest -Uri $uri -Headers $headers -Method Get -TimeoutSec 20 -SkipHttpErrorCheck -MaximumRedirection 0 -ErrorAction Stop
        }
        catch
        {
            return @{ Ok = $false; Status = 0; Data = 'Gitea API unreachable' }
        }
        $status = [int] $response.StatusCode
        if ($status -lt 200 -or $status -ge 300) { return @{ Ok = $false; Status = $status; Data = $null } }
        $content = if ($response.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($response.Content) } else { [string] $response.Content }
        if ($Raw) { return @{ Ok = $true; Status = $status; Data = $content } }
        $data = if ($content.Trim()) { try { ConvertFrom-Json -InputObject $content -AsHashtable -Depth 50 } catch { $null } } else { $null }
        if (-not $Paginate) { return @{ Ok = $true; Status = $status; Data = $data } }
        $batch = @($data | Where-Object { $null -ne $_ })
        foreach ($item in $batch) { $items.Add($item) }
        if ($batch.Count -lt 50) { break }
    }
    return @{ Ok = $true; Status = 200; Data = $items.ToArray() }
}

# Gitea settings checks need a token and a reachable API; otherwise they are skipped
# with a clear UNKNOWN instead of failing.
$script:GiteaState = 'NotUsed'
$script:GiteaSkipReason = ''
if ($script:Forge -eq 'Gitea' -and -not $StaticOnly)
{
    $probe = Invoke-GiteaApi 'version'
    if (-not $probe.Ok)
    {
        $script:GiteaState = 'Unreachable'
        $script:GiteaSkipReason = "Gitea API at $GiteaUrl unreachable$(if ($probe.Status) { " (HTTP $($probe.Status))" }); Gitea settings checks skipped"
    }
    elseif (-not $env:GITEA_TOKEN)
    {
        $script:GiteaState = 'NoToken'
        $script:GiteaSkipReason = 'GITEA_TOKEN not set; Gitea settings checks skipped (needs a read-only token with repository admin visibility)'
    }
    else { $script:GiteaState = 'Ok' }
}

$script:Paths = @()
$script:LocalRoot = $null
if ($LocalPath)
{
    $script:LocalRoot = (Resolve-Path $LocalPath).Path
    Push-Location $script:LocalRoot
    try
    {
        $tracked = git ls-files 2>$null
        if ($LASTEXITCODE -eq 0 -and $tracked)
        {
            $script:Paths = @($tracked)
            $untracked = @(git ls-files --others --exclude-standard 2>$null)
            $script:Paths += $untracked
        }
        else
        {
            $script:Paths = @(Get-ChildItem -Recurse -File -Force |
                Where-Object { $_.FullName -notmatch '[\\/](\.git|bin|obj|node_modules)[\\/]' } |
                ForEach-Object { [IO.Path]::GetRelativePath($script:LocalRoot, $_.FullName).Replace('\', '/') })
        }
    }
    finally { Pop-Location }
}
elseif ($script:Forge -eq 'Gitea')
{
    if ($script:GiteaState -eq 'Unreachable') { throw "Cannot list $Repository contents: $($script:GiteaSkipReason). Pass -LocalPath to check a local clone." }
    $giteaRepoInfo = Invoke-GiteaApi "repos/$Repository"
    if (-not $giteaRepoInfo.Ok) { throw "Cannot read $Repository on Gitea (HTTP $($giteaRepoInfo.Status)). Pass -LocalPath or set GITEA_TOKEN." }
    $script:GiteaRef = [string] $giteaRepoInfo.Data['default_branch']
    $collected = [System.Collections.Generic.List[string]]::new()
    for ($page = 1; $page -le 50; $page++)
    {
        $tree = Invoke-GiteaApi "repos/$Repository/git/trees/$([uri]::EscapeDataString($script:GiteaRef))?recursive=true&per_page=1000&page=$page"
        if (-not $tree.Ok) { throw "Cannot list $Repository contents on Gitea (HTTP $($tree.Status))." }
        foreach ($entry in @($tree.Data['tree'])) { if ($entry -and $entry['type'] -eq 'blob') { $collected.Add([string] $entry['path']) } }
        if ($tree.Data['truncated'] -ne $true) { break }
    }
    $script:Paths = $collected.ToArray()
}
else
{
    $tree = Invoke-GhApi "repos/$Repository/git/trees/HEAD?recursive=1"
    if (-not $tree.Ok) { throw "Cannot list $Repository contents (HTTP $($tree.Status))." }
    $script:Paths = @($tree.Data.tree | Where-Object type -eq 'blob' | ForEach-Object path)
}

function Get-FileText
{
    param([string] $Path)
    if ($script:LocalRoot)
    {
        $full = Join-Path $script:LocalRoot $Path
        if (Test-Path -LiteralPath $full -PathType Leaf) { return Get-Content -LiteralPath $full -Raw }
        return $null
    }
    if ($script:Forge -eq 'Gitea')
    {
        $segments = ($Path -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
        $raw = Invoke-GiteaApi "repos/$Repository/raw/$segments`?ref=$([uri]::EscapeDataString($script:GiteaRef))" -Raw
        if ($raw.Ok) { return $raw.Data }
        return $null
    }
    $r = & gh api -H 'Accept: application/vnd.github.raw' "repos/$Repository/contents/$Path" 2>$null
    if ($LASTEXITCODE -ne 0) { return $null }
    return ($r -join "`n")
}

function Find-FirstPath
{
    param([string[]] $Candidates)
    foreach ($c in $Candidates)
    {
        $hit = $script:Paths | Where-Object { $_ -ieq $c } | Select-Object -First 1
        if ($hit) { return $hit }
    }
    return $null
}

$repoName = if ($Repository) { $Repository } else { Split-Path -Leaf $script:LocalRoot }
if (-not $Repository)
{
    # Local static checks can identify exact exception scope without contacting the
    # forge. A clone whose origin is not on Gitea (git.kof22.com) or GitHub keeps its
    # directory name.
    if ($script:Origin -and $script:Origin.Forge -in 'Gitea', 'GitHub') { $repoName = $script:Origin.Repository }
}
$script:ProjectTypes = @(Get-ProjectTypes $script:Paths)

# =================================================================================
# Static checks: required files (K22-REPO-01 .. 11)
# =================================================================================
$license = $script:Paths | Where-Object { $_ -match '^(LICENSE|LICENCE|COPYING)(\.(md|txt))?$|^LICENSES?/' } | Select-Object -First 1
if ($license) { Add-Result 'K22-REPO-01' 'PASS' $license } else { Add-Result 'K22-REPO-01' 'FAIL' 'no LICENSE, COPYING, or LICENSES/ at the root' }

$readmePath = Find-FirstPath @('README.md', 'README')
if (-not $readmePath) { Add-Result 'K22-REPO-02' 'FAIL' 'no README.md' }
else
{
    $readme = Get-FileText $readmePath
    $missing = @()
    # Documentation-only repositories (no build manifest) replace the install, usage,
    # and build sections with a single "How to use" section.
    $docsOnly = -not ($script:Paths | Where-Object { $_ -match $script:BuildManifestPattern } | Select-Object -First 1)
    if ($docsOnly)
    {
        if ($readme -notmatch '(?im)^#{1,3} .*how to use') { $missing += '"How to use" section (documentation-only repository)' }
    }
    else
    {
        if ($readme -notmatch '(?im)^#{1,3} .*(install|download|getting started)') { $missing += 'install section' }
        if ($readme -notmatch '(?im)^#{1,3} .*(usage|using|use |user guide|quick ?start)') { $missing += 'usage section' }
        if ($readme -notmatch '(?im)^#{1,3} .*(build|from source|develop)') { $missing += 'build-from-source section' }
    }
    if ($readme -notmatch '(?i)\btier\b') { $missing += 'tier statement' }
    if ($readme -notmatch '(?i)KofTwentyTwo standards') { $missing += 'standards version statement' }
    if ($readme -notmatch 'SECURITY\.md') { $missing += 'link to SECURITY.md' }
    if ($readme -notmatch 'CONTRIBUTING\.md') { $missing += 'link to CONTRIBUTING.md' }
    if ($missing) { Add-Result 'K22-REPO-02' 'FAIL' ('README.md lacks: ' + ($missing -join ', ')) } else { Add-Result 'K22-REPO-02' 'PASS' 'README.md has every required section' }
}

$missingHygiene = @('.gitignore', '.gitattributes', '.editorconfig') | Where-Object { -not (Find-FirstPath @($_)) }
if ($missingHygiene) { Add-Result 'K22-REPO-03' 'FAIL' ('missing ' + ($missingHygiene -join ', ')) }
else
{
    $attributes = Get-FileText '.gitattributes'
    if ($attributes -match '(?m)^\*\s+.*eol=lf') { Add-Result 'K22-REPO-03' 'PASS' '.gitignore, .gitattributes (LF), .editorconfig present' }
    else { Add-Result 'K22-REPO-03' 'WARN' '.gitattributes does not normalize to LF (`* text=auto eol=lf`); allowed only if the language profile says so' }
}

# K22-REPO-04: gitleaks over history when installed locally; API secret alerts otherwise.
$secretDetails = @()
$secretStatus = 'UNKNOWN'
if ($script:LocalRoot -and (Get-Command gitleaks -ErrorAction SilentlyContinue))
{
    $null = & gitleaks git $script:LocalRoot --redact --no-banner --exit-code 3 --log-level error 2>&1
    switch ($LASTEXITCODE)
    {
        0 { $secretStatus = 'PASS'; $secretDetails += 'gitleaks: no findings in history' }
        3 { $secretStatus = 'FAIL'; $secretDetails += "gitleaks found secrets (run: gitleaks git $LocalPath --redact)" }
        default { $secretDetails += "gitleaks could not scan (exit $LASTEXITCODE)" }
    }
}
else { $secretDetails += 'gitleaks not run (no local clone or not installed)' }
if (-not $StaticOnly -and $script:Forge -eq 'Gitea')
{
    # Gitea has no secret-scanning alerts; the CI gitleaks gate (K22-CI-20) and the
    # local scan above are the evidence.
    $secretDetails += 'Gitea has no secret-scanning alerts API (gitleaks in CI is authoritative)'
}
elseif (-not $StaticOnly)
{
    $alerts = Invoke-GhApi "repos/$Repository/secret-scanning/alerts?state=open&per_page=100"
    if ($alerts.Ok)
    {
        $count = @($alerts.Data).Count
        if ($count -gt 0) { $secretStatus = 'FAIL'; $secretDetails += "$count open secret-scanning alert(s)" }
        elseif ($secretStatus -ne 'FAIL') { $secretStatus = 'PASS'; $secretDetails += 'no open secret-scanning alerts' }
    }
    else { $secretDetails += "secret-scanning alerts unreadable (HTTP $($alerts.Status))" }
}
Add-Result 'K22-REPO-04' $secretStatus ($secretDetails -join '; ')

$binaries = @($script:Paths | Where-Object { $_ -match $script:BinaryPattern -and $_ -cnotmatch $script:AllowedBinaryPattern })
if ($binaries) { Add-Result 'K22-REPO-05' 'FAIL' ("$($binaries.Count) generated/binary file(s): " + (($binaries | Select-Object -First 5) -join ', ')) }
else { Add-Result 'K22-REPO-05' 'PASS' 'no generated executables or archives tracked' }

$securityPath = Find-FirstPath @('SECURITY.md', '.github/SECURITY.md', 'docs/SECURITY.md')
if (-not $securityPath) { Add-Result 'K22-REPO-06' 'FAIL' 'no SECURITY.md' }
else
{
    $security = Get-FileText $securityPath
    $missing = @()
    if ($security -notmatch '(?i)security/advisories/new|private vulnerability report|report a vulnerability') { $missing += 'private reporting instructions' }
    if ($security -notmatch '(?i)\b\d+\s*(business\s+)?days?\b') { $missing += 'response timeframes' }
    if ($security -notmatch '(?im)^#{1,3} .*support') { $missing += 'supported versions section' }
    if ($security -notmatch '(?i)contact|maintainer|@[A-Za-z0-9-]+') { $missing += 'security contact' }
    if ($missing) { Add-Result 'K22-REPO-06' 'FAIL' ("$securityPath lacks: " + ($missing -join ', ')) } else { Add-Result 'K22-REPO-06' 'PASS' $securityPath }
}

$contributingPath = Find-FirstPath @('CONTRIBUTING.md', '.github/CONTRIBUTING.md', 'docs/CONTRIBUTING.md')
if (-not $contributingPath) { Add-Result 'K22-REPO-07' 'FAIL' 'no CONTRIBUTING.md' }
else
{
    $contributing = Get-FileText $contributingPath
    $missing = @()
    if ($contributing -notmatch '(?i)signed-off-by|developer certificate of origin|\bDCO\b') { $missing += 'DCO sign-off' }
    if ($contributing -notmatch '(?i)conventional commit') { $missing += 'commit convention' }
    if ($contributing -notmatch '(?i)\btest') { $missing += 'how to run tests' }
    if ($missing) { Add-Result 'K22-REPO-07' 'FAIL' ("$contributingPath lacks: " + ($missing -join ', ')) } else { Add-Result 'K22-REPO-07' 'PASS' $contributingPath }
}

$codeownersPath = Find-FirstPath @('CODEOWNERS', '.gitea/CODEOWNERS', '.github/CODEOWNERS', 'docs/CODEOWNERS')
if (-not $codeownersPath) { Add-Result 'K22-REPO-08' 'FAIL' 'no CODEOWNERS' }
elseif ((Get-FileText $codeownersPath) -match '(?m)^\*\s+@') { Add-Result 'K22-REPO-08' 'PASS' "$codeownersPath has a default owner" }
else { Add-Result 'K22-REPO-08' 'FAIL' "$codeownersPath has no '* @owner' rule" }

$missingLocks = @(Get-MissingLocks $script:Paths)
$anyManifest = @($script:LockRules | Where-Object { $rule = $_; $script:Paths | Where-Object { $_ -match $rule.Manifest } }).Count -gt 0
if (-not $anyManifest) { Add-Result 'K22-REPO-09' 'N/A' 'no package manifests found' }
elseif ($missingLocks) { Add-Result 'K22-REPO-09' 'FAIL' ('manifest without lock file: ' + ($missingLocks -join ', ')) }
else { Add-Result 'K22-REPO-09' 'PASS' 'every manifest has a lock file' }

$owner = ($Repository -split '/')[0]
if ($StaticOnly) { Add-Result 'K22-REPO-10' 'UNKNOWN' 'needs the API (static mode)' }
elseif ($script:Forge -eq 'Gitea')
{
    if ($script:GiteaState -ne 'Ok') { Add-Result 'K22-REPO-10' 'UNKNOWN' $script:GiteaSkipReason }
    else
    {
        # Gitea shows an organization's `.profile` repository; `.github` is accepted too.
        $shared = @('.profile', '.github') | Where-Object { (Invoke-GiteaApi "repos/$owner/$_").Ok } | Select-Object -First 1
        if ($shared) { Add-Result 'K22-REPO-10' 'PASS' "account-wide $owner/$shared repository exists on Gitea" }
        else { Add-Result 'K22-REPO-10' 'FAIL' "no $owner/.profile (or .github) repository on Gitea for shared community files" }
    }
}
else
{
    $dotGithub = Invoke-GhApi "repos/$owner/.github"
    if ($dotGithub.Ok) { Add-Result 'K22-REPO-10' 'PASS' 'account-wide .github repository exists' }
    else { Add-Result 'K22-REPO-10' 'FAIL' "no $owner/.github repository for shared community files" }
}

# OpenSSF Scorecard supports GitHub (and GitLab) only, so a repository hosted only on
# Gitea has no Scorecard to show.
$hasGitHubWorkflows = @($script:Paths | Where-Object { $_ -cmatch '^\.github/workflows/[^/]+\.ya?ml$' }).Count -gt 0
if ($readmePath -and (Get-FileText $readmePath) -match '(?i)scorecard') { Add-Result 'K22-REPO-11' 'PASS' 'README shows the Scorecard badge' }
elseif ($script:Forge -eq 'Gitea' -and -not $hasGitHubWorkflows) { Add-Result 'K22-REPO-11' 'N/A' 'Gitea-hosted: OpenSSF Scorecard does not support Gitea' }
else { Add-Result 'K22-REPO-11' 'FAIL' 'README has no OpenSSF Scorecard badge' }

# K22-REPO-13: origin points at the repository's canonical forge.
if (-not $script:LocalRoot) { Add-Result 'K22-REPO-13' 'N/A' 'no local clone to read remotes from' }
elseif (-not $script:Origin) { Add-Result 'K22-REPO-13' 'FAIL' 'no recognizable origin remote' }
elseif ($script:Origin.Forge -eq 'Gitea') { Add-Result 'K22-REPO-13' 'PASS' "origin is the canonical Gitea forge ($($script:Origin.Host)/$($script:Origin.Repository))" }
elseif ($script:Origin.Forge -eq 'GitHub') { Add-Result 'K22-REPO-13' 'PASS' "origin is GitHub ($($script:Origin.Repository)); allowed while the repository is hosted there" }
else { Add-Result 'K22-REPO-13' 'FAIL' "origin is on $($script:Origin.Host), which is neither git.kof22.com nor github.com" }

# =================================================================================
# Static checks: workflows (K22-CI-*)
# =================================================================================
$workflowPaths = @($script:Paths | Where-Object { $_ -cmatch $script:WorkflowPathPattern })
$giteaWorkflowPaths = @($workflowPaths | Where-Object { $_.StartsWith('.gitea/') })
$workflows = @{}
foreach ($p in $workflowPaths) { $workflows[$p] = Get-FileText $p }
$allWorkflowText = ($workflows.Values -join "`n")

# Assurance records fail closed when required evidence is absent. A positive static
# check is REVIEW: identity, applicability and actual CI execution need verification.
$assuranceReadme = if ($readmePath) { Get-FileText $readmePath } else { '' }
if ($assuranceReadme -match '(?im)\bTier(?:\*\*)?\s*[:|]\s*(?:\*\*)?\s*Internal\b') { $script:Levels['K22-REPO-12'] = 'SHOULD' }
foreach ($check in Get-AssuranceCheck (Get-FileText 'docs/security/assurance.json') $script:Paths $workflows $assuranceReadme)
{
    Add-Result $check.Id $check.Status $check.Detail $check.Aspects
}

function Test-Calls
{
    # True when any workflow calls the named shared workflow: KofTwentyTwo/standards on
    # GitHub or KofTwentyTwo/ci-workflows on Gitea.
    param([string] $Name)
    return Test-SharedWorkflowCall $allWorkflowText $Name
}

if ($workflowPaths.Count -eq 0)
{
    foreach ($id in 'K22-CI-01', 'K22-CI-10', 'K22-CI-11', 'K22-CI-12', 'K22-CI-13', 'K22-CI-14', 'K22-CI-15', 'K22-CI-18', 'K22-CI-20', 'K22-CI-21', 'K22-CI-22', 'K22-CI-23', 'K22-CI-24')
    {
        Add-Result $id 'FAIL' 'no Gitea Actions (.gitea/workflows) or GitHub Actions (.github/workflows) workflows'
    }
}
else
{
    # K22-CI-10: top-level permissions, never write at the top.
    $bad = foreach ($p in $workflowPaths)
    {
        $perm = Get-TopLevelPermissions $workflows[$p]
        if (-not $perm) { "$p (no top-level permissions)" }
        elseif ($perm -match 'write') { "$p ($perm)" }
    }
    if ($bad) { Add-Result 'K22-CI-10' 'FAIL' ('top-level permissions missing or writable: ' + (($bad | Select-Object -First 6) -join '; ')) }
    else { Add-Result 'K22-CI-10' 'PASS' "$($workflowPaths.Count) workflow(s) start read-only" }

    # K22-CI-11: SHA / digest pinning.
    $unpinned = foreach ($p in $workflowPaths)
    {
        foreach ($u in Get-WorkflowUses $workflows[$p])
        {
            $state = Get-UsesPinState $u.Uses
            if ($state -notin 'PINNED', 'LOCAL', 'VERSIONED') { "$(Split-Path -Leaf $p):$($u.Line) $($u.Uses) ($state)" }
        }
        foreach ($m in [regex]::Matches($workflows[$p], '(?m)^[ \t]*(?:image|container):[ \t]*([^\s#]+)'))
        {
            if ($m.Groups[1].Value -notmatch '@sha256:' -and $m.Groups[1].Value -notmatch '^\$\{\{') { "$(Split-Path -Leaf $p) image $($m.Groups[1].Value) (not pinned by digest)" }
        }
    }
    if ($unpinned) { Add-Result 'K22-CI-11' 'FAIL' ("$(@($unpinned).Count) unpinned: " + ((@($unpinned) | Select-Object -First 5) -join '; ')) }
    else { Add-Result 'K22-CI-11' 'PASS' 'every action pinned to a commit SHA (or a KofTwentyTwo/ci-workflows release tag), every image to a digest' }

    # K22-CI-12: untrusted input interpolated into run:.
    $injections = foreach ($p in $workflowPaths)
    {
        foreach ($f in Find-TemplateInjection $workflows[$p]) { "$(Split-Path -Leaf $p):$($f.Line) `${{ $($f.Expression) }}" }
    }
    if ($injections) { Add-Result 'K22-CI-12' 'FAIL' ('untrusted input in run: ' + ((@($injections) | Select-Object -First 5) -join '; ')) }
    else { Add-Result 'K22-CI-12' 'PASS' 'no untrusted expressions inside run: (zizmor in CI is authoritative)' }

    # K22-CI-13: dangerous triggers.
    $dangerous = @($workflowPaths | Where-Object { $workflows[$_] -match '(?m)^\s*(pull_request_target|workflow_run)\s*:' })
    if ($dangerous) { Add-Result 'K22-CI-13' 'WARN' ('uses pull_request_target/workflow_run; confirm no PR code runs with secrets: ' + ($dangerous -join ', ')) }
    else { Add-Result 'K22-CI-13' 'PASS' 'no pull_request_target or workflow_run triggers' }

    # K22-CI-14: persist-credentials.
    $persisted = foreach ($p in $workflowPaths) { foreach ($line in Find-PersistedCheckout $workflows[$p]) { "$(Split-Path -Leaf $p):$line" } }
    if ($persisted) { Add-Result 'K22-CI-14' 'FAIL' ("checkout without persist-credentials: false at " + ((@($persisted) | Select-Object -First 8) -join ', ')) }
    else { Add-Result 'K22-CI-14' 'PASS' 'every checkout drops its credentials' }

    # K22-CI-15: no caches in release workflows.
    $releaseFlows = @($workflowPaths | Where-Object { $workflows[$_] -match '(?ms)^\s*tags:\s*(\[[^\]]*v\*|\r?\n\s*-\s*["'']?v\*)' })
    $cached = @($releaseFlows | Where-Object { $workflows[$_] -match 'actions/cache@|(?m)^\s*cache:\s*(true|[''"]?(npm|pip|yarn|pnpm|gradle|maven|nuget)[''"]?)|(?m)^\s*enable-cache:\s*true' })
    if ($releaseFlows.Count -eq 0) { Add-Result 'K22-CI-15' 'N/A' 'no tag-triggered release workflow' }
    elseif ($cached) { Add-Result 'K22-CI-15' 'FAIL' ('release workflow restores a cache: ' + ($cached -join ', ')) }
    else { Add-Result 'K22-CI-15' 'PASS' 'release workflows use no caches' }

    # K22-CI-17 (static half): self-hosted labels in GitHub workflows. Gitea runners are
    # self-hosted by design; their workflows are checked for untrusted triggers below.
    $selfHosted = @($workflowPaths | Where-Object { $_.StartsWith('.github/') -and $workflows[$_] -match '(?m)runs-on:.*self-hosted' })

    # K22-CI-18: timeouts on jobs that run steps.
    $jobsWithoutTimeout = foreach ($p in $workflowPaths)
    {
        $text = $workflows[$p]
        $stepsJobs = ([regex]::Matches($text, '(?m)^\s{4}steps:')).Count
        $timeouts = ([regex]::Matches($text, '(?m)^\s{4}timeout-minutes:')).Count
        if ($stepsJobs -gt $timeouts) { "$(Split-Path -Leaf $p) ($($stepsJobs - $timeouts) job(s))" }
    }
    if ($jobsWithoutTimeout) { Add-Result 'K22-CI-18' 'FAIL' ('jobs without timeout-minutes: ' + ($jobsWithoutTimeout -join ', ')) }
    else { Add-Result 'K22-CI-18' 'PASS' 'every job has a timeout' }

    # K22-CI-20..24: the scanners are wired in.
    $securityHint = if ($script:Forge -eq 'Gitea') { 'KofTwentyTwo/ci-workflows security.yaml' } else { 'KofTwentyTwo/standards security.yml' }
    $usesSecurity = Test-Calls 'security'
    if ($usesSecurity -or $allWorkflowText -match 'gitleaks') { Add-Result 'K22-CI-20' 'PASS' $(if ($usesSecurity) { 'security.yml (secrets job)' } else { 'gitleaks step' }) }
    else { Add-Result 'K22-CI-20' 'FAIL' "no gitleaks scan in CI (call $securityHint)" }

    # SCA = Trivy for CVEs plus OSV-Scanner for malicious (MAL-) packages.
    $scaWired = $usesSecurity -or ($allWorkflowText -match 'trivy' -and $allWorkflowText -match 'osv-scanner')
    $scheduled = @($workflowPaths | Where-Object { $workflows[$_] -match '(?m)^\s*schedule:' -and ($workflows[$_] -match 'security\.ya?ml|trivy') })
    if ($scaWired -and $scheduled) { Add-Result 'K22-CI-21' 'PASS' 'SCA (CVEs and malicious packages) runs on changes and on a schedule' }
    elseif ($scaWired) { Add-Result 'K22-CI-21' 'FAIL' 'SCA is wired in but has no weekly schedule' }
    elseif ($allWorkflowText -match 'trivy') { Add-Result 'K22-CI-21' 'FAIL' "Trivy runs but nothing checks for malicious packages (OSV-Scanner); call $securityHint" }
    else { Add-Result 'K22-CI-21' 'FAIL' "no SCA in CI (call $securityHint)" }

    # CodeQL runs as the GitHub action, or as the CodeQL CLI in a Gitea job.
    $codeqlRuns = $allWorkflowText -match 'github/codeql-action/analyze@|codeql\s+database\s+analyze'
    if ((Test-Calls 'codeql') -or ($codeqlRuns -and $allWorkflowText -match 'security-extended'))
    {
        Add-Result 'K22-CI-22' 'PASS' 'CodeQL security-extended'
    }
    elseif ($codeqlRuns) { Add-Result 'K22-CI-22' 'FAIL' 'CodeQL runs without the security-extended suite or a severity gate' }
    elseif ($script:Forge -eq 'Gitea') { Add-Result 'K22-CI-22' 'FAIL' 'no CodeQL analysis (on Gitea run the CodeQL CLI with security-extended in CI, or record an exception)' }
    else { Add-Result 'K22-CI-22' 'FAIL' 'no CodeQL workflow' }

    if ($usesSecurity -or ($allWorkflowText -match 'zizmor' -and $allWorkflowText -match 'actionlint')) { Add-Result 'K22-CI-23' 'PASS' 'zizmor and actionlint run in CI' }
    else { Add-Result 'K22-CI-23' 'FAIL' 'workflows are not linted by zizmor and actionlint in CI' }

    if ($allWorkflowText -match 'ossf/scorecard-action@') { Add-Result 'K22-CI-24' 'PASS' 'Scorecard workflow present' }
    elseif ($script:Forge -eq 'Gitea' -and -not $hasGitHubWorkflows) { Add-Result 'K22-CI-24' 'N/A' 'Gitea-hosted: OpenSSF Scorecard does not support Gitea' }
    else { Add-Result 'K22-CI-24' 'FAIL' 'no OpenSSF Scorecard workflow' }

    # K22-CI-30: release only through the standards' reusable release workflow.
    if ($releaseFlows.Count -eq 0) { Add-Result 'K22-CI-30' 'N/A' 'no tag-triggered release workflow' }
    else
    {
        $direct = @($releaseFlows | Where-Object { -not (Test-StandardsReleaseCall $workflows[$_]) })
        if ($direct.Count -eq 0) { Add-Result 'K22-CI-30' 'PASS' 'releases through a pinned shared release workflow (KofTwentyTwo/ci-workflows release-*.yaml or KofTwentyTwo/standards release-*.yml)' }
        else { Add-Result 'K22-CI-30' 'FAIL' ('tag workflow does not call a pinned shared release workflow (KofTwentyTwo/ci-workflows release-*.yaml@<sha|vX.Y.Z> or KofTwentyTwo/standards release-*.yml@<sha>): ' + ($direct -join ', ')) }
    }
}

Add-Result 'K22-CI-02' 'REVIEW' 'tests run on every PR and push: confirm in the language workflow'
Add-Result 'K22-CI-03' 'REVIEW' 'CI commands match CONTRIBUTING.md'
Add-Result 'K22-CI-31' 'REVIEW' 'the release workflow re-runs every main gate'

$giteaCheck = $null
if ($giteaWorkflowPaths.Count -gt 0)
{
    $events = foreach ($path in $giteaWorkflowPaths)
    {
        $triggers = @(Get-WorkflowTriggers $workflows[$path])
        if ($triggers.Count -eq 0) { 'unrecognized' } else { $triggers }
    }
    $giteaCheck = Get-GiteaTriggerCheck $events
}

# =================================================================================
# Forge settings (API): GitHub or Gitea
# =================================================================================
$settingsIds = 'K22-REPO-20', 'K22-REPO-21', 'K22-REPO-22', 'K22-REPO-30', 'K22-REPO-31', 'K22-REPO-32', 'K22-REPO-40', 'K22-REPO-41', 'K22-CI-01', 'K22-CI-16'
$updateTools = @(Get-DependencyUpdateTools $script:Paths)
$updateDetail = if ($updateTools.Count -gt 0) { 'dependency updates: ' + ($updateTools -join ' and ') } else { 'no Renovate or Dependabot configuration' }
if ($StaticOnly)
{
    foreach ($id in $settingsIds)
    {
        $detail = 'needs the API (static mode)'
        if ($id -eq 'K22-REPO-30') { $detail += "; $updateDetail" }
        Add-Result $id 'UNKNOWN' $detail
    }
    if ($workflowPaths.Count -gt 0 -and $selfHosted) { Add-Result 'K22-CI-17' 'FAIL' ('self-hosted runner label in ' + ($selfHosted -join ', ')) }
    elseif ($giteaCheck) { Add-Result 'K22-CI-17' $giteaCheck.Status $giteaCheck.Detail }
    else { Add-Result 'K22-CI-17' 'UNKNOWN' 'no self-hosted labels in workflows; runner registrations need the API' }
}
elseif ($script:Forge -eq 'Gitea')
{
    # K22-CI-17 needs no API on Gitea: the triggers above are the static evidence.
    if ($workflowPaths.Count -gt 0 -and $selfHosted) { Add-Result 'K22-CI-17' 'FAIL' ('self-hosted runner label in ' + ($selfHosted -join ', ')) }
    elseif ($giteaCheck) { Add-Result 'K22-CI-17' $giteaCheck.Status $giteaCheck.Detail }
    else { Add-Result 'K22-CI-17' 'N/A' 'no Gitea workflows run on the forge runners' }

    if ($script:GiteaState -ne 'Ok')
    {
        foreach ($id in $settingsIds) { Add-Result $id 'UNKNOWN' $script:GiteaSkipReason }
    }
    else
    {
        $repoResponse = Invoke-GiteaApi "repos/$Repository"
        if (-not $repoResponse.Ok) { throw "Cannot read $Repository on Gitea (HTTP $($repoResponse.Status))." }
        $gr = $repoResponse.Data
        if ($gr -isnot [System.Collections.IDictionary]) { throw "Unexpected Gitea response for $Repository." }

        # Maintainers (admin collaborators) decide the approval count (K22-REPO-20).
        $maintainerCount = 1
        $collaborators = Invoke-GiteaApi "repos/$Repository/collaborators" -Paginate
        if ($collaborators.Ok)
        {
            $admins = @($collaborators.Data | Where-Object {
                    $login = [string] $_['login']
                    $permission = if ($login) { Invoke-GiteaApi "repos/$Repository/collaborators/$([uri]::EscapeDataString($login))/permission" } else { $null }
                    $permission -and $permission.Ok -and $permission.Data -is [System.Collections.IDictionary] -and $permission.Data['permission'] -eq 'admin'
                })
            if ($admins.Count -ge 1) { $maintainerCount = $admins.Count }
        }
        $expectedApprovals = if ($maintainerCount -ge 2) { 1 } else { 0 }

        $developReview = Test-QRunDevelopRepository $GiteaUrl $gr
        $protections = Invoke-GiteaApi "repos/$Repository/branch_protections"
        if (-not $protections.Ok)
        {
            Add-Result 'K22-REPO-20' 'UNKNOWN' "branch protections unreadable (HTTP $($protections.Status))"
            Add-Result 'K22-CI-01' 'UNKNOWN' 'branch protections unreadable'
        }
        else
        {
            $branchStatus = Get-GiteaSettingStatus $developReview (@($protections.Data).Count -eq 0)
            $branch = Get-GiteaBranchProtectionFindings $gr @($protections.Data) $expectedApprovals
            if ($branch.Problems.Count -gt 0) { Add-Result 'K22-REPO-20' $branchStatus ('main protection: ' + ($branch.Problems -join '; ')) -Aspects $branch.Aspects }
            else { Add-Result 'K22-REPO-20' 'PASS' "main protected ($expectedApprovals approval(s) for $maintainerCount maintainer(s)), signed commits, no direct or force pushes" }
            # Gitea contexts are named by the caller's workflow and jobs, so a person
            # confirms they are the K22-CI-01 gates.
            if (-not $branch.Rule -or $branch.Contexts.Count -eq 0 -or $branch.Rule['enable_status_check'] -ne $true) { Add-Result 'K22-CI-01' $branchStatus 'main protection requires no status checks' }
            else { Add-Result 'K22-CI-01' 'REVIEW' ("requires $($branch.Contexts.Count) status check pattern(s): " + ($branch.Contexts -join ', ') + '; confirm they cover the pr-gates and security jobs') }
        }

        $tagProtections = Invoke-GiteaApi "repos/$Repository/tag_protections"
        if (-not $tagProtections.Ok) { Add-Result 'K22-REPO-21' 'UNKNOWN' "tag protections unreadable (HTTP $($tagProtections.Status))" }
        else
        {
            $tagProblems = @(Get-GiteaTagProtectionFindings @($tagProtections.Data))
            if ($developReview -and (Test-IndividualReleaseTags @($tagProtections.Data)))
            {
                $names = @($tagProtections.Data | ForEach-Object { $_['name_pattern'] })
                Add-Result 'K22-REPO-21' 'REVIEW' ("protected versions: " + ($names -join ', ') + '; verify the target tag and sole maintainer before release')
            }
            elseif ($tagProblems.Count -gt 0) { Add-Result 'K22-REPO-21' 'FAIL' ($tagProblems -join '; ') }
            else { Add-Result 'K22-REPO-21' 'PASS' 'v* release tags protected; only allow-listed maintainers create them' }
        }

        $mergeProblems = @(Get-GiteaMergeFindings $gr)
        if ($mergeProblems.Count -gt 0) { Add-Result 'K22-REPO-22' (Get-GiteaSettingStatus $developReview ($gr['allow_squash_merge'] -eq $true)) ($mergeProblems -join '; ') } else { Add-Result 'K22-REPO-22' 'PASS' 'squash only, branches deleted after merge' }

        # K22-REPO-30: Gitea has no native PVR, secret scanning, Dependabot or immutable
        # releases; Renovate plus the CI gates are the equivalents.
        if ($updateTools -notcontains 'Renovate') { Add-Result 'K22-REPO-30' 'FAIL' "no Renovate configuration (Dependabot does not run on Gitea); $updateDetail" -Aspects @('renovate') }
        else { Add-Result 'K22-REPO-30' 'REVIEW' "$updateDetail; verify the SECURITY.md private channel, CI gitleaks/Trivy/OSV-Scanner gates and draft-first releases (Gitea has no native equivalents)" }

        Add-Result 'K22-REPO-31' 'REVIEW' 'Gitea exposes no Actions token or fork-approval settings through the API; verify the repository Actions settings and K22-CI-17 triggers'
        Add-Result 'K22-REPO-32' 'N/A' 'Gitea has no allowed-actions setting; K22-CI-11 pinning and KofTwentyTwo/ci-workflows are the control'

        $hyg = @()
        if ($gr['has_issues'] -ne $true) { $hyg += 'issues disabled' }
        if ($gr['has_wiki'] -eq $true) { $hyg += 'wiki enabled' }
        if ($hyg) { Add-Result 'K22-REPO-40' (Get-GiteaSettingStatus $developReview ($gr['has_issues'] -eq $true)) ($hyg -join '; ') } else { Add-Result 'K22-REPO-40' 'PASS' 'issues on, wiki off' }

        $topics = Invoke-GiteaApi "repos/$Repository/topics"
        $topicNames = if ($topics.Ok -and $topics.Data) { @($topics.Data['topics']) | Where-Object { $_ } } else { @() }
        $meta = @()
        if (-not $gr['description']) { $meta += 'no description' }
        if (@($topicNames).Count -eq 0) { $meta += 'no topics' }
        if (-not $gr['website']) { $meta += 'no website' }
        if ($meta) { Add-Result 'K22-REPO-41' 'FAIL' ($meta -join '; ') } else { Add-Result 'K22-REPO-41' 'PASS' 'description, topics, website' }

        # K22-CI-16: Gitea has no deployment environments; list repository secrets for
        # a person to confirm only release jobs on protected tags use them.
        $giteaSecrets = Invoke-GiteaApi "repos/$Repository/actions/secrets" -Paginate
        if (-not $giteaSecrets.Ok) { Add-Result 'K22-CI-16' 'UNKNOWN' "repository secrets unreadable (HTTP $($giteaSecrets.Status))" }
        else
        {
            $secretNames = @($giteaSecrets.Data | ForEach-Object { $_['name'] } | Where-Object { $_ })
            if ($secretNames.Count -eq 0) { Add-Result 'K22-CI-16' 'PASS' 'no repository-level secrets (organization secrets reach only shared release jobs)' }
            else { Add-Result 'K22-CI-16' 'REVIEW' ("repository secret(s) $($secretNames -join ', '); verify only release jobs on protected tags use them, or move them to OIDC") }
        }
    }
}
else
{
    $repo = Invoke-GhApi "repos/$Repository"
    if (-not $repo.Ok) { throw "Cannot read $Repository (HTTP $($repo.Status))." }
    $r = $repo.Data

    # Maintainers with admin or maintain access decide the approval count (K22-REPO-20).
    $collaborators = Invoke-GhApi "repos/$Repository/collaborators?affiliation=all&per_page=100"
    $maintainerCount = if ($collaborators.Ok) { @($collaborators.Data | Where-Object { $_.permissions.admin -or $_.permissions.maintain }).Count } else { 1 }
    $expectedApprovals = if ($maintainerCount -ge 2) { 1 } else { 0 }

    $rulesets = Invoke-GhApi "repos/$Repository/rulesets?includes_parents=true&per_page=100"
    $mainRuleset = $null; $tagRuleset = $null
    if ($rulesets.Ok)
    {
        foreach ($rs in @($rulesets.Data))
        {
            $detail = Invoke-GhApi "repos/$Repository/rulesets/$($rs.id)"
            if (-not $detail.Ok) { continue }
            if ($rs.name -eq 'protect-main') { $mainRuleset = $detail.Data }
            if ($rs.name -eq 'protect-release-tags') { $tagRuleset = $detail.Data }
        }
    }

    if (-not $rulesets.Ok) { Add-Result 'K22-REPO-20' 'UNKNOWN' "rulesets unreadable (HTTP $($rulesets.Status))"; Add-Result 'K22-CI-01' 'UNKNOWN' 'rulesets unreadable' }
    elseif (-not $mainRuleset) { Add-Result 'K22-REPO-20' 'FAIL' 'no ruleset named protect-main'; Add-Result 'K22-CI-01' 'FAIL' 'no protect-main ruleset requiring the standard checks' }
    else
    {
        $problems = [System.Collections.Generic.List[string]]::new()
        $aspects = [System.Collections.Generic.List[string]]::new()
        if ($r.default_branch -ne 'main') { $problems.Add("default branch is '$($r.default_branch)'") }
        if ($mainRuleset.enforcement -ne 'active') { $problems.Add("enforcement is $($mainRuleset.enforcement)") }
        $includes = @($mainRuleset.conditions.ref_name.include)
        if (-not ($includes -contains '~DEFAULT_BRANCH' -or $includes -contains 'refs/heads/main')) { $problems.Add('does not target main') }
        if (@($mainRuleset.bypass_actors).Count -gt 0) { $problems.Add("$(@($mainRuleset.bypass_actors).Count) bypass actor(s)") }
        $rules = @{}
        foreach ($rule in @($mainRuleset.rules)) { $rules[$rule.type] = $rule }
        foreach ($t in 'deletion', 'non_fast_forward', 'pull_request', 'required_status_checks', 'required_linear_history', 'required_signatures')
        {
            if (-not $rules.ContainsKey($t)) { $problems.Add("missing rule $t") }
        }
        if ($rules.ContainsKey('pull_request'))
        {
            $pr = $rules['pull_request'].parameters
            if ($pr.required_approving_review_count -ne $expectedApprovals) { $problems.Add("approvals = $($pr.required_approving_review_count), expected $expectedApprovals for $maintainerCount maintainer(s)"); $aspects.Add('approval count') }
            if (-not $pr.required_review_thread_resolution) { $problems.Add('review threads need not be resolved') }
            if ($expectedApprovals -ge 1 -and -not $pr.dismiss_stale_reviews_on_push) { $problems.Add('stale approvals are not dismissed') }
            if ($expectedApprovals -ge 1 -and -not $pr.require_last_push_approval) { $problems.Add('last pusher may approve') }
        }
        if ($rules.ContainsKey('required_status_checks') -and -not $rules['required_status_checks'].parameters.strict_required_status_checks_policy)
        {
            $problems.Add('branch need not be up to date before merging')
        }
        # Every problem other than the approval count is its own aspect.
        foreach ($i in 0..($problems.Count - 1)) { if ($problems.Count -gt 0 -and $problems[$i] -notmatch '^approvals = ') { $aspects.Add($problems[$i]) } }
        if ($problems.Count -gt 0) { Add-Result 'K22-REPO-20' 'FAIL' ('protect-main: ' + ($problems -join '; ')) -Aspects $aspects }
        else { Add-Result 'K22-REPO-20' 'PASS' "protect-main complete ($expectedApprovals approval(s) for $maintainerCount maintainer(s))" }

        # K22-CI-01: required contexts.
        $contexts = if ($rules.ContainsKey('required_status_checks')) { @($rules['required_status_checks'].parameters.required_status_checks | ForEach-Object context) } else { @() }
        $missingContexts = @((Get-RequiredContexts $script:Paths) | Where-Object { $contexts -notcontains $_ })
        foreach ($prefix in $script:RequiredContextPrefixes) { if (-not ($contexts | Where-Object { $_.StartsWith($prefix) })) { $missingContexts += "$prefix (...)" } }
        if ($missingContexts) { Add-Result 'K22-CI-01' 'FAIL' ('protect-main does not require: ' + ($missingContexts -join ', ') + $(if ($contexts) { " (requires: $($contexts -join ', '))" } else { '' })) }
        else { Add-Result 'K22-CI-01' 'PASS' "requires $($contexts.Count) checks including every standard context" }
    }

    if (-not $rulesets.Ok) { Add-Result 'K22-REPO-21' 'UNKNOWN' 'rulesets unreadable' }
    elseif (-not $tagRuleset) { Add-Result 'K22-REPO-21' 'FAIL' 'no ruleset named protect-release-tags' }
    else
    {
        $problems = [System.Collections.Generic.List[string]]::new()
        if ($tagRuleset.target -ne 'tag') { $problems.Add("targets $($tagRuleset.target)") }
        if ($tagRuleset.enforcement -ne 'active') { $problems.Add("enforcement is $($tagRuleset.enforcement)") }
        if (@($tagRuleset.conditions.ref_name.include) -notcontains 'refs/tags/v*') { $problems.Add('does not target refs/tags/v*') }
        $types = @($tagRuleset.rules | ForEach-Object type)
        foreach ($t in 'creation', 'deletion', 'update', 'non_fast_forward') { if ($types -notcontains $t) { $problems.Add("missing rule $t") } }
        # Exactly one bypass actor: the repository admin role (RepositoryRole id 5), so
        # only the maintainer can create release tags.
        $bypass = @($tagRuleset.bypass_actors)
        $adminBypass = @($bypass | Where-Object { $_.actor_type -eq 'RepositoryRole' -and $_.actor_id -eq 5 })
        if ($adminBypass.Count -ne 1) { $problems.Add('the repository admin role is not the bypass actor') }
        if ($bypass.Count -ne $adminBypass.Count) { $problems.Add("$($bypass.Count - $adminBypass.Count) bypass actor(s) other than the repository admin role") }
        if ($problems.Count -gt 0) { Add-Result 'K22-REPO-21' 'FAIL' ('protect-release-tags: ' + ($problems -join '; ')) }
        else { Add-Result 'K22-REPO-21' 'PASS' 'release tags immutable; only the maintainer creates them' }
    }

    $mergeProblems = @()
    if (-not $r.allow_squash_merge) { $mergeProblems += 'squash merge disabled' }
    if ($r.allow_merge_commit) { $mergeProblems += 'merge commits allowed' }
    if ($r.allow_rebase_merge) { $mergeProblems += 'rebase merge allowed' }
    if (-not $r.delete_branch_on_merge) { $mergeProblems += 'head branches not auto-deleted' }
    if ($r.allow_squash_merge -and $r.squash_merge_commit_title -ne 'PR_TITLE') { $mergeProblems += "squash title is $($r.squash_merge_commit_title)" }
    if ($r.allow_squash_merge -and $r.squash_merge_commit_message -ne 'PR_BODY') { $mergeProblems += "squash message is $($r.squash_merge_commit_message)" }
    if ($mergeProblems) { Add-Result 'K22-REPO-22' 'FAIL' ($mergeProblems -join '; ') } else { Add-Result 'K22-REPO-22' 'PASS' 'squash only, PR title/body, branches auto-deleted' }

    # K22-REPO-30: security features.
    $sec = [System.Collections.Generic.List[string]]::new(); $unknown = [System.Collections.Generic.List[string]]::new()
    $pvr = Invoke-GhApi "repos/$Repository/private-vulnerability-reporting"
    if ($pvr.Ok) { if (-not $pvr.Data.enabled) { $sec.Add('private vulnerability reporting off') } } else { $unknown.Add('private vulnerability reporting') }
    $sa = $r.PSObject.Properties['security_and_analysis']
    if ($sa -and $sa.Value)
    {
        foreach ($feature in 'secret_scanning', 'secret_scanning_push_protection', 'dependabot_security_updates')
        {
            $f = $sa.Value.PSObject.Properties[$feature]
            if (-not $f -or $f.Value.status -ne 'enabled') { $sec.Add("$feature off") }
        }
    }
    else { $unknown.Add('security_and_analysis (needs admin)') }
    $alertsOn = Invoke-GhApi "repos/$Repository/vulnerability-alerts"
    if ($alertsOn.Ok) { } elseif ($alertsOn.Status -eq 404) { $sec.Add('Dependabot alerts off') } else { $unknown.Add('Dependabot alerts') }
    $cs = Invoke-GhApi "repos/$Repository/code-scanning/analyses?per_page=1"
    if ($cs.Ok) { if (@($cs.Data).Count -eq 0) { $sec.Add('code scanning has no analyses') } }
    elseif ($cs.Status -eq 404) { $sec.Add('code scanning not set up') } else { $unknown.Add('code scanning') }
    $imm = Invoke-GhApi "repos/$Repository/immutable-releases"
    if ($imm.Ok) { if (-not $imm.Data.enabled) { $sec.Add('immutable releases off') } } elseif ($imm.Status -eq 404) { $sec.Add('immutable releases off') } else { $unknown.Add('immutable releases') }
    if ($sec.Count -gt 0) { Add-Result 'K22-REPO-30' 'FAIL' ($sec -join '; ') }
    elseif ($unknown.Count -gt 0) { Add-Result 'K22-REPO-30' 'UNKNOWN' ('could not read: ' + ($unknown -join ', ')) }
    else { Add-Result 'K22-REPO-30' 'PASS' 'PVR, secret scanning + push protection, Dependabot alerts + updates, code scanning, immutable releases' }

    # K22-REPO-31 / 32: Actions permissions.
    $wfPerm = Invoke-GhApi "repos/$Repository/actions/permissions/workflow"
    $forkPolicy = Invoke-GhApi "repos/$Repository/actions/permissions/fork-pr-contributor-approval"
    if (-not $wfPerm.Ok) { Add-Result 'K22-REPO-31' 'UNKNOWN' "Actions permissions unreadable (HTTP $($wfPerm.Status))" }
    else
    {
        $p = @()
        if ($wfPerm.Data.default_workflow_permissions -ne 'read') { $p += "default GITHUB_TOKEN is $($wfPerm.Data.default_workflow_permissions)" }
        if ($wfPerm.Data.can_approve_pull_request_reviews) { $p += 'workflows can create/approve pull requests' }
        if ($forkPolicy.Ok) { if ($forkPolicy.Data.approval_policy -notin 'first_time_contributors', 'all_external_contributors') { $p += "fork PR approval policy is $($forkPolicy.Data.approval_policy)" } }
        else { $p += "fork PR approval policy unreadable (HTTP $($forkPolicy.Status))" }
        if ($p) { Add-Result 'K22-REPO-31' 'FAIL' ($p -join '; ') } else { Add-Result 'K22-REPO-31' 'PASS' 'read-only token, no PR approvals by workflows, outside contributors need approval' }
    }
    $actionsPerm = Invoke-GhApi "repos/$Repository/actions/permissions"
    if (-not $actionsPerm.Ok) { Add-Result 'K22-REPO-32' 'UNKNOWN' "unreadable (HTTP $($actionsPerm.Status))" }
    elseif ($actionsPerm.Data.allowed_actions -eq 'selected') { Add-Result 'K22-REPO-32' 'PASS' 'allowed actions restricted' }
    else { Add-Result 'K22-REPO-32' 'FAIL' "allowed actions: $($actionsPerm.Data.allowed_actions)" }

    $hyg = @()
    if (-not $r.has_issues) { $hyg += 'issues disabled' }
    if ($r.has_wiki) { $hyg += 'wiki enabled' }
    if ($hyg) { Add-Result 'K22-REPO-40' 'FAIL' ($hyg -join '; ') } else { Add-Result 'K22-REPO-40' 'PASS' 'issues on, wiki off' }

    $meta = @()
    if (-not $r.description) { $meta += 'no description' }
    if (@($r.topics).Count -eq 0) { $meta += 'no topics' }
    if (-not $r.homepage) { $meta += 'no homepage' }
    if ($meta) { Add-Result 'K22-REPO-41' 'FAIL' ($meta -join '; ') } else { Add-Result 'K22-REPO-41' 'PASS' 'description, topics, homepage' }

    # K22-CI-16: secrets live only in protected environments.
    $repoSecrets = Invoke-GhApi "repos/$Repository/actions/secrets"
    $envs = Invoke-GhApi "repos/$Repository/environments"
    if (-not $repoSecrets.Ok) { Add-Result 'K22-CI-16' 'UNKNOWN' "secrets unreadable (HTTP $($repoSecrets.Status))" }
    else
    {
        $names = @($repoSecrets.Data.secrets | ForEach-Object name)
        $envNotes = @()
        if ($envs.Ok)
        {
            foreach ($e in @($envs.Data.environments))
            {
                $policy = $e.deployment_branch_policy
                if (-not $policy -or (-not $policy.custom_branch_policies -and -not $policy.protected_branches)) { $envNotes += "environment '$($e.name)' has no deployment branch/tag policy" }
            }
        }
        if ($names.Count -gt 0) { Add-Result 'K22-CI-16' 'FAIL' ("repository-level secret(s) $($names -join ', '); move them into a tag-restricted environment or replace with OIDC" + $(if ($envNotes) { '; ' + ($envNotes -join '; ') } else { '' })) }
        elseif ($envNotes) { Add-Result 'K22-CI-16' 'FAIL' ($envNotes -join '; ') }
        else { Add-Result 'K22-CI-16' 'PASS' 'no repository-level secrets' }
    }

    # K22-CI-17: no self-hosted runners.
    $runners = Invoke-GhApi "repos/$Repository/actions/runners"
    if ($workflowPaths.Count -gt 0 -and $selfHosted) { Add-Result 'K22-CI-17' 'FAIL' ('self-hosted runner label in ' + ($selfHosted -join ', ')) }
    elseif (-not $runners.Ok) { Add-Result 'K22-CI-17' 'UNKNOWN' "runners unreadable (HTTP $($runners.Status))" }
    elseif ($runners.Data.total_count -gt 0) { Add-Result 'K22-CI-17' 'FAIL' "$($runners.Data.total_count) self-hosted runner(s) registered" }
    else { Add-Result 'K22-CI-17' 'PASS' 'GitHub-hosted runners only' }
}

# K22-REPO-42: listed in the account inventory.
$maintainersFile = Join-Path $StandardsPath 'MAINTAINERS.md'
if (-not (Test-Path $maintainersFile)) { Add-Result 'K22-REPO-42' 'UNKNOWN' "no MAINTAINERS.md under $StandardsPath" }
else
{
    $short = ($repoName -split '/')[-1]
    if ((Get-Content $maintainersFile -Raw) -match "(?i)\b$([regex]::Escape($short))\b") { Add-Result 'K22-REPO-42' 'PASS' 'listed in MAINTAINERS.md' }
    else { Add-Result 'K22-REPO-42' 'FAIL' "$short is not listed in KofTwentyTwo/standards MAINTAINERS.md" }
}

# =================================================================================
# Exceptions, output, exit code
# =================================================================================
$registerFile = Join-Path $StandardsPath 'exceptions/register.md'
$register = if (Test-Path $registerFile) { @(Read-ExceptionRegister (Get-Content $registerFile -Raw)) } else { @() }
foreach ($res in $script:Results)
{
    if ($res.Status -notin 'FAIL', 'WARN') { continue }
    $ex = Find-Exception -Register $register -RequirementId $res.Id -RepositoryName $repoName -Aspects $res.Aspects
    if ($ex) { $res.Status = 'EXCEPTED'; $res.Detail = "$($ex.Id): $($res.Detail)" }
}

$ordered = $script:Results | Sort-Object @{ Expression = { [array]::IndexOf(@($script:Levels.Keys), $_.Id) } }
$mustFailures = @($ordered | Where-Object { $_.Status -eq 'FAIL' -and $_.Level -eq 'MUST' })

if ($Json)
{
    [pscustomobject]@{
        repository   = $repoName
        forge        = $script:Forge
        projectTypes = @($script:ProjectTypes)
        checkedAt    = (Get-Date).ToUniversalTime().ToString('o')
        mode         = $(if ($StaticOnly) { 'static' } else { 'full' })
        summary    = ($ordered | Group-Object Status | ForEach-Object { @{ $_.Name = $_.Count } })
        results    = $ordered
    } | ConvertTo-Json -Depth 5
}
else
{
    $colors = @{ PASS = 'Green'; FAIL = 'Red'; WARN = 'Yellow'; EXCEPTED = 'Cyan'; UNKNOWN = 'Magenta'; 'N/A' = 'DarkGray'; REVIEW = 'DarkGray' }
    Write-Host "KofTwentyTwo conformance: $repoName ($(if ($StaticOnly) { 'static' } else { 'full' }), forge: $script:Forge)"
    Write-Host "Project types: $(if ($script:ProjectTypes.Count -gt 0) { $script:ProjectTypes -join ', ' } else { 'documentation only' })"
    Write-Host ''
    foreach ($row in $ordered)
    {
        Write-Host ('{0,-12} {1,-6} ' -f $row.Id, $row.Level) -NoNewline
        Write-Host ('{0,-8}' -f $row.Status) -ForegroundColor $colors[$row.Status] -NoNewline
        Write-Host " $($row.Detail)"
    }
    Write-Host ''
    Write-Host (($ordered | Group-Object Status | Sort-Object Name | ForEach-Object { "$($_.Name): $($_.Count)" }) -join '  ')
}

if ($mustFailures.Count -gt 0) { exit 1 }
exit 0
