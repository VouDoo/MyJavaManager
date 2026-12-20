---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Enable-JavaAutoSwitch.md
schema: 2.0.0
---

# Enable-JavaAutoSwitch

## SYNOPSIS
Enable the automatic switch of the Java version in projects.

## SYNTAX

```
Enable-JavaAutoSwitch [-WhatIf] [-Confirm] [<CommonParameters>]
```

## DESCRIPTION
Switch the Java version of the current console when you enter a project, i.e.
a directory with a .myjavarc file.
The file contains a Java version (21, or 21.0.2 for exactly this update) or the name of a Java entry from the inventory file.
Without a .myjavarc file, the Java version of a .java-version file (jEnv, mise...) is used: its exact update if it is in the inventory file, or else the latest one of the same Java version.
When you leave the project, the console goes back to the previous Java version.
It works by extending the prompt function: run it after the tools that customize the prompt.

## EXAMPLES

### EXAMPLE 1
```
Enable-JavaAutoSwitch
```

Enable the automatic switch in the current console.
Add this line to your PowerShell profile to enable it in every console.

### EXAMPLE 2
```
Set-Content .myjavarc 21
```

Use Java 21 in the project of the current directory.

## PARAMETERS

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

### None. You cannot pipe objects to Enable-JavaAutoSwitch.
## OUTPUTS

### System.Void. None.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Enable-JavaAutoSwitch.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Enable-JavaAutoSwitch.md)

