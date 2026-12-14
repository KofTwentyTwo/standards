#Requires -Version 7.4
<#
.SYNOPSIS
Runs bounded, reproducible property tests against the conformance parsers.
.DESCRIPTION
Constructs workflows with independently known security properties, varying quotes,
indentation, comments, line endings, block scalars, and attacker expressions. Covers
both forges: GitHub `run:` steps and Gitea `commands:` inputs, KofTwentyTwo/ci-workflows
references, trigger shapes, remote URLs, Gitea branch protection, Renovate files, and
Kotlin/Gradle detection. Inputs are data only: no generated script is executed and no
forge access is needed.
A failure prints the seed, iteration, property, and synthetic input for replay.
.PARAMETER Seed
Seed for a deterministic sequence of generated cases.
.PARAMETER Iterations
Number of generated cases; bounded for pull-request CI.
#>
[CmdletBinding()]
param(
   [int] $Seed = 22023,
   [ValidateRange(1, 100000)]
   [int] $Iterations = 1000
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Test-RepoConformance.ps1') -LoadHelpers
$random = [System.Random]::new($Seed)
$assertions = 0
$caseNumber = 0

<#
.SYNOPSIS
Fail with replay data when an independently generated security property is violated.
#>
function Assert-Property
{
   param([bool] $Condition, [string] $Property, [string] $InputText)
   if(-not $Condition)
   {
      $replay = [ordered]@{ seed = $Seed; iteration = $caseNumber; property = $Property; input = $InputText }
      throw ($replay | ConvertTo-Json -Compress)
   }
   $script:assertions++
}

<#
.SYNOPSIS
Generate synthetic hexadecimal action refs using the injected deterministic PRNG.
#>
function Get-HexString
{
   param([int] $Length)
   $characters = for($position = 0; $position -lt $Length; $position++)
   {
      '0123456789abcdef'[$random.Next(16)]
   }
   return -join $characters
}

for($caseNumber = 1; $caseNumber -le $Iterations; $caseNumber++)
{
   $newline = @("`n", "`r`n")[$random.Next(2)]
   $indent = ' ' * $random.Next(2, 5)
   $quote = @('', "'", '"')[$random.Next(3)]
   $sha = Get-HexString 40
   $uses = 'actions/checkout@' + $sha
   $pinnedWorkflow = @(
      'name: generated'
      'on: pull_request'
      'permissions: {}'
      'jobs:'
      ($indent + 'check:')
      ($indent * 2 + 'runs-on: ubuntu-24.04')
      ($indent * 2 + 'steps:')
      ($indent * 3 + '- uses: ' + $quote + $uses + $quote + ' # pinned')
      ($indent * 3 + '  with:')
      ($indent * 3 + '    persist-credentials: false')
   ) -join $newline
   $parsedUses = @(Get-WorkflowUses $pinnedWorkflow)
   Assert-Property -Condition ($parsedUses.Count -eq 1) -Property 'one generated action is found' -InputText $pinnedWorkflow
   Assert-Property -Condition ((Get-UsesPinState $parsedUses[0].Uses) -eq 'PINNED') -Property 'quoted full SHA remains pinned' -InputText $pinnedWorkflow
   Assert-Property -Condition (@(Find-PersistedCheckout $pinnedWorkflow).Count -eq 0) -Property 'explicit credential disabling is found' -InputText $pinnedWorkflow
   $unsafeCheckout = $pinnedWorkflow.Replace('persist-credentials: false', 'persist-credentials: true')
   Assert-Property -Condition (@(Find-PersistedCheckout $unsafeCheckout).Count -eq 1) -Property 'quoted unsafe checkout is never missed' -InputText $unsafeCheckout

   $badRef = @('v7', 'main', (Get-HexString 39), (Get-HexString 41))[$random.Next(4)]
   Assert-Property -Condition ((Get-UsesPinState ('actions/checkout@' + $badRef)) -ne 'PINNED') -Property 'non-SHA refs never pass pinning' -InputText $badRef

   $expression = @('github.event.pull_request.title', 'github.head_ref', 'inputs.payload')[$random.Next(3)]
   $indicator = @('|', '|-', '|+', '>', '>-', '>+', '|2', '|2-', '>2+')[$random.Next(9)]
   $expressionText = '${{ ' + $expression + ' }}'
   $injectionWorkflow = @(
      'permissions: {}'
      'jobs:'
      ($indent + 'check:')
      ($indent * 2 + 'steps:')
      ($indent * 3 + '- run: ' + $indicator + ' # generated scalar')
      ($indent * 3 + '    echo "' + $expressionText + '"')
   ) -join $newline
   $findings = @(Find-TemplateInjection $injectionWorkflow -IncludeInputs)
   Assert-Property -Condition ($findings.Count -eq 1) -Property 'untrusted expression in a block scalar is found' -InputText $injectionWorkflow
   Assert-Property -Condition ($findings[0].Expression -eq $expression) -Property 'finding preserves the controlled expression' -InputText $injectionWorkflow
   $safeWorkflow = $injectionWorkflow.Replace($expressionText, '${{ github.sha }}')
   Assert-Property -Condition (@(Find-TemplateInjection $safeWorkflow -IncludeInputs).Count -eq 0) -Property 'trusted expression is not reported' -InputText $safeWorkflow
   $envWorkflow = @(
      'jobs:'
      ($indent + 'check:')
      ($indent * 2 + 'steps:')
      ($indent * 3 + '- env:')
      ($indent * 3 + '    TITLE: ' + $expressionText)
      ($indent * 3 + '  run: echo "$TITLE"')
   ) -join $newline
   Assert-Property -Condition (@(Find-TemplateInjection $envWorkflow -IncludeInputs).Count -eq 0) -Property 'expressions in env stay outside run bodies' -InputText $envWorkflow

   $shortName = 'generated-' + $random.Next(100000).ToString([Globalization.CultureInfo]::InvariantCulture)
   $requirement = 'K22-CI-' + $random.Next(10, 25).ToString('00', [Globalization.CultureInfo]::InvariantCulture)
   $exception = '| [EX-0099](#ex-0099) | Open | ' + $requirement + ' | KofTwentyTwo/' + $shortName + ' | 2099-01-01 |'
   $register = @(Read-ExceptionRegister $exception)
   Assert-Property -Condition ($register.Count -eq 1) -Property 'generated exception row is parsed' -InputText $exception
   Assert-Property -Condition ($null -ne (Find-Exception $register $requirement ('KofTwentyTwo/' + $shortName))) -Property 'exact exception scope matches' -InputText $exception
   Assert-Property -Condition ($null -eq (Find-Exception $register $requirement ('KofTwentyTwo/' + $shortName + '-other'))) -Property 'partial repository names cannot gain an exception' -InputText $exception
   Assert-Property -Condition ($null -eq (Find-Exception $register $requirement ('AnotherOwner/' + $shortName))) -Property 'explicit scope cannot authorize another owner' -InputText $exception
   $closed = @(Read-ExceptionRegister $exception.Replace('| Open |', '| Closed |'))
   Assert-Property -Condition ($null -eq (Find-Exception $closed $requirement ('KofTwentyTwo/' + $shortName))) -Property 'closed exceptions cannot authorize a failure' -InputText $exception
   $expired = @(Read-ExceptionRegister $exception.Replace('2099-01-01', '2026-11-10'))
   Assert-Property -Condition ($null -eq (Find-Exception $expired $requirement ('KofTwentyTwo/' + $shortName) -Today ([datetime] '2026-11-10'))) -Property 'expired exceptions cannot authorize a failure' -InputText $exception

   # Gitea: first-party KofTwentyTwo/ci-workflows references (K22-CI-11, K22-CI-30).
   $prefix = @('self:', '', 'https://git.kof22.com/')[$random.Next(3)]
   $workflowName = @('lint', 'maven', 'node', 'security', 'pr-gates', 'windows')[$random.Next(6)]
   $sharedBase = $prefix + 'KofTwentyTwo/ci-workflows/.gitea/workflows/' + $workflowName + '.yaml@'
   $version = 'v' + (@(1..$random.Next(1, 4) | ForEach-Object { $random.Next(0, 100).ToString([Globalization.CultureInfo]::InvariantCulture) }) -join '.')
   Assert-Property -Condition ((Get-UsesPinState ($quote + $sharedBase + $sha + $quote)) -eq 'PINNED') -Property 'ci-workflows by full SHA is pinned' -InputText ($sharedBase + $sha)
   Assert-Property -Condition ((Get-UsesPinState ($quote + $sharedBase + $version + $quote)) -eq 'VERSIONED') -Property 'ci-workflows release tag is versioned' -InputText ($sharedBase + $version)
   $badSharedRef = @('main', 'develop', ($version + '-rc'), ($version + '.0.0.0'), (Get-HexString 39), 'V1', '')[$random.Next(7)]
   Assert-Property -Condition ((Get-UsesPinState ($sharedBase + $badSharedRef)) -notin 'PINNED', 'VERSIONED') -Property 'ci-workflows branches and look-alike tags are rejected' -InputText ($sharedBase + $badSharedRef)
   $foreignBase = $sharedBase.Replace('KofTwentyTwo/ci-workflows/', @('Someone/ci-workflows/', 'KofTwentyTwo/ci-workflows-x/', 'koftwentytwo/ci-workflows/')[$random.Next(3)])
   Assert-Property -Condition ((Get-UsesPinState ($foreignBase + $version)) -notin 'PINNED', 'VERSIONED') -Property 'a release tag of another repository is never trusted' -InputText ($foreignBase + $version)
   $releaseBase = $prefix + 'KofTwentyTwo/ci-workflows/.gitea/workflows/release-' + @('maven', 'qqq-all', 'node', 'dotnet', 'mobile')[$random.Next(5)] + '.yaml@'
   $exactVersion = 'v' + $random.Next(0, 50) + '.' + $random.Next(0, 50) + '.' + $random.Next(0, 50)
   Assert-Property -Condition (Test-StandardsReleaseCall ($indent + 'uses: ' + $releaseBase + $exactVersion)) -Property 'exact release tag of a shared release workflow is accepted' -InputText ($releaseBase + $exactVersion)
   Assert-Property -Condition (-not (Test-StandardsReleaseCall ($indent + 'uses: ' + $releaseBase + 'v' + $random.Next(0, 50)))) -Property 'a moving major tag never builds a release' -InputText $releaseBase

   # Gitea: `commands:` inputs are executed and scanned like `run:` bodies (K22-CI-12).
   $commandsWorkflow = @(
      'on:'
      ($indent + 'push:')
      'permissions:'
      ($indent + 'contents: read')
      'jobs:'
      ($indent + 'build:')
      ($indent * 2 + 'uses: ' + $sharedBase + $version)
      ($indent * 2 + 'with:')
      ($indent * 3 + 'commands: ' + $indicator)
      ($indent * 4 + 'echo "' + $expressionText + '"')
   ) -join $newline
   $commandFindings = @(Find-TemplateInjection $commandsWorkflow -IncludeInputs)
   Assert-Property -Condition ($commandFindings.Count -eq 1 -and $commandFindings[0].Expression -eq $expression) -Property 'untrusted expression in a commands input is found' -InputText $commandsWorkflow
   Assert-Property -Condition (((Get-WorkflowTriggers $commandsWorkflow) -join ',') -eq 'push') -Property 'block trigger mapping is parsed' -InputText $commandsWorkflow

   # Workflow triggers in every YAML shape (K22-CI-17 on Gitea runners).
   $eventPool = @('push', 'schedule', 'workflow_dispatch', 'pull_request', 'pull_request_target', 'release')
   $events = @($eventPool | Sort-Object { $random.Next() } | Select-Object -First $random.Next(1, 4))
   $triggerText = switch($random.Next(4))
   {
      0 { 'on: [' + ($events -join ', ') + ']' }
      1 { 'on: { ' + (@($events | ForEach-Object { $_ + ': {}' }) -join ', ') + ' }' }
      2 { (@('on:') + @($events | ForEach-Object { $indent + $_ + ':' })) -join $newline }
      default { (@('on:') + @($events | ForEach-Object { $indent + '- ' + $_ })) -join $newline }
   }
   $triggerWorkflow = $triggerText + $newline + 'jobs:' + $newline + $indent + 'on:' + $newline + $indent * 2 + 'issue_comment:'
   Assert-Property -Condition (((Get-WorkflowTriggers $triggerWorkflow) -join ',') -eq ($events -join ',')) -Property 'top-level triggers are parsed exactly in any shape' -InputText $triggerWorkflow

   # Remotes: forge and owner/name are recovered, credentials never are (K22-REPO-13).
   $remoteOwner = @('KofTwentyTwo', 'QRun-IO', 'o' + $random.Next(1000))[$random.Next(3)]
   $remoteName = 'r' + $random.Next(100000) + @('', '.ios', '-android', '_x')[$random.Next(4)]
   $remoteHost = @('git.kof22.com', 'github.com')[$random.Next(2)]
   $secret = 'tok' + (Get-HexString 16)
   $remoteUrl = switch($random.Next(4))
   {
      0 { "https://user:$secret@$remoteHost/$remoteOwner/$remoteName.git" }
      1 { "ssh://git@$($remoteHost):22/$remoteOwner/$remoteName.git" }
      2 { "git@$($remoteHost):$remoteOwner/$remoteName.git" }
      default { "https://$remoteHost/$remoteOwner/$remoteName" }
   }
   $remote = Resolve-RemoteRepository $remoteUrl
   $expectedForge = if ($remoteHost -eq 'git.kof22.com') { 'Gitea' } else { 'GitHub' }
   Assert-Property -Condition ($null -ne $remote -and $remote.Forge -eq $expectedForge -and $remote.Repository -eq "$remoteOwner/$remoteName") -Property 'remote forge and repository are recovered' -InputText $remoteUrl
   Assert-Property -Condition (-not (($remote | Out-String) -match $secret)) -Property 'remote credentials are never returned' -InputText $remoteUrl
   Assert-Property -Condition ($null -eq (Resolve-RemoteRepository "https://$remoteHost/$remoteOwner/../$remoteName")) -Property 'path traversal in a remote is rejected' -InputText $remoteUrl

   # Gitea branch protection: a misconfigured rule never passes (K22-REPO-20).
   $flags = [ordered]@{ enable_push = ($random.Next(2) -eq 0); require_signed_commits = ($random.Next(2) -eq 0); block_on_outdated_branch = ($random.Next(2) -eq 0); enable_status_check = ($random.Next(2) -eq 0) }
   $rule = @{ rule_name = 'main'; enable_force_push = $false; status_check_contexts = @('build / security'); required_approvals = 0 }
   foreach($key in $flags.Keys) { $rule[$key] = $flags[$key] }
   $expectedBad = @($flags.enable_push, (-not $flags.require_signed_commits), (-not $flags.block_on_outdated_branch), (-not $flags.enable_status_check) | Where-Object { $_ }).Count
   $protection = Get-GiteaBranchProtectionFindings @{ default_branch = 'main' } @($rule) 0
   Assert-Property -Condition (($protection.Problems.Count -eq 0) -eq ($expectedBad -eq 0) -and $protection.Problems.Count -ge $expectedBad) -Property 'gitea protection problems match the generated misconfiguration' -InputText ($rule | ConvertTo-Json -Compress)

   # Kotlin/Gradle detection and Renovate configuration.
   $module = @('', 'app/', 'core/', 'feature/login/')[$random.Next(4)]
   $kotlinPaths = @(($module + 'build.gradle.kts'), ($module + 'src/main/kotlin/A' + $random.Next(100) + '.kt'))
   Assert-Property -Condition ((Get-ProjectTypes $kotlinPaths) -contains 'Kotlin') -Property 'Kotlin modules are detected' -InputText ($kotlinPaths -join ',')
   Assert-Property -Condition (-not ((Get-ProjectTypes @('samples/' + $kotlinPaths[1])) -contains 'Kotlin')) -Property 'sample Kotlin code does not make a Kotlin project' -InputText $kotlinPaths[1]
   $renovatePath = @('renovate.json', 'renovate.json5', '.renovaterc', '.renovaterc.json', '.gitea/renovate.json', '.github/renovate.json5')[$random.Next(6)]
   Assert-Property -Condition ((Get-DependencyUpdateTools @($renovatePath)) -contains 'Renovate') -Property 'Renovate config files are recognized' -InputText $renovatePath
   Assert-Property -Condition (@(Get-DependencyUpdateTools @('docs/' + $renovatePath)).Count -eq 0) -Property 'nested Renovate copies are not configuration' -InputText $renovatePath

   $noise = -join (1..$random.Next(1, 128) | ForEach-Object { [char] $random.Next(32, 127) })
   foreach($parser in 'Get-WorkflowUses', 'Get-TopLevelPermissions', 'Get-RunBlocks', 'Find-TemplateInjection', 'Find-PersistedCheckout', 'Read-ExceptionRegister', 'Get-WorkflowTriggers', 'Resolve-RemoteRepository', 'Get-UsesPinState', 'Test-StandardsReleaseCall')
   {
      & $parser $noise | Out-Null
   }
   Get-RunBlocks $noise -IncludeCommands | Out-Null
   Get-ProjectTypes @($noise) | Out-Null
   Get-DependencyUpdateTools @($noise) | Out-Null
   Get-AssuranceCheck $noise @() @{} '' | Out-Null
   $assertions++
}

Write-Output "PASS: conformance fuzz seed=$Seed iterations=$Iterations assertions=$assertions"
