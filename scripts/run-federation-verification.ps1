$ErrorActionPreference = "Stop"
$Repository = "fisallllll280-code/VAIXLNS"
$Workflow = "federated-repository-execution.yml"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "GitHub CLI (gh) is required. Install it from https://cli.github.com/."
}

gh auth status --hostname github.com
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not authenticated. Run: gh auth login"
}

gh workflow view $Workflow --repo $Repository
if ($LASTEXITCODE -ne 0) {
    throw "Workflow is not available on the default branch yet. Review and merge the federated execution PR first."
}

gh workflow run $Workflow --repo $Repository --ref main
if ($LASTEXITCODE -ne 0) {
    throw "Workflow dispatch failed. Confirm that your GitHub account has Actions: write permission."
}

Start-Sleep -Seconds 3
gh run list --repo $Repository --workflow $Workflow --limit 5
