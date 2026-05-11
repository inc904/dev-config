<#
.SYNOPSIS
    WSL2 镜像模式全环境透明化一键配置脚本
#>

# 1. 检查管理员权限
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "请以管理员身份运行此 PowerShell 脚本！"
    exit
}

Write-Host "--- 开始配置 WSL2 透明化网络环境 ---" -ForegroundColor Cyan

# 2. 将当前网络设置为专用 (Private)
Write-Host "[1/3] 正在优化网络配置文件类型..." -ForegroundColor Yellow
Get-NetConnectionProfile | Where-Object { $_.NetworkCategory -ne 'Private' } | Set-NetConnectionProfile -NetworkCategory Private
Write-Host "OK: 已确保网络环境为 '专用' 模式。" -ForegroundColor Green

# 3. 清理并重建防火墙规则
Write-Host "[2/3] 正在配置防火墙规则..." -ForegroundColor Yellow

# 定义规则列表
$Rules = @(
    @{Name="WSL2_Host_Full_Access"; Program="%SystemRoot%\System32\wslhost.exe"},
    @{Name="WSL2_Base_App_Full_Access"; Program="%SystemRoot%\System32\wsl.exe"}
)

foreach ($Rule in $Rules) {
    Remove-NetFirewallRule -DisplayName $Rule.Name -ErrorAction SilentlyContinue
    New-NetFirewallRule -DisplayName $Rule.Name -Direction Inbound -Action Allow -Program $Rule.Program -Profile Any
}

# 宿主机全局放行规则 (针对物理机项目)
Remove-NetFirewallRule -DisplayName "Host_Global_Open_Access" -ErrorAction SilentlyContinue
New-NetFirewallRule -DisplayName "Host_Global_Open_Access" `
    -Direction Inbound `
    -Action Allow `
    -Protocol Any `
    -LocalPort Any `
    -RemoteAddress Any `
    -Profile Private

Write-Host "OK: 防火墙全端口通行证已发放。" -ForegroundColor Green

# 4. 提示用户配置 .wslconfig
Write-Host "[3/3] 配置完成！" -ForegroundColor Cyan
Write-Host "请确保您的 C:\Users\$env:USERNAME\.wslconfig 已同步为最新版本。" -ForegroundColor White
Write-Host "正在执行 wsl --shutdown 以应用更改..." -ForegroundColor Yellow
wsl --shutdown

Write-Host "--- 所有设置已生效，现在可以进行真机调试了 ---" -ForegroundColor Green