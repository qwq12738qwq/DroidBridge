param([string]$RepositoryRoot)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) {
    Split-Path $PSScriptRoot -Parent
} else {
    [IO.Path]::GetFullPath($RepositoryRoot)
}
Set-Location $root

function Fail([string]$Message) { throw "ARCHITECTURE_CHECK_FAILED: $Message" }
function Require-File([string]$RelativePath) {
    $path = Join-Path $root $RelativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { Fail "missing architecture owner: $RelativePath" }
    return $path
}
function Read-Source([string]$RelativePath) {
    return Get-Content -LiteralPath (Require-File $RelativePath) -Raw -Encoding UTF8
}
function Reject-Pattern([string]$Text, [string]$Pattern, [string]$Message) {
    if ($Text -match $Pattern) { Fail $Message }
}
function Require-Pattern([string]$Text, [string]$Pattern, [string]$Message) {
    if ($Text -notmatch $Pattern) { Fail $Message }
}

# Kotlin dependency direction. The shared UI library knows no edition, while the root frontend
# owns the root-only views and never reaches into the removed non-root module.
$sourceRoots = @('ui-common/src/main/java', 'root-frontend/src/main/java') | Where-Object { Test-Path -LiteralPath (Join-Path $root $_) }
$rules = @(
    @{ Path='\ui-common\'; Forbidden=@('com.droidbridge.standalone', 'com.droidbridge.root', 'rikka.shizuku') },
    @{ Path='\root-frontend\'; Forbidden=@('com.droidbridge.standalone', 'rikka.shizuku') }
)
foreach ($base in $sourceRoots) {
    foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root $base) -Recurse -File -Filter '*.kt') {
        $normalized = $file.FullName.Replace('/', '\')
        $text = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        foreach ($rule in $rules) {
            if ($normalized -like "*$($rule.Path)*") {
                foreach ($bad in $rule.Forbidden) {
                    if ($text.Contains($bad)) { Fail "illegal Kotlin dependency: $($file.FullName) -> $bad" }
                }
            }
        }
    }
}

# Rust crates remain inside the approved dependency DAG.
$allowedCrates = @('contract', 'daemon', 'domain', 'exec_guard', 'persistence', 'runtime', 'supervisor')
$allowedEdges = @{
    contract=@()
    domain=@('contract')
    runtime=@('contract', 'domain')
    persistence=@('contract', 'domain', 'runtime')
    exec_guard=@('persistence')
    daemon=@('contract', 'domain', 'runtime', 'persistence')
    supervisor=@('contract', 'domain', 'persistence')
}
$cratesRoot = Join-Path $root 'rust/crates'
if (Test-Path -LiteralPath $cratesRoot -PathType Container) {
    $actual = @(Get-ChildItem -LiteralPath $cratesRoot -Directory | ForEach-Object Name)
    foreach ($crate in $actual) {
        if ($allowedCrates -notcontains $crate) { Fail "unexpected Rust product crate: $crate" }
        $toml = Join-Path $cratesRoot "$crate/Cargo.toml"
        if (-not (Test-Path -LiteralPath $toml -PathType Leaf)) { Fail "Rust crate lacks Cargo.toml: $crate" }
        $text = Get-Content -LiteralPath $toml -Raw -Encoding UTF8
        foreach ($other in $allowedCrates) {
            if ($other -eq $crate) { continue }
            if ($text -match "(?m)^\s*$([regex]::Escape($other))\s*(?:\.workspace\s*=\s*true|=\s*\{[^}\r\n]*\bpath\s*=)" -and $allowedEdges[$crate] -notcontains $other) {
                Fail "illegal Rust edge: $crate -> $other"
            }
        }
    }
}

# The Runtime Core schedules and settles; the public ingress picks the tool.
$core = Read-Source 'rust/crates/runtime/src/core.rs'
Reject-Pattern $core '\bPublicPayload::|\b(?:Filesystem|Command|Network|Visual|Android)Call\b|\bfn\s+submit_public\b' 'the Runtime Core routes a tool'
Reject-Pattern (Read-Source 'rust/crates/runtime/src/ports.rs') '\bfn\s+\w+_preflight\b' 'the execution port has the preflight of one tool'

$rustSources = @(Get-ChildItem -LiteralPath $cratesRoot -Recurse -File -Filter '*.rs' | Where-Object { $_.FullName -match '[\\/]src[\\/]' } | ForEach-Object {
    @{ Path = $_.FullName.Substring($cratesRoot.Length + 1).Replace('\', '/'); Text = Get-Content -LiteralPath $_.FullName -Raw -Encoding UTF8 }
})
function Require-Owners([string]$Pattern, [string[]]$Owners, [string]$Fact) {
    $found = @($rustSources | Where-Object { $_.Text -match $Pattern } | ForEach-Object Path | Sort-Object)
    if (($found -join ', ') -ne (($Owners | Sort-Object) -join ', ')) { Fail "$Fact belongs to $($Owners -join ', '), found in: $($found -join ', ')" }
}

# What a crash left behind is judged once, in the shared persistence owner.
Require-Owners '\bstruct\s+(?:GuardRecoveryPlan|CleanGuardRecord)\b' @('persistence/src/recovery.rs') 'guard recovery'

# The guard program is started in one way, and the root build owns its executable crate.
Require-Owners '"--lifetime-fd"' @('exec_guard/src/main.rs', 'persistence/src/guarded_run.rs') 'starting the guard'

# The root surface runs only the root identity: it refuses another one, and never changes its
# own identity or forwards the request to get there.
Require-Owners '\bimpl\s+CommandProcessPort\s+for\b' @('daemon/src/command.rs') 'a command surface'
$daemonCommand = Read-Source 'rust/crates/daemon/src/command.rs'
Reject-Pattern $daemonCommand '\bset(?:res)?[ug]id\b' 'the daemon changes its identity for a command'
Reject-Pattern $daemonCommand '\b(?:App|Shizuku)Process(?:Start|Cancel)\b' 'the daemon forwards a command to the App'
Require-Pattern $daemonCommand '\bvalidate_command_process_request\(\s*&request,\s*RunAs::Root\s*\)' 'the daemon runs a command as another identity than root'

Write-Output 'Architecture checks OK'
