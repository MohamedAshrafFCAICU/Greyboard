<#
.SYNOPSIS
    Packages the Plagiarism Detection AI service for Hugging Face Spaces (Docker SDK).
.DESCRIPTION
    Creates deploy/hf-plagiarism-space/ containing the Dockerfile, Python source,
    and README.md with Hugging Face Spaces YAML frontmatter (sdk: docker, app_port: 7860).
#>
[CmdletBinding()]
param(
    [string]$OutputDir = "deploy/hf-plagiarism-space"
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$SourceDir = Join-Path $RepoRoot "services/ai/plagiarism-detection-main"
$TargetDir = Join-Path $RepoRoot $OutputDir

Write-Host "=== Preparing Hugging Face Spaces Package (Plagiarism AI) ===" -ForegroundColor Cyan

if (Test-Path $TargetDir) {
    Remove-Item -Recurse -Force $TargetDir
}
New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null

$ExcludeDirs = @(".git", ".venv", "venv", "__pycache__", ".idea", ".vscode", ".vs", "data")
$ExcludeFiles = @(".env", "docker-compose.yml", "README.md", "README.hf.md", "plagiarism detection arch.png")

Get-ChildItem -Path $SourceDir -Recurse -Force | ForEach-Object {
    $relative = $_.FullName.Substring($SourceDir.Length).TrimStart("\", "/")
    $segments = $relative -split "[\\/]"

    foreach ($seg in $segments) {
        if ($ExcludeDirs -contains $seg) { return }
    }
    if (-not $_.PSIsContainer) {
        if ($ExcludeFiles -contains $_.Name) { return }
        if ($_.Extension -in @(".pyc", ".pyo", ".pyd", ".log")) { return }

        $dest = Join-Path $TargetDir $relative
        $destParent = Split-Path $dest -Parent
        if (-not (Test-Path $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        Copy-Item -Path $_.FullName -Destination $dest -Force
    }
}

# Copy HF Spaces README frontmatter as README.md
Copy-Item -Path (Join-Path $SourceDir "README.hf.md") -Destination (Join-Path $TargetDir "README.md") -Force

Write-Host ""
Write-Host "Hugging Face Spaces bundle prepared at: $TargetDir" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps to deploy to Hugging Face Spaces (Free 16 GB RAM Docker tier):" -ForegroundColor Cyan
Write-Host "  1. Create a new Space at https://huggingface.co/new-space"
Write-Host "     - Space SDK: Docker (Blank)"
Write-Host "     - Hardware:  CPU basic (2 vCPU, 16 GB RAM) - Free"
Write-Host "     - Visibility: Public (required for free tier)"
Write-Host "  2. In Space Settings -> Variables and secrets -> New secret:"
Write-Host "     - Name:  PLAGIARISM_API_KEY"
Write-Host "     - Value: <generate a strong random secret>"
Write-Host "  3. Push this folder to your Space:"
Write-Host "       cd `"$TargetDir`""
Write-Host "       git init"
Write-Host "       git remote add space https://huggingface.co/spaces/<YOUR_USERNAME>/<YOUR_SPACE_NAME>"
Write-Host "       git add ."
Write-Host "       git commit -m `"Deploy Greyboard Plagiarism AI`""
Write-Host "       git push space main --force"
Write-Host "  4. Once built, verify: https://<YOUR_USERNAME>-<YOUR_SPACE_NAME>.hf.space/health"
