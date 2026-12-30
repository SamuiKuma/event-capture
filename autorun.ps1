$log = "$env:TEMP\cloudflared.log"
Remove-Item $log -ErrorAction SilentlyContinue
Start-Process cloudflared -ArgumentList "tunnel","--url","http://localhost:5678" -RedirectStandardError $log -WindowStyle Minimized

$url = $null
for ($i = 0; $i -lt 30 -and -not $url; $i++) {
  Start-Sleep 1
  if (Test-Path $log) {
    $m = Select-String -Path $log -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' | Select-Object -First 1
    if ($m) { $url = $m.Matches[0].Value }
  }
}
if (-not $url) { Write-Error "No tunnel address found"; exit 1 }

(Get-Content .env) -replace '^WEBHOOK_URL=.*', "WEBHOOK_URL=$url" | Set-Content .env
docker compose up -d
Write-Host "Tunnel: $url"