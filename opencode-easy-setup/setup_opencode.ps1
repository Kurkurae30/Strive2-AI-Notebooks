<#
  Strive 2.0 - Universal OpenCode API Manager (Safe Merge Mode)
  - Quick-add Qwen4 35B-A3B Uncensored (Inferway API)
  - Quick-add Meta Muse Glimmer 1.5 30B (Kaggle T4x2 Backup)
  - Add ANY custom OpenAI-compatible /v1 API (OpenRouter, Groq, Ollama, LM Studio, etc.)
  - View / Remove providers safely
  NEVER deletes your existing APIs, MCP servers, or plugins!
#>

$ErrorActionPreference = "Stop"

$cfgDir = Join-Path $env:USERPROFILE ".config\opencode"
$cfgPath = Join-Path $cfgDir "opencode.json"
$script:backupMade = $false

function ConvertTo-Hashtable($obj) {
  if ($null -eq $obj) { return $null }
  if ($obj -is [System.Management.Automation.PSCustomObject]) {
    $ht = [ordered]@{}
    foreach ($prop in $obj.PSObject.Properties) {
      $ht[$prop.Name] = ConvertTo-Hashtable $prop.Value
    }
    return $ht
  }
  if ($obj -is [System.Collections.IList]) {
    $arr = New-Object System.Collections.ArrayList
    foreach ($item in $obj) {
      [void]$arr.Add((ConvertTo-Hashtable $item))
    }
    return $arr.ToArray()
  }
  return $obj
}

function Load-Config {
  if (-not (Test-Path $cfgDir)) {
    New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
  }
  $cfg = [ordered]@{}
  if (Test-Path $cfgPath) {
    $raw = Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8
    if (-not [string]::IsNullOrWhiteSpace($raw)) {
      try {
        $parsed = $raw | ConvertFrom-Json
        $cfg = ConvertTo-Hashtable $parsed
      } catch {
        Write-Host "[WARN] Existing opencode.json had invalid JSON. Starting fresh after backup." -ForegroundColor Yellow
        $cfg = [ordered]@{}
      }
    }
  }
  if (-not $cfg.Contains('$schema')) {
    $cfg['$schema'] = "https://opencode.ai/config.json"
  }
  if (-not $cfg.Contains('provider') -or $null -eq $cfg['provider']) {
    $cfg['provider'] = [ordered]@{}
  }
  return $cfg
}

function Ensure-Backup {
  if (-not $script:backupMade -and (Test-Path $cfgPath)) {
    $ts = Get-Date -Format "yyyyMMdd_HHmmss"
    $bakPath = "$cfgPath.bak_$ts"
    Copy-Item -LiteralPath $cfgPath -Destination $bakPath -Force
    Write-Host "[BACKUP] Saved backup: $bakPath" -ForegroundColor Cyan
    $script:backupMade = $true
  }
}

function Save-Config($cfg, $newProviderId) {
  Ensure-Backup
  if (-not [string]::IsNullOrWhiteSpace($newProviderId)) {
    if ($cfg.Contains('enabled_providers') -and $null -ne $cfg['enabled_providers']) {
      $list = New-Object System.Collections.ArrayList
      foreach ($ep in $cfg['enabled_providers']) { [void]$list.Add([string]$ep) }
      if (-not $list.Contains($newProviderId)) { [void]$list.Add($newProviderId) }
      $cfg['enabled_providers'] = $list.ToArray()
    }
  }
  $jsonOut = $cfg | ConvertTo-Json -Depth 20
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($cfgPath, $jsonOut, $utf8NoBom)
  $null = (Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8) | ConvertFrom-Json
  Write-Host "[SAVED] Updated opencode.json safely!" -ForegroundColor Green
}

function Add-ProviderRecord($cfg, $id, $displayName, $baseUrl, $apiKey, $modelId, $modelLabel) {
  if (-not $cfg['provider'].Contains($id) -or $null -eq $cfg['provider'][$id]) {
    $cfg['provider'][$id] = [ordered]@{
      npm = "@ai-sdk/openai-compatible"
      name = $displayName
      options = [ordered]@{
        baseURL = $baseUrl
        apiKey = $apiKey
      }
      models = [ordered]@{}
    }
  } else {
    $cfg['provider'][$id]['npm'] = "@ai-sdk/openai-compatible"
    $cfg['provider'][$id]['name'] = $displayName
    $cfg['provider'][$id]['options'] = [ordered]@{
      baseURL = $baseUrl
      apiKey = $apiKey
    }
    if (-not $cfg['provider'][$id].Contains('models') -or $null -eq $cfg['provider'][$id]['models']) {
      $cfg['provider'][$id]['models'] = [ordered]@{}
    }
  }
  $cfg['provider'][$id]['models'][$modelId] = [ordered]@{
    name = $modelLabel
  }
  Save-Config $cfg $id
  Write-Host "  -> Provider: $id | Model: $modelId" -ForegroundColor Cyan
}

function Show-Providers($cfg) {
  Write-Host ""
  Write-Host "--- Installed Custom Providers ---" -ForegroundColor Yellow
  $keys = @($cfg['provider'].Keys)
  if ($keys.Count -eq 0) {
    Write-Host "  (No custom providers yet - only OpenCode built-in free models.)" -ForegroundColor Gray
  } else {
    for ($i = 0; $i -lt $keys.Count; $i++) {
      $k = $keys[$i]
      $p = $cfg['provider'][$k]
      $pname = if ($p.Contains('name')) { $p['name'] } else { $k }
      $mkeys = if ($p.Contains('models') -and $null -ne $p['models']) { @($p['models'].Keys) } else { @() }
      $url = if ($p.Contains('options') -and $null -ne $p['options'] -and $p['options'].Contains('baseURL')) { $p['options']['baseURL'] } else { "(no url)" }
      $num = $i + 1
      Write-Host "  [$num] $pname  (id: $k) - $url" -ForegroundColor White
      foreach ($mk in $mkeys) {
        Write-Host "        - $mk" -ForegroundColor Gray
      }
    }
  }
  if ($cfg.Contains('enabled_providers') -and $null -ne $cfg['enabled_providers']) {
    Write-Host ""
    Write-Host "  Active allow-list (enabled_providers): $($cfg['enabled_providers'] -join ', ')" -ForegroundColor Cyan
  }
  Write-Host ""
}

$config = Load-Config

while ($true) {
  Write-Host ""
  Write-Host "=========================================================" -ForegroundColor DarkYellow
  Write-Host "   Strive 2.0 // Universal OpenCode API Manager" -ForegroundColor White
  Write-Host "   Safe Merge Mode: Existing APIs & MCP stay 100% SAFE" -ForegroundColor Green
  Write-Host "=========================================================" -ForegroundColor DarkYellow
  Write-Host "  [1] Add Inferway (Qwen4 35B-A3B Uncensored - Primary)"
  Write-Host "  [2] Add Kaggle Backup (Meta Muse Glimmer 1.5 30B)"
  Write-Host "  [3] Add ANY Custom OpenAI /v1 API (OpenRouter, Groq, etc.)"
  Write-Host "  [4] View Installed Providers & Models (Keys hidden)"
  Write-Host "  [5] Remove a Provider"
  Write-Host "  [0] Exit"
  Write-Host ""
  $choice = (Read-Host "Choose an option [0-5]").Trim()

  switch ($choice) {
    "1" {
      Write-Host ""
      Write-Host "--- Add Inferway (Qwen4 35B-A3B Uncensored) ---" -ForegroundColor Yellow
      $base = (Read-Host "Base URL [Enter for default: https://api.inferway.ai/v1]").Trim().TrimEnd('/')
      if ([string]::IsNullOrWhiteSpace($base)) { $base = "https://api.inferway.ai/v1" }
      $key = (Read-Host "Paste Inferway API Key").Trim()
      if ([string]::IsNullOrWhiteSpace($key)) {
        Write-Host "[CANCEL] API Key cannot be empty." -ForegroundColor Yellow
      } else {
        $mid = (Read-Host "Model ID [Enter for default: qwen/qwen4-35b-a3b-uncensored]").Trim()
        if ([string]::IsNullOrWhiteSpace($mid)) { $mid = "qwen/qwen4-35b-a3b-uncensored" }
        Add-ProviderRecord $config "inferway" "Inferway Free (Primary)" $base $key $mid "Qwen4 35B-A3B Uncensored (1.5M/day FREE)"
      }
    }
    "2" {
      Write-Host ""
      Write-Host "--- Add Kaggle Backup (Meta Muse Glimmer 1.5 30B) ---" -ForegroundColor Yellow
      $base = (Read-Host "Paste Kaggle /v1 Tunnel URL (e.g. https://xxx.trycloudflare.com/v1)").Trim().TrimEnd('/')
      if ([string]::IsNullOrWhiteSpace($base)) {
        Write-Host "[CANCEL] Tunnel URL cannot be empty." -ForegroundColor Yellow
      } else {
        $key = (Read-Host "API Key [Enter for default: sk-strive2-local]").Trim()
        if ([string]::IsNullOrWhiteSpace($key)) { $key = "sk-strive2-local" }
        $mid = (Read-Host "Model ID [Enter for default: muse-glimmer-30b-uncensored]").Trim()
        if ([string]::IsNullOrWhiteSpace($mid)) { $mid = "muse-glimmer-30b-uncensored" }
        Add-ProviderRecord $config "kaggle-backup" "Kaggle T4x2 (Backup)" $base $key $mid "Meta Muse Glimmer 1.5 30B Uncensored"
      }
    }
    "3" {
      Write-Host ""
      Write-Host "--- Add ANY Custom OpenAI-Compatible /v1 API ---" -ForegroundColor Yellow
      $rawId = (Read-Host "Short Provider ID (lowercase, e.g. openrouter, groq, ollama)").Trim().ToLower()
      $id = $rawId -replace '[^a-z0-9\-_]', '-'
      if ([string]::IsNullOrWhiteSpace($id)) {
        Write-Host "[CANCEL] Provider ID cannot be empty." -ForegroundColor Yellow
      } else {
        $disp = (Read-Host "Display Name [Enter for default: $id]").Trim()
        if ([string]::IsNullOrWhiteSpace($disp)) { $disp = $id }
        $base = (Read-Host "Base URL (must end with /v1, e.g. https://openrouter.ai/api/v1)").Trim().TrimEnd('/')
        if ([string]::IsNullOrWhiteSpace($base)) {
          Write-Host "[CANCEL] Base URL cannot be empty." -ForegroundColor Yellow
        } else {
          $key = (Read-Host "API Key [Enter for 'none' if local/no key]").Trim()
          if ([string]::IsNullOrWhiteSpace($key)) { $key = "none" }
          $mid = (Read-Host "Exact Model ID (e.g. openai/gpt-4o-mini)").Trim()
          if ([string]::IsNullOrWhiteSpace($mid)) {
            Write-Host "[CANCEL] Model ID cannot be empty." -ForegroundColor Yellow
          } else {
            $mlabel = (Read-Host "Model Display Label [Enter for default: $mid]").Trim()
            if ([string]::IsNullOrWhiteSpace($mlabel)) { $mlabel = $mid }
            Add-ProviderRecord $config $id $disp $base $key $mid $mlabel
          }
        }
      }
    }
    "4" {
      Show-Providers $config
    }
    "5" {
      Show-Providers $config
      $keys = @($config['provider'].Keys)
      if ($keys.Count -eq 0) {
        Write-Host "[INFO] No custom providers to remove." -ForegroundColor Yellow
        continue
      }
      $sel = (Read-Host "Enter number to remove [1-$($keys.Count)] (or Enter to cancel)").Trim()
      if ([string]::IsNullOrWhiteSpace($sel)) { continue }
      $rem = $null
      $idxNum = 0
      if ([int]::TryParse($sel, [ref]$idxNum) -and $idxNum -ge 1 -and $idxNum -le $keys.Count) {
        $rem = $keys[$idxNum - 1]
      } elseif ($config['provider'].Contains($sel)) {
        $rem = $sel
      }
      if ($null -ne $rem) {
        $remName = if ($config['provider'][$rem].Contains('name')) { $config['provider'][$rem]['name'] } else { $rem }
        $config['provider'].Remove($rem)
        if ($config.Contains('enabled_providers') -and $null -ne $config['enabled_providers']) {
          $newArr = @($config['enabled_providers'] | Where-Object { $_ -ne $rem })
          $config['enabled_providers'] = $newArr
        }
        Save-Config $config ""
        Write-Host "[REMOVED] $remName (id: $rem) removed safely (backup saved)." -ForegroundColor Yellow
      } else {
        Write-Host "[INFO] Invalid selection '$sel'. Please enter a number between 1 and $($keys.Count)." -ForegroundColor Yellow
      }
    }
    "0" {
      Write-Host ""
      Write-Host "Done! Restart OpenCode App and pick your model from the dropdown!" -ForegroundColor Green
      Write-Host ""
      exit 0
    }
    default {
      Write-Host "[INFO] Please enter 0, 1, 2, 3, 4, or 5." -ForegroundColor Yellow
    }
  }
}
