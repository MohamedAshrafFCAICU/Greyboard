<#
.SYNOPSIS
    Builds Angular (production) + ASP.NET Core 8 API into a single MonsterASP-ready IIS package.
.DESCRIPTION
    1. Builds apps/web using Angular production configuration (apiUrl="/api", mediaUrl="").
    2. Publishes FCAI.Greyboard.API in Release configuration to deploy/monsterasp.
    3. Copies the Angular browser build into deploy/monsterasp/wwwroot while preserving uploads/.
    4. Optionally patches deploy/monsterasp/appsettings.Production.json with your MonsterASP & Hugging Face settings.
    5. Creates deploy/greyboard-monsterasp.zip ready to upload via MonsterASP File Manager or FTP.
#>
[CmdletBinding()]
param(
    [string]$OutputDir = "deploy/monsterasp",
    [string]$ZipPath = "deploy/greyboard-monsterasp.zip",
    [string]$SqlConnectionString = "",
    [string]$SiteUrl = "",
    [string]$JwtSecret = "",
    [string]$PlagiarismServiceUrl = "",
    [string]$PlagiarismApiKey = "",
    [string]$CheatingDetectionServiceUrl = "",
    [string]$CheatingDetectionApiKey = "",
    [string]$SmtpUsername = "",
    [string]$SmtpPassword = "",
    [switch]$SkipFrontendBuild
)

$ErrorActionPreference = "Stop"
$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$WebDir = Join-Path $RepoRoot "apps/web"
$ApiProject = Join-Path $RepoRoot "services/api/FCAI.Greyboard.API/FCAI.Greyboard.API.csproj"
$PublishDir = Join-Path $RepoRoot $OutputDir
$FullZipPath = Join-Path $RepoRoot $ZipPath

Write-Host "=== Greyboard MonsterASP Single-Site Build ===" -ForegroundColor Cyan

# 1. Build Angular frontend
if (-not $SkipFrontendBuild) {
    Write-Host "[1/4] Building Angular production bundle..." -ForegroundColor Yellow
    Push-Location $WebDir
    try {
        if (-not (Test-Path "node_modules")) {
            npm install
            if ($LASTEXITCODE -ne 0) { throw "npm install failed." }
        }
        npm run build -- --configuration production
        if ($LASTEXITCODE -ne 0) { throw "Angular build failed." }
    } finally {
        Pop-Location
    }
} else {
    Write-Host "[1/4] Skipping Angular build (-SkipFrontendBuild)." -ForegroundColor DarkYellow
}

$AngularDist = Join-Path $WebDir "dist/greyboard/browser"
if (-not (Test-Path $AngularDist)) {
    throw "Angular browser build output not found at '$AngularDist'."
}

# 2. Publish .NET 8 API
Write-Host "[2/4] Publishing ASP.NET Core 8 API..." -ForegroundColor Yellow
if (Test-Path $PublishDir) {
    Remove-Item -Recurse -Force $PublishDir
}
New-Item -ItemType Directory -Path $PublishDir -Force | Out-Null

dotnet publish $ApiProject -c Release -o $PublishDir
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed." }

# 3. Copy Angular build into wwwroot + ensure upload/log folders exist
Write-Host "[3/4] Merging Angular SPA into wwwroot..." -ForegroundColor Yellow
$WwwRoot = Join-Path $PublishDir "wwwroot"
New-Item -ItemType Directory -Path $WwwRoot -Force | Out-Null
Copy-Item -Path (Join-Path $AngularDist "*") -Destination $WwwRoot -Recurse -Force

New-Item -ItemType Directory -Path (Join-Path $WwwRoot "uploads/temp") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $WwwRoot "violation_captures") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $PublishDir "logs") -Force | Out-Null

# Ensure appsettings.Development.json is NOT deployed to production
$DevSettings = Join-Path $PublishDir "appsettings.Development.json"
if (Test-Path $DevSettings) {
    Remove-Item -Force $DevSettings
}

# Optionally patch appsettings.Production.json in the publish folder (never modifies source repo)
$ProdSettingsPath = Join-Path $PublishDir "appsettings.Production.json"
if (Test-Path $ProdSettingsPath) {
    $cfg = Get-Content $ProdSettingsPath -Raw | ConvertFrom-Json
    $modified = $false

    if ($SqlConnectionString) {
        $cfg.ConnectionStrings.DefaultConnection = $SqlConnectionString
        $modified = $true
    }
    if ($SiteUrl) {
        $cleanUrl = $SiteUrl.TrimEnd("/")
        $cfg.CorsSettings.AllowedOrigins = @($cleanUrl)
        $cfg.CorsSettings.StrictOrigins = @($cleanUrl)
        $cfg.EmailSettings.ClientBaseUrl = $cleanUrl
        $cfg.EmailSettings.BrandingBaseUrl = "$cleanUrl/assets/branding"
        $cfg.PlagiarismServiceSettings.CallbackUrl = "$cleanUrl/api/internal/plagiarism/callback"
        if ($cfg.CheatingDetectionServiceSettings) {
            $cfg.CheatingDetectionServiceSettings.CallbackUrl = "$cleanUrl/api/internal/cheating-detection/callback"
        }
        $modified = $true
    }
    if ($JwtSecret) {
        $cfg.JwtSettings.SecretKey = $JwtSecret
        $modified = $true
    }
    if ($PlagiarismServiceUrl) {
        $cfg.PlagiarismServiceSettings.Mode = "Http"
        $cfg.PlagiarismServiceSettings.BaseUrl = $PlagiarismServiceUrl.TrimEnd("/")
        $modified = $true
    }
    if ($PlagiarismApiKey) {
        $cfg.PlagiarismServiceSettings.ApiKey = $PlagiarismApiKey
        $modified = $true
    }
    if ($CheatingDetectionServiceUrl -and $cfg.CheatingDetectionServiceSettings) {
        $cfg.CheatingDetectionServiceSettings.Mode = "Http"
        $cfg.CheatingDetectionServiceSettings.BaseUrl = $CheatingDetectionServiceUrl.TrimEnd("/")
        $modified = $true
    }
    if ($CheatingDetectionApiKey -and $cfg.CheatingDetectionServiceSettings) {
        $cfg.CheatingDetectionServiceSettings.ApiKey = $CheatingDetectionApiKey
        $modified = $true
    }
    if ($SmtpUsername) {
        $cfg.EmailSettings.SmtpUsername = $SmtpUsername
        $cfg.EmailSettings.FromAddress = $SmtpUsername
        $modified = $true
    }
    if ($SmtpPassword) {
        $cfg.EmailSettings.SmtpPassword = $SmtpPassword
        $modified = $true
    }

    if ($modified) {
        $cfg | ConvertTo-Json -Depth 10 | Set-Content -Path $ProdSettingsPath -Encoding UTF8
        Write-Host "    Patched deploy appsettings.Production.json with supplied parameters." -ForegroundColor Green
    }
}

# 4. Create ZIP archive
Write-Host "[4/4] Creating deployment archive $ZipPath..." -ForegroundColor Yellow
$ZipParent = Split-Path $FullZipPath -Parent
New-Item -ItemType Directory -Path $ZipParent -Force | Out-Null
if (Test-Path $FullZipPath) {
    Remove-Item -Force $FullZipPath
}
Compress-Archive -Path (Join-Path $PublishDir "*") -DestinationPath $FullZipPath

Write-Host ""
Write-Host "Build complete!" -ForegroundColor Green
Write-Host "  Folder : $PublishDir"
Write-Host "  Zip    : $FullZipPath"
Write-Host ""
Write-Host "Before uploading to MonsterASP, verify '$ProdSettingsPath' has your:" -ForegroundColor Cyan
Write-Host "  - ConnectionStrings:DefaultConnection (MonsterASP SQL Server)"
Write-Host "  - JwtSettings:SecretKey (32+ random characters)"
Write-Host "  - PlagiarismServiceSettings:BaseUrl & ApiKey (Hugging Face Space URL)"
Write-Host "  - EmailSettings (SMTP username/app password + ClientBaseUrl)"
