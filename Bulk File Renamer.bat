<# :
@echo off
set "SCRIPT_PATH=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:SCRIPT_PATH))"
exit /b
#>

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Bulk File Renamer"
        Height="650" Width="1020" MinHeight="520" MinWidth="780"
        WindowStartupLocation="CenterScreen"
        Background="#F1F5F9" Foreground="#0F172A" FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <Style x:Key="PillButton" TargetType="Button">
            <Setter Property="Background" Value="#FFFFFF"/>
            <Setter Property="Foreground" Value="#1E293B"/>
            <Setter Property="BorderBrush" Value="#CBD5E1"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="13,7"/>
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
                                <Setter TargetName="Bd" Property="Background" Value="#E2E8F0"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#94A3B8"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#CBD5E1"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="PrimaryButton" TargetType="Button" BasedOn="{StaticResource PillButton}">
            <Setter Property="Background" Value="#2563EB"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="BorderBrush" Value="#2563EB"/>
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
                                <Setter TargetName="Bd" Property="Background" Value="#1D4ED8"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1E40AF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="20">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <DockPanel Grid.Row="0" Margin="0,0,0,12">
            <StackPanel DockPanel.Dock="Left" VerticalAlignment="Center">
                <TextBlock Text="Bulk File Renamer" FontSize="22" FontWeight="Bold" Foreground="#0F172A"/>
                <TextBlock Text="Preview batch pattern changes safely before renaming files in a folder."
                           FontSize="12" Foreground="#475569" Margin="0,2,0,0"/>
            </StackPanel>
            <Button Name="btnBrowse" DockPanel.Dock="Right" Style="{StaticResource PillButton}"
                    Content="Choose Folder..." VerticalAlignment="Center"/>
        </DockPanel>

        <!-- Folder & Pattern Controls Card -->
        <Border Grid.Row="1" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                CornerRadius="12" Padding="14" Margin="0,0,0,12">
            <StackPanel>
                <!-- Folder Path Row -->
                <Grid Margin="0,0,0,12">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock Grid.Column="0" Text="Folder:" FontWeight="SemiBold" VerticalAlignment="Center" Margin="0,0,8,0"/>
                    <TextBox Name="txtFolder" Grid.Column="1" Background="#F8FAFC" Foreground="#0F172A"
                             BorderBrush="#CBD5E1" BorderThickness="1" Padding="8,5" Margin="0,0,8,0"/>
                    <CheckBox Name="chkSubfolders" Grid.Column="2" Content="Include subfolders"
                              VerticalAlignment="Center" Foreground="#334155"/>
                </Grid>

                <!-- Pattern Options Row -->
                <WrapPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <CheckBox Name="chkDatePrefix" Content="Prefix date (YYYY-MM-DD_)" VerticalAlignment="Center" Margin="0,4,14,4"/>

                    <TextBlock Text="Replace:" VerticalAlignment="Center" FontWeight="SemiBold" Margin="0,4,6,4"/>
                    <TextBox Name="txtFind" Width="110" Background="#F8FAFC" BorderBrush="#CBD5E1" BorderThickness="1"
                             Padding="6,4" Margin="0,4,8,4" ToolTip="Text to find (use space for spaces)"/>

                    <TextBlock Text="With:" VerticalAlignment="Center" FontWeight="SemiBold" Margin="0,4,6,4"/>
                    <TextBox Name="txtReplace" Width="110" Background="#F8FAFC" BorderBrush="#CBD5E1" BorderThickness="1"
                             Padding="6,4" Margin="0,4,14,4" ToolTip="Replacement text"/>

                    <CheckBox Name="chkNumbering" Content="Add number" VerticalAlignment="Center" Margin="0,4,6,4"/>
                    <TextBox Name="txtStartNum" Width="45" Text="1" Background="#F8FAFC" BorderBrush="#CBD5E1"
                             BorderThickness="1" Padding="6,4" Margin="0,4,14,4" ToolTip="Starting number"/>

                    <Button Name="btnPreview" Style="{StaticResource PillButton}" Content="Refresh Preview" Margin="0,4,0,4"/>
                </WrapPanel>
            </StackPanel>
        </Border>

        <!-- Preview Table -->
        <Border Grid.Row="2" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                CornerRadius="12" Padding="8">
            <DataGrid Name="gridPreview" AutoGenerateColumns="False" IsReadOnly="True"
                      SelectionMode="Single" SelectionUnit="FullRow"
                      Background="#FFFFFF" Foreground="#0F172A" BorderThickness="0"
                      RowBackground="#FFFFFF" AlternatingRowBackground="#F8FAFC"
                      GridLinesVisibility="Horizontal" HorizontalGridLinesBrush="#E2E8F0"
                      HeadersVisibility="Column" RowHeight="28" ColumnHeaderHeight="32">
                <DataGrid.Columns>
                    <DataGridTextColumn Header="Current File Name" Binding="{Binding OldName}" Width="240"/>
                    <DataGridTextColumn Header="Preview New Name" Binding="{Binding NewName}" Width="260"/>
                    <DataGridTextColumn Header="Status" Binding="{Binding Status}" Width="140"/>
                    <DataGridTextColumn Header="Folder Path" Binding="{Binding Directory}" Width="*"/>
                </DataGrid.Columns>
            </DataGrid>
        </Border>

        <!-- Action Bar -->
        <DockPanel Grid.Row="3" Margin="0,12,0,10">
            <StackPanel DockPanel.Dock="Left" Orientation="Horizontal">
                <Button Name="btnApply" Style="{StaticResource PrimaryButton}" Content="Apply Renames" Margin="0,0,8,0"/>
                <Button Name="btnUndo" Style="{StaticResource PillButton}" Content="Undo Last Batch"/>
            </StackPanel>
            <TextBlock Name="txtSummary" DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="12" Foreground="#475569"
                       Text="Pick a folder to preview changes."/>
        </DockPanel>

        <!-- Status Strip -->
        <Border Grid.Row="4" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                CornerRadius="8" Padding="12,7">
            <TextBlock Name="txtStatus" FontSize="12" Foreground="#334155" TextTrimming="CharacterEllipsis"
                       Text="Ready — nothing changes on disk until you click Apply Renames."/>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$btnBrowse     = $window.FindName("btnBrowse")
$txtFolder     = $window.FindName("txtFolder")
$chkSubfolders = $window.FindName("chkSubfolders")
$chkDatePrefix = $window.FindName("chkDatePrefix")
$txtFind       = $window.FindName("txtFind")
$txtReplace    = $window.FindName("txtReplace")
$chkNumbering  = $window.FindName("chkNumbering")
$txtStartNum   = $window.FindName("txtStartNum")
$btnPreview    = $window.FindName("btnPreview")
$gridPreview   = $window.FindName("gridPreview")
$btnApply      = $window.FindName("btnApply")
$btnUndo       = $window.FindName("btnUndo")
$txtSummary    = $window.FindName("txtSummary")
$txtStatus     = $window.FindName("txtStatus")

$previewRows = [System.Collections.ObjectModel.ObservableCollection[PSObject]]::new()
$gridPreview.ItemsSource = $previewRows
$script:lastBatchUndo = @()

function Set-Status([string]$msg) {
    $txtStatus.Text = "[$(Get-Date -Format 'HH:mm:ss')] $msg"
}

function Build-NewBaseName([string]$baseName, [int]$index) {
    $result = $baseName

    if ($txtFind.Text.Length -gt 0) {
        $result = $result.Replace($txtFind.Text, $txtReplace.Text)
    }

    if ($chkDatePrefix.IsChecked) {
        $todayPrefix = (Get-Date -Format "yyyy-MM-dd") + "_"
        if (-not $result.StartsWith($todayPrefix)) {
            $result = $todayPrefix + $result
        }
    }

    if ($chkNumbering.IsChecked) {
        $numStr = $index.ToString("D2")
        $result = "${result}_${numStr}"
    }

    return $result
}

function Update-Preview {
    $previewRows.Clear()
    $folderPath = $txtFolder.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($folderPath) -or -not (Test-Path -LiteralPath $folderPath -PathType Container)) {
        $txtSummary.Text = "Select a valid folder to preview."
        return
    }

    $searchOpt = if ($chkSubfolders.IsChecked) { "AllDirectories" } else { "TopDirectoryOnly" }
    $files = Get-ChildItem -LiteralPath $folderPath -File -Recurse:($chkSubfolders.IsChecked) -ErrorAction SilentlyContinue | Sort-Object FullName

    $startNum = 1
    [int]::TryParse($txtStartNum.Text.Trim(), [ref]$startNum) | Out-Null
    $counter = $startNum

    $plannedTargets = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)
    $readyCount = 0

    foreach ($f in $files) {
        $newBase = Build-NewBaseName $f.BaseName $counter
        $counter++
        $newName = $newBase + $f.Extension
        $destFull = Join-Path $f.DirectoryName $newName

        $status = if ($newName -eq $f.Name) {
            "Unchanged"
        } elseif ($plannedTargets.Contains($destFull) -or ((Test-Path -LiteralPath $destFull) -and ($destFull -ne $f.FullName))) {
            "Name Conflict"
        } else {
            $readyCount++
            "Ready"
        }

        [void]$plannedTargets.Add($destFull)

        $previewRows.Add([PSCustomObject]@{
            FullPath  = $f.FullName
            Directory = $f.DirectoryName
            OldName   = $f.Name
            NewName   = $newName
            DestPath  = $destFull
            Status    = $status
        })
    }

    $txtSummary.Text = "$($previewRows.Count) file(s) scanned • $readyCount ready to rename"
    Set-Status "Preview updated ($readyCount file(s) ready)."
}

$btnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Choose a folder to preview bulk renames"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $txtFolder.Text = $dlg.SelectedPath
        Update-Preview
    }
})

$btnPreview.Add_Click({ Update-Preview })
$chkSubfolders.Add_Click({ Update-Preview })
$chkDatePrefix.Add_Click({ Update-Preview })
$chkNumbering.Add_Click({ Update-Preview })
$txtFind.Add_TextChanged({ Update-Preview })
$txtReplace.Add_TextChanged({ Update-Preview })
$txtStartNum.Add_TextChanged({ Update-Preview })

$btnApply.Add_Click({
    $toRename = @($previewRows | Where-Object { $_.Status -eq "Ready" })
    if ($toRename.Count -eq 0) {
        Set-Status "No files marked Ready to rename."
        return
    }

    $undoLog = @()
    $done = 0
    $errors = 0

    foreach ($row in $toRename) {
        try {
            Rename-Item -LiteralPath $row.FullPath -NewName $row.NewName -ErrorAction Stop
            $undoLog += [PSCustomObject]@{
                CurrentPath = $row.DestPath
                OriginalName = $row.OldName
            }
            $done++
        } catch {
            $errors++
            Set-Status "Error renaming '$($row.OldName)': $($_.Exception.Message)"
        }
    }

    if ($undoLog.Count -gt 0) {
        $script:lastBatchUndo = $undoLog
    }
    Update-Preview
    Set-Status "Renamed $done file(s)" + $(if ($errors -gt 0) { " ($errors error(s))" } else { "." })
})

$btnUndo.Add_Click({
    if (-not $script:lastBatchUndo -or $script:lastBatchUndo.Count -eq 0) {
        Set-Status "Nothing to undo from this session."
        return
    }

    $undone = 0
    foreach ($entry in $script:lastBatchUndo) {
        if (Test-Path -LiteralPath $entry.CurrentPath) {
            try {
                Rename-Item -LiteralPath $entry.CurrentPath -NewName $entry.OriginalName -ErrorAction Stop
                $undone++
            } catch {}
        }
    }

    $script:lastBatchUndo = @()
    Update-Preview
    Set-Status "Reverted $undone file(s) back to their previous names."
})

[void]$window.ShowDialog()