# Changelog

All notable changes to MyJavaManager are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.2] - 2026-12-29

### Changed

- More complete description, and consistent formatting of the module manifest, on PowerShell Gallery

## [1.1.1] - 2026-12-24

### Added

- Project icon (`medias/icon.svg`, `medias/icon.png`), shown in the README and on PowerShell Gallery

## [1.1.0] - 2026-12-20

### Added

- `Install-Java 21.0.2` installs exactly this update, from Adoptium or Zulu. `Update-Java` never replaces nor removes it
- `Switch-JavaVersion` and the `.myjavarc` files accept an exact version, e.g. `21.0.2`
- Tab completion of the updates of a Java version, e.g. after `Install-Java 21.0.`
- `allPackages` in the provider files, to install exact versions from your own providers

### Changed

- With an exact version in a `.java-version` file, `Enable-JavaAutoSwitch` uses this update when it is in the inventory, instead of the latest one of the same Java version

### Fixed

- `Switch-JavaVersion 11` could choose an old Java from Azul Zulu instead of a newer one: some old packages write the version of Zulu, not the one of Java, in `java.exe`

## [1.0.0] - 2026-12-20

First stable version: the names of the commands and of their parameters will not change before 2.0.0.

### Changed

- The README is organised around the daily use, and the help of the commands is clearer

### Fixed

- `Install-Java` without `-Version` installs the latest LTS version when the output of PowerShell is redirected (e.g. `pwsh -File setup.ps1 > log.txt`), instead of a technical error

## [0.12.1] - 2026-12-20

### Fixed

- `Switch-JavaVersion 21` always uses the first one of the inventory when several vendors have the same update, and tells which one
- `Enable-JavaAutoSwitch` reads the right Java version of names with several numbers in `.java-version` files, e.g. `semeru-openj9-17.0.5+8_openj9-0.35.0`

## [0.12.0] - 2026-12-20

### Added

- `Find-Java` finds the JDKs already installed on the computer, and `Find-Java | Add-JavaEntry` adds them to the inventory
- `Enable-JavaAutoSwitch` reads the `.java-version` file of other tools (jEnv, mise...) in the projects without a `.myjavarc` file
- `Switch-JavaVersion` accepts a Java version (e.g. `Switch-JavaVersion 21`), and uses its latest update in the inventory
- `Switch-JavaVersion -Target Machine` warns when Java is in your user folder, where the other users may not be able to use it
- `Update-Java -Version` updates only some Java versions
- `Remove-JavaEntry` accepts wildcards and several names, and `Switch-JavaVersion` accepts a Java entry from the pipeline
- Tab completion of the available versions for `Install-Java -Version`, and `Get-Help -Online` for every command

### Changed

- `Update-Java` tells when there is nothing to update, and warns about the Java entries whose directory is missing
- Clearer messages when a Java entry already exists, when the version given to `Install-Java` is not valid (e.g. `21.0.2`), and when a provider file is not valid
- Empty lines at the beginning of a `.myjavarc` file are skipped
- `Install-Java` tells when the latest update is already installed, instead of an error
- `Enable-JavaAutoSwitch` switches to the Java version of the project as soon as it is installed, without leaving the project
- `Switch-JavaVersion -Target Machine` tells to run PowerShell as administrator when the rights are missing

### Fixed

- Several consoles can change the inventory at the same time: no entry is lost, and the file stays valid
- Java can be downloaded on the old Windows versions where Windows PowerShell 5.1 does not use TLS 1.2 by default
- `Update-Java` no longer replaces an update that is newer than the one of the provider
- `-Confirm` asks once for each change, instead of asking for internal steps too
- `Install-Java 20.6` is refused, instead of installing Java 21
- `-ErrorAction` is no longer ignored, and an error of a command no longer stops the script that runs it
- `Update-Java` no longer changes the Java version of the console in a project, nor the one used when leaving it
- `Install-Java` without `-Version` installs the latest LTS version, as documented, when the console cannot show a menu. The other commands ask for the name, instead of a technical error

## [0.11.1] - 2026-12-20

### Changed

- `Install-Java` tells what to do when the directory of the package already exists, e.g. after `Remove-JavaEntry` without `-RemoveDirectory`

## [0.11.0] - 2026-12-20

### Changed

- `Get-JavaEntry` returns nothing when the inventory is empty, instead of an error

## [0.10.0] - 2026-12-20

### Changed

- The folder of the module is now `~\.myjavamanager` instead of `~\.java_packages`, with the packages in `packages` and the downloads in `temp`.
  The inventory file and your providers are moved when the module is imported. The Java packages already installed stay in `~\.java_packages` and still work, and `Update-Java` installs their updates in the new folder.
  If you use both Windows PowerShell 5.1 and PowerShell 7, update the module in both: the previous versions do not find the moved files

## [0.9.1] - 2026-12-20

### Added

- `Switch-JavaVersion -Target Machine` warns when the `JAVA_HOME` of the user is different, because it replaces the one of the machine in new consoles

### Changed

- Without any Java entry, the commands tell how to add one
- The error about an inventory file that cannot be read names the file

### Fixed

- `Update-Java -RemoveOld` no longer removes the previous update when the latest one is on the disk but not in the inventory (e.g. because its name was already used)
- `Switch-JavaVersion` works when the `Path` of the user does not exist, or when Windows Script Host is disabled
- `Install-Java` works on Windows PowerShell 5.1 when the temporary folder is on another drive than the user folder
- `Install-Java` still adds Java to the inventory when its temporary files cannot be removed
- `-InformationAction` is no longer ignored: `-InformationAction SilentlyContinue` hides the messages of the commands
- The cursor no longer jumps in the console when a menu is closed with Ctrl+C

## [0.9.0] - 2026-12-20

### Changed

- The inventory file is now `~\.java_packages\inventory.json` instead of `~\MyJavaManager.json`. It is moved when the module is imported.
  If you use both Windows PowerShell 5.1 and PowerShell 7, update the module in both: the previous versions do not find the moved file

## [0.8.1] - 2026-12-20

### Changed

- `Switch-JavaVersion` tells why a Java home directory is not valid, and how to repair its entry

### Fixed

- `Remove-JavaEntry` goes on with the next entries of the pipeline when one cannot be removed, and names the ones kept
- `Remove-JavaEntry -RemoveDirectory` keeps the whole directory when one of its files is in use, instead of removing a part of it
- `Remove-JavaEntry -RemoveDirectory` no longer removes another directory when the path has brackets (e.g. `jdk[1]`)
- `Remove-JavaEntry -WhatIf` is right about a directory shared by several entries to remove
- The menus work in a console shorter than the list
- `Enable-JavaAutoSwitch` keeps the Java version that you choose inside a project when you leave it

## [0.8.0] - 2026-12-20

### Added

- `Remove-JavaEntry` accepts the entries of `Get-JavaEntry` from the pipeline, to remove several ones at once

### Changed

- The menu of `Install-Java` shows the newest Java versions first
- `Switch-JavaVersion` reminds you that the other consoles already open keep their Java version

## [0.7.0] - 2026-12-20

### Added

- `Update-Java` installs the latest update of the Java versions installed with `Install-Java`, and removes the previous ones with `-RemoveOld`
- `Enable-JavaAutoSwitch` switches the Java version of the console when you enter a project, i.e. a directory with a `.myjavarc` file, and back when you leave it
- `Get-JavaEntry` tells which Java entry is in use in the current console (`InUse` property)

### Changed

- `Invoke-DownloadJavaPackage` is renamed to `Install-Java`. The previous name still works, as an alias

## [0.6.0] - 2026-12-20

### Added

- Tab completion of the Java entries for the `Name` parameter of `Switch-JavaVersion` and `Remove-JavaEntry`
- `Switch-JavaVersion` warns when new consoles will still run another Java, found in the machine `Path`

### Fixed

- `Switch-JavaVersion` puts `%JAVA_HOME%\bin` first in the `Path` of the target scope instead of last, so that another Java of this `Path` is no longer used by new consoles

## [0.5.0] - 2026-12-20

### Added

- Built-in provider `Zulu` (Azul Zulu) for `Invoke-DownloadJavaPackage -Provider`, next to `Adoptium` which stays the default
- Provider files can read the LTS versions from another URI (`versions.ltsUri`), use `{arch}` in the URIs of the versions, and read the versions from a list of packages
- `Invoke-DownloadJavaPackage` shows the progress of the download

### Fixed

- `Invoke-DownloadJavaPackage` only offers the Adoptium versions that have a package for the architecture of the system (on ARM64, most of the listed versions could not be downloaded, including the default one)
- `Invoke-DownloadJavaPackage` fails before the download, not after, when the package of a built-in provider is already installed

## [0.4.0] - 2026-12-19

### Added

- `Provider` parameter on `Invoke-DownloadJavaPackage` to choose where Java is downloaded from: `Adoptium` (built-in, the default) or a provider described by a JSON file in `~\.java_packages\providers` (which can also replace the built-in Adoptium provider)

### Changed

- `Invoke-DownloadJavaPackage` installs the top-level directory of the downloaded archive, whatever its name, if it is a Java home directory

### Fixed

- `Switch-JavaVersion` no longer corrupts a `Path` that has a single entry (`%JAVA_HOME%\bin` was appended to it without separator, at each switch).
  A `Path` that is already corrupted is not repaired: if new consoles do not find `java`, open "Edit environment variables for your account" in Windows, remove every `%JAVA_HOME%\bin` glued to the end of another entry of `Path`, then run `Switch-JavaVersion` again and open a new console

### Security

- `Invoke-DownloadJavaPackage` only downloads over HTTPS, redirects included (or from local files), checks that the checksum is a SHA256, and refuses archive entries that would be extracted outside the temporary folder

## [0.3.0] - 2026-11-20

### Added

- Windows ARM64 support in `Invoke-DownloadJavaPackage`: the package matching the architecture of the system is downloaded (Adoptium provides Windows ARM64 packages for some Java versions only)

### Changed

- When run non-interactively without `-Version`, `Invoke-DownloadJavaPackage` downloads the latest LTS (Long-Term Support) version instead of the latest version
- The interactive menu of `Invoke-DownloadJavaPackage` marks LTS versions

## [0.2.0] - 2026-11-20

### Added

- `RemoveDirectory` parameter on `Remove-JavaEntry` to also remove the Java home directory from the disk (not removed if it is the current `JAVA_HOME`, not a Java home directory, or used by other entries)

### Changed

- The module is now explicitly Windows-only: importing it on Linux or macOS fails with a clear error, and the README and gallery tags state it

### Fixed

- `Switch-JavaVersion` failed the first time `%JAVA_HOME%\bin` was added to the Path (call to non-existent `Update-EnvPathProcess`)
- `Switch-JavaVersion -Target Machine` wrote the Path value to a wrong registry subkey
- Relative paths given to `Add-JavaEntry` and `Switch-JavaVersion -Path` were resolved against the process working directory instead of the PowerShell location
- Cancelling an interactive menu with ESC used `break`, which could stop the caller's loop or script
- `Send-WMSettingChangeMessage` used the `[uint]` type accelerator, which is not available in Windows PowerShell 5.1
- Removing the last Java entry could save the inventory as `[null]`, which made every following command fail on Windows PowerShell 5.1 (such files are now read correctly)
- `Invoke-DownloadJavaPackage` failed with an obscure error when Adoptium has no Windows x64 JDK package for the requested version
- `Switch-JavaVersion` updated the Path of the current session with substring replacements, which could alter unrelated entries, drop entries added in the session, or leave the new Java out of the Path; the new Java `bin` directory is now put first and only previous Java `bin` entries are removed
- `Switch-JavaVersion -WhatIf` still modified the Path of the current session

## [0.1.0] - 2021-11-18

Initial release of the module

[Unreleased]: https://github.com/VouDoo/MyJavaManager/compare/v1.1.2...HEAD
[1.1.2]: https://github.com/VouDoo/MyJavaManager/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/VouDoo/MyJavaManager/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/VouDoo/MyJavaManager/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.12.1...v1.0.0
[0.12.1]: https://github.com/VouDoo/MyJavaManager/compare/v0.12.0...v0.12.1
[0.12.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.11.1...v0.12.0
[0.11.1]: https://github.com/VouDoo/MyJavaManager/compare/v0.11.0...v0.11.1
[0.11.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.10.0...v0.11.0
[0.10.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.9.1...v0.10.0
[0.9.1]: https://github.com/VouDoo/MyJavaManager/compare/v0.9.0...v0.9.1
[0.9.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.8.1...v0.9.0
[0.8.1]: https://github.com/VouDoo/MyJavaManager/compare/v0.8.0...v0.8.1
[0.8.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/VouDoo/MyJavaManager/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/VouDoo/MyJavaManager/releases/tag/v0.1.0
