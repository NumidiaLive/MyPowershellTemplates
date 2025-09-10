function Export-Excel {
    param (
        [Parameter(Mandatory=$true)]
        [string]$FilePath,

        [Parameter(Mandatory=$true)]
        [array]$Data
    )

    # Create an Excel application object
    $excel = New-Object -ComObject Excel.Application
    $excel.Visible = $false
    $excel.DisplayAlerts = $false

    # Add a new workbook
    $workbook = $excel.Workbooks.Add()
    $worksheet = $workbook.Worksheets.Item(1)

    # Populate the worksheet with data
    for ($row = 0; $row -lt $Data.Length; $row++) {
        for ($col = 0; $col -lt $Data[$row].Length; $col++) {
            $worksheet.Cells.Item($row + 1, $col + 1) = $Data[$row][$col]
        }
    }

    # Save the workbook to the specified file path
    $workbook.SaveAs($FilePath)

    # Return the workbook object
    return $workbook
}

# Example usage
$data = @(
    @("Name", "Age", "City"),
    @("John", 30, "New York"),
    @("Jane", 25, "Los Angeles"),
    @("Mike", 35, "Chicago")
)

# $workbook = Export-Excel -FilePath "C:\code\output.xlsx" -Data $data

# Now you can manipulate the workbook object in other functions
