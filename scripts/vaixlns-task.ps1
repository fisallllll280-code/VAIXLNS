[CmdletBinding()]
param(
    [ValidateSet("List", "Plan", "Dispatch")]
    [string]$Action = "List",

    [string]$TaskId,

    [switch]$ConfirmExecution
)

$ErrorActionPreference = "Stop"
$RepositoryRoot = Split-Path -Parent $PSScriptRoot
$CatalogPath = Join-Path $RepositoryRoot "registry/repository-task-routing.v1.json"

if (-not (Test-Path -LiteralPath $CatalogPath)) {
    throw "Routing catalog not found: $CatalogPath"
}

$Catalog = Get-Content -LiteralPath $CatalogPath -Raw -Encoding UTF8 | ConvertFrom-Json

function Get-Task {
    param([string]$Id)

    if ([string]::IsNullOrWhiteSpace($Id)) {
        throw "-TaskId is required for Action '$Action'."
    }

    $Matches = @($Catalog.tasks | Where-Object { $_.task_id -eq $Id })
    if ($Matches.Count -ne 1) {
        throw "Unknown or ambiguous task ID: $Id"
    }
    return $Matches[0]
}

function Get-Repository {
    param([string]$FullName)

    $Matches = @($Catalog.repositories | Where-Object { $_.repository -eq $FullName })
    if ($Matches.Count -ne 1) {
        throw "Repository is missing or duplicated in the routing catalog: $FullName"
    }
    return $Matches[0]
}

function Show-Plan {
    param($Task)

    Write-Host ""
    Write-Host ("TASK: {0} — {1}" -f $Task.task_id, $Task.name) -ForegroundColor Cyan
    Write-Host ("Mode: {0}" -f $Task.mode)
    Write-Host ("Agents: {0}" -f ($Task.agent_ids -join ", "))
    Write-Host ("Expected output: {0}" -f $Task.output)
    Write-Host ""

    foreach ($Name in $Task.repository_targets) {
        $Target = Get-Repository -FullName $Name
        $Workflow = $Target.ci.workflow_file
        $CanDispatch = [bool]$Target.ci.workflow_dispatch

        Write-Host ("[{0}] {1}" -f $Target.activation_state, $Target.repository)
        Write-Host ("  Role: {0}" -f $Target.role)
        Write-Host ("  Ref: {0} @ {1}" -f $Target.ref, $Target.pinned_sha)
        Write-Host ("  CI: {0} | {1}" -f $Target.ci.latest_evidence.workflow, $Target.ci.latest_evidence.conclusion)

        if ($CanDispatch) {
            Write-Host ("  Manual CI: gh workflow run {0} --repo {1} --ref {2}" -f $Workflow, $Target.repository, $Target.ref) -ForegroundColor Green
        }
        else {
            Write-Host "  Manual CI: unavailable; this repository requires its existing push/PR workflow." -ForegroundColor Yellow
        }

        if ($Target.identity_state -eq "IDENTITY_UNVERIFIED") {
            Write-Host "  Identity gate: HOLD — CI-only; no live federation activation." -ForegroundColor Yellow
        }
        if ($Target.dispatch_policy -eq "HOLD_UNTIL_CI_REPAIRED") {
            Write-Host "  Dispatch gate: HOLD — latest full verification failed." -ForegroundColor Red
        }
    }

    if ($Task.execution_workflow) {
        $Execution = $Task.execution_workflow
        $WorkflowName = [System.IO.Path]::GetFileName([string]$Execution.workflow_file)
        Write-Host ""
        Write-Host ("AGGREGATED CI: {0}" -f $Execution.repository) -ForegroundColor Cyan
        Write-Host ("  Workflow: {0} | Ref: {1}" -f $Execution.workflow_file, $Execution.ref)
        Write-Host ("  Command: gh workflow run {0} --repo {1} --ref {2}" -f $WorkflowName, $Execution.repository, $Execution.ref) -ForegroundColor Green
        Write-Host "  Runtime connection: NOT ESTABLISHED by CI."
    }

    Write-Host ""
}

if ($Action -eq "List") {
    Write-Host "VAIXLNS governed task routes" -ForegroundColor Cyan
    foreach ($Task in $Catalog.tasks) {
        Write-Host ("{0}  {1}" -f $Task.task_id, $Task.name)
    }
    Write-Host ""
    Write-Host "Use -Action Plan -TaskId <ID> to inspect the repository and agent route."
    exit 0
}

$SelectedTask = Get-Task -Id $TaskId
Show-Plan -Task $SelectedTask

if ($Action -eq "Plan") {
    exit 0
}

if (-not $ConfirmExecution) {
    throw "Dispatch was not started. Add -ConfirmExecution to explicitly authorize CI workflow dispatch."
}

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "GitHub CLI (gh) is required for dispatch. No workflow was started."
}

& gh auth status
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI authentication is unavailable. No workflow was started."
}

if ($SelectedTask.execution_workflow) {
    $Execution = $SelectedTask.execution_workflow
    if (-not [bool]$Execution.dispatch_enabled) {
        throw "Aggregated workflow dispatch is disabled in the routing catalog."
    }
    if ($Execution.workflow_file -notmatch "^\.github/workflows/[^/]+\.ya?ml$") {
        throw "Invalid aggregated workflow path in routing catalog."
    }
    if ([string]::IsNullOrWhiteSpace([string]$Execution.repository) -or
        [string]::IsNullOrWhiteSpace([string]$Execution.ref)) {
        throw "Aggregated workflow repository/ref is missing."
    }

    $WorkflowName = [System.IO.Path]::GetFileName([string]$Execution.workflow_file)
    Write-Host ("Checking central workflow: {0} / {1}" -f $Execution.repository, $WorkflowName) -ForegroundColor Cyan
    & gh workflow view $WorkflowName --repo $Execution.repository
    if ($LASTEXITCODE -ne 0) {
        throw "Central workflow is not available on its default branch. Review and merge the federation workflow first."
    }

    Write-Host "Dispatching the single VAIXLNS federated verification workflow." -ForegroundColor Green
    & gh workflow run $WorkflowName --repo $Execution.repository --ref $Execution.ref
    if ($LASTEXITCODE -ne 0) {
        throw "Central workflow dispatch failed. Confirm Actions: write permission."
    }
    Write-Host "Dispatch request accepted. Repository jobs and receipts will be reported by the workflow run."
    exit 0
}

$Dispatched = 0
$Held = 0

foreach ($Name in $SelectedTask.repository_targets) {
    $Target = Get-Repository -FullName $Name

    if (-not [bool]$Target.ci.workflow_dispatch) {
        Write-Warning ("HOLD: {0} has no workflow_dispatch trigger." -f $Target.repository)
        $Held++
        continue
    }

    if ($Target.dispatch_policy -eq "HOLD_UNTIL_CI_REPAIRED") {
        Write-Warning ("HOLD: {0} has an unresolved CI failure." -f $Target.repository)
        $Held++
        continue
    }

    if ($Target.ci.workflow_file -notmatch "\.github/workflows/[^/]+\.ya?ml$") {
        throw ("Invalid workflow path in catalog for {0}" -f $Target.repository)
    }

    $CommitEndpoint = "repos/{0}/commits/{1}" -f $Target.repository, $Target.ref
    $ActualSha = (& gh api $CommitEndpoint --jq ".sha" 2>$null | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($ActualSha)) {
        Write-Warning ("HOLD: unable to resolve current SHA for {0}." -f $Target.repository)
        $Held++
        continue
    }

    if ($ActualSha -ne $Target.pinned_sha) {
        Write-Warning ("HOLD: {0} moved from pinned SHA {1} to {2}. Refresh the catalog through review." -f $Target.repository, $Target.pinned_sha, $ActualSha)
        $Held++
        continue
    }

    Write-Host ("Dispatching CI only: {0} / {1}" -f $Target.repository, $Target.ci.workflow_file) -ForegroundColor Green
    & gh workflow run $Target.ci.workflow_file --repo $Target.repository --ref $Target.ref
    if ($LASTEXITCODE -ne 0) {
        Write-Warning ("Dispatch failed for {0}." -f $Target.repository)
        $Held++
        continue
    }

    $Dispatched++
}

Write-Host ""
Write-Host ("CI workflows dispatched: {0}; held/skipped: {1}" -f $Dispatched, $Held)
Write-Host "No repository source code was executed locally. No deployment or production write was requested."
