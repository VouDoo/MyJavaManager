---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Switch-JavaVersion.md
schema: 2.0.0
---

# Switch-JavaVersion

## SYNOPSIS
Switch Java version.

## SYNTAX

### UseInventory (Default)
```
Switch-JavaVersion [[-Name] <String>] [-Target <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### UsePath
```
Switch-JavaVersion -Path <String> [-Target <String>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Switch the version of Java in use: set the JAVA_HOME environment variable and put %JAVA_HOME%\bin first in the Path.
The current console is updated too.
The other consoles already open keep their Java version.

## EXAMPLES

### EXAMPLE 1
```
Switch-JavaVersion -Name MyJava
```

Select a Java version which is defined in the inventory file and use it in default scope (user scope).

### EXAMPLE 2
```
Switch-JavaVersion 21
```

Use the latest update of Java 21 which is defined in the inventory file in default scope (user scope).

### EXAMPLE 3
```
Switch-JavaVersion
```

(Interactive menu)

Select a Java version which is defined in the inventory file using an interactive menu and use it in default scope (user scope).

### EXAMPLE 4
```
Switch-JavaVersion -Name MyJava -Target Process
```

Select a Java version which is defined in the inventory file and use it in process scope.

### EXAMPLE 5
```
Switch-JavaVersion -Path C:\path\to\java_home_directory
```

Use the Java version from the given path to a Java home directory in default scope (user scope).

## PARAMETERS

### -Name
Name of the Java entry from the inventory file to use, or Java version (such as 21) to use its latest update in the inventory file.
Without it, select the Java entry from a menu.

```yaml
Type: String
Parameter Sets: UseInventory
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -Path
Path to the Java home directory to use.

```yaml
Type: String
Parameter Sets: UsePath
Aliases:

Required: True
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Target
Where the change is saved: User (for your user, the default), Machine (for all users, requires administrator rights) or Process (for the current console only).

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: User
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

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Switch-JavaVersion.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Switch-JavaVersion.md)

