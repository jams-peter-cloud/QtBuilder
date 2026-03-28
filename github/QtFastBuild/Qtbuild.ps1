param(
    [string]$ProjectName = "Qtproject1",
    [string]$ScriptTitle = "main",
    [string]$QtPaths,
    [string]$OutputPath = ".\build.ps1",
    [switch]$Help
)

if ($Help) {
    Write-Host "Qt Build.ps1 生成器" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "用法: .\generate-build.ps1 -QtPaths <路径> [选项]"
    Write-Host ""
    Write-Host "必需参数:"
    Write-Host "  -QtPaths <路径>         Qt 路径列表，用逗号分隔 (必需)"
    Write-Host ""
    Write-Host "可选参数:"
    Write-Host "  -ProjectName <名称>     项目名称 (默认: TomatoBox_Qt)"
    Write-Host "  -ScriptTitle <标题>     脚本标题 (默认: 番茄盒子 Qt 构建脚本)"
    Write-Host "  -OutputPath <路径>      输出文件路径 (默认: .\build.ps1)"
    Write-Host "  -Help                    显示帮助信息"
    Write-Host ""
    Write-Host "示例:"
    Write-Host "  .\generate-build.ps1 -QtPaths C:\Qt\6.8.0\mingw_64"
    Write-Host "  .\generate-build.ps1 -QtPaths C:\Qt\6.8.0\mingw_64 -ProjectName MyProject"
    Write-Host "  .\generate-build.ps1 -QtPaths C:\Qt\6.8.0\mingw_64,C:\Qt\6.8.0\msvc2019_64"
    exit 0
}

if (-not $QtPaths) {
    Write-Host "错误: 必须提供 -QtPaths 参数" -ForegroundColor Red
    Write-Host ""
    Write-Host "使用 -Help 查看帮助信息"
    Write-Host ""
    Write-Host "示例: .\generate-build.ps1 -QtPaths C:\Qt\6.8.0\mingw_64"
    exit 1
}

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "Qt Build.ps1 生成器" -ForegroundColor Blue
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "配置信息:" -ForegroundColor Yellow
Write-Host "  项目名称: $ProjectName"
Write-Host "  脚本标题: $ScriptTitle"
Write-Host "  Qt 路径: $QtPaths"
Write-Host "  输出路径: $OutputPath"
Write-Host ""

# 检查构建工具
Write-Host "检查构建工具..." -ForegroundColor Cyan
$missingTools = @()

function Test-CommandAvailable {
    param (
        [Parameter(Mandatory = $True, Position = 0)]
        [String] $Command
    )
    return [Boolean](Get-Command $Command -ErrorAction SilentlyContinue)
}

if (-not (Test-CommandAvailable 'gcc')) {
    $missingTools += 'gcc'
}
if (-not (Test-CommandAvailable 'g++')) {
    $missingTools += 'gcc'
}
if (-not (Test-CommandAvailable 'cmake')) {
    $missingTools += 'cmake'
}
if (-not (Test-CommandAvailable 'ninja')) {
    $missingTools += 'ninja'
}

if ($missingTools.Count -gt 0) {
    Write-Warning "缺少以下构建工具: $( $missingTools -join ', ' )"
    Write-Host ""
    Write-Information "是否自动安装这些工具？"
    Write-Host "  [Y] 是  [N] 否  [?] 帮助 (默认为 N)"
    $choice = Read-Host
    
    if ($choice -eq 'Y' -or $choice -eq 'y') {
        Write-Information "正在运行 install.ps1..."
        $installScript = Join-Path $PSScriptRoot "install.ps1"
        
        $scoopAlreadyInstalled = $false
        if (Test-Path $installScript) {
            $installOutput = & $installScript 2>&1 | Out-String
            
            if ($installOutput -like "*Scoop is already installed*") {
                Write-Information "Scoop已经安装，跳过安装步骤"
                $scoopAlreadyInstalled = $true
            } elseif ($LASTEXITCODE -ne 0) {
                Write-Error "安装失败！"
                Read-Host "按 Enter 键退出"
                exit 1
            }
        } else {
            Write-Error "未找到 install.ps1 文件！"
            Write-Host ""
            Write-Information "请手动安装以下工具:"
            foreach ($tool in $missingTools) {
                Write-Information "  - $tool"
            }
            Read-Host "按 Enter 键退出"
            exit 1
        }
        
        Write-Information "正在安装构建工具: $( $missingTools -join ', ' )"
        Write-Host ""
        
        $scoopCmd = "scoop install $($missingTools -join ' ')"
        Write-Host "执行命令: $scoopCmd" -ForegroundColor Gray
        Invoke-Expression $scoopCmd
        
        if ($LASTEXITCODE -ne 0) {
            Write-Error "工具安装失败！"
            Write-Host ""
            Write-Information "请手动运行以下命令安装:"
            Write-Host "  $scoopCmd" -ForegroundColor Yellow
            Read-Host "按 Enter 键退出"
            exit 1
        }
        
        Write-Host ""
        Write-Host "✓ 所有工具安装完成！" -ForegroundColor Green
        Write-Host ""
        if ($installOutput -like "*Scoop is already installed*") {
            Write-Information "Scoop已经安装，跳过清理步骤"
        } else {
            Write-Information "正在清理Scoop安装目录..."
            $scoopPath = Join-Path $env:USERPROFILE "scoop"
            if (Test-Path $scoopPath) {
                Write-Host "删除目录: $scoopPath" -ForegroundColor Gray
                Remove-Item $scoopPath -Recurse -Force
                Write-Host "✓ Scoop目录已删除" -ForegroundColor Green
            } else {
                Write-Warning "未找到Scoop目录: $scoopPath"
            }
        }
        Write-Host ""
        Write-Information "请重新运行此脚本以生成build.ps1"
        Read-Host "按 Enter 键退出"
        exit 0
    } else {
        Write-Error "缺少必要的构建工具，无法继续！"
        Write-Host ""
        Write-Information "请手动安装以下工具:"
        foreach ($tool in $missingTools) {
            Write-Information "  - $tool"
        }
        Read-Host "按 Enter 键退出"
        exit 1
    }
} else {
    Write-Host "✓ 所有构建工具已就绪" -ForegroundColor Green
    Write-Host ""
}

$ps1Content = @"
# $ScriptTitle (PowerShell)
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "$ScriptTitle" -ForegroundColor Blue
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

# 检查参数
`$forceRebuild = `$false
if (`$args -contains "-f" -or `$args -contains "--force") {
    `$forceRebuild = `$true
    Write-Warning "启用强制重新编译模式"
    Write-Host ""
}

# 检查 Qt 安装
`$qtPrefix = `$null
`$cmakeGen = `$null
`$Npath = Get-Location

# 优先使用环境变量 QT_PREFIX
if (`$env:QT_PREFIX) {
    `$qtPrefix = `$env:QT_PREFIX
    Write-Information "使用环境变量 QT_PREFIX: `$qtPrefix"
    if (`$qtPrefix -like "*qt-everywhere*") {
        `$cmakeGen = "Ninja"
    } elseif (`$qtPrefix -like "*mingw*") {
        `$cmakeGen = "MinGW Makefiles"
    } else {
        `$cmakeGen = "Visual Studio 17 2022"
    }
} else {
    Write-Information "未设置环境变量 QT_PREFIX，使用预设路径..."
    `$qtPaths = @(
"@

$paths = $QtPaths.Split(',')
foreach ($path in $paths) {
    $ps1Content += "        `"$($path.Trim())`"," + "`r`n"
}
$ps1Content = $ps1Content.TrimEnd("`r`n,") + "`r`n"
$ps1Content += "    )`r`n`r`n"

$ps1Content += @"
    foreach (`$path in `$qtPaths) {
        if (Test-Path `$path) {
            `$qtPrefix = `$path
            if (`$path -like "*qt-everywhere*") {
                `$cmakeGen = "Ninja"
                Write-Information "找到 Qt 6.10.2 (Ninja)"
            } elseif (`$path -like "*mingw*") {
                `$cmakeGen = "MinGW Makefiles"
                Write-Information "找到 Qt MinGW"
            } else {
                `$cmakeGen = "Visual Studio 17 2022"
                Write-Information "找到 Qt MSVC"
            }
            break
        }
    }
}

if (-not `$qtPrefix) {
    Write-Error "错误：未找到 Qt 安装！"
    Write-Host ""
    Write-Warning "请设置环境变量 QT_PREFIX 或安装 Qt"
    Write-Host ""
    Write-Information "设置环境变量示例:"
    Write-Information "  `$env:QT_PREFIX = 'C:\Qt\6.8.0\mingw_64'"
    Write-Information "  或"
    Write-Information "  [System.Environment]::SetEnvironmentVariable('QT_PREFIX', 'C:\Qt\6.8.0\mingw_64', 'User')"
    Write-Host ""
    Write-Information "Qt 下载：https://www.qt.io/download-qt-installer"
    Read-Host "按 Enter 键退出"
    exit 1
}

Write-Information "Qt 路径：`$qtPrefix"
Write-Information "CMake 生成器：`$cmakeGen"
Write-Host ""

# 创建构建目录
if (-not (Test-Path "build")) {
    New-Item -ItemType Directory -Path "build" | Out-Null
}
Set-Location build

# 强制清理
if (`$forceRebuild) {
    Write-Debug "正在清理构建目录..."
    if (Test-Path "CMakeCache.txt") {
        Remove-Item "CMakeCache.txt" -Force
    }
    if (Test-Path "CMakeFiles") {
        Remove-Item "CMakeFiles" -Recurse -Force
    }
    if (Test-Path "*.ninja") {
        Remove-Item "*.ninja" -Force
    }
    if (Test-Path "$ProjectName.exe") {
        Remove-Item "$ProjectName.exe" -Force
    }
    Write-Debug "清理完成"
    Write-Host ""
}

# 运行 CMake
Write-Debug "正在配置 CMake..."
cmake .. -G "`$cmakeGen" -DCMAKE_PREFIX_PATH=`$qtPrefix
if (`$LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Error "CMake 配置失败！"
    `$retry = Read-Host "按 Enter 键退出，按r重试"
    if (`$retry -ne "r") {
        exit 1
    }
    ./build.ps1
}

Write-Host ""
Write-Debug "正在构建项目..."
cmake --build . --config Release
if (`$LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Error "构建失败！"
    exit 1
}

Write-Host ""
Write-Host ""
Write-Host ""
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "构建成功！" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

`$exePath = ""
if (Test-Path "Release\$ProjectName.exe") {
    `$exePath = "build\Release\$ProjectName.exe"
} elseif (Test-Path "$ProjectName.exe") {
    `$exePath = "build\$ProjectName.exe"
} elseif (Test-Path "Debug\$ProjectName.exe") {
    `$exePath = "build\Debug\$ProjectName.exe"
}

Write-Information "可执行文件位置：`$exePath"
Write-Host ""
Write-Host "按 R 键运行程序" -ForegroundColor Green
`$runProgram = Read-Host
if (`$runProgram -eq "r") {
    if (Test-Path "Release\$ProjectName.exe") {
        Start-Process "Release\$ProjectName.exe"
    } elseif (Test-Path "$ProjectName.exe") {
        Start-Process "$ProjectName.exe"
    } elseif (Test-Path "Debug\$ProjectName.exe") {
        Start-Process "Debug\$ProjectName.exe"
    }
}
Set-Location `$Npath
# 运行程序
"@

try {
    $ps1Content | Out-File -FilePath $OutputPath -Encoding UTF8
    Write-Host "✓ build.ps1 文件已成功生成！" -ForegroundColor Green
    Write-Host "  位置: $OutputPath" -ForegroundColor Gray
    Write-Host ""
    Write-Host "使用方法:" -ForegroundColor Yellow
    Write-Host "  .\build.ps1          # 正常构建"
    Write-Host "  .\build.ps1 -f        # 强制重新构建"
} catch {
    Write-Host "✗ 生成失败: $_" -ForegroundColor Red
    exit 1
}