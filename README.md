# RawQuick для Windows 11 x64

[![Latest release](https://img.shields.io/github/v/release/Beonyst/RawQuick)](https://github.com/Beonyst/RawQuick/releases/latest)
[![Windows x64](https://github.com/Beonyst/RawQuick/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/Beonyst/RawQuick/actions/workflows/windows.yml)
[![License](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](LICENSE.md)

<a id="russian"></a>

**Русский** · [English](#english)

## Описание

RawQuick копирует самое крупное доступное JPEG-превью камеры без проявки RAW и перекодирования. Исходный файл открывается только для чтения. Разрешение результата зависит от настроек камеры.

По сути это «instant JPEG from RAW» для windows 11.

С версии 1.0.3 мастер, политика конфиденциальности, пункт меню и сообщения RawQuick доступны на пяти языках. Язык выбирается по интерфейсу Windows. Региональные варианты используют основной язык, например французский для Канады. Для остальных языков используется английский. После смены языка Windows войдите в систему заново. Переустанавливать расширение не нужно. Деинсталлятор сохраняет язык, выбранный при установке. В диагностических журналах сохраняется исходный текст ошибок Windows.

| Язык Windows | Команда Проводника |
|---|---|
| Английский и остальные языки | Extract JPEG from RAW |
| Русский | Извлечь JPEG из RAW |
| Немецкий | JPEG aus RAW extrahieren |
| Французский | Extraire le JPEG du RAW |
| Испанский | Extraer JPEG de RAW |

## Установка через мастер

[Скачайте установщик](https://github.com/Beonyst/RawQuick/releases/latest/download/RawQuick-Setup-x64.exe) и сравните результат команды ниже с SHA‑256 в [релизе](https://github.com/Beonyst/RawQuick/releases/latest). Для установки нужны Windows 11 x64 (сборка 22000 или новее) и права администратора.

```powershell
Get-FileHash .\RawQuick-Setup-x64.exe -Algorithm SHA256
```

Запустите RawQuick-Setup-x64.exe из учётной записи администратора, с которой вы работаете в Проводнике. Подтвердите запрос Windows, прочитайте [политику конфиденциальности](installer/Privacy.txt), примите условия и выберите пустую локальную папку. Рекомендуется оставить Program Files. Нажмите «Установить». Подключение к интернету и ввод команд не требуются.

Установщик EXE без публичной цифровой подписи. Windows может показать предупреждение неизвестного издателя. Для регистрации вложенного MSIX мастер добавляет локальный сертификат RawQuick Local в хранилище TrustedPeople компьютера. Команда доступна текущей учётной записи. Если меню не обновилось, сохраните работу, выйдите из сеанса Windows и войдите снова.

Удаление выполняется из той же учётной записи через «Параметры → Приложения → Установленные приложения → RawQuick». Перед установкой другой сборки удалите предыдущую. Если раньше вы использовали установку через setup.ps1, удалите её скриптом той сборки.

В версии 1.0.1 мастер сохраняет журнал каждого запуска в `%LOCALAPPDATA%\RawQuick\Logs`. При ошибке регистрации он показывает путь к файлу. В журнале есть этап сбоя, код Windows при его наличии, события AppX и результат отката. Отдельный технический журнал Inno Setup находится в `%TEMP%`. Перед отправкой проверьте пути и идентификаторы пользователя. После неудачной установки 1.0.0 проверьте «Установленные приложения». Если там есть RawQuick, удалите его перед повторной попыткой.

## Использование

1. Выделите в Проводнике один или несколько файлов CR2, CR3, NEF, ARW, DNG, ORF, RAF, RW2 или PEF. При смешанном выделении с другими типами команда скрыта.
2. Нажмите правую кнопку мыши и выберите **Извлечь JPEG из RAW**. Убедитесь, что у вас есть права на запись в папку с исходником.

```text
DSC_0421.NEF  →  DSC_0421_extracted.jpg
              →  DSC_0421_extracted_1.jpg  (повторный вызов)
```

Команда «Извлечь JPEG из RAW» сохраняет рядом с исходником `имя_extracted.jpg`. При совпадении имени добавляется номер, начиная с `_1`. При ошибках появляется одно окно с количеством пропусков и первыми восемью именами. Успешная обработка проходит без диалогов.

## Альтернативная установка из архива без мастера

1. Распакуйте RawQuick-x64.zip в постоянную локальную папку, например C:\Tools\RawQuick. Используйте папку, доступную для записи только вам и администраторам. Оставьте все файлы вместе. MSIX содержит манифест, внешние DLL и EXE не защищены его подписью.
2. Откройте 64-битный Windows PowerShell 5.1 от администратора под своей учётной записью. Перейдите в папку с распакованным setup.ps1. В исходном проекте это dist, корневой setup.ps1 является шаблоном.
3. Только если вы доверяете сборке, выполните

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Install
Get-AppxPackage RawQuick.Extract | Select-Object Name,Version,Status
```

Скрипт добавляет самоподписанный сертификат конкретной сборки в LocalMachine\\TrustedPeople, сверяет отпечаток подписанта и выполняет Add-AppxPackage с -ExternalLocation для текущего пользователя. Доверие сертификату действует на компьютере для всех пользователей. Закрытый ключ уничтожен после подписи. Для публичного распространения потребуется доверенная подпись издателя. Не запускайте MSIX двойным щелчком.

4. После сохранения работы выйдите из сеанса Windows и войдите снова, если меню не обновилось. Проверьте обычный правый клик на CR2, NEF и ARW, смешанное выделение с TXT, затем 11 RAW. Проверьте повторный вызов, сохранность оригиналов и отсутствие сбоев explorer.exe. Назначения программ по умолчанию не меняются.
5. Для удаления из той же папки под той же учётной записью с повышенными правами выполните

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Uninstall
Get-AppxPackage RawQuick.Extract
```

Удаляются регистрация пакета с COM и командами, добавленный сертификат и служебная отметка в ProgramData. Папку дистрибутива можно удалить отдельно после выгрузки DLL. Фотографии сохраняются. Перед пересборкой или заменой установленной версии удалите старую её собственным скриптом, поскольку у каждой сборки отдельный сертификат.

## Структура проекта

```mermaid
flowchart TD
    A["Проводник Windows 11"] --> B["Современное контекстное меню"]
    B --> C["Sparse MSIX"]
    C --> D["RawCommand.dll<br/>IExplorerCommand"]
    D --> E["GetState / GetTitle<br/>Фильтрация RAW"]
    D --> F["Invoke<br/>Передача выбранных путей"]
    F --> G["RawWorker.exe"]
    F --> H["Возврат управления Проводнику"]
    G --> I["До 4 параллельных потоков"]
    I --> J["LibRaw 0.22.3"]
    J --> K["Поиск наибольшего JPEG"]
    K --> L["Сохранение _extracted.jpg"]
    classDef default fill:#00294b,stroke:#36536a,color:#9ed2ff,rx:16,ry:16
```

- [src/command.cpp](src/command.cpp) содержит фабрику COM, подсчёт ссылок, проверку всего выделения и запуск. Пути передаются через наследуемый дескриптор с ограниченным списком наследования. В DLL нет зависимости от LibRaw. Получение путей и запуск процесса остаются синхронными.
- [src/common.h](src/common.h) хранит CLSID и фильтр типов. [package/AppxManifest.xml](package/AppxManifest.xml) связывает девять расширений с одним CLSID. [src/worker.manifest](src/worker.manifest) задаёт ту же идентичность EXE.
- [src/worker.cpp](src/worker.cpp) открывает RAW через LibRaw 0.22.3 open_buffer и использует смещения из thumbs_list и основного превью. Для каждого непрерывного JPEG проверяет SOI, SOF, SOS и EOI, выбирает максимальную площадь, при равенстве — длину. С версии 1.0.2 [orientation.h](src/orientation.h) переносит поворот и отражение из RAW в тег EXIF Orientation. Если у JPEG уже есть свой поворот или отражение, он сохраняется. Для вертикального превью с горизонтального сенсора повторный поворот на 90° пропускается. Сжатые данные изображения остаются неизменными. Просмотрщик должен учитывать EXIF. Если блок EXIF повреждён или для нового тега не хватает места, сохраняется исходное превью.
- [build.cmd](build.cmd), prepare.ps1 и sign.ps1 собирают и подписывают дистрибутив. Тесты находятся в tests. При запуске без Проводника используйте `dist\RawWorker.exe "D:\Фото\кадр.CR3"`. Код 0 означает успех, 1 — есть пропуски, 2 — неверный вызов или общая ошибка.

## Ограничения

Поддерживаются непрерывные 8-битные JPEG SOF0–SOF2, обнаруженные LibRaw, в RAW до 2 147 483 647 байт. Не извлекаются JPEG XL, HEIF, растровые превью или фрагментированные потоки. Структурная проверка не гарантирует целостности всех пикселей. При аппаратном сбое доступа к памяти или аварии внутри LibRaw может завершиться рабочий процесс вместе с оставшейся частью пакета. В обычных случаях ошибка обрабатывается отдельно для каждого файла. Количество потоков ограничено на один запуск.

## Сборка

Требуются VS 2022 с C++ x64 v143, Windows 11 SDK с MakeAppx и SignTool, Windows PowerShell 5.1, curl.exe и доступ к libraw.org и api.nuget.org. Сборка загружает LibRaw и Inno Setup с проверкой SHA‑256. Результат — комплект в `dist/` и мастер в корне. Каталог `build/` содержит зависимости, объектные файлы и тестовый клиент. Не пересобирайте проект поверх установленного из dist расширения. Из корня проекта запустите

```powershell
.\build.cmd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\smoke.ps1
python -m pip install Pillow
python tests/bench.py D:\RAW_samples
```

Мастер собирается в конце build.cmd. Для отдельной пересборки из уже подписанного dist выполните `powershell.exe -NoProfile -ExecutionPolicy Bypass -File installer\pack.ps1`. Скрипт получает компилятор Inno Setup 6.7.3 из NuGet с проверкой SHA-256 и подписи. Тест installer/smoke.ps1 проверяет файловую часть в отдельной сборке с имитацией системной регистрации.

Тесту нужны реальные файлы с доступными JPEG, с разными базовыми именами. Работает на временных копиях. Тестовый EXE загружает DLL напрямую, создаёт IShellItemArray через SHCreateShellItemArrayFromIDLists, проверяет фильтрацию и освобождение COM, вызывает Invoke, затем опрашивает выход до успешного открытия с эксклюзивным доступом. Python декодирует результат только для проверки, сверяет сжатые данные JPEG с RAW и SHA-256 исходников. Также проверяются испорченный файл, повторяющиеся имена и смешанное выделение.

Внешняя зависимость — [LibRaw 0.22.3, архив с исходниками и DLL для MSVC x64](https://www.libraw.org/data/LibRaw-0.22.3-Win64.zip), LGPL 2.1, COPYRIGHT и LICENSE.LGPL в дистрибутиве. SHA-256 закреплён в prepare.ps1. Локально поставляются три компонента VC++ Runtime x64 для LibRaw. Параметр MakeAppx /nv применяется из-за внешнего расположения файлов.

## Замеры

Windows 11 x64 26100, Intel Core i7-1260P, локальные временные копии, прогретый кеш, по пять запусков с отдельным процессом на каждый вызов. Время от входа в Invoke до закрытия JPEG, включая запуск процесса и опрос с Sleep(1). Нет замера UI Проводника, физического сброса кеша на диск, холодного старта системы или сравнения с IJFR.

| Образец | МБ | JPEG | Среднее, мс | Максимум, мс |
|---|---:|---:|---:|---:|
| Canon EOS R CR3 | 27,52 | 6720×4480 | 43,65 | 45,78 |
| Canon 5D Mark II CR2 | 26,37 | 5616×3744 | 43,81 | 45,64 |
| Fuji F600XR RAF | 25,44 | 2048×1536 | 42,47 | 49,23 |
| Sony A77V ARW | 24,87 | 1616×1080 | 44,70 | 46,97 |
| Sony A99V ARW | 24,87 | 1920×1080 | 43,24 | 44,52 |
| Nikon iss030e122639 NEF | 10,66 | 4256×2832 | 41,91 | 45,16 |
| Nikon iss042e297200 NEF | 17,20 | 4928×3280 | 43,31 | 46,19 |
| Olympus E5 ORF | 12,84 | 3200×2400 | 44,52 | 50,78 |
| Panasonic FZ38 RW2 | 14,52 | 1920×1440 | 43,74 | 50,40 |
| Pentax K-R DNG | 14,42 | 4288×2848 | 46,24 | 47,74 |
| Pentax KX PEF | 10,46 | 4288×2848 | 43,66 | 49,59 |
| Все 11 за один вызов | 209,17 | 11 файлов | 53,17 | 56,59 |

[Протокол](tests/benchmark.txt) включает длительность самого Invoke. На всех 11 образцах независимый поиск заголовков JPEG через Pillow подтвердил выбор наибольшего разрешения. Копия NEF с обнулёнными сигнатурами JPEG пропущена с кодом 1. Установка, удаление, видимость в современном меню и стабильность Проводника на чистой Windows 11 требуют проверки с повышенными правами.

Источники тестовых данных — [rawpy](https://github.com/letmaik/rawpy/tree/main/test), [RAWSamples](https://www.rawsamples.ch/), [PhotoPrism CR3](https://dl.photoprism.app/samples/Formats/Raw/CR3/). Снимки не входят в дистрибутив.

Документация Microsoft — [IExplorerCommand и современное меню](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/integrate-packaged-app-with-file-explorer), [пакет с внешним расположением](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/grant-identity-to-nonpackaged-apps).

## Лицензия

Код RawQuick распространяется по [MITNC-1.0](LICENSE.md#russian) «как есть», без гарантий. У LibRaw и компонентов Microsoft собственные лицензии. [Участие в проекте](CONTRIBUTING.md) · [Правила общения](CODE_OF_CONDUCT.md) · [Сообщить об уязвимости](SECURITY.md).

---

<a id="english"></a>

[Русский](#russian) · **English**

# RawQuick for Windows 11 x64

## Description

RawQuick adds **Extract JPEG from RAW** to File Explorer. It copies the largest supported JPEG preview found by LibRaw without re-encoding the compressed image. Camera settings determine the preview resolution. Processing takes place locally.

Starting with 1.0.3, the wizard, privacy notice, Explorer command and RawQuick messages follow the Windows display language. Supported languages are English, Russian, German, French and Spanish. Regional variants use the matching language. Other languages fall back to English. After changing your Windows display language, sign out and back in. The uninstaller retains the installation language. Diagnostic logs preserve the original Windows error text.

Essentially, this is "instant JPEG from RAW" for Windows 11.

## Install with the wizard

1. On Windows 11 x64 (build 22000 or newer), [download RawQuick-Setup-x64.exe](https://github.com/Beonyst/RawQuick/releases/latest/download/RawQuick-Setup-x64.exe). Compare `Get-FileHash .\RawQuick-Setup-x64.exe -Algorithm SHA256` with the [release notes](https://github.com/Beonyst/RawQuick/releases/latest).
2. The EXE has no trusted publisher signature. Only run a build you trust. Use the same administrator account you use in Explorer. Read the [privacy notice](installer/Privacy-en.txt), confirm and select an empty local folder under Program Files.
3. Registration is per user. The wizard adds the build’s self-signed certificate to the machine-wide TrustedPeople store. The sparse MSIX signature covers the package only. Keep the external executables and DLLs in a protected directory. If necessary, save your work, sign out and back in.
4. To remove the wizard installation, use Settings → Apps → Installed apps → RawQuick. Uninstall before upgrading.

Starting with 1.0.1, the wizard saves diagnostics in `%LOCALAPPDATA%\RawQuick\Logs`. The failure screen gives the log path. Logs include the failing step, Windows error codes when available, AppX events and rollback results. Inno Setup saves its own log in `%TEMP%`. Review paths and user identifiers before sharing. After a failed 1.0.0 installation, check Installed apps and uninstall RawQuick if listed before retrying.

## Usage

Select one or more CR2, CR3, NEF, ARW, DNG, ORF, RAF, RW2 or PEF files. Right-click and choose **Extract JPEG from RAW**. Mixing other file types hides the command. The source folder must be writable.

```text
DSC_0421.NEF  →  DSC_0421_extracted.jpg
              →  DSC_0421_extracted_1.jpg  (second run)
```

Successful runs are silent. A single dialog lists the number of skipped files and up to eight names. For command-line use, run `.\dist\RawWorker.exe "D:\Photos\DSC_0421.NEF"`. Exit codes are 0 for success, 1 for skipped files and 2 for invalid arguments or general failure.

## ZIP installation

Extract the complete RawQuick-x64.zip to a permanent local directory writable only by you and administrators. Keep the files together. Open elevated 64-bit Windows PowerShell 5.1 in that directory. Use the generated script from the ZIP or dist directory. The source root contains a template. Do not double-click the MSIX.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Install
Get-AppxPackage RawQuick.Extract | Select-Object Name,Version,Status
```

To unregister the package and remove its certificate, use the same account and the same build before deleting or replacing files.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Uninstall
```

## Project structure

```mermaid
flowchart TD
    A["Windows 11 File Explorer"] --> B["Modern context menu"]
    B --> C["Sparse MSIX"]
    C --> D["RawCommand.dll<br/>IExplorerCommand"]
    D --> E["GetState / GetTitle<br/>Filter RAW files"]
    D --> F["Invoke<br/>Pass selected paths"]
    F --> G["RawWorker.exe"]
    F --> H["Return control to File Explorer"]
    G --> I["Up to 4 parallel threads"]
    I --> J["LibRaw 0.22.3"]
    J --> K["Find the largest JPEG"]
    K --> L["Save _extracted.jpg"]
    classDef default fill:#00294b,stroke:#36536a,color:#9ed2ff,rx:16,ry:16
```

- [package/AppxManifest.xml](package/AppxManifest.xml) maps nine extensions to one COM class. [src/worker.manifest](src/worker.manifest) declares the matching worker identity.
- [src/command.cpp](src/command.cpp) implements IExplorerCommand in RawCommand.dll. It checks the selection using [src/common.h](src/common.h) and passes paths to a separate process through shared memory.
- [src/worker.cpp](src/worker.cpp) maps each RAW read-only and uses LibRaw to locate previews. It ranks valid candidates by pixel area, breaking ties by byte length. Up to four threads run per invocation.
- [build.cmd](build.cmd) calls prepare.ps1 for dependencies and icons, sign.ps1 for a fresh local certificate and generated setup script, then [installer/pack.ps1](installer/pack.ps1) for Inno Setup. The signing key is discarded after signing.
- [tests/](tests) contains the COM test client, Python checks and an [earlier benchmark](tests/benchmark.txt). The measurements exclude Explorer UI time.

## Limitations

Only contiguous 8-bit SOF0–SOF2 JPEGs detected in files up to 2,147,483,647 bytes are supported. HEIF, JPEG XL, bitmap and fragmented previews are skipped. Structural checks cannot guarantee correct decoding. A LibRaw crash can interrupt a batch. Since 1.0.2, RawQuick transfers rotation and mirroring from the RAW to EXIF Orientation when needed. Existing non-neutral preview orientation takes precedence. Already portrait-shaped previews from landscape sensors skip a second quarter turn. Malformed or full EXIF blocks may prevent insertion. Use a viewer that honors EXIF orientation.

## Build

Install Visual Studio 2022 with MSVC v143 x64, Windows 11 SDK (MakeAppx and SignTool), Windows PowerShell 5.1 and curl.exe. Allow downloads from libraw.org and api.nuget.org. Both dependency archives are checked against pinned SHA-256 values. Run from the repository root in PowerShell.

```powershell
.\build.cmd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\smoke.ps1
python -m pip install Pillow
python tests/bench.py D:\RAW_samples
```

The build produces RawQuick-Setup-x64.exe and the complete dist directory. Intermediate files go to build. To rebuild just the wizard from a signed dist directory, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File installer\pack.ps1`. The script checks the Inno Setup 6.7.3 archive hash and compiler signature. The smoke test simulates system registration. The Python test requires real RAWs with distinct base names and embedded JPEGs. It checks temporary copies, decoded previews, original hashes, repeated names and mixed selections. Photos are excluded from the repository. Test actual Explorer integration separately on Windows 11.

## Benchmarks

Windows 11 x64 build 26100, Intel Core i7-1260P, local temporary copies and a warm cache. Each case ran five times in a fresh worker process. Times cover Invoke through JPEG file closure, including process startup and polling with Sleep(1). Explorer UI, physical disk flushes, cold starts and comparisons with IJFR are outside the measurement.

| Sample | MB | JPEG | Mean, ms | Max, ms |
|---|---:|---:|---:|---:|
| Canon EOS R CR3 | 27.52 | 6720×4480 | 43.65 | 45.78 |
| Canon 5D Mark II CR2 | 26.37 | 5616×3744 | 43.81 | 45.64 |
| Fuji F600XR RAF | 25.44 | 2048×1536 | 42.47 | 49.23 |
| Sony A77V ARW | 24.87 | 1616×1080 | 44.70 | 46.97 |
| Sony A99V ARW | 24.87 | 1920×1080 | 43.24 | 44.52 |
| Nikon iss030e122639 NEF | 10.66 | 4256×2832 | 41.91 | 45.16 |
| Nikon iss042e297200 NEF | 17.20 | 4928×3280 | 43.31 | 46.19 |
| Olympus E5 ORF | 12.84 | 3200×2400 | 44.52 | 50.78 |
| Panasonic FZ38 RW2 | 14.52 | 1920×1440 | 43.74 | 50.40 |
| Pentax K-R DNG | 14.42 | 4288×2848 | 46.24 | 47.74 |
| Pentax KX PEF | 10.46 | 4288×2848 | 43.66 | 49.59 |
| All 11 in one batch | 209.17 | 11 files | 53.17 | 56.59 |

The [test log](tests/benchmark.txt) also records Invoke time. An independent JPEG header scan with Pillow confirmed the highest resolution for all 11 samples. A NEF copy with its JPEG signatures zeroed was skipped with exit code 1. Installation, removal, menu visibility and Explorer stability still require testing with administrator privileges on a clean Windows 11 system.

Sample sources — [rawpy](https://github.com/letmaik/rawpy/tree/main/test), [RAWSamples](https://www.rawsamples.ch/), [PhotoPrism CR3](https://dl.photoprism.app/samples/Formats/Raw/CR3/). Photos are excluded from the distribution.

Microsoft documentation — [IExplorerCommand and the modern context menu](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/integrate-packaged-app-with-file-explorer), [package with an external location](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/grant-identity-to-nonpackaged-apps).

## License

RawQuick is provided as is under [MITNC-1.0](LICENSE.md). [LibRaw 0.22.3](https://www.libraw.org/data/LibRaw-0.22.3-Win64.zip) is dynamically linked under LGPL 2.1. The distribution includes LICENSE.LGPL, COPYRIGHT and Microsoft VC++ runtime libraries under their respective terms.

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Private vulnerability reports](SECURITY.md)
