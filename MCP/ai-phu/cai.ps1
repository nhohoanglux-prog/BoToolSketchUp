# Cài "ai-phu" cho Antigravity. Chỉ thêm, có sao lưu, không xóa gì.
$ErrorActionPreference = 'Stop'
$node = (Get-Command node -ErrorAction SilentlyContinue).Source
if (-not $node) { Write-Host 'Chưa có Node.js. Cài từ https://nodejs.org rồi chạy lại.'; exit 1 }

# Máy đã gom MCP vào Desktop\CLAUDE\BoToolMCP thì cài ở đó, không thì ở Documents.
$goc = Join-Path ([Environment]::GetFolderPath('Desktop')) 'CLAUDE\BoToolMCP'
if (-not (Test-Path -LiteralPath $goc)) { $goc = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'BoToolMCP' }
$dich = Join-Path $goc 'ai-phu'
New-Item -ItemType Directory -Force -Path $dich | Out-Null
if ([IO.Path]::GetFullPath($PSScriptRoot) -ne [IO.Path]::GetFullPath($dich)) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'ai.mjs') -Destination $dich -Force }

$khoaDir = Join-Path $env:APPDATA 'BoTool\khoa'
New-Item -ItemType Directory -Force -Path $khoaDir | Out-Null
foreach ($h in @(@('groq','https://console.groq.com/keys'), @('gemini','https://aistudio.google.com/apikey'), @('openrouter','https://openrouter.ai/keys'), @('anthropic','https://console.anthropic.com/settings/keys (API tính tiền riêng, không phải gói Claude)'))) {
  $tep = Join-Path $khoaDir ($h[0] + '.txt')
  if (Test-Path -LiteralPath $tep) { Write-Host ($h[0] + ': đã có khóa.'); continue }
  Write-Host ($h[0] + ': chưa có khóa. Lấy ở ' + $h[1])
  $s = Read-Host ('Dán khóa ' + $h[0] + ' (chữ bị ẩn; Enter để bỏ qua)') -AsSecureString
  if ($s.Length -gt 0) { $s | ConvertFrom-SecureString | Set-Content -LiteralPath $tep -Encoding ascii }
}

$cfgDir = Join-Path $env:USERPROFILE '.gemini\config'
New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null
$cfg = Join-Path $cfgDir 'mcp_config.json'
$j = New-Object psobject
if (Test-Path -LiteralPath $cfg) {
  $chu = Get-Content -LiteralPath $cfg -Raw -Encoding UTF8
  Copy-Item -LiteralPath $cfg -Destination ($cfg + '.sao-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
  if ($chu -and $chu.Trim()) { $j = $chu | ConvertFrom-Json }
}
if (-not $j.mcpServers) { $j | Add-Member -NotePropertyName mcpServers -NotePropertyValue (New-Object psobject) -Force }
$muc = [pscustomobject]@{ command = $node; args = @((Join-Path $dich 'ai.mjs')) }
$j.mcpServers | Add-Member -NotePropertyName 'ai-phu' -NotePropertyValue $muc -Force
[IO.File]::WriteAllText($cfg, ($j | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))

& $node (Join-Path $dich 'ai.mjs') --kiem
Write-Host 'XONG. Đóng hẳn Antigravity rồi mở lại, gõ: hỏi ai-phu "chào"'
