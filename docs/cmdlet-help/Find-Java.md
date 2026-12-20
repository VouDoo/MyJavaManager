---
external help file: MyJavaManager-help.xml
Module Name: MyJavaManager
online version: https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Find-Java.md
schema: 2.0.0
---

# Find-Java

## SYNOPSIS
Find the JDKs installed on the computer.

## SYNTAX

```
Find-Java [<CommonParameters>]
```

## DESCRIPTION
Find the JDKs (Java Development Kits) that are not in the inventory file, e.g.
installed with the installer of a vendor.
Nothing is added to the inventory file: pass them to Add-JavaEntry to do it.
The JDKs are searched in C:\Program Files, in the programs of the user, in ~\.jdks (IntelliJ IDEA) and in JAVA_HOME.

## EXAMPLES

### EXAMPLE 1
```
Find-Java
```

Name         Path
----         ----
jdk-17.0.1.0 C:\Program Files\Java\jdk-17
jdk-21.0.9.0 C:\Program Files\Eclipse Adoptium\jdk-21.0.9.10-hotspot

Find the JDKs installed on the computer.

### EXAMPLE 2
```
Find-Java | Add-JavaEntry
```

Add all of them to the inventory file.

## PARAMETERS

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### None. You cannot pipe objects to Find-Java.
## OUTPUTS

### System.Object. Objects with the path of each JDK, and a name for its Java entry.
## NOTES

## RELATED LINKS

[https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Find-Java.md](https://github.com/VouDoo/MyJavaManager/blob/main/docs/cmdlet-help/Find-Java.md)

