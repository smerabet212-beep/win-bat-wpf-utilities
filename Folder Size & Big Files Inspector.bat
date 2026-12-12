<# :
@echo off
set "SCRIPT_PATH=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:SCRIPT_PATH))"
exit /b
#>

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

function Format-Bytes([long]$Bytes) {
    if ($Bytes -ge 1TB) { return "{0:N2} TB" -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return "{0:N2} GB" -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return "{0:N1} MB" -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return "{0:N0} KB" -f ($Bytes / 1KB) }
    return "$Bytes B"
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Folder Size &amp; Big Files Inspector"
        Height="660" Width="960" MinHeight="500" MinWidth="760"
        WindowStartupLocation="CenterScreen"
        Background="#0B1120" Foreground="#F8FAFC" FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <Style x:Key="CardBtn" TargetType="Button">
            <Setter Property="Background" Value="#162032"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="BorderBrush" Value="#2A3A52"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#22314A"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#3B5278"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2C4061"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="AccentBtn" TargetType="Button" BasedOn="{StaticResource CardBtn}">
            <Setter Property="Background" Value="#3B82F6"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="BorderBrush" Value="#60A5FA"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2563EB"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1D4ED8"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="ModeToggle" TargetType="RadioButton">
            <Setter Property="Foreground" Value="#CBD5E1"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="RadioButton">
                        <Border x:Name="Pill" Background="#162032" BorderBrush="#2A3A52"
                                BorderThickness="1" CornerRadius="8" Padding="11,6" Margin="0,0,8,0">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Pill" Property="Background" Value="#1E2B42"/>
                            </Trigger>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Pill" Property="Background" Value="#1D4ED8"/>
                                <Setter TargetName="Pill" Property="BorderBrush" Value="#60A5FA"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="ModernInput" TargetType="TextBox">
            <Setter Property="Background" Value="#11192B"/>
            <Setter Property="Foreground" Value="#F8FAFC"/>
            <Setter Property="BorderBrush" Value="#2A3A52"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="10,7"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TextBox">
                        <Border x:Name="BoxBd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="BoxBd" Property="BorderBrush" Value="#3E567A"/>
                            </Trigger>
                            <Trigger Property="IsKeyboardFocused" Value="True">
                                <Setter TargetName="BoxBd" Property="BorderBrush" Value="#3B82F6"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="RowStyle" TargetType="ListViewItem">
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="Padding" Value="4,6"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ListViewItem">
                        <Border x:Name="RowBd" Background="{TemplateBinding Background}"
                                BorderBrush="#1C283D" BorderThickness="0,0,0,1"
                                CornerRadius="6" Margin="0,1" Padding="{TemplateBinding Padding}">
                            <GridViewRowPresenter Content="{TemplateBinding Content}"
                                                  Columns="{TemplateBinding GridView.ColumnCollection}"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="RowBd" Property="Background" Value="#1B2840"/>
                            </Trigger>
                            <Trigger Property="IsSelected" Value="True">
                                <Setter TargetName="RowBd" Property="Background" Value="#22385E"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <Border Grid.Row="0" Background="#11192B" BorderBrush="#23324B" BorderThickness="1"
                CornerRadius="12" Padding="14,12" Margin="0,0,0,10">
            <DockPanel LastChildFill="True">
                <StackPanel Orientation="Horizontal" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="12,0,0,0">
                    <Button Name="btnOpenLocation" Style="{StaticResource CardBtn}" Content="Open in Explorer" Margin="0,0,8,0"/>
                    <Button Name="btnCopyPath" Style="{StaticResource CardBtn}" Content="Copy Path"/>
                </StackPanel>
                <StackPanel DockPanel.Dock="Left" VerticalAlignment="Center">
                    <TextBlock Text="Folder Size &amp; Big Files Inspector" FontSize="19" FontWeight="Bold" Foreground="#F8FAFC" TextTrimming="CharacterEllipsis"/>
                    <TextBlock Text="Rank space-heavy subfolders and large files — no admin required on startup."
                               FontSize="12" Foreground="#94A3B8" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
                </StackPanel>
            </DockPanel>
        </Border>

        <Grid Grid.Row="1" Margin="0,0,0,10">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>

            <TextBox Name="txtFolderPath" Grid.Column="0" Style="{StaticResource ModernInput}" Margin="0,0,8,0"/>
            <Button Name="btnBrowse" Grid.Column="1" Style="{StaticResource CardBtn}" Content="Browse..." Margin="0,0,8,0"/>
            <Button Name="btnScan" Grid.Column="2" Style="{StaticResource AccentBtn}" Content="Scan Folder"/>
        </Grid>

        <DockPanel Grid.Row="2" Margin="0,0,0,10" LastChildFill="False">
            <StackPanel Orientation="Horizontal" DockPanel.Dock="Left" VerticalAlignment="Center">
                <RadioButton Name="rbSubfolders" Style="{StaticResource ModeToggle}" Content="Top Subfolders" IsChecked="True"/>
                <RadioButton Name="rbBigFiles" Style="{StaticResource ModeToggle}" Content="Largest Files" Margin="0,0,12,0"/>

                <TextBlock Text="Min MB:" Foreground="#94A3B8" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <TextBox Name="txtMinMb" Text="0" Width="62" Style="{StaticResource ModernInput}"/>
            </StackPanel>

            <Border DockPanel.Dock="Right" Background="#11192B" BorderBrush="#23324B"
                    BorderThickness="1" CornerRadius="8" Padding="10,6" VerticalAlignment="Center">
                <TextBlock Name="lblSummary" Text="Total scanned: 0 B"
                           Foreground="#93C5FD" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
            </Border>
        </DockPanel>

        <Border Grid.Row="3" Background="#11192B" BorderBrush="#23324B" BorderThickness="1"
                CornerRadius="12" Padding="10" Margin="0,0,0,10">
            <ListView Name="lvResults" Background="Transparent" BorderThickness="0"
                      ItemContainerStyle="{StaticResource RowStyle}">
                <ListView.View>
                    <GridView>
                        <GridViewColumn Header="Name" Width="215">
                            <GridViewColumn.CellTemplate>
                                <DataTemplate>
                                    <TextBlock Text="{Binding Name}" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
                                </DataTemplate>
                            </GridViewColumn.CellTemplate>
                        </GridViewColumn>

                        <GridViewColumn Header="Size" Width="100">
                            <GridViewColumn.CellTemplate>
                                <DataTemplate>
                                    <TextBlock Text="{Binding SizeText}" Foreground="#93C5FD" FontWeight="SemiBold"/>
                                </DataTemplate>
                            </GridViewColumn.CellTemplate>
                        </GridViewColumn>

                        <GridViewColumn Header="Share" Width="125">
                            <GridViewColumn.CellTemplate>
                                <DataTemplate>
                                    <Grid VerticalAlignment="Center" Margin="0,0,8,0">
                                        <ProgressBar Value="{Binding SharePct}" Minimum="0" Maximum="100"
                                                     Height="16" Background="#1B2840" BorderThickness="0"
                                                     Foreground="#2563EB"/>
                                        <TextBlock Text="{Binding ShareText}" HorizontalAlignment="Center"
                                                   VerticalAlignment="Center" FontSize="11" FontWeight="SemiBold"
                                                   Foreground="#F8FAFC"/>
                                    </Grid>
                                </DataTemplate>
                            </GridViewColumn.CellTemplate>
                        </GridViewColumn>

                        <GridViewColumn Header="Path" Width="445">
                            <GridViewColumn.CellTemplate>
                                <DataTemplate>
                                    <TextBlock Text="{Binding FullPath}" Foreground="#94A3B8"
                                               FontFamily="Consolas" FontSize="12" TextTrimming="CharacterEllipsis"/>
                                </DataTemplate>
                            </GridViewColumn.CellTemplate>
                        </GridViewColumn>
                    </GridView>
                </ListView.View>
            </ListView>
        </Border>

        <Border Grid.Row="4" Background="#11192B" BorderBrush="#23324B" BorderThickness="1"
                CornerRadius="8" Padding="12,8">
            <TextBlock Name="txtStatus" FontSize="12" Foreground="#CBD5E1" Text="Ready. Click Scan Folder or Browse..."/>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$btnOpenLocation = $window.FindName("btnOpenLocation")
$btnCopyPath     = $window.FindName("btnCopyPath")
$txtFolderPath   = $window.FindName("txtFolderPath")
$btnBrowse       = $window.FindName("btnBrowse")
$btnScan         = $window.FindName("btnScan")
$rbSubfolders    = $window.FindName("rbSubfolders")
$rbBigFiles      = $window.FindName("rbBigFiles")
$txtMinMb        = $window.FindName("txtMinMb")
$lblSummary      = $window.FindName("lblSummary")
$lvResults       = $window.FindName("lvResults")
$txtStatus       = $window.FindName("txtStatus")

$defaultDownloads = Join-Path ([Environment]::GetFolderPath("UserProfile")) "Downloads"
$txtFolderPath.Text = if (Test-Path -LiteralPath $defaultDownloads) { $defaultDownloads } else { "D:\" }

$script:ScanData = $null

function Set-Status([string]$Msg) {
    $txtStatus.Text = "[$(Get-Date -Format 'HH:mm:ss')] $Msg"
}

function Flush-Ui {
    $frame = New-Object System.Windows.Threading.DispatcherFrame
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvoke(
        [System.Windows.Threading.DispatcherPriority]::Background,
        [System.Windows.Threading.DispatcherOperationCallback]{
            param($f)
            $f.Continue = $false
            return $null
        },
        $frame
    ) | Out-Null
    [System.Windows.Threading.Dispatcher]::PushFrame($frame)
}

function Apply-ViewFilter {
    if (-not $script:ScanData) { return }

    $minMb = 0.0
    [double]::TryParse($txtMinMb.Text.Trim(), [ref]$minMb) | Out-Null
    $minBytes = [long]([Math]::Max(0.0, $minMb) * 1MB)

    $total = [long]$script:ScanData.TotalBytes
    $sourceItems = if ($rbBigFiles.IsChecked) { $script:ScanData.Files } else { $script:ScanData.Subfolders }

    $rows = @(
        $sourceItems |
            Where-Object { [long]$_.Bytes -ge $minBytes } |
            Sort-Object -Property @{ Expression = { [long]$_.Bytes } } -Descending |
            Select-Object -First 250 |
            ForEach-Object {
                $b = [long]$_.Bytes
                $rawPct = if ($total -gt 0) { ($b / $total) * 100.0 } else { 0.0 }
                $pct = "{0:N1}%" -f $rawPct
                [PSCustomObject]@{
                    Name      = [string]$_.Name
                    Bytes     = $b
                    SizeText  = Format-Bytes $b
                    SharePct  = [double][Math]::Min(100.0, [Math]::Max(0.0, $rawPct))
                    ShareText = $pct
                    FullPath  = [string]$_.FullPath
                }
            }
    )

    $lvResults.ItemsSource = $rows
    $lblSummary.Text = "Total scanned: $(Format-Bytes $total)  |  Showing: $($rows.Count)"
}

function Start-FolderScan {
    $targetPath = $txtFolderPath.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($targetPath) -or -not (Test-Path -LiteralPath $targetPath)) {
        Set-Status "Folder path does not exist: $targetPath"
        return
    }

    $btnScan.IsEnabled   = $false
    $btnBrowse.IsEnabled = $false
    Set-Status "Scanning '$targetPath'..."
    Flush-Ui

    $totalBytes   = [long]0
    $fileList     = New-Object System.Collections.Generic.List[object]
    $folderTotals = @{}

    $topDirs = @()
    try {
        $topDirs = @([System.IO.Directory]::GetDirectories($targetPath))
    } catch {}

    foreach ($d in $topDirs) {
        $folderTotals[[string]$d] = [long]0
    }

    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push([string]$targetPath)

    $foldersScanned = 0
    $filesScanned   = 0

    while ($stack.Count -gt 0) {
        $currentDir = [string]$stack.Pop()
        $foldersScanned++

        $subDirs = @()
        try {
            $subDirs = @([System.IO.Directory]::GetDirectories($currentDir))
        } catch {}

        foreach ($sd in $subDirs) {
            $stack.Push([string]$sd)
        }

        $files = @()
        try {
            $files = @([System.IO.Directory]::GetFiles($currentDir))
        } catch {}

        foreach ($f in $files) {
            try {
                $fi = New-Object System.IO.FileInfo([string]$f)
                $len = [long]$fi.Length
                $totalBytes = [long]($totalBytes + $len)
                $filesScanned++

                $fileList.Add([PSCustomObject]@{
                    Name     = [string]$fi.Name
                    Bytes    = $len
                    FullPath = [string]$fi.FullName
                })

                foreach ($top in $topDirs) {
                    $topStr = [string]$top
                    $prefix = $topStr.TrimEnd('\') + '\'
                    if ($fi.FullName.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                        $folderTotals[$topStr] = [long]([long]$folderTotals[$topStr] + $len)
                        break
                    }
                }
            } catch {}
        }

        if (($foldersScanned % 25) -eq 0) {
            Set-Status "Scanning... $foldersScanned folders, $filesScanned files ($(Format-Bytes $totalBytes))"
            Flush-Ui
        }
    }

    $subList = New-Object System.Collections.Generic.List[object]
    foreach ($key in $folderTotals.Keys) {
        $subList.Add([PSCustomObject]@{
            Name     = [string][System.IO.Path]::GetFileName([string]$key)
            Bytes    = [long]$folderTotals[$key]
            FullPath = [string]$key
        })
    }

    $script:ScanData = [PSCustomObject]@{
        TotalBytes = [long]$totalBytes
        Subfolders = $subList
        Files      = $fileList
    }

    $btnScan.IsEnabled   = $true
    $btnBrowse.IsEnabled = $true
    Apply-ViewFilter
    Set-Status "Scan complete ($foldersScanned folders, $filesScanned files)."
}

$btnBrowse.Add_Click({
    $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
    $fbd.Description = "Select a folder or drive to inspect"
    if (Test-Path -LiteralPath $txtFolderPath.Text.Trim()) {
        $fbd.SelectedPath = $txtFolderPath.Text.Trim()
    }
    if ($fbd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtFolderPath.Text = $fbd.SelectedPath
        Start-FolderScan
    }
})

$btnScan.Add_Click({ Start-FolderScan })
$rbSubfolders.Add_Click({ Apply-ViewFilter })
$rbBigFiles.Add_Click({ Apply-ViewFilter })
$txtMinMb.Add_TextChanged({ Apply-ViewFilter })

$btnCopyPath.Add_Click({
    $sel = $lvResults.SelectedItem
    if (-not $sel) {
        Set-Status "Select a row first."
        return
    }
    [System.Windows.Clipboard]::SetText([string]$sel.FullPath)
    Set-Status "Copied path: $($sel.FullPath)"
})

$btnOpenLocation.Add_Click({
    $sel = $lvResults.SelectedItem
    if (-not $sel) {
        Set-Status "Select a row first."
        return
    }
    if (Test-Path -LiteralPath $sel.FullPath -PathType Leaf) {
        Start-Process -FilePath "explorer.exe" -ArgumentList "/select,`"$($sel.FullPath)`""
    } elseif (Test-Path -LiteralPath $sel.FullPath) {
        Start-Process -FilePath "explorer.exe" -ArgumentList "`"$($sel.FullPath)`""
    }
})

$lvResults.Add_MouseDoubleClick({
    $sel = $lvResults.SelectedItem
    if ($sel -and (Test-Path -LiteralPath $sel.FullPath)) {
        if (Test-Path -LiteralPath $sel.FullPath -PathType Leaf) {
            Start-Process -FilePath "explorer.exe" -ArgumentList "/select,`"$($sel.FullPath)`""
        } else {
            Start-Process -FilePath "explorer.exe" -ArgumentList "`"$($sel.FullPath)`""
        }
    }
})

[void]$window.ShowDialog()