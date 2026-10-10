#Requires -Version 7.4
# Copyright (c) 2026 James Maes (KofTwentyTwo)
# SPDX-License-Identifier: MIT

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

BeforeDiscovery `
{
   Import-Module (Join-Path $PSScriptRoot 'WindowsSigning.psm1') -Force -Global
}

Describe 'Owned binary catalog' `
{
   BeforeEach `
   {
      $script:Root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
      New-Item -ItemType Directory -Path $script:Root | Out-Null
      $script:Catalog = Join-Path $script:Root 'catalog.txt'
      $script:Manifest = Join-Path $script:Root 'manifest.json'
      Set-Content -LiteralPath (Join-Path $script:Root 'Owned.dll') -Value 'owned'
      Set-Content -LiteralPath (Join-Path $script:Root 'Microsoft.dll') -Value 'third-party'
   }

   It 'includes only explicit owned names and inventories other binaries' `
   {
      New-WindowsSigningCatalog -Root $script:Root -Patterns @('Owned.dll') -CatalogPath $script:Catalog -ManifestPath $script:Manifest -PreserveOtherBinaries
      @(Get-Content -LiteralPath $script:Catalog) | Should -HaveCount 1
      Get-Content -LiteralPath $script:Catalog | Should -Be 'Owned.dll'
      $entries = @(Get-Content -LiteralPath $script:Manifest -Raw | ConvertFrom-Json)
      $entries | Should -HaveCount 2
      @($entries | Where-Object owned).relativePath | Should -Be 'Owned.dll'
      @($entries | Where-Object { -not $_.owned }).relativePath | Should -Be 'Microsoft.dll'
   }

   It 'rejects a missing required binary rather than silently skipping signing' `
   {
      { New-WindowsSigningCatalog -Root $script:Root -Patterns @('Missing.exe') -CatalogPath $script:Catalog -ManifestPath $script:Manifest } |
         Should -Throw '*No binary matches*'
   }

   It 'rejects parent traversal' `
   {
      { New-WindowsSigningCatalog -Root $script:Root -Patterns @('../Owned.dll') -CatalogPath $script:Catalog -ManifestPath $script:Manifest } |
         Should -Throw '*relative paths*'
   }

   It 'supports WhatIf without writing signing inputs' `
   {
      New-WindowsSigningCatalog -Root $script:Root -Patterns @('Owned.dll') -CatalogPath $script:Catalog -ManifestPath $script:Manifest -WhatIf
      Test-Path -LiteralPath $script:Catalog | Should -BeFalse
      Test-Path -LiteralPath $script:Manifest | Should -BeFalse
   }
}

Describe 'Signature and distributed-byte gates' `
{
   InModuleScope WindowsSigning `
   {
      BeforeAll `
      {
         <#
         .SYNOPSIS
            Supplies deterministic SignTool results for rejection-path tests.
         #>
         function Invoke-ProbeSignTool
         {
            $global:LASTEXITCODE = $script:ProbeExitCode
            return $script:ProbeOutput
         }
      }

      BeforeEach `
      {
         $script:ProbeExitCode = 0
         $script:ProbeOutput = 'Hash of file (sha256): 0123456789'
         $script:ProbeSignature = [pscustomobject]@{
            Status                 = 'Valid'
            SignerCertificate      = [pscustomobject]@{ Subject = 'CN=Verified Publisher'; SubjectName = [pscustomobject]@{ Name = 'CN=Verified Publisher' } }
            TimeStamperCertificate = [pscustomobject]@{ Subject = 'CN=Timestamp Authority' }
         }
         Mock Get-AuthenticodeSignature { return $script:ProbeSignature }
      }

      It 'accepts a trusted timestamped SHA256 signature for the verified subject' `
      {
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Not -Throw
      }

      It 'rejects a native verification failure' `
      {
         $script:ProbeExitCode = 1
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*verification failed*'
      }

      It 'rejects a different publisher' `
      {
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Other Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*Unexpected publisher*'
      }

      It 'rejects a missing timestamp' `
      {
         $script:ProbeSignature.TimeStamperCertificate = $null
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*timestamped*'
      }

      It 'rejects an untrusted certificate' `
      {
         $script:ProbeSignature.Status = 'NotTrusted'
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*timestamped*'
      }

      It 'rejects a non-SHA256 digest' `
      {
         $script:ProbeOutput = 'Hash of file (sha1): 0123456789'
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*SHA256*'
      }

      It 'rejects a SHA1 signature appended alongside a SHA256 signature' `
      {
         $script:ProbeOutput = "Hash of file (sha256): abc`nHash of file (sha1): def"
         { Assert-WindowsSignature -Files @('Owned.dll') -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*SHA256*'
      }

      It 'rejects modified third-party binaries' `
      {
         $root = Join-Path $TestDrive 'preserve'
         New-Item -ItemType Directory -Path $root | Out-Null
         Set-Content -LiteralPath (Join-Path $root 'Owned.dll') -Value 'owned'
         Set-Content -LiteralPath (Join-Path $root 'Microsoft.dll') -Value 'third-party'
         $manifest = Join-Path $root 'manifest.json'
         New-WindowsSigningCatalog -Root $root -Patterns @('Owned.dll') -CatalogPath (Join-Path $root 'catalog.txt') -ManifestPath $manifest -PreserveOtherBinaries
         Set-Content -LiteralPath (Join-Path $root 'Microsoft.dll') -Value 'modified'
         { Assert-WindowsSigningManifest -ManifestPath $manifest -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*Third-party binary was modified*'
      }

      It 'rejects changed owned bytes in the final package' `
      {
         $root = Join-Path $TestDrive 'changed'
         $assets = Join-Path $root 'assets'
         $packed = Join-Path $root 'packed'
         New-Item -ItemType Directory -Path $root, $assets, $packed | Out-Null
         Set-Content -LiteralPath (Join-Path $root 'Owned.dll') -Value 'signed bytes'
         $manifest = Join-Path $root 'manifest.json'
         New-WindowsSigningCatalog -Root $root -Patterns @('Owned.dll') -CatalogPath (Join-Path $root 'catalog.txt') -ManifestPath $manifest
         Set-Content -LiteralPath (Join-Path $packed 'Owned.dll') -Value 'modified after signing'
         [IO.Compression.ZipFile]::CreateFromDirectory($packed, (Join-Path $assets 'Owned.1.0.0.nupkg'))
         { Assert-WindowsDistribution -Directory $assets -ManifestPath $manifest -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*Distributed binary changed*'
      }

      It 'rejects an archive missing its required owned binary' `
      {
         $root = Join-Path $TestDrive 'missing'
         $assets = Join-Path $root 'assets'
         $packed = Join-Path $root 'packed'
         New-Item -ItemType Directory -Path $root, $assets, $packed | Out-Null
         Set-Content -LiteralPath (Join-Path $root 'Owned.dll') -Value 'signed bytes'
         $manifest = Join-Path $root 'manifest.json'
         New-WindowsSigningCatalog -Root $root -Patterns @('Owned.dll') -CatalogPath (Join-Path $root 'catalog.txt') -ManifestPath $manifest
         Set-Content -LiteralPath (Join-Path $packed 'README.txt') -Value 'no binary'
         [IO.Compression.ZipFile]::CreateFromDirectory($packed, (Join-Path $assets 'Owned.1.0.0.nupkg'))
         { Assert-WindowsDistribution -Directory $assets -ManifestPath $manifest -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Throw '*Owned binary missing*'
      }

      It 'accepts the exact signed bytes shipped in a package' `
      {
         $root = Join-Path $TestDrive 'valid'
         $assets = Join-Path $root 'assets'
         New-Item -ItemType Directory -Path $root, $assets | Out-Null
         Set-Content -LiteralPath (Join-Path $root 'Owned.dll') -Value 'signed bytes'
         $manifest = Join-Path $root 'manifest.json'
         New-WindowsSigningCatalog -Root $root -Patterns @('Owned.dll') -CatalogPath (Join-Path $root 'catalog.txt') -ManifestPath $manifest
         $packed = Join-Path $root 'packed'
         New-Item -ItemType Directory -Path $packed | Out-Null
         Copy-Item -LiteralPath (Join-Path $root 'Owned.dll') -Destination $packed
         [IO.Compression.ZipFile]::CreateFromDirectory($packed, (Join-Path $assets 'Owned.1.0.0.nupkg'))
         { Assert-WindowsDistribution -Directory $assets -ManifestPath $manifest -ExpectedSubject 'CN=Verified Publisher' -SignTool Invoke-ProbeSignTool } | Should -Not -Throw
      }
   }
}
