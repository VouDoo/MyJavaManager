---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Get-JavaEntry.md
schema: 2.0.0
---

# Get-JavaEntry

## SYNOPSIS
List your Java versions.

## SYNTAX

```
Get-JavaEntry [<CommonParameters>]
```

## DESCRIPTION
Get all the Java entries from the inventory file.
The InUse property tells which ones are the JAVA_HOME of the current console.

## EXAMPLES

### EXAMPLE 1
```
Get-JavaEntry
```

Name           Path                                                InUse
----           ----                                                -----
jdk-8.0.3120.7 C:\Users\user\.myjavamanager\packages\jdk8u312-b07  False
jdk-11.0.13.0  C:\Users\user\.myjavamanager\packages\jdk-11.0.13+8 False
jdk-17.0.1.0   C:\Users\user\.myjavamanager\packages\jdk-17.0.1+12  True
my_jdk         C:\Users\user\.myjavamanager\packages\jdk-17.0.1+12  True

Get all the Java entries from the inventory file.

## PARAMETERS

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### None. You cannot pipe objects to Get-JavaEntry.
## OUTPUTS

### System.Object. Array of Java entry objects, or nothing when the inventory is empty.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Get-JavaEntry.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Get-JavaEntry.md)

