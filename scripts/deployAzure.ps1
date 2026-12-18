<#
.SYNOPSIS
  Deploys Anansi's Azure infrastructure (infra/main.bicep), sets the GitHub values CI signs
  in with, then starts the GitHub Actions deploy so the site is live without waiting for a push.
  Code deploys only through GitHub Actions (.github/workflows/deploy.yml), from main.

  Runs on its own, or from the root deployment (../deployment/deployAzure.ps1). On its own it
  creates the resource group if needed, but the shared DNS zone (rg-shared-prod) must exist.

.EXAMPLE
  ./scripts/deployAzure.ps1             # everything
  ./scripts/deployAzure.ps1 -SkipBicep  # root already deployed the Bicep; do the rest
#>
param(
  [switch]$SkipBicep,
  [string]$Subscription = 'Leisure_Labs',
  [string]$Location = 'eastus2',
  [string]$Repo = 'ActuallyAJL/Anansi',
  [string]$GitHubUser = 'ActuallyAJL'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$rg = 'rg-anansi-prod'
$deployment = 'anansi-infra-prod'   # Same name the root deployment uses for this module.

Push-Location (Split-Path $PSScriptRoot -Parent)
try {
  az account set --subscription $Subscription
  az account get-access-token --query expiresOn -o tsv *> $null
  if ($LASTEXITCODE -ne 0) {
    throw "Azure CLI sign-in is missing or expired. Run 'az login', then re-run."
  }

  if (-not $SkipBicep) {
    if ((az group exists --name $rg) -ne 'true') {
      Write-Host "==> Creating resource group $rg" -ForegroundColor Cyan
      az group create --name $rg --location $Location -o none
    }
    Write-Host '==> Deploying infrastructure (infra/main.bicep)' -ForegroundColor Cyan
    az deployment group create --resource-group $rg --name $deployment `
      --template-file infra/main.bicep -o none
  }
  $out = az deployment group show --resource-group $rg --name $deployment `
    --query properties.outputs -o json | ConvertFrom-Json

  # CI signs in with OIDC as id-anansi-github-prod, so GitHub holds only IDs (as secrets,
  # purely to mask them in public logs). Values are piped to gh so they never hit a command line.
  Write-Host "==> Setting GitHub Actions sign-in values on $Repo" -ForegroundColor Cyan
  $env:GH_TOKEN = gh auth token --user $GitHubUser
  try {
    $out.ciClientId.value | gh secret set AZURE_CLIENT_ID --repo $Repo
    az account show --query tenantId -o tsv | gh secret set AZURE_TENANT_ID --repo $Repo
    az account show --query id -o tsv | gh secret set AZURE_SUBSCRIPTION_ID --repo $Repo

    Write-Host '==> Starting the code deploy (GitHub Actions)' -ForegroundColor Cyan
    gh workflow run deploy.yml --repo $Repo --ref main
  } finally {
    Remove-Item Env:GH_TOKEN -ErrorAction SilentlyContinue
  }

  Write-Host "==> Anansi: $($out.url.value) (live once the GitHub Actions run finishes)" -ForegroundColor Green
} finally {
  Pop-Location
}
