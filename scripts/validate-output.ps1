#Requires -Version 7.0
<#
.SYNOPSIS
    Packages plugin-template into an isolated local catalog, scaffolds plugins
    from an out-of-tree directory, and validates the generated Go project,
    actions.yaml CI gate, local plugin packaging, and examples/solution.yaml.
.DESCRIPTION
    Supports both provider and auth-handler plugin types via VALIDATE_PLUGIN_TYPE env var.
#>
$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ValidateBase = Join-Path $RepoRoot '.tmp-validate'
New-Item -ItemType Directory -Path $ValidateBase -Force | Out-Null
$RunDir = Join-Path $ValidateBase ("run-" + [System.Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $RunDir -Force | Out-Null
$SolutionXdgData = Join-Path $RunDir 'xdg-data-solution'
New-Item -ItemType Directory -Path $SolutionXdgData -Force | Out-Null

function Invoke-ValidateVariant {
    param(
        [Parameter(Mandatory)] [string] $PluginType,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string] $ArtifactName,
        [string] $Capabilities = ''
    )

    $Module = "github.com/test/$Name"
    $ProjectDir = Join-Path $RunDir $Name
    $XdgData = Join-Path $RunDir "xdg-data-$Name"
    $XdgCache = Join-Path $RunDir "xdg-cache-$Name"

    Write-Host "=== Validating $PluginType plugin output ($Name) from packaged catalog ==="
    Write-Host "  Output dir: $ProjectDir"

    $scafctlArgs = @(
        'run', 'solution', '--catalog', 'local', 'plugin-template@0.0.0-validate',
        '-r', "name=$Name",
        '-r', "module=$Module",
        '-r', "description=Validation test $PluginType plugin",
        '-r', "plugin_type=$PluginType",
        '-r', 'create_repo=false',
        '-r', 'repo_visibility=public'
    )

    if ($Capabilities) {
        $scafctlArgs += @('-r', "capabilities=$Capabilities")
    }

    $prevXdgData = $env:XDG_DATA_HOME
    $prevXdgCache = $env:XDG_CACHE_HOME
    Push-Location $RunDir
    try {
        $env:XDG_DATA_HOME = $SolutionXdgData
        & scafctl @scafctlArgs
        if ($LASTEXITCODE -ne 0) { throw "scafctl run failed with exit code $LASTEXITCODE" }
    }
    finally {
        $env:XDG_DATA_HOME = $prevXdgData
        Pop-Location
    }

    Push-Location $ProjectDir
    try {
        Write-Host ''
        Write-Host '  Running go mod tidy...'
        & go mod tidy
        if ($LASTEXITCODE -ne 0) { throw 'go mod tidy failed' }

        Write-Host '  Validating actions.yaml...'
        & scafctl validate -f actions.yaml
        if ($LASTEXITCODE -ne 0) { throw 'scafctl validate -f actions.yaml failed' }

        Write-Host '  Running scafctl run action ci...'
        & scafctl run action ci
        if ($LASTEXITCODE -ne 0) { throw 'scafctl run action ci failed' }

        $goos = (& go env GOOS).Trim()
        $goarch = (& go env GOARCH).Trim()
        $goexe = (& go env GOEXE).Trim()
        New-Item -ItemType Directory -Path $XdgData -Force | Out-Null
        New-Item -ItemType Directory -Path $XdgCache -Force | Out-Null
        $env:XDG_DATA_HOME = $XdgData
        $env:XDG_CACHE_HOME = $XdgCache

        Write-Host "  Building local plugin ($ArtifactName, kind=$PluginType) into isolated catalog..."
        & scafctl build plugin `
            --force `
            --name $ArtifactName `
            --kind $PluginType `
            --version '99.0.0' `
            --platform "$goos/$goarch=dist/$Name$goexe"
        if ($LASTEXITCODE -ne 0) { throw 'scafctl build plugin failed' }

        Write-Host '  Validating examples/solution.yaml...'
        & scafctl validate -f examples/solution.yaml
        if ($LASTEXITCODE -ne 0) { throw 'scafctl validate -f examples/solution.yaml failed' }

        if ($PluginType -eq 'provider') {
            Write-Host '  Running examples/solution.yaml...'
            & scafctl run solution -f examples/solution.yaml
            if ($LASTEXITCODE -ne 0) { throw 'scafctl run solution -f examples/solution.yaml failed' }
        }
    }
    finally {
        $env:XDG_DATA_HOME = $prevXdgData
        $env:XDG_CACHE_HOME = $prevXdgCache
        Pop-Location
    }

    Write-Host ''
    Write-Host "=== $PluginType ($Name) validated cleanly ==="
}

try {
    $prevXdgData = $env:XDG_DATA_HOME
    try {
        Write-Host '=== Packaging plugin-template@0.0.0-validate into isolated catalog ==='
        $env:XDG_DATA_HOME = $SolutionXdgData
        & scafctl package solution `
            -f (Join-Path $RepoRoot 'scafctl/solution.yaml') `
            --name plugin-template `
            --version '0.0.0-validate' `
            --no-cache `
            --no-vendor `
            --skip-lint `
            --skip-tests `
            --force
        if ($LASTEXITCODE -ne 0) { throw "scafctl package solution failed with exit code $LASTEXITCODE" }
    }
    finally {
        $env:XDG_DATA_HOME = $prevXdgData
    }

    $PluginType = if ($env:VALIDATE_PLUGIN_TYPE) { $env:VALIDATE_PLUGIN_TYPE } else { '' }

    if (-not $PluginType -or $PluginType -eq 'provider') {
        Invoke-ValidateVariant -PluginType 'provider' -Name 'scafctl-plugin-validate-provider' -ArtifactName 'validate-provider' -Capabilities 'from,transform,action,validation,state,kubeconfig'
        Invoke-ValidateVariant -PluginType 'provider' -Name 'scafctl-plugin-validate-from' -ArtifactName 'validate-from' -Capabilities 'from,transform,validation'
        Invoke-ValidateVariant -PluginType 'provider' -Name 'scafctl-plugin-validate-state' -ArtifactName 'validate-state' -Capabilities 'state,kubeconfig'
    }

    if (-not $PluginType -or $PluginType -eq 'auth-handler') {
        Invoke-ValidateVariant -PluginType 'auth-handler' -Name 'scafctl-plugin-auth-validate' -ArtifactName 'validate'
    }

    if ($PluginType -and $PluginType -ne 'provider' -and $PluginType -ne 'auth-handler') {
        throw "Unsupported VALIDATE_PLUGIN_TYPE '$PluginType' (expected 'provider' or 'auth-handler')"
    }
}
finally {
    Remove-Item -Recurse -Force $RunDir -ErrorAction SilentlyContinue
    if ((Test-Path $ValidateBase) -and -not (Get-ChildItem -Force $ValidateBase)) {
        Remove-Item -Force $ValidateBase -ErrorAction SilentlyContinue
    }
}
