# Setup and Push Shared Documents Repository to GitHub
# Usage: .\setup-git-repo.ps1 -GitHubRepoUrl "https://github.com/username/shared-documents.git"

param(
    [Parameter(Mandatory=$true)]
    [string]$GitHubRepoUrl
)

$ErrorActionPreference = "Stop"

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Setting up shared-documents Git Repository" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

# Check if git is available
try {
    $gitVersion = git --version 2>&1
    Write-Host "✅ Git found: $gitVersion" -ForegroundColor Green
} catch {
    Write-Host "❌ Git is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Git for Windows: https://git-scm.com/download/win" -ForegroundColor Yellow
    exit 1
}

# Navigate to shared-documents directory
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptPath

Write-Host "Current directory: $(Get-Location)" -ForegroundColor Cyan
Write-Host ""

# Check if .git already exists
if (Test-Path ".git") {
    Write-Host "⚠️  Git repository already initialized" -ForegroundColor Yellow
    Write-Host "Checking remote configuration..." -ForegroundColor Cyan
    
    $remoteUrl = git remote get-url origin 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Current remote: $remoteUrl" -ForegroundColor Cyan
        $update = Read-Host "Update remote to $GitHubRepoUrl? (y/n)"
        if ($update -eq "y" -or $update -eq "Y") {
            git remote set-url origin $GitHubRepoUrl
            Write-Host "✅ Remote updated" -ForegroundColor Green
        }
    } else {
        Write-Host "No remote configured. Adding remote..." -ForegroundColor Cyan
        git remote add origin $GitHubRepoUrl
        Write-Host "✅ Remote added" -ForegroundColor Green
    }
} else {
    Write-Host "Initializing Git repository..." -ForegroundColor Cyan
    git init
    Write-Host "✅ Repository initialized" -ForegroundColor Green
    
    Write-Host "Adding remote..." -ForegroundColor Cyan
    git remote add origin $GitHubRepoUrl
    Write-Host "✅ Remote added" -ForegroundColor Green
}

Write-Host ""
Write-Host "Adding all files..." -ForegroundColor Cyan
git add .
Write-Host "✅ Files added" -ForegroundColor Green

Write-Host ""
Write-Host "Checking for changes..." -ForegroundColor Cyan
$status = git status --short
if ($status) {
    Write-Host "Changes detected:" -ForegroundColor Cyan
    Write-Host $status -ForegroundColor Gray
    
    Write-Host ""
    Write-Host "Committing changes..." -ForegroundColor Cyan
    $commitMessage = "Initial commit: Add shared documentation guides

- MongoDB Atlas access setup guides
- Environment file configuration guide
- Account Settings migration guide
- Repository structure and README"
    
    git commit -m $commitMessage
    Write-Host "✅ Changes committed" -ForegroundColor Green
} else {
    Write-Host "No changes to commit" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Pushing to GitHub..." -ForegroundColor Cyan
Write-Host "Repository: $GitHubRepoUrl" -ForegroundColor Gray
Write-Host ""

# Try to push, handle case where branch doesn't exist on remote
$branch = git branch --show-current
if (-not $branch) {
    $branch = "main"
    git branch -M $branch
}

try {
    git push -u origin $branch
    Write-Host ""
    Write-Host "✅ Successfully pushed to GitHub!" -ForegroundColor Green
    Write-Host "Repository URL: $GitHubRepoUrl" -ForegroundColor Cyan
} catch {
    Write-Host ""
    Write-Host "⚠️  Push failed. You may need to:" -ForegroundColor Yellow
    Write-Host "1. Create the repository on GitHub first" -ForegroundColor White
    Write-Host "2. Set up authentication (SSH key or personal access token)" -ForegroundColor White
    Write-Host "3. Run: git push -u origin $branch" -ForegroundColor White
    Write-Host ""
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Setup Complete" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

