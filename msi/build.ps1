# Make sure WiX tools are installed or in PATH

# Function to find WiX toolset
function Find-WiXTools {
    param (
        [string]$CustomWixPath
    )
    
    # Check if a custom path was provided
    if ($CustomWixPath -and (Test-Path "$CustomWixPath\candle.exe") -and (Test-Path "$CustomWixPath\light.exe")) {
        return $CustomWixPath
    }
    
    # Check if WiX tools are in PATH
    if (Get-Command "candle.exe" -ErrorAction SilentlyContinue) {
        $candlePath = (Get-Command "candle.exe").Source
        return [System.IO.Path]::GetDirectoryName($candlePath)
    }
    
    # Check common installation paths
    $wixPaths = @(
        "C:\Program Files\WiX Toolset v3.11\bin",
        "C:\Program Files (x86)\WiX Toolset v3.11\bin",
        "C:\Program Files\WiX Toolset v3.14\bin",
        "C:\Program Files (x86)\WiX Toolset v3.14\bin"
    )
    
    foreach ($path in $wixPaths) {
        if (Test-Path "$path\candle.exe") {
            return $path
        }
    }
    
    return $null
}

# First, download and extract the Cangjie ZIP
$zipName = "Cangjie-0.53.18-windows_x64.zip"
$url = "https://cangjie-lang.cn/v1/files/auth/downLoad?nsId=142267&fileName=Cangjie-0.53.18-windows_x64.zip&objectKey=67a2c8a26a75297d1cdc1d4e"
$workDir = $PSScriptRoot
$tempDir = Join-Path $workDir "temp"
$zipPath = Join-Path $tempDir $zipName

# Create temp directory if it doesn't exist
if (-not (Test-Path $tempDir)) {
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
}

# Write-Host "Downloading Cangjie ZIP file..."
# Invoke-WebRequest -Uri $url -OutFile $zipPath

# Write-Host "Extracting ZIP file..."
# Expand-Archive -Path $zipPath -DestinationPath $tempDir -Force

Write-Host "Download and extraction complete."

# Create a temporary directory for the actual Cangjie files
$cangjieFilesPath = Join-Path $tempDir "cangjie"
if (-not (Test-Path $cangjieFilesPath)) {
    # Check if files are directly in temp folder instead of a subdirectory
    if (Test-Path "$tempDir\envsetup.bat") {
        $cangjieFilesPath = $tempDir
    } else {
        # Try to find the actual directory by looking for envsetup.bat
        $envSetupFile = Get-ChildItem -Path $tempDir -Filter "envsetup.bat" -Recurse | Select-Object -First 1
        if ($envSetupFile) {
            $cangjieFilesPath = $envSetupFile.DirectoryName
        } else {
            Write-Error "Failed to locate Cangjie files in the extracted content."
            exit 1
        }
    }
}

Write-Host "Building Cangjie MSI installer..."

# Get file version from zip name
$version = $zipName -replace 'Cangjie-', '' -replace '-windows_x64.zip', ''

# Read existing wxs file to ps object
$wxsFilePath = ".\CangjieInstaller.template.wxs"
$wxsContent = Get-Content -Path $wxsFilePath -Raw
$wxsXml = [xml]$wxsContent
$wxsXml.Wix.Product.SetAttribute("Version", $version)

# Add namespace manager to correctly navigate the XML
$ns = New-Object System.Xml.XmlNamespaceManager($wxsXml.NameTable)
$ns.AddNamespace("wix", "http://schemas.microsoft.com/wix/2006/wi")

# Dynamically discover directory structure
$dirMapping = @{"INSTALLFOLDER" = ""}
$directories = Get-ChildItem -Path $cangjieFilesPath -Directory -Recurse

# Build directory mapping
foreach ($dir in $directories) {
    # Get the relative path from cangjie files path
    $relativePath = $dir.FullName.Substring($cangjieFilesPath.Length).TrimStart('\')
    # Create sanitized ID from path
    $dirId = ($relativePath -replace '\\', '_' -replace '[^a-zA-Z0-9_]', '') + "Dir"
    # Add to mapping
    $dirMapping[$dirId] = $relativePath
}

# Before processing components, first dynamically create directory structure in XML
# Find DirectoryRef node for INSTALLFOLDER
$directoryRef = $wxsXml.SelectSingleNode("//wix:DirectoryRef[@Id='INSTALLFOLDER']", $ns)

# Clear existing directories
$directoryRef.RemoveAll()

# Set required ID attribute if it's missing
if (!$directoryRef.HasAttribute("Id")) {
    $directoryRef.SetAttribute("Id", "INSTALLFOLDER")
}

function Get-RelativePath {
    param (
        [string]$From,
        [string]$To
    )
    # Make sure paths don't end with a backslash
    $From = $From.TrimEnd('\')
    $To = $To.TrimEnd('\')
    
    # Handle case sensitivity
    $From = $From.ToLower()
    $To = $To.ToLower()
    
    # Split paths into components
    $fromParts = $From.Split('\')
    $toParts = $To.Split('\')
    
    # Find common root
    $commonLength = 0
    for ($i = 0; $i -lt [Math]::Min($fromParts.Length, $toParts.Length); $i++) {
        if ($fromParts[$i] -eq $toParts[$i]) {
            $commonLength++
        } else {
            break
        }
    }
    
    # Build relative path
    $relativePath = ""
    
    # Add ".." for each directory level we need to go up
    for ($i = $commonLength; $i -lt $fromParts.Length; $i++) {
        $relativePath += ".."
        if ($i -lt $fromParts.Length - 1) {
            $relativePath += "\"
        }
    }
    
    # Add the path from common directory to target
    for ($i = $commonLength; $i -lt $toParts.Length; $i++) {
        if ($relativePath -ne "" -and !$relativePath.EndsWith("\")) {
            $relativePath += "\"
        }
        $relativePath += $toParts[$i]
    }
    
    return ".\"+$relativePath
}

# Build directory tree recursively
function Add-DirectoryToWxs {
    param (
        [Parameter(Mandatory=$true)]
        [xml]$wxsDoc,
        
        [Parameter(Mandatory=$true)]
        [System.Xml.XmlElement]$parentElement,
        
        [Parameter(Mandatory=$true)]
        [string]$directoryPath,
        
        [Parameter(Mandatory=$false)]
        [string]$relativePath = "",
        
        [Parameter(Mandatory=$true)]
        [hashtable]$dirMap
    )
    
    # Get subdirectories
    $subdirs = Get-ChildItem -Path $directoryPath -Directory
    
    foreach ($subdir in $subdirs) {
        $subRelativePath = if ($relativePath) {
            Join-Path $relativePath $subdir.Name
        } else {
            $subdir.Name
        }
        
        $dirId = ($subRelativePath -replace '\\', '_' -replace '[^a-zA-Z0-9_]', '') + "Dir"
        
        # Create directory element
        $dirElement = $wxsDoc.CreateElement("Directory", "http://schemas.microsoft.com/wix/2006/wi")
        $dirElement.SetAttribute("Id", $dirId)
        $dirElement.SetAttribute("Name", $subdir.Name)
        
        # Add directory to parent element
        $parentElement.AppendChild($dirElement)
        
        # Process subdirectories recursively
        Add-DirectoryToWxs -wxsDoc $wxsDoc -parentElement $dirElement -directoryPath $subdir.FullName -relativePath $subRelativePath -dirMap $dirMap
    }
}

# Start building directory structure from INSTALLFOLDER
Add-DirectoryToWxs -wxsDoc $wxsXml -parentElement $directoryRef -directoryPath $cangjieFilesPath -relativePath "" -dirMap $dirMapping

# Clear existing components while preserving component structure
$componentGroup = $wxsXml.SelectSingleNode("//wix:ComponentGroup[@Id='ProductComponents']", $ns)
$componentGroup.RemoveAll()

# Set required ID attribute if it's missing
if (!$componentGroup.HasAttribute("Id")) {
    $componentGroup.SetAttribute("Id", "ProductComponents")
}

# First add the root files component
$rootComponent = $wxsXml.CreateElement("Component", "http://schemas.microsoft.com/wix/2006/wi")
$rootComponent.SetAttribute("Id", "CangjieRootFiles")
$rootComponent.SetAttribute("Guid", [guid]::NewGuid().ToString('D'))
$rootComponent.SetAttribute("Directory", "INSTALLFOLDER")

# Add the environment setup files
$rootFiles = @("envsetup.bat", "envsetup.ps1", "envsetup.sh")
$isFirst = $true

# When creating the XML elements, use absolute paths
foreach ($fileName in $rootFiles) {
    $filePath = Join-Path $cangjieFilesPath $fileName
    if (Test-Path $filePath) {
        $fileElement = $wxsXml.CreateElement("File", "http://schemas.microsoft.com/wix/2006/wi")
        $fileId = $fileName -replace '[^a-zA-Z0-9]', '_'
        $fileElement.SetAttribute("Id", $fileId)
        $fileElement.SetAttribute("Source", (Get-RelativePath -From $workDir -To $filePath))
        if ($isFirst) {
            $fileElement.SetAttribute("KeyPath", "yes")
            $isFirst = $false
        }
        $rootComponent.AppendChild($fileElement)
    }
}
$componentGroup.AppendChild($rootComponent)

# Update component processing to use new directory structure
foreach ($dirEntry in $dirMapping.GetEnumerator()) {
    $dirId = $dirEntry.Key
    $relativePath = $dirEntry.Value
    
    # Skip the root folder as we already processed it
    if ($dirId -eq "INSTALLFOLDER") { continue }
    
    $fullDirPath = if ($relativePath) { Join-Path $cangjieFilesPath $relativePath } else { $cangjieFilesPath }
    
    # Create component for this directory
    $dirComponent = $wxsXml.CreateElement("Component", "http://schemas.microsoft.com/wix/2006/wi")
    $dirComponent.SetAttribute("Id", "Id"+[guid]::NewGuid().ToString('N'))
    $dirComponent.SetAttribute("Guid", [guid]::NewGuid().ToString('D'))
    $dirComponent.SetAttribute("Directory", $dirId)
    
    # Get all files in this directory (non-recursive)
    $dirFiles = Get-ChildItem -Path $fullDirPath -File
    $hasFiles = $false
    $keyPathSet = $false  # Track if we've set a KeyPath already
    
    foreach ($file in $dirFiles) {
        $hasFiles = $true
        $fileElement = $wxsXml.CreateElement("File", "http://schemas.microsoft.com/wix/2006/wi")
        $fileElement.SetAttribute("Id", "Id"+[guid]::NewGuid().ToString('N'))
        $fileElement.SetAttribute("Source", (Get-RelativePath -From $workDir -To $file.FullName))
        
        # Only set the KeyPath attribute for the first file in the component
        if (!$keyPathSet) {
            $fileElement.SetAttribute("KeyPath", "yes")
            $keyPathSet = $true
        }
        
        $dirComponent.AppendChild($fileElement)
    }
    
    # If no files found, add CreateFolder element
    if (!$hasFiles) {
        $createFolder = $wxsXml.CreateElement("CreateFolder", "http://schemas.microsoft.com/wix/2006/wi")
        $dirComponent.AppendChild($createFolder)
    }
    
    $componentGroup.AppendChild($dirComponent)
}
$outputWxsFile = Resolve-Path ".\CangjieInstaller.wxs"
# Save the modified wxs file
$wxsXml.Save($outputWxsFile)

function Test-WiXInstalled {
    try {
        $null = Get-Command heat.exe -ErrorAction Stop
        return $true
    }
    catch {
        return $false
    }
}

# If WiX is not installed, try to find it or install it
if (-Not (Test-WiXInstalled)) {
    Write-Host "WiX Toolset not found in PATH."
    
    # Look for common WiX installation paths
    $wixPaths = @(
        "C:\Program Files (x86)\WiX Toolset v3.11\bin",
        "C:\Program Files\WiX Toolset v3.11\bin",
        "C:\Program Files (x86)\WiX Toolset v3.14\bin",
        "C:\Program Files\WiX Toolset v3.14\bin"
    )
    
    $wixPath = $null
    foreach ($path in $wixPaths) {
        if (Test-Path (Join-Path $path "heat.exe")) {
            $wixPath = $path
            break
        }
    }
    
    if ($wixPath) {
        Write-Host "WiX Toolset found at $wixPath. Adding to PATH."
        $env:PATH = "$wixPath;$env:PATH"
    }
    else {
        Write-Host "WiX Toolset not found. Attempting to download and install..."
        $wixInstallerUrl = "https://github.com/wixtoolset/wix3/releases/download/wix3112rtm/wix311.exe"
        $wixInstaller = Join-Path $env:TEMP "wix311.exe"
        
        Invoke-WebRequest -Uri $wixInstallerUrl -OutFile $wixInstaller
        Start-Process -FilePath $wixInstaller -ArgumentList "/quiet" -Wait
        
        # Try to find the newly installed WiX
        foreach ($path in $wixPaths) {
            if (Test-Path (Join-Path $path "heat.exe")) {
                $wixPath = $path
                break
            }
        }
        
        if ($wixPath) {
            Write-Host "WiX Toolset installed at $wixPath. Adding to PATH."
            $env:PATH = "$wixPath;$env:PATH"
        }
        else {
            Write-Host "Failed to install WiX Toolset. Please install it manually from https://wixtoolset.org/releases/"
            exit 1
        }
    }
}

# Compile the WiX source file
candle.exe $outputWxsFile -ext WixUtilExtension

# Link the object file to create MSI
light.exe -ext WixUIExtension -ext WixUtilExtension CangjieInstaller.wixobj -o CangjieInstaller.msi

Write-Host "Build complete. MSI file created: CangjieInstaller.msi"
