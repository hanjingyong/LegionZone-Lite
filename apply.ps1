# ============================================================
# Legion Zone 精简版 —— 一键精简脚本
# 适用：Legion Zone 3.0.1.12093（Y9000P IAX10H 实测通过）
# 用法：重装 Legion Zone 后，双击同目录的“一键精简.bat”
#       （或右键本文件 -> 以管理员身份运行）
# 说明：可反复运行，已精简过的项自动跳过；被移走的文件在 backup 目录。
# ============================================================
$ErrorActionPreference = 'Continue'

# ---------- 0. 自动提权 ----------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
    exit
}

$stage = Split-Path -Parent $PSCommandPath
if (-not $stage) { Write-Host '无法确定脚本所在目录，请直接双击 一键精简.bat 运行'; return }
$root  = 'C:\Program Files (x86)\Lenovo\LegionZone'
if (-not (Test-Path -LiteralPath $root)) {
    foreach ($c in @((Join-Path ${env:ProgramFiles(x86)} 'Lenovo\LegionZone'), (Join-Path $env:ProgramFiles 'Lenovo\LegionZone'))) {
        if ($c -and (Test-Path -LiteralPath $c)) { $root = $c; break }
    }
}
$bak   = Join-Path $stage 'backup'
$logPath = Join-Path $stage 'apply-log.txt'
New-Item -ItemType Directory -Force -Path $bak | Out-Null

Add-Content -LiteralPath $logPath -Value ("`r`n===== Legion Zone 一键精简 {0} =====" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) -Encoding UTF8
function Log($m) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m
    Add-Content -LiteralPath $logPath -Value $line -Encoding UTF8
    Write-Host $line
}

if (-not (Test-Path -LiteralPath $root)) { Log "找不到 $root，请先安装 Legion Zone"; return }
$verDir = Get-ChildItem -LiteralPath $root -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'localhtml\index.html') } | Sort-Object Name -Descending | Select-Object -First 1
if (-not $verDir) { Log '没找到含 localhtml 的版本目录'; return }
$ver = $verDir.FullName
$verName = $verDir.Name
Log "安装版本：$verName"
if ($verName -ne '3.0.1.12093') { Log "提示：本脚本在 3.0.1.12093 上验证过，当前是 $verName，补丁可能需微调" }

# ---------- 1. 停止相关进程 ----------
Log '--- 1. 停止相关进程 ---'
$procs = @('LegionZone','LZTray','LZMain','LZAgent','lz_mcp_server','cardCounter','GAController','GAHighlight','GAWorker','GAService','DoudouAI','LenovoUtil','LZUpdate','LZDeltaInstaller','env_detect','AndrowsInstaller','cleanfixhost','knupdate','ksearchservice','ksyshelper','ksyshelper64','ksdkhelper','kdumpfix','kdumprep','kdumprepn','legion_leigodSdk','nnwebview_pro')
foreach ($p in $procs) {
    Get-Process -Name $p -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 2

# ---------- 2. 删除游戏 AI 服务 GAService ----------
Log '--- 2. 删除 GAService ---'
$ga = (& sc.exe query GAService 2>&1 | Out-String)
if ($ga -match 'SERVICE_NAME') {
    & sc.exe stop GAService 2>&1 | Out-Null
    Start-Sleep -Seconds 1
    & sc.exe delete GAService 2>&1 | Out-Null
    Log 'GAService 已停止并删除'
} else {
    Log 'GAService 不存在，跳过'
}

# ---------- 3. 移走无用模块/文件（进 backup，可还原） ----------
Log '--- 3. 移走无用模块 ---'
function MoveToBackup($rel) {
    $src = Join-Path $ver $rel
    if (-not (Test-Path -LiteralPath $src)) { return }
    $dst = Join-Path $bak (Join-Path $verName $rel)
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    Move-Item -LiteralPath $src -Destination $dst -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $dst) { Log "已移走: $rel" } else { Log "移走失败: $rel" }
}
$relDirs = @(
    # 注意：SEGamingAI 不能整个移走！主程序依赖 SEGamingAI\libs，移走会导致我的设备丢失灯效入口、灯效无法控制。
    # 这里只移走 AI 功能本体 features/services，保留 libs（约74MB）和根目录运行文件。
    'SEGamingAI\features',
    'SEGamingAI\services',
    'LeiGod',
    'leishenSdk',
    'XunYouSdk',
    'DouDou',
    'EasyControl',
    'LeStore',
    'widget',
    'thirdparty\runtime',
    'thirdparty\models',
    'thirdparty\install',
    'plugin\PCCleanFixMaster',
    'plugin\Legion_Device'
)
$relFiles = @(
    'plugin\PCCleanFixMasterPlugin.dll',
    'plugin\DoudouPlugin.dll',
    'LAC_Setup.exe',
    'LZUpdate.exe',
    'LZDeltaInstaller.exe',
    'AndrowsInstaller.exe',
    'env_detect.exe',
    'cardCounter.exe',
    'LenovoUtil.exe',
    'lz_mcp_server.exe',
    'LZAgent.exe',
    'EMDriverAssist.exe',
    'LegionZoneExtInstaller.exe',
    'LegionZoneExtPkg64.msix'
)
foreach ($rel in $relDirs)  { MoveToBackup $rel }
foreach ($rel in $relFiles) { MoveToBackup $rel }
# 保留退出联动依赖：LeiGod 整体移走后，退出 Legion Zone 会调用 GameTools\lenovo_tool_100.exe（脚步声增强），
# 找不到会弹“Windows 找不到文件”。所以移走后把这个 exe 单独还原回去（同 SEGamingAI\libs 一个道理）。
$exitDep = 'LeiGod\GameTools\lenovo_tool_100.exe'
$exitDepSrc = Join-Path $bak (Join-Path $verName $exitDep)
$exitDepDst = Join-Path $ver $exitDep
if ((Test-Path -LiteralPath $exitDepSrc) -and -not (Test-Path -LiteralPath $exitDepDst)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $exitDepDst) | Out-Null
    Copy-Item -LiteralPath $exitDepSrc -Destination $exitDepDst -Force
    if (Test-Path -LiteralPath $exitDepDst) { Log "已保留退出依赖: $exitDep" } else { Log "保留退出依赖失败: $exitDep" }
}
# 安装根目录下的同款升级/安装器
foreach ($rel in @('lz_mcp_server.exe', 'LZUpdate.exe', 'LZDeltaInstaller.exe')) {
    $src = Join-Path $root $rel
    if (Test-Path -LiteralPath $src) {
        $dst = Join-Path $bak $rel
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue }
        Move-Item -LiteralPath $src -Destination $dst -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $dst) { Log "已移走: $rel (根目录)" }
    }
}

# ---------- 4. 注册表：关自动更新 / 右键菜单 / 各类提醒 ----------
Log '--- 4. 修改注册表 ---'
$cfg = 'HKLM:\SOFTWARE\WOW6432Node\Lenovo\LegionZone\config'
$vals = @{
    AutoUpdate               = 0
    AutoDownload             = 0
    RightKeyMenuEnable       = 0
    ActivityOnlineNotify     = 0
    MessageNotifyRemind      = 0
    GamePartnerRemind        = 0
    ReservationGameRemind    = 0
    AttentionRemind          = 0
    ShowLZInfoRemind         = 0
    GameReviewRemind         = 0
    ScanGameOptimizations    = 0
    GameConfigMode           = 0
    GameAssistSwitch         = 0
    ShowMonitorDataAfterGame = 0
    ShowLauncherPop          = 0
    AutoAimSwitchByUser      = 0
    JPQSwitchByUser          = 0
}
if (Test-Path $cfg) {
    foreach ($k in $vals.Keys) {
        try {
            New-ItemProperty -Path $cfg -Name $k -Value $vals[$k] -PropertyType DWord -Force -ErrorAction Stop | Out-Null
        } catch { Log "注册表失败 $k : $($_.Exception.Message)" }
    }
    Log '注册表配置已写入'
} else { Log "未找到配置键 $cfg" }

# 删除右键菜单 shell 注册
$shellRoots = @(
    'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell',
    'Registry::HKEY_CLASSES_ROOT\Directory\shell',
    'Registry::HKEY_CLASSES_ROOT\DesktopBackground\shell',
    'Registry::HKEY_CLASSES_ROOT\*\shell'
)
foreach ($r in $shellRoots) {
    Get-ChildItem $r -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match 'legion' } | ForEach-Object {
        Remove-Item $_.PSPath -Recurse -Force -ErrorAction SilentlyContinue
        Log "删除右键菜单: $($_.PSChildName)"
    }
}
Remove-Item 'Registry::HKEY_CLASSES_ROOT\lenovo-legionzone' -Recurse -Force -ErrorAction SilentlyContinue

# ---------- 5. 写入界面补丁文件 ----------
Log '--- 5. 写入界面补丁 ---'
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$hookJs = @'
/* 前置钩子占位：诊断期结束后已停用 nativeCall 包装与 devtools 钩子，
   避免任何对原生桥接的干预。index.html 中的引用保留但本文件不做任何事。 */
'@

$liteCss = @'
/* ============================================================
   Legion Zone 精简版界面补丁（外挂式，仅影响样式与隐藏，不改原生逻辑）
   ============================================================ */

/* ---------- 首页：仪表盘放大居中 ----------
   缩放倍率由 lz-lite.js 按窗口可用宽高动态计算（上限1.5），
   以行内 !important 写入 --dash-scale，保证画布完整可见、
   底部 安静/均衡/野兽/超能 模式行不被裁切 */
.home-monitor-section {
  justify-content: center !important;
  width: 100% !important;
  flex: 0 0 auto !important;
}
.home-scroll {
  display: flex !important;
  flex-direction: column !important;
}
.home-scroll > main {
  flex: 1 1 auto !important;
  display: flex !important;
  flex-direction: column !important;
  justify-content: center !important;
}

/* ---------- 首页：删除右侧存储卡 + 工具卡 ---------- */
.monitor-side { display: none !important; }

/* ---------- 首页：删除游戏数据 + AI工具箱 ---------- */
section.home-game-section { display: none !important; }

/* ---------- 首页：删除排行榜（为你Pick好游/拯救者都在玩/游戏推荐） ---------- */
section.home-ranking-section { display: none !important; }

/* ---------- 首页：删除游戏日历 ---------- */
.game-calendar { display: none !important; }

/* ---------- 侧边栏：删除 游戏中心 / 我的游戏 / 运营位 ---------- */
.lz-nav-item.brand,
.lz-nav-item.gamecenter,
.lz-nav-item.mygame,
.lz-nav-divider { display: none !important; }

/* 轻量版侧栏兜底 */
.lite-nav-item--game-center,
.lite-nav-item--mini-game,
.lite-nav-item--my-game,
.lite-recent-title,
.lite-recent-list { display: none !important; }

/* ---------- 顶栏：删除账号登录 / 用户区 ---------- */
.login, .user { display: none !important; }

/* ---------- 我的设备：隐藏 外设/更多 ---------- */
.MyDevice header li:has(> a.Peripheral),
.MyDevice header li:has(> a.more) { display: none !important; }

/* ---------- 显示页：删除 显示模式外的其它显示增强 ---------- */
.MyDevice .BeyondVision,
.MyDevice .ShadowBoost,
.MyDevice .OverDriveX100 { display: none !important; }
'@

$liteJs = @'
/* Legion Zone 精简版界面补丁 */
(function () {
  'use strict';

  // 显示页要隐藏的条目（保留：显卡模式 / 自动切换刷新率 / 一键防烧屏）
  var HIDE_DISPLAY_TITLES = ['显示模式', 'OverDrive', '色域转换'];

  // 仪表盘自适应放大：不超过 1.5 倍，且完整放进首页可视区域
  // （画布 810x448，底部 安静/均衡/野兽/超能 模式行在画布内，必须保证不被裁切）
  function fitDash() {
    var sec = document.querySelector('.home-monitor-section');
    var scroll = document.querySelector('.home-scroll');
    if (!sec || !scroll) return;
    var main = scroll.querySelector('main') || scroll;
    var cs = getComputedStyle(main);
    var w = main.clientWidth - parseFloat(cs.paddingLeft || 0) - parseFloat(cs.paddingRight || 0);
    var h = main.clientHeight - parseFloat(cs.paddingTop || 0) - parseFloat(cs.paddingBottom || 0);
    if (w < 200 || h < 200) return;
    var s = Math.min(1.5, (w - 4) / 810, (h - 4) / 448);
    if (s < 0.4) s = 0.4;
    var v = s.toFixed(4);
    if (sec.style.getPropertyValue('--dash-scale') !== v ||
        sec.style.getPropertyPriority('--dash-scale') !== 'important') {
      sec.style.setProperty('--dash-scale', v, 'important');
    }
  }

  function hide(el) {
    if (el && el.style) el.style.display = 'none';
  }

  // 按可见文本隐藏顶栏入口（AI游戏伙伴 / 对话）
  function hideByText(texts) {
    document.querySelectorAll('button, [role="button"], a, span, div, p').forEach(function (el) {
      if (el.childElementCount !== 0) return;
      var t = (el.textContent || '').trim();
      if (texts.indexOf(t) < 0) return;
      hide(el.closest('button') || el.closest('[role="button"]') || el.parentElement || el);
    });
    texts.forEach(function (t) {
      document.querySelectorAll('[aria-label="' + t + '"]').forEach(hide);
    });
  }

  function apply() {
    // 顶栏游戏搜索框（游戏中心残留，文本精确匹配整盒隐藏）
    document.querySelectorAll('div, span, a, button, p').forEach(function (el) {
      if ((el.textContent || '').trim() === '最近新上线的游戏') {
        var r = el.getBoundingClientRect();
        if (r.height > 0 && r.height < 90) hide(el);
      }
    });
    // 顶栏登录 / 账号
    document.querySelectorAll('[aria-label="登录"], .login, .user').forEach(hide);
    // 顶栏任务管理 / 实用工具（用户确认没用，删除）
    document.querySelectorAll('[aria-label^="任务管理"], [aria-label="实用工具"], .DownloadMenu, .utilities').forEach(hide);
    // 顶栏 AI 入口
    hideByText(['AI游戏伙伴', '对话', '最近新上线的游戏']);

    // 侧边栏：游戏中心 / 我的游戏 / 运营位（按 aria 兜底）
    ['游戏中心', '我的游戏', 'PC玩手游'].forEach(function (label) {
      document.querySelectorAll('[aria-label="' + label + '"]').forEach(function (e) {
        hide(e.closest('.lz-nav-item') || e.closest('.lite-nav-item') || e);
      });
    });

    // 我的设备：隐藏 外设 / 更多 标签
    document.querySelectorAll('.MyDevice header ul li > a').forEach(function (a) {
      if (a.classList.contains('Peripheral') || a.classList.contains('more')) {
        hide(a.closest('li') || a);
      }
    });

    // 显示页：按标题隐藏 li
    document.querySelectorAll('.Display main ul > li, .MyDevice .Display li').forEach(function (li) {
      var h = li.querySelector('h1');
      if (h && HIDE_DISPLAY_TITLES.indexOf(h.textContent.trim()) > -1) hide(li);
    });

    // 更多页：全部隐藏
    document.querySelectorAll('.More main ul > li, .MyDevice .More li').forEach(hide);

    // 自定义模式页：删除“热门自定义模式”“我的分享”两个标签（保留我的自定义模式），
    // 以及点进热门标签触发的引导气泡
    document.querySelectorAll('.Customsettings nav[role="tablist"] a, .Customsettings nav[role="tablist"] [role="tab"]').forEach(function (el) {
      var t = (el.textContent || '').trim();
      if (t === '热门自定义模式' || t === '我的分享') hide(el);
    });
    document.querySelectorAll('.HotCustomModeGuide').forEach(hide);

    fitDash();
  }

  // 生产包不暴露 __vue__：用 webpack jsonp 入口提取 require，再拿 module 3 的 store
  function grabStore() {
    if (window.__lzStore) return window.__lzStore;
    var jp = window.webpackJsonp;
    if (!jp) { for (var k in window) { if (/^webpackChunk/i.test(k)) { jp = window[k]; break; } } }
    if (jp && jp.push && !window.__lzReq) {
      try { jp.push([[9e9], { lzgrab: function (m, e, i) { window.__lzReq = i; } }, [['lzgrab']]]); } catch (e) {}
    }
    if (window.__lzReq) {
      try {
        var mod = window.__lzReq(3);
        if (mod && mod.a && mod.a.commit && mod.a.dispatch) window.__lzStore = mod.a;
      } catch (e) {}
    }
    return window.__lzStore;
  }

  // 能力标志修复：本机硬件真实支持（四性能模式 / OLED 防烧屏），
  // 但部分能力查询链路不回值导致入口不渲染。先走原生 dispatch，
  // 仍无值则按真实硬件在 store 层恢复标志。
  var triedThermal = false;
  var triedFeatures = false;
  function ensureFeatures() {
    var st = grabStore();
    if (!st || !st.state.nbPwmiCommon || !st.state.myDevice) return;
    var md = st.state.myDevice;

    var stm = st.state.nbPwmiCommon.supportThermalMode;
    if (stm && !stm.quiet && !triedThermal) {
      triedThermal = true;
      try { st.dispatch('nbPwmiCommon/setSupportThermalMode', (window.LZ_STATIC_DEV_INFO || {}).LZVersion); } catch (e) {}
      setTimeout(function () {
        var s2 = window.__lzStore && window.__lzStore.state.nbPwmiCommon.supportThermalMode;
        if (s2 && !s2.quiet) {
          window.__lzStore.commit('nbPwmiCommon/setSupportThermalMode', { quiet: true, balance: true, performance: true, extreme: true, custom: true });
        }
      }, 2500);
    }

    if (!triedFeatures) {
      triedFeatures = true;
      ['myDevice/setX100SupportSESDK', 'myDevice/setSupportOLED', 'myDevice/setZone4Support'].forEach(function (act) {
        try { st.dispatch(act); } catch (e) {}
      });
    }
    // 看门狗：页面重查会把标志写回 false，按真实硬件持续锁回
    if (!md.X100SupportSESDK) st.commit('myDevice/setX100SupportSESDK', true);
    if (!md.supportOLED) st.commit('myDevice/setSupportOLED', true);
  }
  var scheduled = false;
  function schedule() {
    if (scheduled) return;
    scheduled = true;
    requestAnimationFrame(function () {
      scheduled = false;
      apply();
    });
  }

  if (document.body) { apply(); } else { document.addEventListener('DOMContentLoaded', apply); }

  var mo = new MutationObserver(schedule);
  function start() {
    if (!document.body) { setTimeout(start, 200); return; }
    mo.observe(document.body, { childList: true, subtree: true });
  }
  start();

  window.addEventListener('hashchange', function () { setTimeout(apply, 120); });
  window.addEventListener('resize', function () { fitDash(); });
  // 软件自身会在 resize/切页时重写 --dash-scale，定时校回
  setInterval(fitDash, 600);
  setInterval(ensureFeatures, 1000);
})();
'@

[System.IO.File]::WriteAllText((Join-Path $stage 'lz-hook.js'), $hookJs, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $stage 'lz-lite.css'), $liteCss, $utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path $stage 'lz-lite.js'), $liteJs, $utf8NoBom)
Log '补丁文件 lz-hook.js / lz-lite.css / lz-lite.js 已写入'

# ---------- 6. 注入 index.html ----------
Log '--- 6. 注入 index.html ---'
$idx = Join-Path $ver 'localhtml\index.html'
# 补丁引用写成“当前脚本所在目录”的 file:// 绝对地址（自动做 URL 编码，中文/空格路径都安全），
# 每次运行都会把旧地址刷新成当前地址 —— 所以整个文件夹可以随意移动、拷贝到别的电脑。
$stageUri = ([System.Uri]::new($stage.TrimEnd('\'))).AbsoluteUri.TrimEnd('/')
$hookTag = '<script src="' + $stageUri + '/lz-hook.js"></script>'
$cssTag  = '<link rel="stylesheet" href="' + $stageUri + '/lz-lite.css">'
$jsTag   = '<script src="' + $stageUri + '/lz-lite.js"></script>'
if (Test-Path -LiteralPath $idx) {
    $html = [System.IO.File]::ReadAllText($idx)
    $rxHook = [regex]'<script[^>]*src="[^"]*lz-hook\.js"[^>]*></script>'
    $rxCss  = [regex]'<link[^>]*href="[^"]*lz-lite\.css"[^>]*>'
    $rxJs   = [regex]'<script[^>]*src="[^"]*lz-lite\.js"[^>]*></script>'
    if ($rxHook.IsMatch($html)) {
        $html = $rxHook.Replace($html, { param($m) $hookTag })
    } else {
        Copy-Item -LiteralPath $idx -Destination (Join-Path $bak 'index.html.lz-orig') -Force -ErrorAction SilentlyContinue
        Log '已备份原版 index.html -> backup\index.html.lz-orig'
        $i = $html.IndexOf('<head>')
        if ($i -ge 0) { $html = $html.Substring(0, $i + 6) + $hookTag + $html.Substring($i + 6) } else { $html = $hookTag + $html }
    }
    if ($rxCss.IsMatch($html)) {
        $html = $rxCss.Replace($html, { param($m) $cssTag })
    } else {
        $j = $html.IndexOf('</head>')
        if ($j -ge 0) { $html = $html.Substring(0, $j) + $cssTag + $html.Substring($j) }
    }
    if ($rxJs.IsMatch($html)) {
        $html = $rxJs.Replace($html, { param($m) $jsTag })
    } else {
        $k = $html.IndexOf('</body>')
        if ($k -ge 0) { $html = $html.Substring(0, $k) + $jsTag + $html.Substring($k) } else { $html = $html + $jsTag }
    }
    [System.IO.File]::WriteAllText($idx, $html, $utf8NoBom)
    Log ('index.html 补丁引用已就位 -> ' + $stageUri)
} else {
    Log "找不到 $idx"
}

# ---------- 7. 桌面快捷方式（管理员身份启动） ----------
Log '--- 7. 桌面快捷方式 ---'
try {
    $desk = [Environment]::GetFolderPath('Desktop')
    $lnkPath = Join-Path $desk 'Legion Zone 精简版.lnk'
    $exe = Join-Path $ver 'LegionZone.exe'
    $shell = New-Object -ComObject WScript.Shell
    $sc = $shell.CreateShortcut($lnkPath)
    $sc.TargetPath = $exe
    $sc.WorkingDirectory = $ver
    $sc.IconLocation = $exe + ',0'
    $sc.Save()
    $lb = [System.IO.File]::ReadAllBytes($lnkPath)
    if ($lb.Length -gt 0x16) { $lb[0x16] = $lb[0x16] -bor 0x20 }
    [System.IO.File]::WriteAllBytes($lnkPath, $lb)
    Log "快捷方式就绪: $lnkPath"
} catch { Log "快捷方式创建失败: $($_.Exception.Message)" }

# ---------- 8. 启动软件 ----------
Log '--- 8. 启动 Legion Zone ---'
$exe = Join-Path $ver 'LegionZone.exe'
if (Test-Path -LiteralPath $exe) {
    Start-Process -FilePath $exe
    Log '已启动'
} else { Log "未找到 $exe" }
Log '===== 完成 ====='
