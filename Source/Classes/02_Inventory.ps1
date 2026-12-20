class Inventory {
    [string] $Path = (Join-Path -Path $HOME -ChildPath ".myjavamanager\inventory.json")
    [string] $Encoding = "UTF8"
    [InventoryEntry[]] $JavaEntries

    [InventoryEntry] GetJavaEntry([string] $Name) {

        <#
        .Description
        Get a Java entry from the inventory.
        #>

        # The first one, if the file was changed by hand and has the same name twice
        return $this.JavaEntries | Where-Object -Property Name -EQ $Name | Select-Object -First 1
    }

    [bool] JavaEntryExists([string] $Name) {

        <#
        .Description
        Test if a Java entry exists in the inventory.
        #>

        return $this.GetJavaEntry($Name).Count -gt 0
    }

    [void] AssertNewName([string] $Name) {

        <#
        .Description
        Refuse the name of an existing Java entry.
        #>

        if ($this.JavaEntryExists($Name)) {
            throw "Java entry `"$Name`" already exists. Use -CustomName <name> to add it with another name."
        }
    }

    [void] AddJavaEntry([string] $Name, [string] $Path) {

        <#
        .Description
        Add a Java entry to the inventory.
        #>

        $this.JavaEntries += New-Object -TypeName InventoryEntry -ArgumentList $Name, $Path
        Write-Debug -Message "Java entry `"$Name`" has been added to the inventory."
    }

    [void] RemoveJavaEntry([string] $Name) {

        <#
        .Description
        Remove a Java entry from the inventory.
        #>

        # @() keeps an empty array (instead of $null) when the last entry is removed
        $this.JavaEntries = @($this.JavaEntries | Where-Object -Property Name -NE $Name)
        Write-Debug -Message "Java entry `"$Name`" has been removed from the inventory."
    }

    [System.IDisposable] Lock() {

        <#
        .Description
        Prevent the other consoles from changing the inventory file, until the returned object is disposed.
        Lock before reading the file, then change and save it: otherwise the changes of another console would be lost.
        #>

        New-Item -Path (Split-Path -Path $this.Path -Parent) -ItemType Directory -Force -Confirm:$false -ErrorAction Stop | Out-Null
        $Deadline = [datetime]::UtcNow.AddSeconds(10)
        while ($true) {
            try {
                return [System.IO.File]::Open("$($this.Path).lock", "OpenOrCreate", "ReadWrite", "None")
            }
            catch {
                if ([datetime]::UtcNow -gt $Deadline) {
                    throw "Cannot change the inventory file `"{0}`", which may be in use by another console: {1}" -f $this.Path, $_.Exception.Message
                }
                Start-Sleep -Milliseconds 50
            }
        }
        throw "Unreachable"  # A method must not end without a return value
    }

    [void] ReadFile() {

        <#
        .Description
        Read Java entries from inventory file. There is no entry when the file does not exist.
        #>

        $this.JavaEntries = @()
        if (-not (Test-Path -LiteralPath $this.Path -PathType Leaf)) {
            Write-Debug -Message "The inventory file does not exist."
            return
        }

        try {
            # Not Get-Content: the file could not be replaced by another console while it is read
            $Reader = [System.IO.StreamReader]::new([System.IO.File]::Open($this.Path, "Open", "Read", "ReadWrite, Delete"), [System.Text.Encoding]::UTF8)
            $Items = try { $Reader.ReadToEnd() | ConvertFrom-Json } finally { $Reader.Dispose() }
        }
        catch {
            throw "Cannot read the inventory file `"{0}`": {1}" -f $this.Path, $_.Exception.Message
        }

        # Add JavaEntry objects to JavaEntries array
        # Skip null or incomplete items (e.g. "[null]" written by older versions when the last entry was removed)
        foreach ($Item in $Items) {
            if ($null -eq $Item -or -not $Item.Name -or -not $Item.Path) {
                Write-Debug -Message "Skipping invalid item in the inventory file."
                continue
            }
            $this.AddJavaEntry($Item.Name, $Item.Path)
        }

        Write-Debug -Message "The inventory file has been read."
    }

    [void] SaveFile() {

        <#
        .Description
        Save inventory in file.
        #>

        # Filter out nulls so an empty inventory is saved as "[]" and not "[null]"
        $Content = ConvertTo-Json -InputObject @($this.JavaEntries | Where-Object -FilterScript { $null -ne $_ })
        try {
            New-Item -Path (Split-Path -Path $this.Path -Parent) -ItemType Directory -Force -Confirm:$false -ErrorAction Stop | Out-Null
            # Replace the file at once: another console never reads a part of it
            $NewFile = "$($this.Path).new"
            Set-Content -LiteralPath $NewFile -Value $Content -Encoding $this.Encoding -Confirm:$false -ErrorAction Stop
            if (Test-Path -LiteralPath $this.Path) { [System.IO.File]::Replace($NewFile, $this.Path, [NullString]::Value) }
            else { [System.IO.File]::Move($NewFile, $this.Path) }
        }
        catch {
            throw "Cannot save the inventory file `"{0}`": {1}" -f $this.Path, $_.Exception.Message
        }

        Write-Debug -Message "The inventory file has been saved."
    }
}
