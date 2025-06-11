# Calculate SHA256 hash for the MSI installer
$msiPath = ".\msi\CangjieInstaller.msi"

Write-Host "Calculating SHA256 hash for $msiPath..."
$hash = Get-FileHash -Path $msiPath -Algorithm SHA256
Write-Host "SHA256: $($hash.Hash)"

# Extract ProductCode from MSI
Write-Host "`nExtracting ProductCode from MSI..."
try {
    $installer = New-Object -ComObject WindowsInstaller.Installer
    $database = $installer.OpenDatabase($msiPath, 0)
    $view = $database.OpenView("SELECT `Value` FROM `Property` WHERE `Property` = 'ProductCode'")
    $view.Execute()
    $record = $view.Fetch()
    
    if ($record) {
        $productCode = $record.StringData(1)
        Write-Host "ProductCode: $productCode"
    } else {
        Write-Host "ProductCode not found in the MSI."
    }
} catch {
    Write-Host "Error extracting ProductCode: $_"
}

Write-Host "`nUpdate these values in the installer manifest file at:`nmanifests\c\Cangjie\CangjieInstaller\<version_number>\Cangjie.CangjieInstaller.installer.yaml"
