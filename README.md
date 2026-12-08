# WinCache-Lens

[🇷🇺 Читать на русском](#-wincache-lens-ru)

Hi! I built **WinCache-Lens** as a lightweight, zero-dependency visual disk analyzer that helps you find where your free space went in under 30 seconds — without installing bulky cleaners or background services.

The script automatically detects your Windows user profile (`%USERPROFILE%`), scans `AppData`, video editor caches (Adobe, DaVinci, Topaz), local AI models (Chrome Gemini Nano, HuggingFace, PyTorch), and downloads, generating an interactive **RU/EN web dashboard** right in your browser.

## ✨ Key Features

- **Zero Dependencies:** Runs natively on built-in Windows PowerShell (no Python, .NET, or admin rights required for profile scanning).
- **Smart Safety Classification:** Automatically tags items so you know what is safe to clean:
  - 🟢 **Safe to delete:** App caches, temp files, shader caches, logs.
  - 🟡 **Review manually:** Downloads, archives, videos, local AI weights.
  - 🔴 **Do not touch:** System folders and installed software files.
- **Direct Folder Access:** Open any heavy directory directly from the browser dashboard in one click.
- **Bilingual UI (RU / EN):** Switch dashboard language on the fly.

## 🚀 Quick Start

1. Download the repository (**Code → Download ZIP**) and extract it.
2. Double-click **`Start.bat`**.
3. Wait 15–40 seconds — your interactive report will open automatically in your browser.

## ⚙️ Custom Scan (PowerShell)

```powershell
.\WinCacheLens.ps1 -ScanPath "C:\" -MinSizeMB 500 -MaxDepth 3
```

---

# 🇷🇺 WinCache-Lens (RU)

Привет! Я разработал **WinCache-Lens** как легкий и быстрый визуальный анализатор, который поможет вам за полминуты найти, куда исчезло свободное место на диске `C:\` — без установки громоздких программ и фоновых служб.

Скрипт автоматически определяет ваш профиль пользователя (`%USERPROFILE%`), проверяет `AppData`, кэш видеоредакторов (Adobe, DaVinci, Topaz), локальные ИИ-модели (Chrome Gemini Nano, HuggingFace, PyTorch) и загрузки, собирая наглядный **RU/EN веб-дашборд** прямо в браузере.

## ✨ Возможности

- **Никаких установок:** работает на встроенном в Windows PowerShell.
- **Подсказки безопасности:** я разделил находки на 3 категории:
  - 🟢 **Можно безопасно удалить:** кэш программ, временные файлы, логи.
  - 🟡 **Проверить вручную:** папка `Downloads`, архивы, видео, веса нейросетей.
  - 🔴 **Не трогать:** системные директории и файлы установленных программ.
- **Мгновенный переход в папку:** открывайте нужную директорию прямо из таблицы отчета.
- **Переключатель языка `RU / EN`:** смена языка интерфейса в один клик.

## 🚀 Как запустить

1. Скачайте репозиторий (**Code → Download ZIP**) и распакуйте архив.
2. Запустите **`Start.bat`** двойным кликом мыши.
3. Подождите 15–40 секунд — отчет откроется в браузере автоматически.

## 📄 License / Лицензия

MIT License
