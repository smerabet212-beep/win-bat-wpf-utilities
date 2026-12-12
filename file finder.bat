<# :
@echo off
set "SCRIPT_PATH=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:SCRIPT_PATH))"
exit /b
#>

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$scriptFull = $env:SCRIPT_PATH

# 1. Path input
$target = Read-Host "Enter folder or drive path to search (e.g. D:\banana folder\apple folder) or press Enter for current folder"
if ([string]::IsNullOrWhiteSpace($target)) { $target = Split-Path -Parent $scriptFull }
$target = $target.Trim('"')

if (-not (Test-Path -LiteralPath $target)) {
    Write-Host "Path not found: $target" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit
}

# 2. Name filter input (optional)
$nameQuery = Read-Host "Enter filename text to match (or press Enter for any name)"

# 3. Extension filter input (optional)
$extQuery = Read-Host "Enter file extension (e.g. .idjzifjz or idjzifjz, or press Enter for all)"
if (-not [string]::IsNullOrWhiteSpace($extQuery)) {
    $extQuery = $extQuery.Trim().TrimStart('*')
    if (-not $extQuery.StartsWith(".")) { $extQuery = ".$extQuery" }
}

Write-Host "`nSearching '$target' (including all subfolders)..." -ForegroundColor Yellow

$items = [System.Collections.ObjectModel.ObservableCollection[PSObject]]::new()

Get-ChildItem -LiteralPath $target -File -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.FullName -eq $scriptFull) { return }

    # Check extension match (if provided)
    if (-not [string]::IsNullOrWhiteSpace($extQuery)) {
        if ($_.Extension -ne $extQuery) { return }
    }

    # Check filename match (if provided)
    if (-not [string]::IsNullOrWhiteSpace($nameQuery)) {
        if ($_.Name.IndexOf($nameQuery, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { return }
    }

    $items.Add([PSCustomObject]@{
        FileName = $_.Name
        Ext      = $_.Extension
        SizeKB   = [math]::Round($_.Length / 1KB, 2)
        Modified = $_.LastWriteTime.ToString("yyyy-MM-dd HH:mm")
        Folder   = $_.DirectoryName
    })
}

if ($items.Count -eq 0) {
    Write-Host "No matching files found." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit
}

Write-Host "Found $($items.Count) file(s). Opening results window..." -ForegroundColor Green

# WPF XAML matching native Out-GridView styling and layout
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="File Finder ($($items.Count) matches) - Press Enter, double-click, or click OK to highlight in Explorer"
        Height="560" Width="1120" WindowStartupLocation="CenterScreen"
        Background="#F0F0F0" FontFamily="Segoe UI" FontSize="12">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Top Filter & Criteria Bar -->
        <StackPanel Grid.Row="0" Background="#F5F6F7" Margin="0">
            <Border Margin="6,5,6,4" BorderBrush="#ABADB3" BorderThickness="1" Background="White" Height="22">
                <Grid>
                    <TextBox Name="txtFilter" BorderThickness="0" Padding="4,1,24,1" VerticalContentAlignment="Center"
                             FontStyle="Italic" Foreground="Gray" Text="Filtrer"/>
                    <TextBlock Text="&#x1F50D;" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,5,0" Foreground="Gray" IsHitTestVisible="False"/>
                </Grid>
            </Border>
            <Button Name="btnCriteria" Content="+  Ajouter des critères  ▼" HorizontalAlignment="Left"
                    Margin="6,0,0,5" Padding="8,2" Height="23"/>
        </StackPanel>

        <!-- Native WPF DataGrid matching Out-GridView -->
        <DataGrid Name="grid" Grid.Row="1" AutoGenerateColumns="False" IsReadOnly="True"
                  SelectionMode="Single" SelectionUnit="FullRow"
                  GridLinesVisibility="None" HeadersVisibility="Column"
                  Background="White" RowBackground="White" AlternatingRowBackground="White"
                  Foreground="#002060" BorderBrush="#828790" BorderThickness="1"
                  RowHeight="21" ColumnHeaderHeight="24"
                  CanUserAddRows="False" CanUserDeleteRows="False" CanUserResizeRows="False"
                  HorizontalScrollBarVisibility="Auto" VerticalScrollBarVisibility="Auto">
            <DataGrid.Resources>
                <SolidColorBrush x:Key="{x:Static SystemColors.HighlightBrushKey}" Color="#BEE6FD"/>
                <SolidColorBrush x:Key="{x:Static SystemColors.InactiveSelectionHighlightBrushKey}" Color="#BEE6FD"/>
                <SolidColorBrush x:Key="{x:Static SystemColors.HighlightTextBrushKey}" Color="#002060"/>
                <SolidColorBrush x:Key="{x:Static SystemColors.InactiveSelectionHighlightTextBrushKey}" Color="#002060"/>
            </DataGrid.Resources>
            <DataGrid.Columns>
                <DataGridTextColumn Header="FileName" Binding="{Binding FileName}" Width="180"/>
                <DataGridTextColumn Header="Ext" Binding="{Binding Ext}" Width="75"/>
                <DataGridTextColumn Header="SizeKB" Binding="{Binding SizeKB, StringFormat=N2}" Width="75"/>
                <DataGridTextColumn Header="Modified" Binding="{Binding Modified}" Width="115"/>
                <DataGridTextColumn Header="Folder" Binding="{Binding Folder}" Width="*"/>
            </DataGrid.Columns>
        </DataGrid>

        <!-- Bottom OK / Annuler Bar -->
        <StackPanel Grid.Row="2" Orientation="Horizontal" HorizontalAlignment="Right" Margin="6,6,8,6">
            <Button Name="btnOK" Content="OK" Width="62" Height="23" Margin="0,0,6,0" IsDefault="True"/>
            <Button Name="btnCancel" Content="Annuler" Width="64" Height="23" IsCancel="True"/>
        </StackPanel>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$txtFilter   = $window.FindName("txtFilter")
$btnCriteria = $window.FindName("btnCriteria")
$grid        = $window.FindName("grid")
$btnOK       = $window.FindName("btnOK")
$btnCancel   = $window.FindName("btnCancel")

$view = [System.Windows.Data.CollectionViewSource]::GetDefaultView($items)
$grid.ItemsSource = $view

$script:filterCol = "All Columns"
$script:isPlaceholder = $true

# Criteria context menu
$menu = New-Object System.Windows.Controls.ContextMenu
foreach ($col in @("All Columns", "FileName", "Ext", "SizeKB", "Modified", "Folder")) {
    $mi = New-Object System.Windows.Controls.MenuItem
    $mi.Header = $col
    $mi.Add_Click({
        param($s, $e)
        $script:filterCol = $s.Header
        $btnCriteria.Content = "+  $($s.Header)  ▼"
        $txtFilter.Focus()
        $view.Refresh()
    })
    [void]$menu.Items.Add($mi)
}
$btnCriteria.Add_Click({ $menu.IsOpen = $true; $menu.PlacementTarget = $btnCriteria })

# Live filter predicate
$view.Filter = {
    param($obj)
    if ($script:isPlaceholder -or [string]::IsNullOrWhiteSpace($txtFilter.Text)) { return $true }
    $q = $txtFilter.Text.ToLower()
    if ($script:filterCol -eq "All Columns") {
        return ($obj.FileName.ToLower().Contains($q) -or
                $obj.Ext.ToLower().Contains($q) -or
                $obj.SizeKB.ToString("N2").ToLower().Contains($q) -or
                $obj.Modified.ToLower().Contains($q) -or
                $obj.Folder.ToLower().Contains($q))
    }
    return $obj.($script:filterCol).ToString().ToLower().Contains($q)
}

$txtFilter.Add_GotFocus({
    if ($script:isPlaceholder) {
        $txtFilter.Text = ""
        $txtFilter.FontStyle = "Normal"
        $txtFilter.Foreground = "Black"
        $script:isPlaceholder = $false
    }
})

$txtFilter.Add_LostFocus({
    if ([string]::IsNullOrWhiteSpace($txtFilter.Text)) {
        $script:isPlaceholder = $true
        $txtFilter.FontStyle = "Italic"
        $txtFilter.Foreground = "Gray"
        $txtFilter.Text = "Filtrer"
    }
})

$txtFilter.Add_TextChanged({
    if (-not $script:isPlaceholder) { $view.Refresh() }
})

# Open selected file in Explorer without closing or losing selection
$openSelected = {
    $sel = $grid.SelectedItem
    if ($sel) {
        Start-Process explorer.exe -ArgumentList "/select,`"$($sel.Folder)\$($sel.FileName)`""
    }
}

# Intercept Enter key on the grid so it opens the selected file instead of jumping down a row
$grid.Add_PreviewKeyDown({
    param($sender, $e)
    if ($e.Key -eq [System.Windows.Input.Key]::Enter) {
        $e.Handled = $true
        & $openSelected
    }
})

$grid.Add_MouseDoubleClick($openSelected)
$btnOK.Add_Click($openSelected)
$btnCancel.Add_Click({ $window.Close() })

[void]$window.ShowDialog()