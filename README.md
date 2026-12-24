<p align="center">
  <img src="Assets/myjavamanager.svg" alt="MyJavaManager logo" width="128">
</p>

# MyJavaManager

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/MyJavaManager)](https://www.powershellgallery.com/packages/MyJavaManager)
[![CI](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml/badge.svg)](https://github.com/VouDoo/MyJavaManager/actions/workflows/ci.yml)

Install, update and switch between Java versions on Windows, from PowerShell.

```powershell
Install-Java 21          # Download and install Java 21
Switch-JavaVersion 21    # Use it, in this console and in the new ones
```

- **Install Java** in one command, the latest update or an exact one, from [Adoptium](https://adoptium.net/) (Eclipse Temurin) or [Azul Zulu](https://www.azul.com/downloads/), on x64 and ARM64
- **Switch between Java versions**: `JAVA_HOME` and `Path` are updated for you, in the current console too
- **Use the right Java in each project**, automatically, when you enter its directory
- **Update** all your Java versions at once
- **Find** the Java versions already installed on your computer, and use them too

Administrator rights are not needed, except to change Java for all the users.

- [Get started](#get-started)
- [Everyday commands](#everyday-commands)
- [Guides](#guides)
  - [Install Java](#install-java)
  - [Switch between Java versions](#switch-between-java-versions)
  - [Switch automatically in each project](#switch-automatically-in-each-project)
  - [Update Java](#update-java)
  - [Use a Java that is already installed](#use-a-java-that-is-already-installed)
  - [Remove a Java version](#remove-a-java-version)
  - [Use it in scripts](#use-it-in-scripts)
- [Common problems](#common-problems)
- [More about the module](#more-about-the-module)
- [Contributing](#contributing)
- [License](#license)
- [Support](#support)

## Get started

You need Windows, with Windows PowerShell 5.1 (included in Windows) or [PowerShell 7](https://github.com/PowerShell/PowerShell/releases).

**1. Install the module** from [PowerShell Gallery](https://www.powershellgallery.com/packages/MyJavaManager):

```powershell
Install-Module -Name MyJavaManager
```

In Windows PowerShell 5.1, scripts are blocked by default. Allow them once for your user:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

**2. Install Java**, or add the versions that you already have:

```powershell
Install-Java                 # Pick a version from a menu
Find-Java | Add-JavaEntry    # Add the versions already installed on your computer
```

```text
Select Java version:
  26
> 25 (LTS)
  24
  23
```

**3. Pick the version to use**:

```powershell
Switch-JavaVersion
java -version
```

**4. Optional: switch automatically in each project.** This adds `Enable-JavaAutoSwitch` to your PowerShell profile, the script that runs when you open a console:

```powershell
if (-not (Test-Path $PROFILE)) { New-Item $PROFILE -Force }
Add-Content $PROFILE "`nEnable-JavaAutoSwitch"
```

Open a new console, then write the Java version of your project in a `.myjavarc` file, in its directory:

```powershell
Set-Content .myjavarc 21
```

That's it: the console uses Java 21 each time you enter this directory.

## Everyday commands

| I want to... | Command |
| :--- | :--- |
| See my Java versions | `Get-JavaEntry` |
| Use another version | `Switch-JavaVersion 21` |
| Use another version in this console only | `Switch-JavaVersion 21 -Target Process` |
| Pick from a menu | `Switch-JavaVersion` |
| Install the latest update of a version | `Install-Java 21` |
| Install an exact version | `Install-Java 21.0.2` |
| Install the latest updates | `Update-Java` |
| Install the latest updates, and delete the old ones | `Update-Java -RemoveOld` |
| Find the versions already installed on my computer | `Find-Java` |
| Delete a version | `Remove-JavaEntry jdk-17.0.21.1 -RemoveDirectory` |
| Set the Java version of a project | `Set-Content .myjavarc 21` |
| Get help | `Get-Help Switch-JavaVersion -Online` |

Press <kbd>Tab</kbd> to complete the names and the versions. Add `-WhatIf` to a command to see what it would change, without changing anything.

All the options are in the [help of each command](docs/cmdlet-help).

## Guides

The module keeps the list of your Java versions, called the **inventory**. `Get-JavaEntry` shows it:

```text
Name              Path                                                      InUse
----              ----                                                      -----
jdk-17.0.1.0      C:\Program Files\Java\jdk-17                              False
jdk-21.0.13.1     C:\Users\user\.myjavamanager\packages\jdk-21.0.13.1+2      True
Zulu-jdk-25.0.5.1 C:\Users\user\.myjavamanager\packages\Zulu\zulu25.38...  False
```

Each line is a **Java entry**. The other commands accept its name, or just a Java version such as `21` for `Switch-JavaVersion`.

### Install Java

```powershell
Install-Java                        # Pick a version from a menu
Install-Java 21                     # Install the latest update of Java 21
Install-Java 21.0.2                 # Install exactly this update
Install-Java 21 -Provider Zulu      # Install it from Azul Zulu instead of Adoptium
```

- Java is only installed, not used yet: run `Switch-JavaVersion` to use it.
- If this update is already installed, nothing is downloaded.
- New Java versions show up by themselves, without updating the module.
- On ARM64, some versions are not available, depending on the vendor.

An **exact version** is useful to have the same Java as your production server. Press <kbd>Tab</kbd> after `Install-Java 21.0.` to see the updates that you can install. Their entries end with `-exact`, such as `jdk-21.0.2-exact`, and `Update-Java` never replaces nor removes them. For Java 8, write `8.0.392` for 8u392.
Prefer `Install-Java 21` in the other cases: old updates have known security problems.

To use another vendor, such as Microsoft or Amazon Corretto, [add a provider](docs/providers.md).

### Switch between Java versions

```powershell
Switch-JavaVersion                  # Pick from a menu
Switch-JavaVersion 21               # Use the latest Java 21 of the inventory
Switch-JavaVersion 21.0.2           # Use exactly this update
Switch-JavaVersion MyJava17         # Use a Java entry, from its name
Switch-JavaVersion -Path C:\path\to\jdk    # Use a Java that is not in the inventory
```

It sets `JAVA_HOME`, and puts `%JAVA_HOME%\bin` first in the `Path`. The current console and the new ones use this version; the other consoles and programs already open (your IDE, for example) keep theirs until you restart them.

`-Target` defines who gets the change:

| Target | Who gets it |
| :--- | :--- |
| `User` (default) | Your user, in this console and the new ones. |
| `Process` | This console only, until you close it. |
| `Machine` | All the users of the computer. Run PowerShell as administrator. |

For `-Target Machine`, prefer a Java installed in `C:\Program Files`: the ones of `Install-Java` are in your user folder, where the other users may not be able to use them.

### Switch automatically in each project

Add `Enable-JavaAutoSwitch` to your PowerShell profile, as in [Get started](#get-started). If you customize your prompt (Oh My Posh, for example), put this line after it.

Then write the Java version of each project in a `.myjavarc` file, in its root directory:

```powershell
Set-Content .myjavarc 21
```

The console switches to this version when you enter the project or one of its subdirectories, and goes back to the previous one when you leave it. The other consoles are not changed.

- The file contains a Java version (`21`, or `21.0.2` for exactly this update), or the name of a Java entry (`Zulu-jdk-21.0.13.1`).
- Projects with a `.java-version` file, used by other tools such as jEnv and mise, work too. Only the Java version counts: `temurin-21` means any Java 21. With `21.0.9`, the console uses this update if you have it, or else your latest Java 21. If there are both files, `.myjavarc` is used.
- If this version is missing, a warning tells you so. Run `Install-Java`, and the console switches to it.
- If you change the file, leave the directory and enter it again.
- If you switch to another version by hand in the project, the console keeps it when you leave.
- If no Java was in use before, the console keeps the one of the project when you leave.

### Update Java

```powershell
Update-Java                 # Install the latest update of each version
Update-Java -Version 21     # Update Java 21 only
Update-Java -RemoveOld      # Also delete the previous updates
```

- Java 21 is updated to the latest Java 21, never to Java 25.
- If the previous update was in use, the new one replaces it.
- Only the versions installed with `Install-Java` are updated, from the same vendor. The exact ones, such as `21.0.2`, never change.
- With some [providers that you add](docs/providers.md) (no `package.uri`), the latest update is not known: they are skipped with a warning.

### Use a Java that is already installed

```powershell
Find-Java                                    # List the ones that are not in the inventory
Find-Java | Add-JavaEntry                    # Add all of them
Add-JavaEntry C:\path\to\jdk                 # Add one
Add-JavaEntry C:\path\to\jdk -CustomName MyJava17    # Add one, with the name of your choice
```

`Find-Java` searches `C:\Program Files`, the programs of your user, `~\.jdks` (IntelliJ IDEA) and `JAVA_HOME`. Use `Add-JavaEntry` with a path for the others.

### Remove a Java version

```powershell
Remove-JavaEntry                                    # Pick from a menu
Remove-JavaEntry jdk-17.0.21.1                      # Remove it from the inventory, and keep its files
Remove-JavaEntry jdk-17.0.21.1 -RemoveDirectory     # Delete its files too
Remove-JavaEntry Zulu* -RemoveDirectory -WhatIf     # Show what would be deleted
```

With `-RemoveDirectory`, nothing is removed if this Java is in use, and the files are kept if another entry uses them.

> [!WARNING]
> Do not use `-RemoveDirectory` for a Java that you installed with the installer of a vendor: Windows would still list it as installed.
> Uninstall it from the Windows settings, then run `Remove-JavaEntry` without `-RemoveDirectory`.

### Use it in scripts

```powershell
Install-Java -Version 21
Switch-JavaVersion -Name 21 -Target Process
```

- Always give the version or the name: there is no menu in a script without a console, with `-NonInteractive`, when the output goes to a file, or in PowerShell ISE. Without a version, `Install-Java` then installs the latest LTS (Long-Term Support) version.
- An error stops the command, and can be caught with `try`/`catch`. `-ErrorAction` works as usual.
- To hide the messages, use `-InformationAction SilentlyContinue` (not `Ignore`, which fails in Windows PowerShell 5.1).

## Common problems

**"Running scripts is disabled on this system"**\
Run `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned`, then try again.

**New consoles still use another Java**\
Windows reads the `Path` of the machine before yours, and the installer of another Java may have changed it. `Switch-JavaVersion` shows a warning with the directory to remove from the machine `Path`. You can also run it as administrator with `-Target Machine`.

**My IDE or another console still uses the previous Java**\
Restart it: Windows does not update the programs already open. Some IDEs also have their own setting for the Java version.

**The command is not found in PowerShell 7, or in Windows PowerShell 5.1**\
They do not share their modules: install the module in both. They share your Java versions. They do not share their profiles either: add `Enable-JavaAutoSwitch` in both.

**The module does not load on my company computer**\
It does not work when the company restricts PowerShell to the [Constrained Language Mode](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_language_modes), nor with the `AllSigned` execution policy, because it is not signed.

**Not tested:** proxies that ask for a password, and Windows versions older than Windows 10.

For anything else, [open an issue](https://github.com/VouDoo/MyJavaManager/issues).

## More about the module

### Update or uninstall the module

To update it, run this command, then open a new console. If you use both Windows PowerShell 5.1 and PowerShell 7, do it in both:

```powershell
Update-Module -Name MyJavaManager
```

To uninstall it, remove `Enable-JavaAutoSwitch` from your PowerShell profile, then run:

```powershell
Uninstall-Module -Name MyJavaManager -AllVersions
```

Your Java versions, `JAVA_HOME` and `Path` are kept. To remove the Java versions too, delete the folder `~\.myjavamanager`, then remove `JAVA_HOME` and `%JAVA_HOME%\bin` from your environment variables.

### Files of the module

Everything is in the folder `~\.myjavamanager`:

| Path | Content |
| :--- | :--- |
| `packages` | The Java versions installed with `Install-Java`. |
| `exact` | The ones installed with an exact version, e.g. `Install-Java 21.0.2`. |
| `inventory.json` | The inventory. |
| `inventory.json.lock` | Prevents two consoles from using the inventory at the same time. |
| `providers` | The [providers that you add](docs/providers.md). |
| `temp` | The downloads, during an installation only. |

Before 0.10.0, this folder was `~\.java_packages`. Your inventory and your providers are moved automatically. The Java versions stay there and still work, because other programs may use their paths: you can delete this folder once it is empty.
The command `Invoke-DownloadJavaPackage` is the old name of `Install-Java`, and still works.

### Install without PowerShell Gallery

Download `MyJavaManager.zip` from [the "Releases" page](https://github.com/VouDoo/MyJavaManager/releases).
Unblock it with `Unblock-File -Path .\MyJavaManager.zip`, then extract it to your user modules directory:

- Windows PowerShell 5.1: `~\Documents\WindowsPowerShell\Modules\`
- PowerShell 7: `~\Documents\PowerShell\Modules\`

## Contributing

To build the module and run the tests (PSScriptAnalyzer and Pester), run:

```powershell
.\build.ps1 Test -Bootstrap
```

To install the module from the sources:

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

Read [docs/development](docs/development) for the docstrings, versioning and publishing guidelines.

## License

MyJavaManager is released under the terms of the MIT license.
See [LICENSE](LICENSE) or <https://opensource.org/licenses/MIT>.

## Support

If you have any bug reports, log them on [the issue tracker](https://github.com/VouDoo/MyJavaManager/issues).

If you have some suggestions, please don't hesitate to contact me (find my email on [my GitHub profile](https://github.com/VouDoo)).
