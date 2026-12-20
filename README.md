# MyJavaManager

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![CI](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml/badge.svg)](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml)

MyJavaManager is a PowerShell module to install, track and switch between Java versions on Windows.

- **Download Java** from [Adoptium](https://adoptium.net/) (Eclipse Temurin JDK) or [Azul Zulu](https://www.azul.com/downloads/), for the architecture of your system (x64 or ARM64)
- **Keep track** of your Java versions in an inventory (JSON file), including the ones you installed yourself
- **Switch between Java versions** in one command: `JAVA_HOME` and `Path` are updated, in the current console too
- **Update** your Java versions in one command
- **Use the right Java in each project**: the console switches when you enter a directory with a `.myjavarc` file
- **Remove** a Java version, and optionally its directory, safely

## Quick start

```powershell
Install-Module -Name MyJavaManager       # Install the module from PowerShell Gallery
Install-Java -Version 21                 # Download Java 21 and add it to the inventory
Get-JavaEntry                            # List the Java versions of the inventory
Switch-JavaVersion 21                    # Use it
java -version                            # Ready to use, right away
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
| `inventory.json.lock` | Prevents two consoles from changing the inventory at the same time. |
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
  When the console cannot show a menu (in a script without a console, with `-NonInteractive`, or in PowerShell ISE), the latest LTS (Long-Term Support) version is downloaded.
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

A provider is a JSON file in `~\.myjavamanager\providers` (create the folder). Its file name is the provider name: `Microsoft.json` is used with `-Provider Microsoft`.
A file named after a built-in provider (e.g. `Zulu.json`) replaces it.

> [!WARNING]
> Only add provider files you trust as much as a script: a provider chooses the Java that ends up on your Path.
> The checksum detects a corrupted download, not a malicious provider. Only HTTPS and local file URIs are allowed, and redirects must stay on HTTPS.

The file tells which versions exist and where to find a package of a version. There are two ways to find a package:

- **From an API** (`package.uri` is set): the module calls `package.uri`, which must return a JSON list of packages, and uses the first one matching `package.filter`.
  `package.name`, `package.link` and `package.checksum` are then fields of that package.
- **At a known address** (no `package.uri`): `package.name` and `package.link` are templates, and the checksum is read from the file at `package.checksumUri`.

In every URI, name and filter value, `{version}` is replaced by the Java feature version (e.g. `21`) and `{arch}` by the provider's name of the system architecture (see `architectures`).

| Field | Required | Description |
| --- | --- | --- |
| `architectures` | Yes | Maps the system architecture (`x64`, `ARM64`) to the provider's name for it, e.g. `{ "x64": "x64", "ARM64": "aarch64" }`. On a system whose architecture is not listed, the download fails. |
| `versions.available` | Yes | Versions you can download: a list (`[17, 21, 25]`), or the field holding the list in the response of `versions.uri`. When the response is a list of packages, the field is read from each package. |
| `versions.lts` | Yes | LTS versions, in the same form (`[]` if none: the latest version is then the non-interactive default). |
| `versions.uri` | When versions are fields | URI of the API returning the versions. `{version}` is not replaced in it. The next pages are read too when the response has a `Link` header. |
| `versions.ltsUri` | No | URI of the API returning the LTS versions, when it is not `versions.uri`. `{version}` is not replaced in it. |
| `package.uri` | No | URI of the API returning the list of packages of a version. |
| `package.filter` | No | With `package.uri`: fields a package must have, with their values. All must match (text comparison, case-insensitive). |
| `package.name` | Yes | Name of the package, shown in messages. With `package.uri`, it must be the name of the top-level directory of the archive (with or without `.zip`): `Update-Java` uses it to tell whether the latest update is installed. |
| `package.link` | Yes | Download link of the package, a ZIP archive. |
| `package.checksum` | With `package.uri` | Field holding the SHA256 checksum of the archive (64 hexadecimal characters). |
| `package.checksumUri` | Without `package.checksum` | URI of a text file starting with the SHA256 checksum (e.g. `<checksum>  <file name>`). |

Fields are written with dots from the response, or from the package for `package.*` fields: `binary.package.link`. A number is a position in a list: `java_version.0` is its first item. A missing field is empty, and the download fails with a message naming the problem.

Limits: the archive must be a ZIP file with a single top-level directory (the Java home), the checksum must be SHA256, and the API must return its list of packages at the top level of the response (filter in the query string of `package.uri` when the API allows it, as in the built-in Zulu provider).

The [built-in providers](Source/Data/Providers) use the same format. Examples of other providers, at a known address and with a fixed list of versions:

<details>
<summary>Microsoft Build of OpenJDK (<code>Microsoft.json</code>)</summary>

```json
{
  "architectures": { "x64": "x64", "ARM64": "aarch64" },
  "versions": { "available": [11, 17, 21, 25], "lts": [11, 17, 21, 25] },
  "package": {
    "name": "microsoft-jdk-{version}",
    "link": "https://aka.ms/download-jdk/microsoft-jdk-{version}-windows-{arch}.zip",
    "checksumUri": "https://aka.ms/download-jdk/microsoft-jdk-{version}-windows-{arch}.zip.sha256sum.txt"
  }
}
```

</details>

<details>
<summary>Amazon Corretto (<code>Corretto.json</code>, x64 only)</summary>

```json
{
  "architectures": { "x64": "x64" },
  "versions": { "available": [8, 11, 17, 21, 25], "lts": [8, 11, 17, 21, 25] },
  "package": {
    "name": "amazon-corretto-{version}",
    "link": "https://corretto.aws/downloads/latest/amazon-corretto-{version}-{arch}-windows-jdk.zip",
    "checksumUri": "https://corretto.aws/downloads/latest_sha256/amazon-corretto-{version}-{arch}-windows-jdk.zip"
  }
}
```

</details>

With a fixed list of versions, update the file when the vendor releases a new feature version.

### Add an existing Java installation

To add a Java version that you installed yourself, use `Add-JavaEntry` with the path to its Java home directory.

```powershell
Add-JavaEntry -Path "C:\Program Files\Java\jdk-17"
Add-JavaEntry -Path "C:\Program Files\Java\jdk-17" -CustomName MyJava17
```

The entry is named after the Java version (e.g. `jdk-17.0.1.0`), unless you give a custom name.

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

### Commands

| Command | Description |
| :------ | :---------- |
| `Install-Java` | Downloads and installs a Java package from a provider (Adoptium by default), and adds it to the inventory. |
| `Add-JavaEntry` | Adds an existing Java installation to the inventory. |
| `Get-JavaEntry` | Gets the Java versions of the inventory, and tells which one is in use. |
| `Switch-JavaVersion` | Switches the Java version in use (`JAVA_HOME` and `Path`). |
| `Update-Java` | Installs the latest update of the Java versions installed with `Install-Java`. |
| `Enable-JavaAutoSwitch` | Switches the Java version automatically in the projects that have a `.myjavarc` file. |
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
