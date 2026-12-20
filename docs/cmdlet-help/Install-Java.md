---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Install-Java.md
schema: 2.0.0
---

# Install-Java

## SYNOPSIS
Install a Java version.

## SYNTAX

```
Install-Java [[-Version] <String>] [-Provider <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Download and install a Java package from a provider (Adoptium by default) in ~\.myjavamanager\packages (or ~\.myjavamanager\exact for an exact version), and add it to the inventory file.
If this update is already installed, nothing is downloaded.
The package matches the architecture of the system (x64 or ARM64).

## EXAMPLES

### EXAMPLE 1
```
Install-Java 21
```

Install the latest update of Java 21.
Run Switch-JavaVersion 21 to use it.

### EXAMPLE 2
```
Install-Java 21.0.2
```

Install exactly this update, in ~\.myjavamanager\exact.
Update-Java keeps it as it is.

### EXAMPLE 3
```
Install-Java
```

Select the version to install from a menu, or install the latest LTS (Long-Term Support) version when the console cannot show a menu.

### EXAMPLE 4
```
Install-Java 21 -Provider Zulu
```

Install Java 21 from Azul Zulu.

## PARAMETERS

### -Version
Version of Java to download: 21 for its latest update, or 21.0.2 for exactly this update, which Update-Java never replaces nor removes.
For Java 8, write 8.0.392 for 8u392.
Without it, select the version from a menu (or get the latest LTS version when the console cannot show a menu).

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Provider
Provider to download Java from: Adoptium or Zulu (built-in), or the name of a JSON file in ~\.myjavamanager\providers (a file named after a built-in provider replaces it).

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: Adoptium
Accept pipeline input: False
Accept wildcard characters: False
```

### -WhatIf
Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: wi

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Confirm
Prompts you for confirmation before running the cmdlet.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases: cf

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### None. You cannot pipe objects to Install-Java.
## OUTPUTS

### System.Void. None.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Install-Java.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Install-Java.md)

