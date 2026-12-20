---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Remove-JavaEntry.md
schema: 2.0.0
---

# Remove-JavaEntry

## SYNOPSIS
Remove a Java entry.

## SYNTAX

```
Remove-JavaEntry [[-Name] <String[]>] [-RemoveDirectory] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Remove a Java entry from the inventory file.
Optionally, also remove its Java home directory from the disk.
With several entries, the ones that cannot be removed are kept, and reported at the end.

## EXAMPLES

### EXAMPLE 1
```
Remove-JavaEntry -Name undesired_java
```

Remove a Java entry with defined name from the inventory file.

### EXAMPLE 2
```
Remove-JavaEntry -Name jdk-11.0.13.0 -RemoveDirectory
```

Remove a Java entry from the inventory file and its Java home directory from the disk.

### EXAMPLE 3
```
Remove-JavaEntry -Name Zulu* -RemoveDirectory
```

Remove several Java entries from the inventory file and their Java home directories from the disk.

## PARAMETERS

### -Name
Names of the Java entries to remove from the inventory file.
Wildcards are allowed.
Without it, select the Java entry from a menu.

```yaml
Type: String[]
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: True
```

### -RemoveDirectory
Also remove the Java home directory of the entry from the disk.
The directory is removed before the entry; if it cannot be removed, the entry is kept.
Nothing is removed if the directory is not a Java home directory, if it is the current JAVA_HOME, or if one of its files is in use.
The directory is kept (only the entry is removed) if other Java entries use it.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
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

### System.Object. Java entry objects, as returned by Get-JavaEntry.
## OUTPUTS

### System.Void. None.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Remove-JavaEntry.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Remove-JavaEntry.md)

