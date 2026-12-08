<#
.SYNOPSIS
    WinCache-Lens — визуальный анализатор тяжелых файлов и скрытого кэша Windows (RU/EN).
.DESCRIPTION
    Я создал этот инструмент, чтобы вы могли без установки тяжелых программ найти,
    куда пропало место на диске. Скрипт автоматически определяет ваш профиль пользователя,
    классифицирует находки по безопасности удаления и собирает интерактивный отчет в браузере.
#>

param (
    # Я использую переменную $env:USERPROFILE, чтобы автоматически определить вашу папку пользователя и просканировать именно её
    [string]$ScanPath = $env:USERPROFILE,

    # Порог размера (в МБ) — я отсеиваю мелкие файлы, чтобы не перегружать ваш отчет
    [int]$MinSizeMB = 300,

    # Глубина поиска папок — оптимальный баланс между скоростью и детализацией для вашего ПК
    [int]$MaxDepth = 4
)

Write-Host "===================================================" -ForegroundColor DarkCyan
Write-Host "  WinCache-Lens | Smart Profile Disk Analyzer      " -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor DarkCyan
Write-Host "Scanning your profile: $ScanPath (items >= $MinSizeMB MB)..." -ForegroundColor Gray

$MinBytes = $MinSizeMB * 1MB
$Results = [System.Collections.Generic.List[PSObject]]::new()
$Now = Get-Date

# Я настроил 3 уровня безопасности, чтобы вы случайно не удалили важные системные файлы или программы
$SafeRegex   = '(?i)\\(temp|tmp|cache|caches|logs|crashdumps|media cache|cacheclip|code cache|gpucache|shadercache|optguideondevicemodel|pip)(\\|$)'
$ReviewRegex = '(?i)\\(downloads|huggingface|torch|ollama|models)(\\|$)'
$DangerRegex = '(?i)\\(microsoft|windows|packages|programs|program files|steam|epic games|appdata\\roaming\\microsoft)(\\|$)'

function Get-SafetyStatus($fullPath, $ext, $isDir) {
    if ($fullPath -match $SafeRegex -or (-not $isDir -and $ext -match '(?i)\.(tmp|log|dmp|bak|old)$')) { return "safe" }
    if ($fullPath -match $ReviewRegex -or (-not $isDir -and $ext -match '(?i)\.(zip|7z|rar|iso|mp4|mkv|mov|exe|msi)$')) { return "review" }
    if ($fullPath -match $DangerRegex) { return "danger" }
    return "review"
}

Get-ChildItem -Path $ScanPath -Directory -Recurse -Depth $MaxDepth -Force -ErrorAction SilentlyContinue | ForEach-Object {
    $size = (Get-ChildItem $_.FullName -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    if ($size -ge $MinBytes) {
        $Results.Add([PSCustomObject]@{
            Type = "dir"; SizeGB = [math]::Round($size / 1GB, 2); Bytes = $size; Path = $_.FullName;
            OpenPath = $_.FullName; AgeDays = [math]::Max(0, ($Now - $_.LastWriteTime).Days);
            LastMod = $_.LastWriteTime.ToString("yyyy-MM-dd"); Status = (Get-SafetyStatus $_.FullName "" $true)
        })
    }
}

Get-ChildItem -Path $ScanPath -File -Recurse -Force -ErrorAction SilentlyContinue | Where-Object { $_.Length -ge $MinBytes } | ForEach-Object {
    $Results.Add([PSCustomObject]@{
        Type = "file"; SizeGB = [math]::Round($_.Length / 1GB, 2); Bytes = $_.Length; Path = $_.FullName;
        OpenPath = $_.DirectoryName; AgeDays = [math]::Max(0, ($Now - $_.LastWriteTime).Days);
        LastMod = $_.LastWriteTime.ToString("yyyy-MM-dd"); Status = (Get-SafetyStatus $_.FullName $_.Extension $false)
    })
}

$Sorted = $Results | Sort-Object Bytes -Descending
$MaxBytes = if ($Sorted.Count -gt 0) { $Sorted[0].Bytes } else { 1 }
$JsonRaw = if ($Sorted.Count -eq 0) { "[]" } elseif ($Sorted.Count -eq 1) { "[" + ($Sorted | ConvertTo-Json -Compress) + "]" } else { $Sorted | ConvertTo-Json -Compress }
$Base64Data = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($JsonRaw))
$Html = @"
<!DOCTYPE html><html lang="ru"><head><meta charset="UTF-8"><title>WinCache-Lens: $ScanPath</title>
<style>
  body { font-family: 'Segoe UI', system-ui, sans-serif; background: #121212; color: #e0e0e0; margin: 0; padding: 24px; }
  .container { max-width: 1300px; margin: 0 auto; }
  .header { display: flex; justify-content: space-between; align-items: flex-end; margin-bottom: 20px; flex-wrap: wrap; gap: 15px; }
  h1 { font-size: 22px; color: #fff; margin: 0 0 5px 0; display: flex; align-items: center; gap: 12px; }
  .sub { color: #888; font-size: 14px; }
  .lang-btn { background: #2a2a2a; border: 1px solid #444; color: #fff; padding: 4px 10px; border-radius: 6px; cursor: pointer; font-size: 12px; font-weight: bold; }
  .stats { display: flex; gap: 15px; }
  .stat-box { background: #1a1a1a; border: 1px solid #2c2c2c; padding: 10px 16px; border-radius: 8px; }
  .stat-val { font-size: 18px; font-weight: bold; color: #fff; } .stat-lbl { font-size: 12px; color: #888; }
  .chart-box { background: #1a1a1a; border: 1px solid #2c2c2c; border-radius: 8px; padding: 16px; margin-bottom: 20px; }
  .chart-row { display: flex; align-items: center; margin-bottom: 8px; font-size: 13px; }
  .chart-label { width: 260px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; padding-right: 10px; font-family: Consolas, monospace; }
  .chart-bar-wrap { flex: 1; background: #252525; height: 16px; border-radius: 4px; overflow: hidden; }
  .chart-bar { height: 100%; background: #2196f3; }
  .chart-bar.safe { background: #4caf50; } .chart-bar.review { background: #ff9800; } .chart-bar.danger { background: #e53935; }
  .chart-val { width: 70px; text-align: right; font-weight: bold; padding-left: 10px; }
  .controls { display: flex; gap: 10px; margin-bottom: 16px; flex-wrap: wrap; background: #1a1a1a; padding: 12px; border-radius: 8px; }
  input, select { background: #242424; border: 1px solid #383838; color: #fff; padding: 8px 12px; border-radius: 6px; font-size: 14px; }
  input { flex: 1; min-width: 220px; }
  table { width: 100%; border-collapse: collapse; background: #1a1a1a; border-radius: 8px; overflow: hidden; }
  th { background: #222; text-align: left; padding: 12px; font-size: 12px; color: #aaa; }
  td { padding: 10px 12px; border-bottom: 1px solid #252525; font-size: 13px; }
  .badge { padding: 3px 7px; border-radius: 4px; font-size: 11px; font-weight: 600; margin-right: 4px; display: inline-block; }
  .badge-dir { background: #1e3a5f; color: #64b5f6; } .badge-file { background: #37474f; color: #cfd8dc; }
  .badge-safe { background: #1b5e20; color: #a5d6a7; }
  .badge-review { background: #e65100; color: #ffcc80; }
  .badge-danger { background: #b71c1c; color: #ffcdd2; }
  .path-cell { word-break: break-all; font-family: Consolas, monospace; color: #ccc; }
  .actions { display: flex; gap: 6px; }
  .btn { background: #2c2c2c; border: 1px solid #444; color: #fff; padding: 5px 10px; border-radius: 4px; cursor: pointer; text-decoration: none; font-size: 12px; white-space: nowrap; }
  .btn:hover { background: #3c3c3c; }
</style></head><body>
<div class="container">
  <div class="header">
    <div>
      <h1>WinCache-Lens: $ScanPath <button class="lang-btn" onclick="toggleLang()">EN / RU</button></h1>
      <div class="sub" id="subTitle">Ваши объекты от $MinSizeMB МБ • Глубина поиска: $MaxDepth</div>
    </div>
    <div class="stats">
      <div class="stat-box"><div class="stat-val" id="statCount">0</div><div class="stat-lbl" id="lblCount">Найдено объектов</div></div>
      <div class="stat-box"><div class="stat-val" id="statSafe" style="color:#66bb6a;">0 ГБ</div><div class="stat-lbl" id="lblSafe">Безопасно очистить</div></div>
    </div>
  </div>
  <div class="chart-box"><div style="font-size:12px;color:#aaa;margin-bottom:10px;" id="chartTitle">ТОП-10 ОБЪЕКТОВ (ЗЕЛЕНЫЙ = МОЖНО УДАЛЯТЬ, ЖЕЛТЫЙ = ПРОВЕРИТЬ, КРАСНЫЙ = НЕ ТРОГАТЬ)</div><div id="chart"></div></div>
  <div class="controls">
    <input type="text" id="search" placeholder="Поиск по вашим папкам (Adobe, Cache, Downloads, .zip)..." oninput="render()">
    <select id="typeFilter" onchange="render()">
      <option value="all" id="optAllTypes">Все типы</option>
      <option value="dir" id="optDirs">Только папки</option>
      <option value="file" id="optFiles">Только файлы</option>
    </select>
    <select id="safeFilter" onchange="render()">
      <option value="all" id="optAllStatus">Все статусы</option>
      <option value="safe" id="optSafe">🟢 Можно безопасно удалить</option>
      <option value="review" id="optReview">🟡 Проверить вручную</option>
      <option value="danger" id="optDanger">🔴 Не трогать (Система/Софт)</option>
    </select>
    <select id="ageFilter" onchange="render()">
      <option value="0" id="optAge0">Любой возраст</option>
      <option value="30" id="optAge30">Старше 30 дн.</option>
      <option value="180" id="optAge180">Старше 6 мес.</option>
      <option value="365" id="optAge365">Старше 1 года</option>
    </select>
  </div>
  <table><thead><tr><th id="thType">Статус</th><th id="thSize">Размер</th><th id="thDate">Дата</th><th id="thPath">Путь</th><th id="thAct">Действие</th></tr></thead><tbody id="tbody"></tbody></table>
</div>
<script>
  const b64 = "$Base64Data";
  const binStr = atob(b64);
  const bytes = new Uint8Array(binStr.length);
  for (let i = 0; i < binStr.length; i++) bytes[i] = binStr.charCodeAt(i);
  const data = JSON.parse(new TextDecoder('utf-8').decode(bytes));
  const maxBytes = $MaxBytes;
  let lang = 'ru';

  const i18n = {
    ru: {
      sub: 'Ваши объекты от $MinSizeMB МБ • Глубина поиска: $MaxDepth', lblCount: 'Найдено объектов', lblSafe: 'Безопасно очистить',
      chartTitle: 'ТОП-10 ОБЪЕКТОВ (ЗЕЛЕНЫЙ = МОЖНО УДАЛЯТЬ, ЖЕЛТЫЙ = ПРОВЕРИТЬ, КРАСНЫЙ = НЕ ТРОГАТЬ)',
      search: 'Поиск по вашим папкам (Adobe, Cache, Downloads, .zip)...',
      allTypes: 'Все типы', dirs: 'Только папки', files: 'Только файлы',
      allStatus: 'Все статусы', safe: '🟢 Можно безопасно удалить', review: '🟡 Проверить вручную', danger: '🔴 Не трогать (Система/Софт)',
      age0: 'Любой возраст', age30: 'Старше 30 дн.', age180: 'Старше 6 мес.', age365: 'Старше 1 года',
      thType: 'Статус', thSize: 'Размер', thDate: 'Дата', thPath: 'Путь', thAct: 'Действие',
      dir: 'Папка', file: 'Файл', bSafe: '🟢 Можно удалить', bReview: '🟡 Проверить', bDanger: '🔴 Не трогать',
      open: '📂 Открыть папку', gb: 'ГБ'
    },
    en: {
      sub: 'Your items >= $MinSizeMB MB • Search depth: $MaxDepth', lblCount: 'Items found', lblSafe: 'Safe to clean',
      chartTitle: 'TOP-10 ITEMS (GREEN = SAFE TO DELETE, YELLOW = REVIEW, RED = DO NOT TOUCH)',
      search: 'Search your folders (Adobe, Cache, Downloads, .zip)...',
      allTypes: 'All types', dirs: 'Folders only', files: 'Files only',
      allStatus: 'All statuses', safe: '🟢 Safe to delete', review: '🟡 Review manually', danger: '🔴 Do not touch (System/Apps)',
      age0: 'Any age', age30: 'Older than 30d', age180: 'Older than 6m', age365: 'Older than 1y',
      thType: 'Status', thSize: 'Size', thDate: 'Date', thPath: 'Path', thAct: 'Action',
      dir: 'Folder', file: 'File', bSafe: '🟢 Safe to delete', bReview: '🟡 Review', bDanger: '🔴 Do not touch',
      open: '📂 Open folder', gb: 'GB'
    }
  };

  function toggleLang() {
    lang = lang === 'ru' ? 'en' : 'ru';
    const t = i18n[lang];
    document.getElementById('subTitle').innerText = t.sub;
    document.getElementById('lblCount').innerText = t.lblCount;
    document.getElementById('lblSafe').innerText = t.lblSafe;
    document.getElementById('chartTitle').innerText = t.chartTitle;
    document.getElementById('search').placeholder = t.search;
    document.getElementById('optAllTypes').innerText = t.allTypes;
    document.getElementById('optDirs').innerText = t.dirs;
    document.getElementById('optFiles').innerText = t.files;
    document.getElementById('optAllStatus').innerText = t.allStatus;
    document.getElementById('optSafe').innerText = t.safe;
    document.getElementById('optReview').innerText = t.review;
    document.getElementById('optDanger').innerText = t.danger;
    document.getElementById('optAge0').innerText = t.age0;
    document.getElementById('optAge30').innerText = t.age30;
    document.getElementById('optAge180').innerText = t.age180;
    document.getElementById('optAge365').innerText = t.age365;
    document.getElementById('thType').innerText = t.thType;
    document.getElementById('thSize').innerText = t.thSize;
    document.getElementById('thDate').innerText = t.thDate;
    document.getElementById('thPath').innerText = t.thPath;
    document.getElementById('thAct').innerText = t.thAct;
    renderChart();
    render();
  }

  function renderChart() {
    const t = i18n[lang];
    document.getElementById('chart').innerHTML = data.slice(0, 10).map(item => {
      const pct = Math.max(2, Math.round((item.Bytes / maxBytes) * 100));
      const name = item.Path.split('\\').slice(-2).join('\\');
      return '<div class="chart-row"><div class="chart-label">' + name + '</div><div class="chart-bar-wrap"><div class="chart-bar ' + item.Status + '" style="width:' + pct + '%"></div></div><div class="chart-val">' + item.SizeGB + ' ' + t.gb + '</div></div>';
    }).join('');
  }

  function copyPath(idx, btn) {
    navigator.clipboard.writeText(window.currentList[idx].Path);
    btn.innerText = '✓'; setTimeout(() => btn.innerText = '📋', 1200);
  }

  function render() {
    const t = i18n[lang];
    const q = document.getElementById('search').value.toLowerCase();
    const tf = document.getElementById('typeFilter').value;
    const sf = document.getElementById('safeFilter').value;
    const age = parseInt(document.getElementById('ageFilter').value, 10);

    window.currentList = data.filter(i => i.Path.toLowerCase().includes(q) && (tf === 'all' || i.Type === tf) && (sf === 'all' || i.Status === sf) && i.AgeDays >= age);
    document.getElementById('statCount').innerText = window.currentList.length;
    const safeBytes = window.currentList.filter(i => i.Status === 'safe' && i.Type === 'dir').reduce((a, i) => a + i.Bytes, 0);
    document.getElementById('statSafe').innerText = (safeBytes / (1024**3)).toFixed(2) + ' ' + t.gb;

    document.getElementById('tbody').innerHTML = window.currentList.map((item, idx) => {
      const typeBadge = '<span class="badge ' + (item.Type === 'dir' ? 'badge-dir' : 'badge-file') + '">' + (item.Type === 'dir' ? t.dir : t.file) + '</span>';
      const stBadge = item.Status === 'safe' ? '<span class="badge badge-safe">' + t.bSafe + '</span>' : (item.Status === 'danger' ? '<span class="badge badge-danger">' + t.bDanger + '</span>' : '<span class="badge badge-review">' + t.bReview + '</span>');
      const fileUrl = 'file:///' + encodeURI(item.OpenPath.replace(/\\/g, '/'));
      return '<tr><td>' + typeBadge + stBadge + '</td><td><b>' + item.SizeGB + ' ' + t.gb + '</b></td><td>' + item.LastMod + '</td><td class="path-cell">' + item.Path + '</td><td class="actions"><a class="btn" href="' + fileUrl + '" target="_blank">' + t.open + '</a><button class="btn" onclick="copyPath(' + idx + ', this)" title="Copy path">📋</button></td></tr>';
    }).join('');
  }

  renderChart();
  render();
</script></body></html>
"@

$ReportFile = "$env:TEMP\wincache_lens_report.html"
$Html | Out-File -FilePath $ReportFile -Encoding UTF8
Write-Host "Done! Opening your interactive report in browser..." -ForegroundColor Green
Start-Process $ReportFile
