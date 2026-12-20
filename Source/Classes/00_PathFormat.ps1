class PathFormat {
    static [string] NormalizePath([string] $Path) {

        <#
        .Description
        Format a given string to a normalized path.
        #>

        return [System.IO.Path]::GetFullPath($Path).TrimEnd([System.IO.Path]::DirectorySeparatorChar)
    }
}
