function Test-FileChange {
    param (
        [string]$Source,
        [string]$Destination
    )

    # Get the list of files from source and destination
    $sourceFiles = Get-ChildItem -Path $Source -File
    $destinationFiles = Get-ChildItem -Path $Destination -File

    # Check if the number of files are different
    if ($sourceFiles.Count -ne $destinationFiles.Count) {
        return $true
    }

    # Compare each file
    foreach ($sourceFile in $sourceFiles) {
        $sourceFilePath = Join-Path -Path $Source -ChildPath $sourceFile.Name
        $destinationFilePath = Join-Path -Path $Destination -ChildPath $sourceFile.Name

        # Check if the destination file exists
        if (-not (Test-Path $destinationFilePath)) {
            return $true
        }

        # Compare hash values
        $sourceHash = Get-FileHash $sourceFilePath
        $destinationHash = Get-FileHash $destinationFilePath

        if ($sourceHash.Hash -ne $destinationHash.Hash) {
            return $true
        }
    }

    return $false
}


Test-FileChange -Source 'C:\New folder\Source\MyFolder' -Destination 'C:\New folder\Destination\MyFolder'