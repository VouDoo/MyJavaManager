---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Update-Java.md
schema: 2.0.0
---

# Update-Java

## SYNOPSIS
Update the installed Java versions.

## SYNTAX

```
Update-Java [-RemoveOld] [[-Version] <Int32[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Install the latest update of each Java version of the inventory that was installed with Install-Java, from the same provider.
For example, Java 21.0.9 is updated to the latest Java 21, but never to Java 25.
The Java versions installed with an exact version, e.g.
Install-Java 21.0.2, are never replaced nor removed.
If the previous update is the JAVA_HOME of the user or of the current console, the new one replaces it.
The JAVA_HOME of the machine is not changed.
Providers without an API (no "package.uri" in their JSON file) are skipped: their latest update is not known before the download.

## EXAMPLES

### EXAMPLE 1
```
Update-Java
```

Install the latest update of the installed Java versions, and keep the previous ones.

### EXAMPLE 2
```
Update-Java -RemoveOld
```

Install the latest update of the installed Java versions, and remove the previous ones.

### EXAMPLE 3
```
Update-Java -Version 21
```

Install the latest update of Java 21 only.

## PARAMETERS

### -RemoveOld
Also remove the previous updates: their Java entries and their directories.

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

### -Version
Versions of Java to update, such as 21.
Without it, all of them are updated.

```yaml
Type: Int32[]
Parameter Sets: (All)
Aliases:

Required: False
Position: 1
Default value: None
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

### None. You cannot pipe objects to Update-Java.
## OUTPUTS

### System.Void. None.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Update-Java.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Update-Java.md)

