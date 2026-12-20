---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Install-Java.md
schema: 2.0.0
---

# Install-Java

## SYNOPSIS
Install Java.

## SYNTAX

```
Install-Java [[-Version] <String>] [-Provider <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Download and install a Java package from a provider (Adoptium by default) and add an associated entry to the inventory file.
The package matches the architecture of the system (x64 or ARM64).

## EXAMPLES

### EXAMPLE 1
```
Install-Java
```

Select a version of Java using a menu, or get the latest LTS (Long-Term Support) version when the console cannot show a menu.
Download and install the Java package in ~\.myjavamanager\packages.

### EXAMPLE 2
```
Install-Java -Version 11
```

Download and install Java 11 in ~\.myjavamanager\packages.

### EXAMPLE 3
```
Install-Java -Version 21 -Provider Adoptium
```

Download and install Java 21 from Adoptium in ~\.myjavamanager\packages.

## PARAMETERS

### -Version
Version of Java to download, such as 21.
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

