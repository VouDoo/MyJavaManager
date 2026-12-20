# MyJavaManager

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![CI](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml/badge.svg)](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml)

MyJavaManager is a PowerShell module to install, track and switch between Java versions on Windows.

- **Download Java** from [Adoptium](https://adoptium.net/) (Eclipse Temurin JDK) or [Azul Zulu](https://www.azul.com/downloads/), for the architecture of your system (x64 or ARM64)
- **Keep track** of your Java versions in an inventory (JSON file), and **find** the ones already installed on your computer
- **Switch between Java versions** in one command: `JAVA_HOME` and `Path` are updated, in the current console too
- **Update** your Java versions in one command
- **Use the right Java in each project**: the console switches when you enter a directory with a `.myjavarc` or `.java-version` file
- **Remove** a Java version, and optionally its directory, safely

Administrator rights are not needed, except to change Java for all the users.

## Quick start

```powershell
Install-Module -Name MyJavaManager       # Install the module from PowerShell Gallery
Install-Java -Version 21                 # Download Java 21 and add it to the inventory
Find-Java | Add-JavaEntry                # Add the ones already installed, if any
Get-JavaEntry                            # List the Java versions of the inventory
Switch-JavaVersion 21                    # Use it
java -version                            # Ready to use, right away
```

The inventory looks like this:

```text
Name                Path                                                          InUse
----                ----                                                          -----
jdk-17.0.1.0        C:\Program Files\Java\jdk-17                                  False
jdk-21.0.13.1       C:\Users\user\.myjavamanager\packages\jdk-21.0.13.1+2          True
Zulu-jdk-25.0.5.0   C:\Users\user\.myjavamanager\packages\Zulu\zulu25.38.11-...  False
```

Without a version, `Install-Java` and `Switch-JavaVersion` show a menu:

```text
Select Java version:
  26
> 25 (LTS)
  24
  23
```

If PowerShell says that running scripts is disabled, [allow them](#install-from-powershell-gallery) first.

---

Table of contents:

- [MyJavaManager](#myjavamanager)
  - [Quick start](#quick-start)
  - [Installation](#installation)
    - [Install from PowerShell Gallery](#install-from-powershell-gallery)
    - [Get released versions](#get-released-versions)
    - [Build from source](#build-from-source)
    - [Update or uninstall the module](#update-or-uninstall-the-module)
  - [Usage](#usage)
    - [Import the module](#import-the-module)
    - [Files of the module](#files-of-the-module)
    - [Download Java](#download-java)
    - [Add a provider](#add-a-provider)
    - [Add an existing Java installation](#add-an-existing-java-installation)
    - [Switch Java version](#switch-java-version)
    - [Update Java](#update-java)
    - [Switch automatically in each project](#switch-automatically-in-each-project)
    - [Remove a Java version](#remove-a-java-version)
    - [Commands](#commands)
    - [Get help](#get-help)
  - [Contributing](#contributing)
  - [License](#license)
  - [Support](#support)

---

## Installation

The module is **Windows-only** (it relies on the Windows Registry and Windows APIs).

It supports the following PowerShell versions:

- Windows PowerShell 5.1
- PowerShell 7, on Windows

It does not work on computers where the company restricts PowerShell to the [Constrained Language Mode](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes), nor with the `AllSigned` execution policy, because it is not signed.
It has not been tested behind a proxy that asks for a password, nor on Windows versions older than Windows 10.

Get the latest version of PowerShell from [the official PowerShell repository](https://github.com/PowerShell/PowerShell/releases).

### Install from PowerShell Gallery

The module is published on PowerShell Gallery.
See <https://www.powershellgallery.com/packages/MyJavaManager>.

To install it, run:

```powershell
Install-Module -Name MyJavaManager -Repository PSGallery
```

_On PowerShell 7.4 or later, you can also run `Install-PSResource -Name MyJavaManager`._

On Windows 10 and 11, Windows PowerShell 5.1 does not run scripts by default, so it cannot load the module. To allow them for your user, run:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Windows PowerShell 5.1 and PowerShell 7 do not share their modules: to use the module in both, install it in both. They share your Java versions.

### Get released versions

Download `MyJavaManager.zip` from [the "Releases" page](https://github.com/VouDoo/MyJavaManager/releases).
Unblock it with `Unblock-File -Path .\MyJavaManager.zip`, then extract it to your user modules directory:

- Windows PowerShell 5.1: `~\Documents\WindowsPowerShell\Modules\`
- PowerShell 7: `~\Documents\PowerShell\Modules\`

### Build from source

1. Unblock downloaded scripts _(optional)_

    ```powershell
    Get-ChildItem -Filter *.ps1 | Unblock-File
    ```

2. Build the module

    ```powershell
    .\build.ps1 Build -Bootstrap
    ```

3. Remove any old versions of the module

    ```powershell
    $ModulesDirectory = $env:PSModulePath.Split([System.IO.Path]::PathSeparator)[0]
    Remove-Item (Join-Path $ModulesDirectory "MyJavaManager") -Recurse -Force -ErrorAction SilentlyContinue
    ```

4. Install the freshly built module

    ```powershell
    Copy-Item ".\Out\MyJavaManager" $ModulesDirectory -Recurse
    ```

### Update or uninstall the module

To update the module, run this command, then open a new console:

```powershell
Update-Module -Name MyJavaManager
```

If you use it in both Windows PowerShell 5.1 and PowerShell 7, update it in both: a previous version may not find the files moved by a newer one.

To uninstall it, remove `Enable-JavaAutoSwitch` from your PowerShell profile if you added it, then run:

```powershell
Uninstall-Module -Name MyJavaManager -AllVersions
```

Your Java versions, `JAVA_HOME` and `Path` are kept. To remove the Java versions too, delete [the folder of the module](#files-of-the-module), then remove `JAVA_HOME` and `%JAVA_HOME%\bin` from your environment variables.

---

## Usage

### Import the module

PowerShell imports the module automatically when you run one of its commands. To import it yourself and list its commands, run:

```powershell
Import-Module -Name MyJavaManager
Get-Command -Module MyJavaManager
```

### Files of the module

Everything is in the folder `~\.myjavamanager`:

| Path | Content |
| --- | --- |
| `inventory.json` | The inventory, i.e. the list of your Java versions. |
| `packages` | The Java packages installed with `Install-Java`. |
| `inventory.json.lock` | Prevents two consoles from using the inventory at the same time. |
| `providers` | Your providers. |
| `temp` | The downloads, during an installation only. |

Before 0.10.0, this folder was `~\.java_packages`. When the module is imported, your inventory and your providers are moved, but not the packages: `JAVA_HOME` and other programs may use their paths.
They still work, `Update-Java` installs their updates in the new folder, and you can delete `~\.java_packages` once it is empty.

### Download Java

To download and install a Java package, use `Install-Java` (`Invoke-DownloadJavaPackage` before 0.7.0, which still works).

```powershell
Install-Java -Version 21
```

- Without `-Version`, a menu lets you pick the version (LTS versions are marked, e.g. `21 (LTS)`).
  When the console cannot show a menu (in a script without a console, with `-NonInteractive`, when the output goes to a file, or in PowerShell ISE), the latest LTS (Long-Term Support) version is downloaded.
- If the latest update is already installed, nothing is downloaded.
- The package is installed in `~\.myjavamanager\packages`, and an entry is added to the inventory.
  With a provider other than `Adoptium`, the provider name is added to both: `~\.myjavamanager\packages\Zulu`, and an entry like `Zulu-jdk-21.0.5.0`.
- The package matches the architecture of your system (x64 or ARM64).
- `-Provider` picks where Java is downloaded from: a built-in provider (`Adoptium` by default) or a [provider you add](#add-a-provider).

| Built-in provider | JDK | Windows ARM64 |
| --- | --- | --- |
| `Adoptium` (default) | [Eclipse Temurin](https://adoptium.net/) | Some versions only |
| `Zulu` | [Azul Zulu](https://www.azul.com/downloads/) | Some versions only |

The available versions are read from the vendors, so new Java versions show up without updating the module.

### Add a provider

To download Java from another vendor, describe it in a JSON file: see [how to add a provider](docs/providers.md), with the examples of Microsoft and Amazon Corretto.

### Add an existing Java installation

To add a Java version that you installed yourself, use `Add-JavaEntry` with the path to its Java home directory.

```powershell
Add-JavaEntry -Path "C:\Program Files\Java\jdk-17"
Add-JavaEntry -Path "C:\Program Files\Java\jdk-17" -CustomName MyJava17
```

The entry is named after the Java version (e.g. `jdk-17.0.1.0`), unless you give a custom name.

To find the JDKs installed on your computer that are not in the inventory, use `Find-Java`. It searches `C:\Program Files`, the programs of your user, `~\.jdks` (IntelliJ IDEA) and `JAVA_HOME`.
It only lists them, then you can add them:

```powershell
Find-Java                    # List them
Find-Java | Add-JavaEntry    # Add all of them
```

### Switch Java version

To use another Java version, use `Switch-JavaVersion`.

```powershell
Switch-JavaVersion                    # Pick the Java version from a menu
Switch-JavaVersion 21                 # Use the latest update of Java 21 of the inventory
Switch-JavaVersion -Name MyJava17     # Use a Java entry of the inventory
Switch-JavaVersion -Path "C:\path\to\java_home_directory"   # Use any Java home directory
```

It sets the `JAVA_HOME` environment variable and puts `%JAVA_HOME%\bin` first in the `Path`.
The current console is updated too, so you can use the new version right away. The other consoles already open keep their Java version: Windows does not update them.

The `-Target` parameter defines where the change is saved:

| Target    | Description |
|:---------:| :---------- |
| `User`    | For your user: the current console and new ones. **(Default)** |
| `Machine` | For all users: the current console and new ones. Requires administrator rights. |
| `Process` | For the current console only. |

Windows reads the `Path` of the machine before the one of your user. If the machine `Path` has another Java (Oracle's installer may add one), new consoles keep using it with `-Target User`: the command warns you and tells you what to do.
In the same way, the `JAVA_HOME` of your user replaces the one of the machine: `-Target Machine` warns you when they are different.

For `-Target Machine`, prefer a Java installed in `C:\Program Files`, added with `Add-JavaEntry`. The ones of `Install-Java` are in your user folder: the other users may not be able to use them, and they can be changed without administrator rights.

### Update Java

To install the latest update of the Java versions that you installed with `Install-Java`, use `Update-Java`.

```powershell
Update-Java              # Keep the previous updates
Update-Java -RemoveOld   # Remove them, and their directories from the disk
Update-Java -Version 21  # Update Java 21 only
```

Each Java version is updated from the same provider, and stays on the same version: Java 21.0.9 is updated to the latest Java 21, never to Java 25.
If the previous update was in use (`User` or `Process` target), the new one replaces it. The `JAVA_HOME` of the machine is not changed.

Providers without an API (no `package.uri`, e.g. the Microsoft and Corretto examples) are skipped with a warning, because their latest update is not known before the download.

### Switch automatically in each project

Write the Java version of a project in a `.myjavarc` file, in its root directory:

```powershell
Set-Content -Path .myjavarc -Value 21
```

Then, add this line to your [PowerShell profile](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_profiles) (run `$PROFILE` to get its path), after the tools that customize the prompt (e.g. Oh My Posh):

```powershell
Enable-JavaAutoSwitch
```

The console switches to Java 21 when you enter the project or one of its subdirectories, and back to the previous Java version when you leave it.
Only the current console is changed, as with `Switch-JavaVersion -Target Process`.

- With a Java version (e.g. `21`), the latest update of this version in your inventory is used. You can also write the name of an entry (e.g. `Zulu-jdk-21.0.13.1`).
- Without a `.myjavarc` file, the `.java-version` file of other tools (jEnv, mise...) is used. Only its Java version counts: `21.0.9` and `temurin-21` both mean Java 21.
- The file is read when you enter the project: after a change, leave the project and enter it again.
- If you switch to another Java version inside the project, the console keeps it when you leave.
- If no Java was in use before (no `JAVA_HOME`), the console keeps the Java of the project when you leave it.
- If the version is not in your inventory, a warning tells you so: nothing is downloaded automatically. Once you install it, the console switches to it.

### Remove a Java version

To remove a Java version from the inventory, use `Remove-JavaEntry`.

```powershell
Remove-JavaEntry -Name MyJava17
Remove-JavaEntry -Name jdk-11.0.13.0 -RemoveDirectory   # Also remove its directory from the disk
Remove-JavaEntry -Name Zulu*                            # Remove several versions
```

With `-RemoveDirectory`, nothing is removed if the directory is not a Java home directory, if it is the current `JAVA_HOME`, or if one of its files is in use.
If other entries use the same directory, only the entry is removed.
With several versions, the ones that cannot be removed are kept, and reported at the end.

> [!WARNING]
> `-RemoveDirectory` also deletes a Java that you installed with the installer of a vendor and added with `Add-JavaEntry`, but Windows still lists it as installed.
> Uninstall it from the Windows settings instead, then run `Remove-JavaEntry` without `-RemoveDirectory`. Add `-WhatIf` to see what would be removed.

### Commands

| Command | Description |
| :------ | :---------- |
| `Install-Java` | Downloads and installs a Java package from a provider (Adoptium by default), and adds it to the inventory. |
| `Add-JavaEntry` | Adds an existing Java installation to the inventory. |
| `Find-Java` | Finds the JDKs installed on the computer that are not in the inventory. |
| `Get-JavaEntry` | Gets the Java versions of the inventory, and tells which one is in use. |
| `Switch-JavaVersion` | Switches the Java version in use (`JAVA_HOME` and `Path`). |
| `Update-Java` | Installs the latest update of the Java versions installed with `Install-Java`. |
| `Enable-JavaAutoSwitch` | Switches the Java version automatically in the projects that have a `.myjavarc` or `.java-version` file. |
| `Remove-JavaEntry` | Removes a Java version from the inventory, and optionally its directory. |

_Every command that changes something supports `-WhatIf` and `-Confirm`. To hide the messages, use `-InformationAction SilentlyContinue` (not `Ignore`, which fails on Windows PowerShell 5.1)._

### Get help

Read help files in [docs/cmdlet-help](docs/cmdlet-help).

You can also use [the `Get-Help` Cmdlet](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/get-help) to obtain more information about a command, or open its page with `Get-Help Install-Java -Online`.

---

## Contributing

To build the module and run the tests (PSScriptAnalyzer and Pester), run:

```powershell
.\build.ps1 Test -Bootstrap
```

Read [docs/development](docs/development) for the docstrings, versioning and publishing guidelines.

## License

MyJavaManager is released under the terms of the MIT license.
See [LICENSE](LICENSE) or <https://opensource.org/licenses/MIT>.

## Support

If you have any bug reports, log them on [the issue tracker](https://github.com/VouDoo/MyJavaManager/issues).

If you have some suggestions, please don't hesitate to contact me (find my email on [my GitHub profile](https://github.com/VouDoo)).
