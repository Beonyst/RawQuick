# RawQuick for Windows 11 x64

[![Latest release](https://img.shields.io/github/v/release/Beonyst/RawQuick)](https://github.com/Beonyst/RawQuick/releases/latest)
[![Windows x64](https://github.com/Beonyst/RawQuick/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/Beonyst/RawQuick/actions/workflows/windows.yml)
[![License](https://img.shields.io/github/license/Beonyst/RawQuick)](LICENSE)

[Русский](README.md) · **English**

## Description

RawQuick adds **Извлечь JPEG из RAW** (Extract JPEG from RAW) to File Explorer. It copies the largest supported JPEG preview found by LibRaw, byte for byte. Camera settings determine the preview resolution. Processing takes place locally.

## Installation

1. On Windows 11 x64 (build 22000 or newer), [download RawQuick-Setup-x64.exe](https://github.com/Beonyst/RawQuick/releases/latest/download/RawQuick-Setup-x64.exe). Compare `Get-FileHash .\RawQuick-Setup-x64.exe -Algorithm SHA256` with the [release notes](https://github.com/Beonyst/RawQuick/releases/latest).
2. The wizard is in Russian and the EXE has no trusted publisher signature. Only run a build you trust. Use the same administrator account you use in Explorer. Read the [privacy notice](installer/Privacy.txt), confirm and select an empty local folder under Program Files.
3. Registration is per user. The wizard adds the build’s self-signed certificate to the machine-wide TrustedPeople store. The sparse MSIX signature covers the package only. Keep the external executables and DLLs in a protected directory. If necessary, save your work, sign out and back in.
4. To remove the wizard installation, use Settings → Apps → Installed apps → RawQuick. Uninstall before upgrading.

### ZIP installation

Extract the complete RawQuick-x64.zip to a permanent local directory writable only by you and administrators. Keep the files together. Open elevated 64-bit Windows PowerShell 5.1 in that directory. Use the generated script from the ZIP or dist directory. The source root contains a template. Do not double-click the MSIX.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Install
Get-AppxPackage RawQuick.Extract | Select-Object Name,Version,Status
```

To unregister the package and remove its certificate, use the same account and the same build before deleting or replacing files.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 Uninstall
```

## Usage

Select one or more CR2, CR3, NEF, ARW, DNG, ORF, RAF, RW2 or PEF files. Right-click and choose **Извлечь JPEG из RAW**. Mixing other file types hides the command. The source folder must be writable.

```text
DSC_0421.NEF  →  DSC_0421_extracted.jpg
              →  DSC_0421_extracted_1.jpg  (second run)
```

Successful runs are silent. A single dialog lists the number of skipped files and up to eight names. For command-line use, run `.\dist\RawWorker.exe "D:\Photos\DSC_0421.NEF"`. Exit codes are 0 for success, 1 for skipped files and 2 for invalid arguments or general failure.

## Project structure

- [package/AppxManifest.xml](package/AppxManifest.xml) maps nine extensions to one COM class. [src/worker.manifest](src/worker.manifest) declares the matching worker identity.
- [src/command.cpp](src/command.cpp) implements IExplorerCommand in RawCommand.dll. It checks the selection using [src/common.h](src/common.h) and passes paths to a separate process through shared memory.
- [src/worker.cpp](src/worker.cpp) maps each RAW read-only and uses LibRaw to locate previews. It ranks valid candidates by pixel area, breaking ties by byte length. Up to four threads run per invocation.
- [build.cmd](build.cmd) calls prepare.ps1 for dependencies and icons, sign.ps1 for a fresh local certificate and generated setup script, then [installer/pack.ps1](installer/pack.ps1) for Inno Setup. The signing key is discarded after signing.
- [tests/](tests) contains the COM test client, Python checks and an [earlier benchmark](tests/benchmark.txt). The measurements exclude Explorer UI time.

## Build

Install Visual Studio 2022 with MSVC v143 x64, Windows 11 SDK (MakeAppx and SignTool), Windows PowerShell 5.1 and curl.exe. Allow downloads from libraw.org and api.nuget.org. Both dependency archives are checked against pinned SHA-256 values. Run from the repository root in PowerShell.

```powershell
.\build.cmd
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\installer\smoke.ps1
python -m pip install Pillow
python tests/bench.py D:\RAW_samples
```

The build produces RawQuick-Setup-x64.exe and the complete dist directory. Intermediate files go to build. The smoke test simulates system registration. The Python test requires real RAWs with distinct base names and embedded JPEGs. It checks temporary copies, decoded previews, original hashes, repeated names and mixed selections. Photos are excluded from the repository. Test actual Explorer integration separately on Windows 11.

## Limitations

Only contiguous 8-bit SOF0–SOF2 JPEGs detected in files up to 2,147,483,647 bytes are supported. HEIF, JPEG XL, bitmap and fragmented previews are skipped. Structural checks cannot guarantee correct decoding. A LibRaw crash can interrupt a batch. No orientation correction or EXIF insertion is performed. Existing metadata inside the JPEG is preserved.

## License

RawQuick is provided as is under [MIT](LICENSE). [LibRaw 0.22.3](https://www.libraw.org/data/LibRaw-0.22.3-Win64.zip) is dynamically linked under LGPL 2.1. The distribution includes LICENSE.LGPL, COPYRIGHT and Microsoft VC++ runtime libraries under their respective terms.

[Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Private vulnerability reports](SECURITY.md)
