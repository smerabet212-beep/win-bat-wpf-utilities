<# :
@echo off
set "SCRIPT_PATH=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "Invoke-Expression ([System.IO.File]::ReadAllText($env:SCRIPT_PATH))"
exit /b
#>

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

function Test-IsAdmin {
    $id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    $p  = New-Object System.Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-AdminElevation {
    if (Test-IsAdmin) { return $true }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "powershell.exe"
        $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -Command `"& { & ([scriptblock]::Create([System.IO.File]::ReadAllText('$env:SCRIPT_PATH'))) }`""
        $psi.Verb = "runas"
        $psi.UseShellExecute = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        $proc.WaitForExit()
        return (Test-IsAdmin)
    } catch {
        return $false
    }
}

$scriptDir = Split-Path -Parent $env:SCRIPT_PATH
$configPath = Join-Path $scriptDir "launcher_items.json"
$script:pendingAction = $null
$script:isSearchPlaceholder = $true

function Get-DefaultLauncherItems {
    return @(
        [PSCustomObject]@{ Name = "Downloads";       Type = "Folder"; Target = ([Environment]::GetFolderPath("UserProfile") + "\Downloads"); NeedsAdmin = $false }
        [PSCustomObject]@{ Name = "Desktop";         Type = "Folder"; Target = [Environment]::GetFolderPath("Desktop"); NeedsAdmin = $false }
        [PSCustomObject]@{ Name = "Task Manager";    Type = "System"; Target = "taskmgr.exe"; NeedsAdmin = $false }
        [PSCustomObject]@{ Name = "Control Panel";   Type = "System"; Target = "control.exe"; NeedsAdmin = $false }
        [PSCustomObject]@{ Name = "Device Manager";  Type = "System"; Target = "devmgmt.msc"; NeedsAdmin = $true }
        [PSCustomObject]@{ Name = "Disk Management"; Type = "System"; Target = "diskmgmt.msc"; NeedsAdmin = $true }
        [PSCustomObject]@{ Name = "Notepad";         Type = "App";    Target = "notepad.exe"; NeedsAdmin = $false }
        [PSCustomObject]@{ Name = "GitHub";          Type = "Web";    Target = "https://github.com"; NeedsAdmin = $false }
    )
}

function Get-TypeAccent([string]$type) {
    switch ($type) {
        "Folder" { return "#F59E0B" }
        "System" { return "#8B5CF6" }
        "App"    { return "#10B981" }
        "Script" { return "#EC4899" }
        "Web"    { return "#3B82F6" }
        default  { return "#64748B" }
    }
}

function Load-LauncherConfig {
    if (Test-Path -LiteralPath $configPath) {
        try {
            $raw = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($raw) {
                $list = @()
                foreach ($r in $raw) {
                    $list += [PSCustomObject]@{
                        Name       = [string]$r.Name
                        Type       = [string]$r.Type
                        Target     = [string]$r.Target
                        NeedsAdmin = [bool]$r.NeedsAdmin
                    }
                }
                return $list
            }
        } catch {}
    }
    $defaults = Get-DefaultLauncherItems
    $defaults | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $configPath -Encoding UTF8
    return $defaults
}

function Save-LauncherConfig($itemsList) {
    try {
        $itemsList | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $configPath -Encoding UTF8
    } catch {}
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Quick Launcher"
        Height="610" Width="960" MinHeight="480" MinWidth="740"
        WindowStartupLocation="CenterScreen"
        Background="#F1F5F9" Foreground="#0F172A" FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <Style x:Key="PillButton" TargetType="Button">
            <Setter Property="Background" Value="#FFFFFF"/>
            <Setter Property="Foreground" Value="#1E293B"/>
            <Setter Property="BorderBrush" Value="#CBD5E1"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,7"/>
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

        <Style x:Key="DangerButton" TargetType="Button" BasedOn="{StaticResource PillButton}">
            <Setter Property="Background" Value="#FEF2F2"/>
            <Setter Property="Foreground" Value="#B91C1C"/>
            <Setter Property="BorderBrush" Value="#FECACA"/>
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
                                <Setter TargetName="Bd" Property="Background" Value="#FEE2E2"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#FCA5A5"/>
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
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Clean Top Bar -->
        <DockPanel Grid.Row="0" Margin="0,0,0,14">
            <Button Name="btnAddItem" DockPanel.Dock="Right" Style="{StaticResource PrimaryButton}"
                    Content="+ Add Shortcut" VerticalAlignment="Center"/>
            <StackPanel DockPanel.Dock="Left" VerticalAlignment="Center">
                <TextBlock Text="Quick Launcher" FontSize="22" FontWeight="Bold" Foreground="#0F172A"/>
                <TextBlock Name="lblSub" Text="Fast access to folders, apps, scripts, and links — admin only asked inside the panel if needed."
                           FontSize="12" Foreground="#475569" Margin="0,2,0,0"/>
            </StackPanel>
        </DockPanel>

        <!-- Search + Filter Row -->
        <Grid Grid.Row="1" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="150"/>
            </Grid.ColumnDefinitions>

            <Border Grid.Column="0" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                    CornerRadius="8" Padding="10,6" Margin="0,0,10,0">
                <TextBox Name="txtFilter" Background="Transparent" Foreground="#64748B" FontStyle="Italic"
                         BorderThickness="0" FontSize="13" VerticalContentAlignment="Center"
                         Text="Search by name, type, or path..."/>
            </Border>

            <Border Grid.Column="1" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                    CornerRadius="8" Padding="4,2">
                <ComboBox Name="cmbTypeFilter" Background="Transparent" Foreground="#0F172A"
                          BorderThickness="0" VerticalContentAlignment="Center" Padding="6,4">
                    <ComboBoxItem Content="All Types" IsSelected="True"/>
                    <ComboBoxItem Content="Folder"/>
                    <ComboBoxItem Content="App"/>
                    <ComboBoxItem Content="System"/>
                    <ComboBoxItem Content="Script"/>
                    <ComboBoxItem Content="Web"/>
                </ComboBox>
            </Border>
        </Grid>

        <!-- Tile Grid -->
        <Border Grid.Row="2" Background="#E2E8F0" BorderBrush="#CBD5E1" BorderThickness="1"
                CornerRadius="12" Padding="12">
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <ListBox Name="lstItems" Background="Transparent" BorderThickness="0"
                         ScrollViewer.HorizontalScrollBarVisibility="Disabled">
                    <ListBox.ItemsPanel>
                        <ItemsPanelTemplate>
                            <WrapPanel Orientation="Horizontal"/>
                        </ItemsPanelTemplate>
                    </ListBox.ItemsPanel>
                    <ListBox.ItemContainerStyle>
                        <Style TargetType="ListBoxItem">
                            <Setter Property="Width" Value="210"/>
                            <Setter Property="Margin" Value="0,0,10,10"/>
                            <Setter Property="Padding" Value="0"/>
                            <Setter Property="Template">
                                <Setter.Value>
                                    <ControlTemplate TargetType="ListBoxItem">
                                        <Border Name="Tile" Background="#FFFFFF" BorderBrush="#CBD5E1"
                                                BorderThickness="1.5" CornerRadius="10" Padding="12">
                                            <ContentPresenter/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsMouseOver" Value="True">
                                                <Setter TargetName="Tile" Property="BorderBrush" Value="#60A5FA"/>
                                                <Setter TargetName="Tile" Property="Background" Value="#F8FAFC"/>
                                            </Trigger>
                                            <Trigger Property="IsSelected" Value="True">
                                                <Setter TargetName="Tile" Property="BorderBrush" Value="#2563EB"/>
                                                <Setter TargetName="Tile" Property="Background" Value="#EFF6FF"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </Setter.Value>
                            </Setter>
                        </Style>
                    </ListBox.ItemContainerStyle>
                    <ListBox.ItemTemplate>
                        <DataTemplate>
                            <Grid>
                                <Grid.RowDefinitions>
                                    <RowDefinition Height="Auto"/>
                                    <RowDefinition Height="Auto"/>
                                    <RowDefinition Height="Auto"/>
                                </Grid.RowDefinitions>

                                <DockPanel Grid.Row="0">
                                    <Border CornerRadius="6" Padding="7,2" DockPanel.Dock="Left">
                                        <Border.Background>
                                            <SolidColorBrush Color="{Binding AccentColor}"/>
                                        </Border.Background>
                                        <TextBlock Text="{Binding Type}" FontSize="11" FontWeight="SemiBold" Foreground="#FFFFFF"/>
                                    </Border>
                                    <Border Background="#FEF3C7" BorderBrush="#F59E0B" BorderThickness="1"
                                            CornerRadius="6" Padding="6,1" HorizontalAlignment="Right"
                                            Visibility="{Binding AdminVisibility}">
                                        <TextBlock Text="ADMIN" FontSize="10" FontWeight="Bold" Foreground="#92400E"/>
                                    </Border>
                                </DockPanel>

                                <TextBlock Grid.Row="1" Text="{Binding Name}" FontSize="15" FontWeight="Bold"
                                           Foreground="#0F172A" Margin="0,8,0,2" TextTrimming="CharacterEllipsis"/>

                                <TextBlock Grid.Row="2" Text="{Binding Target}" FontSize="11"
                                           Foreground="#64748B" TextTrimming="CharacterEllipsis"/>
                            </Grid>
                        </DataTemplate>
                    </ListBox.ItemTemplate>
                </ListBox>
            </ScrollViewer>
        </Border>

        <!-- Bottom Action Bar (No Overlapping Text) -->
        <DockPanel Grid.Row="3" Margin="0,12,0,10">
            <StackPanel DockPanel.Dock="Left" Orientation="Horizontal">
                <Button Name="btnLaunch" Style="{StaticResource PrimaryButton}" Content="Open" Margin="0,0,8,0"/>
                <Button Name="btnRemove" Style="{StaticResource DangerButton}" Content="Delete"/>
            </StackPanel>
            <TextBlock DockPanel.Dock="Right" VerticalAlignment="Center" FontSize="12" Foreground="#64748B"
                       Text="Double-click or press Enter to open"/>
        </DockPanel>

        <!-- Dynamic Inline Panel (Add Shortcut / Admin Prompt) -->
        <Border Name="pnlOptions" Grid.Row="4" Background="#FFFFFF" BorderBrush="#94A3B8" BorderThickness="1"
                CornerRadius="10" Padding="12" Margin="0,0,0,10" Visibility="Collapsed">
            <WrapPanel Name="spDynamic" Orientation="Horizontal" VerticalAlignment="Center"/>
        </Border>

        <!-- Compact Status Strip -->
        <Border Grid.Row="5" Background="#FFFFFF" BorderBrush="#CBD5E1" BorderThickness="1"
                CornerRadius="8" Padding="12,7">
            <TextBlock Name="txtStatus" FontSize="12" Foreground="#334155" TextTrimming="CharacterEllipsis"
                       Text="Ready — select a tile and press Enter or double-click."/>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$lblSub        = $window.FindName("lblSub")
$btnAddItem    = $window.FindName("btnAddItem")
$txtFilter     = $window.FindName("txtFilter")
$cmbTypeFilter = $window.FindName("cmbTypeFilter")
$lstItems      = $window.FindName("lstItems")
$btnLaunch     = $window.FindName("btnLaunch")
$btnRemove     = $window.FindName("btnRemove")
$pnlOptions    = $window.FindName("pnlOptions")
$spDynamic     = $window.FindName("spDynamic")
$txtStatus     = $window.FindName("txtStatus")

$backingList = [System.Collections.Generic.List[PSObject]]::new()
foreach ($d in (Load-LauncherConfig)) { [void]$backingList.Add($d) }

$displayList = [System.Collections.ObjectModel.ObservableCollection[PSObject]]::new()
$lstItems.ItemsSource = $displayList

function Set-Status([string]$msg) {
    $txtStatus.Text = "[$(Get-Date -Format 'HH:mm:ss')] $msg"
}

function Get-SearchQuery {
    if ($script:isSearchPlaceholder) { return "" }
    return $txtFilter.Text.Trim().ToLower()
}

function Refresh-Cards {
    $displayList.Clear()
    $q = Get-SearchQuery
    $selectedType = $cmbTypeFilter.Text

    foreach ($item in $backingList) {
        if ($selectedType -and $selectedType -ne "All Types" -and $item.Type -ne $selectedType) { continue }
        if (-not [string]::IsNullOrWhiteSpace($q)) {
            if (-not ($item.Name.ToLower().Contains($q) -or $item.Target.ToLower().Contains($q) -or $item.Type.ToLower().Contains($q))) {
                continue
            }
        }
        $displayList.Add([PSCustomObject]@{
            Name            = $item.Name
            Type            = $item.Type
            Target          = $item.Target
            NeedsAdmin      = $item.NeedsAdmin
            AccentColor     = Get-TypeAccent $item.Type
            AdminVisibility = if ($item.NeedsAdmin) { "Visible" } else { "Collapsed" }
        })
    }
    if ($displayList.Count -gt 0 -and -not $lstItems.SelectedItem) {
        $lstItems.SelectedIndex = 0
    }
}

$txtFilter.Add_GotFocus({
    if ($script:isSearchPlaceholder) {
        $script:isSearchPlaceholder = $false
        $txtFilter.Text = ""
        $txtFilter.FontStyle = "Normal"
        $txtFilter.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#0F172A")
    }
})

$txtFilter.Add_LostFocus({
    if ([string]::IsNullOrWhiteSpace($txtFilter.Text)) {
        $script:isSearchPlaceholder = $true
        $txtFilter.Text = "Search by name, type, or path..."
        $txtFilter.FontStyle = "Italic"
        $txtFilter.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#64748B")
        Refresh-Cards
    }
})

function Show-AdminPromptInPanel([string]$itemName, [scriptblock]$afterAdmin) {
    $script:pendingAction = $afterAdmin
    $spDynamic.Children.Clear()

    $txtWarn = New-Object System.Windows.Controls.TextBlock
    $txtWarn.Text = "'$itemName' requires Administrator permission."
    $txtWarn.VerticalAlignment = "Center"
    $txtWarn.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#92400E")
    $txtWarn.FontWeight = "SemiBold"
    $txtWarn.Margin = "0,0,12,0"

    $btnElevate = New-Object System.Windows.Controls.Button
    $btnElevate.Content = "Grant Admin"
    $btnElevate.Style = $window.Resources["PrimaryButton"]
    $btnElevate.Margin = "0,0,8,0"

    $btnCancel = New-Object System.Windows.Controls.Button
    $btnCancel.Content = "Cancel"
    $btnCancel.Style = $window.Resources["PillButton"]
    $btnCancel.Add_Click({
        $script:pendingAction = $null
        $pnlOptions.Visibility = "Collapsed"
        Set-Status "Cancelled '$itemName'."
    })

    $btnElevate.Add_Click({
        Set-Status "Requesting Administrator approval..."
        if (Request-AdminElevation) {
            $lblSub.Text = "Fast access to folders, apps, scripts, and links — running as Administrator."
            Set-Status "Administrator access granted."
            $cb = $script:pendingAction
            $script:pendingAction = $null
            if ($cb) { & $cb }
        } else {
            Set-Status "Administrator request was cancelled."
        }
    })

    [void]$spDynamic.Children.Add($txtWarn)
    [void]$spDynamic.Children.Add($btnElevate)
    [void]$spDynamic.Children.Add($btnCancel)
    $pnlOptions.Visibility = "Visible"
}

function Execute-LauncherItem($item) {
    if (-not $item) { Set-Status "Select a tile first."; return }
    $pnlOptions.Visibility = "Collapsed"

    if ($item.NeedsAdmin -and -not (Test-IsAdmin)) {
        Show-AdminPromptInPanel $item.Name { Execute-LauncherItem $item }
        return
    }

    try {
        if ($item.Type -eq "Script" -and $item.Target.ToLower().EndsWith(".ps1")) {
            Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$($item.Target)`""
        } else {
            Start-Process -FilePath $item.Target
        }
        Set-Status "Opened '$($item.Name)'"
    } catch {
        Set-Status "Couldn't open '$($item.Name)': $($_.Exception.Message)"
    }
}

$btnAddItem.Add_Click({
    $spDynamic.Children.Clear()

    $lblN = New-Object System.Windows.Controls.TextBlock; $lblN.Text = "Name"; $lblN.VerticalAlignment = "Center"; $lblN.FontWeight = "SemiBold"; $lblN.Margin = "0,4,6,0"
    $txtName = New-Object System.Windows.Controls.TextBox
    $txtName.Width = 140; $txtName.Margin = "0,4,10,0"; $txtName.Padding = "6,4"

    $cmbType = New-Object System.Windows.Controls.ComboBox
    $cmbType.Width = 95; $cmbType.Margin = "0,4,10,0"
    @("Folder", "App", "System", "Script", "Web") | ForEach-Object { [void]$cmbType.Items.Add($_) }
    $cmbType.SelectedIndex = 0

    $lblT = New-Object System.Windows.Controls.TextBlock; $lblT.Text = "Target"; $lblT.VerticalAlignment = "Center"; $lblT.FontWeight = "SemiBold"; $lblT.Margin = "0,4,6,0"
    $txtTarget = New-Object System.Windows.Controls.TextBox
    $txtTarget.Width = 240; $txtTarget.Margin = "0,4,10,0"; $txtTarget.Padding = "6,4"

    $chkAdmin = New-Object System.Windows.Controls.CheckBox
    $chkAdmin.Content = "Needs Admin"
    $chkAdmin.VerticalAlignment = "Center"
    $chkAdmin.Margin = "0,4,12,0"

    $btnSave = New-Object System.Windows.Controls.Button
    $btnSave.Content = "Save"
    $btnSave.Style = $window.Resources["PrimaryButton"]
    $btnSave.Margin = "0,4,8,0"
    $btnSave.Add_Click({
        $n = $txtName.Text.Trim()
        $t = $txtTarget.Text.Trim()
        if ([string]::IsNullOrWhiteSpace($n) -or [string]::IsNullOrWhiteSpace($t)) {
            Set-Status "Enter both a Name and Target."
            return
        }
        $newObj = [PSCustomObject]@{
            Name       = $n
            Type       = $cmbType.SelectedItem
            Target     = $t
            NeedsAdmin = [bool]$chkAdmin.IsChecked
        }
        [void]$backingList.Add($newObj)
        Save-LauncherConfig $backingList
        Refresh-Cards
        $pnlOptions.Visibility = "Collapsed"
        Set-Status "Added '$n'."
    })

    $btnCloseAdd = New-Object System.Windows.Controls.Button
    $btnCloseAdd.Content = "Cancel"
    $btnCloseAdd.Style = $window.Resources["PillButton"]
    $btnCloseAdd.Margin = "0,4,0,0"
    $btnCloseAdd.Add_Click({ $pnlOptions.Visibility = "Collapsed" })

    [void]$spDynamic.Children.Add($lblN)
    [void]$spDynamic.Children.Add($txtName)
    [void]$spDynamic.Children.Add($cmbType)
    [void]$spDynamic.Children.Add($lblT)
    [void]$spDynamic.Children.Add($txtTarget)
    [void]$spDynamic.Children.Add($chkAdmin)
    [void]$spDynamic.Children.Add($btnSave)
    [void]$spDynamic.Children.Add($btnCloseAdd)
    $pnlOptions.Visibility = "Visible"
    [void]$txtName.Focus()
})

$btnRemove.Add_Click({
    $sel = $lstItems.SelectedItem
    if (-not $sel) { Set-Status "Select a tile to delete."; return }
    $match = $backingList | Where-Object { $_.Name -eq $sel.Name -and $_.Target -eq $sel.Target } | Select-Object -First 1
    if ($match) {
        [void]$backingList.Remove($match)
        Save-LauncherConfig $backingList
        Refresh-Cards
        Set-Status "Deleted '$($sel.Name)'."
    }
})

$btnLaunch.Add_Click({ Execute-LauncherItem $lstItems.SelectedItem })
$lstItems.Add_MouseDoubleClick({ Execute-LauncherItem $lstItems.SelectedItem })
$lstItems.Add_PreviewKeyDown({
    param($s, $e)
    if ($e.Key -eq [System.Windows.Input.Key]::Enter) {
        $e.Handled = $true
        Execute-LauncherItem $lstItems.SelectedItem
    }
})

$txtFilter.Add_TextChanged({
    if (-not $script:isSearchPlaceholder) { Refresh-Cards }
})
$cmbTypeFilter.Add_SelectionChanged({ Refresh-Cards })

if (Test-IsAdmin) {
    $lblSub.Text = "Fast access to folders, apps, scripts, and links — running as Administrator."
}
Refresh-Cards
[void]$window.ShowDialog()