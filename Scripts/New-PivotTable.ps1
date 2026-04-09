function New-PivotTable {
    param (
        [Parameter(Mandatory=$true)]
        [object]$Workbook,

        [Parameter(Mandatory=$true)]
        [string]$SourceSheetName,

        [Parameter(Mandatory=$true)]
        [string]$PivotTableName,

        [string]$PivotSheetName = "Summary"
    )

    # Get the source worksheet
    $sourceSheet = $Workbook.Worksheets.Item($SourceSheetName)

    # Add a new worksheet for the pivot table
    $pivotSheet = $Workbook.Worksheets.Add()
    $pivotSheet.Name = $PivotSheetName

    # Define the source range for the pivot table
    $lastRow = $sourceSheet.Cells($sourceSheet.Rows.Count, 1).End(-4162).Row
    $lastCol = $sourceSheet.Cells(1, $sourceSheet.Columns.Count).End(-4159).Column
    $sourceRange = $sourceSheet.Range("A1", $sourceSheet.Cells($lastRow, $lastCol))

    # Create the pivot table
    $pivotTableRange = $pivotSheet.Cells(1, 1)
    $pivotTable = $Workbook.PivotTableWizard(
        [Microsoft.Office.Interop.Excel.XlPivotTableSourceType]::xlDatabase,
        $sourceRange,
        $pivotTableRange,
        $PivotTableName
    )

    # Return the pivot table object
    return $pivotTable
}
. (Join-Path $PSScriptRoot "Export-Excel.ps1")
# Example usage
$workbook = Export-Excel -FilePath "./output1.xlsx" -Data $data
$pivotTable = New-PivotTable -Workbook $workbook -SourceSheetName "Sheet1" -PivotTableName "MyPivotTable"

# Now you can manipulate the pivot table object in other functions
