---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Add-JavaEntry.md
schema: 2.0.0
---

# Add-JavaEntry

## SYNOPSIS
Add a Java version that is already installed.

## SYNTAX

```
Add-JavaEntry [-Path] <String> [-CustomName <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Add a Java version that is already installed to the inventory file, to use it with the other commands.

## EXAMPLES

### EXAMPLE 1
```
Add-JavaEntry -Path C:\path\to\java_home_directory
```

Add a Java entry to the inventory, named after the Java version.

### EXAMPLE 2
```
Add-JavaEntry -Path C:\path\to\java_home_directory -CustomName "MyJava"
```

Add a Java entry to the inventory with a custom name.

### EXAMPLE 3
```
Find-Java | Add-JavaEntry
```

Add all the JDKs found on the computer to the inventory.

## PARAMETERS

### -Path
Path to the Java home directory to add as entry to the inventory file.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -CustomName
Custom name to set for the Java entry to add to the inventory file.

```yaml
Type: String
Parameter Sets: (All)
Aliases: Name

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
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

### System.Object. Objects with the Path and the Name of the Java entries, as returned by Find-Java.
## OUTPUTS

### System.Void. None.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Add-JavaEntry.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Add-JavaEntry.md)

