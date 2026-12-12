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

# Modern, friendly WPF dashboard layout
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Removable Drive &amp; USB Tool"
        Height="560" Width="880" WindowStartupLocation="CenterScreen"
        Background="#1E1E2E" Foreground="#CDD6F4" FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#313244"/>
            <Setter Property="Foreground" Value="#CDD6F4"/>
            <Setter Property="BorderBrush" Value="#45475A"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Margin" Value="0,0,8,0"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Background" Value="#45475A"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.45"/>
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
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="135"/>
        </Grid.RowDefinitions>

        <!-- Header Bar -->
        <DockPanel Grid.Row="0" Margin="0,0,0,12">
            <StackPanel DockPanel.Dock="Left">
                <TextBlock Text="Removable Drives &amp; USB Manager" FontSize="18" FontWeight="Bold" Foreground="#89B4FA"/>
                <TextBlock Name="lblSubtitle" Text="Removable drives (USB / SD) only. Admin is only requested in the panel when needed." FontSize="12" Foreground="#A6ADC8"/>
            </StackPanel>
            <Button Name="btnRefresh" DockPanel.Dock="Right" Content="↻ Refresh Drives" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0"/>
        </DockPanel>

        <!-- Drive Cards List -->
        <ListBox Name="lstDrives" Grid.Row="1" Background="#181825" BorderBrush="#313244" BorderThickness="1"
                 Padding="6" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
            <ListBox.ItemContainerStyle>
                <Style TargetType="ListBoxItem">
                    <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
                    <Setter Property="Margin" Value="0,0,0,6"/>
                    <Setter Property="Padding" Value="0"/>
                    <Setter Property="Template">
                        <Setter.Value>
                            <ControlTemplate TargetType="ListBoxItem">
                                <Border Name="Card" Background="#24273A" BorderBrush="#363A4F" BorderThickness="1.5" CornerRadius="8" Padding="12">
                                    <ContentPresenter/>
                                </Border>
                                <ControlTemplate.Triggers>
                                    <Trigger Property="IsSelected" Value="True">
                                        <Setter TargetName="Card" Property="Background" Value="#2A324B"/>
                                        <Setter TargetName="Card" Property="BorderBrush" Value="#89B4FA"/>
                                    </Trigger>
                                    <Trigger Property="IsMouseOver" Value="True">
                                        <Setter TargetName="Card" Property="BorderBrush" Value="#74C7EC"/>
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
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="68"/>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="220"/>
                        </Grid.ColumnDefinitions>

                        <!-- Drive Letter Badge -->
                        <Border Grid.Column="0" Background="#89B4FA" CornerRadius="8" Width="54" Height="54" HorizontalAlignment="Left">
                            <TextBlock Text="{Binding Letter}" FontSize="20" FontWeight="Bold" Foreground="#11111B"
                                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>

                        <!-- Drive Name & Specs -->
                        <StackPanel Grid.Column="1" VerticalAlignment="Center">
                            <TextBlock Text="{Binding DisplayName}" FontSize="15" FontWeight="Bold" Foreground="#CDD6F4"/>
                            <TextBlock Text="{Binding SubInfo}" FontSize="12" Foreground="#A6ADC8" Margin="0,3,0,0"/>
                        </StackPanel>

                        <!-- Storage Bar & Free Space -->
                        <StackPanel Grid.Column="2" VerticalAlignment="Center">
                            <TextBlock Text="{Binding SpaceText}" FontSize="12" Foreground="#CDD6F4" HorizontalAlignment="Right" Margin="0,0,0,4"/>
                            <ProgressBar Value="{Binding UsedPercent}" Maximum="100" Height="10" Background="#313244" Foreground="#89B4FA" BorderThickness="0"/>
                        </StackPanel>
                    </Grid>
                </DataTemplate>
            </ListBox.ItemTemplate>
        </ListBox>

        <!-- Action Buttons Toolbar -->
        <WrapPanel Grid.Row="2" Margin="0,12,0,10">
            <Button Name="btnOpen" Content="📂 Open in Explorer"/>
            <Button Name="btnChkdsk" Content="🛠️ Check Disk (CHKDSK)" Background="#2B3A4A" BorderBrush="#89B4FA"/>
            <Button Name="btnLetter" Content="🔤 Change Letter / Label"/>
            <Button Name="btnEject" Content="⏏️ Safely Eject"/>
            <Button Name="btnFormat" Content="⚠️ Format Drive" Background="#452734" BorderBrush="#F38BA8" Foreground="#F38BA8" Margin="0"/>
        </WrapPanel>

        <!-- Action Options Panel (Dynamic Controls for Admin / Letter / Format) -->
        <Border Name="pnlOptions" Grid.Row="3" Background="#24273A" BorderBrush="#45475A" BorderThickness="1" CornerRadius="6"
                Padding="10" Margin="0,0,0,10" Visibility="Collapsed">
            <StackPanel Name="spDynamic" Orientation="Horizontal" VerticalAlignment="Center"/>
        </Border>

        <!-- Live Console Output Log -->
        <Border Grid.Row="4" Background="#11111B" BorderBrush="#313244" BorderThickness="1" CornerRadius="6" Padding="8">
            <TextBox Name="txtLog" IsReadOnly="True" Background="Transparent" Foreground="#A6E3A1" BorderThickness="0"
                     FontFamily="Consolas" FontSize="12" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                     Text="Ready. No admin prompt at launch—select a drive and click an action."/>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$lblSubtitle = $window.FindName("lblSubtitle")
$lstDrives   = $window.FindName("lstDrives")
$btnRefresh  = $window.FindName("btnRefresh")
$btnOpen     = $window.FindName("btnOpen")
$btnChkdsk   = $window.FindName("btnChkdsk")
$btnLetter   = $window.FindName("btnLetter")
$btnEject    = $window.FindName("btnEject")
$btnFormat   = $window.FindName("btnFormat")
$pnlOptions  = $window.FindName("pnlOptions")
$spDynamic   = $window.FindName("spDynamic")
$txtLog      = $window.FindName("txtLog")

$script:pendingAction = $null

function Write-Log([string]$msg) {
    $txtLog.AppendText("`r`n[$(Get-Date -Format 'HH:mm:ss')] $msg")
    $txtLog.ScrollToEnd()
}

function Update-AdminHeader {
    if (Test-IsAdmin) {
        $lblSubtitle.Text = "Removable drives (USB / SD) only. Running with Administrator privileges."
    } else {
        $lblSubtitle.Text = "Removable drives (USB / SD) only. Admin is only requested in the panel when needed."
    }
}

function Load-RemovableDrives {
    $prevLetter = if ($lstDrives.SelectedItem) { $lstDrives.SelectedItem.Letter } else { $null }
    $drives = [System.Collections.ObjectModel.ObservableCollection[PSObject]]::new()

    $vols = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=2" -ErrorAction SilentlyContinue
    foreach ($v in $vols) {
        $letterOnly = $v.DeviceID.TrimEnd(':')
        $totGB  = if ($v.Size -gt 0) { [math]::Round($v.Size / 1GB, 2) } else { 0 }
        $freeGB = if ($v.FreeSpace -gt 0) { [math]::Round($v.FreeSpace / 1GB, 2) } else { 0 }
        $usedGB = [math]::Round($totGB - $freeGB, 2)
        $pct    = if ($totGB -gt 0) { [math]::Round(($usedGB / $totGB) * 100, 1) } else { 0 }
        $label  = if ([string]::IsNullOrWhiteSpace($v.VolumeName)) { "Removable Disk" } else { $v.VolumeName }
        $fs     = if ([string]::IsNullOrWhiteSpace($v.FileSystem)) { "RAW / Unformatted" } else { $v.FileSystem }

        $drives.Add([PSCustomObject]@{
            Letter      = $v.DeviceID
            LetterOnly  = $letterOnly
            VolumeName  = $label
            DisplayName = "$label ($($v.DeviceID))"
            SubInfo     = "File System: $fs  |  Total Capacity: $totGB GB"
            SpaceText   = "$freeGB GB free of $totGB GB ($pct%)"
            UsedPercent = $pct
            FileSystem  = $fs
        })
    }

    $lstDrives.ItemsSource = $drives
    if ($drives.Count -gt 0) {
        $match = $drives | Where-Object { $_.Letter -eq $prevLetter } | Select-Object -First 1
        $lstDrives.SelectedItem = if ($match) { $match } else { $drives[0] }
        Write-Log "Found $($drives.Count) removable drive(s)."
    } else {
        Write-Log "No removable drives detected. Plug in a USB/SD drive and click Refresh."
    }
    $pnlOptions.Visibility = "Collapsed"
}

function Get-SelectedDrive {
    $d = $lstDrives.SelectedItem
    if (-not $d) {
        Write-Log "Please select a removable drive first."
        return $null
    }
    return $d
}

function Show-AdminPromptInPanel([string]$actionLabel, [scriptblock]$afterAdmin) {
    $script:pendingAction = $afterAdmin
    $spDynamic.Children.Clear()

    $txtWarn = New-Object System.Windows.Controls.TextBlock
    $txtWarn.Text = "Administrator permission is required for '$actionLabel'."
    $txtWarn.VerticalAlignment = "Center"
    $txtWarn.Foreground = [System.Windows.Media.Brushes]::LightGoldenrodYellow
    $txtWarn.Margin = "0,0,12,0"

    $btnElevate = New-Object System.Windows.Controls.Button
    $btnElevate.Content = "Grant Admin in Panel"
    $btnElevate.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#2B3A4A")
    $btnElevate.BorderBrush = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#89B4FA")

    $btnDismiss = New-Object System.Windows.Controls.Button
    $btnDismiss.Content = "Cancel"
    $btnDismiss.Add_Click({
        $script:pendingAction = $null
        $pnlOptions.Visibility = "Collapsed"
        Write-Log "Action cancelled."
    })

    $btnElevate.Add_Click({
        Write-Log "Requesting Administrator approval..."
        $elevated = Request-AdminElevation
        Update-AdminHeader
        if ($elevated) {
            Write-Log "Administrator access granted."
            $cb = $script:pendingAction
            $script:pendingAction = $null
            if ($cb) { & $cb }
        } else {
            Write-Log "Administrator approval was declined or cancelled."
        }
    })

    [void]$spDynamic.Children.Add($txtWarn)
    [void]$spDynamic.Children.Add($btnElevate)
    [void]$spDynamic.Children.Add($btnDismiss)
    $pnlOptions.Visibility = "Visible"
}

function Open-ChkdskPanel($d) {
    $pnlOptions.Visibility = "Collapsed"
    Write-Log "Launching CHKDSK on $($d.Letter)..."
    Start-Process cmd.exe -ArgumentList "/k title CHKDSK $($d.Letter) && chkdsk $($d.Letter) /f && echo. && echo Done! You can close this window."
}

function Open-LetterPanel($d) {
    $spDynamic.Children.Clear()

    $lbl1 = New-Object System.Windows.Controls.TextBlock
    $lbl1.Text = "New Letter:"
    $lbl1.VerticalAlignment = "Center"
    $lbl1.Margin = "0,0,6,0"

    $cmb = New-Object System.Windows.Controls.ComboBox
    $cmb.Width = 65; $cmb.Margin = "0,0,12,0"
    $usedLetters = (Get-Volume).DriveLetter
    foreach ($c in [char[]](68..90)) {
        if ($c -notin $usedLetters -or $c -eq $d.LetterOnly) {
            [void]$cmb.Items.Add("$c")
        }
    }
    $cmb.SelectedItem = $d.LetterOnly

    $lbl2 = New-Object System.Windows.Controls.TextBlock
    $lbl2.Text = "Label:"
    $lbl2.VerticalAlignment = "Center"
    $lbl2.Margin = "0,0,6,0"

    $txtName = New-Object System.Windows.Controls.TextBox
    $txtName.Width = 140; $txtName.Margin = "0,0,12,0"; $txtName.Padding = "4,2"
    $txtName.Text = $d.VolumeName

    $btnApply = New-Object System.Windows.Controls.Button
    $btnApply.Content = "Apply Changes"
    $btnApply.Add_Click({
        $newL = $cmb.SelectedItem
        $newN = $txtName.Text.Trim()
        try {
            if ($newN -ne $d.VolumeName) {
                Set-Volume -DriveLetter $d.LetterOnly -NewFileSystemLabel $newN -ErrorAction Stop
                Write-Log "Renamed $($d.Letter) to '$newN'."
            }
            if ($newL -and $newL -ne $d.LetterOnly) {
                Get-Partition -DriveLetter $d.LetterOnly | Set-Partition -NewDriveLetter $newL -ErrorAction Stop
                Write-Log "Changed drive letter from $($d.Letter) to ${newL}:."
            }
            Load-RemovableDrives
        } catch {
            Write-Log "Error updating drive: $($_.Exception.Message)"
        }
    })

    [void]$spDynamic.Children.Add($lbl1)
    [void]$spDynamic.Children.Add($cmb)
    [void]$spDynamic.Children.Add($lbl2)
    [void]$spDynamic.Children.Add($txtName)
    [void]$spDynamic.Children.Add($btnApply)
    $pnlOptions.Visibility = "Visible"
}

function Open-FormatPanel($d) {
    $spDynamic.Children.Clear()

    $lblFs = New-Object System.Windows.Controls.TextBlock
    $lblFs.Text = "File System:"
    $lblFs.VerticalAlignment = "Center"; $lblFs.Margin = "0,0,6,0"

    $cmbFs = New-Object System.Windows.Controls.ComboBox
    $cmbFs.Width = 85; $cmbFs.Margin = "0,0,10,0"
    @("exFAT", "NTFS", "FAT32") | ForEach-Object { [void]$cmbFs.Items.Add($_) }
    $cmbFs.SelectedItem = "exFAT"

    $lblNew = New-Object System.Windows.Controls.TextBlock
    $lblNew.Text = "Name:"
    $lblNew.VerticalAlignment = "Center"; $lblNew.Margin = "0,0,6,0"

    $txtLbl = New-Object System.Windows.Controls.TextBox
    $txtLbl.Width = 115; $txtLbl.Margin = "0,0,12,0"; $txtLbl.Padding = "4,2"
    $txtLbl.Text = "USB_DRIVE"

    $btnConfirmFmt = New-Object System.Windows.Controls.Button
    $btnConfirmFmt.Content = "Confirm Erase & Format $($d.Letter)"
    $btnConfirmFmt.Foreground = [System.Windows.Media.Brushes]::LightCoral
    $btnConfirmFmt.Add_Click({
        $fsChoice = $cmbFs.SelectedItem
        $volLabel = $txtLbl.Text.Trim()
        Write-Log "Formatting $($d.Letter) as $fsChoice (Quick Format)..."
        $pnlOptions.Visibility = "Collapsed"
        try {
            Format-Volume -DriveLetter $d.LetterOnly -FileSystem $fsChoice -NewFileSystemLabel $volLabel -Confirm:$false -ErrorAction Stop | Out-Null
            Write-Log "Successfully formatted $($d.Letter) as $fsChoice!"
            Load-RemovableDrives
        } catch {
            Write-Log "Format failed: $($_.Exception.Message)"
        }
    })

    [void]$spDynamic.Children.Add($lblFs)
    [void]$spDynamic.Children.Add($cmbFs)
    [void]$spDynamic.Children.Add($lblNew)
    [void]$spDynamic.Children.Add($txtLbl)
    [void]$spDynamic.Children.Add($btnConfirmFmt)
    $pnlOptions.Visibility = "Visible"
}

# 1. Refresh (no admin needed)
$btnRefresh.Add_Click({ Load-RemovableDrives })

# 2. Open in Explorer (no admin needed)
$btnOpen.Add_Click({
    $d = Get-SelectedDrive; if (-not $d) { return }
    Start-Process explorer.exe "$($d.Letter)\"
    Write-Log "Opened $($d.Letter)\ in File Explorer."
})

# 3. Check Disk (prompts for admin in panel if needed)
$btnChkdsk.Add_Click({
    $d = Get-SelectedDrive; if (-not $d) { return }
    if (Test-IsAdmin) {
        Open-ChkdskPanel $d
    } else {
        Show-AdminPromptInPanel "Check Disk (CHKDSK)" { Open-ChkdskPanel $d }
    }
})

# 4. Change Drive Letter & Volume Label (prompts for admin in panel if needed)
$btnLetter.Add_Click({
    $d = Get-SelectedDrive; if (-not $d) { return }
    if (Test-IsAdmin) {
        Open-LetterPanel $d
    } else {
        Show-AdminPromptInPanel "Change Letter / Label" { Open-LetterPanel $d }
    }
})

# 5. Format Drive (prompts for admin in panel if needed)
$btnFormat.Add_Click({
    $d = Get-SelectedDrive; if (-not $d) { return }
    if (Test-IsAdmin) {
        Open-FormatPanel $d
    } else {
        Show-AdminPromptInPanel "Format Drive" { Open-FormatPanel $d }
    }
})

# 6. Safely Eject USB Drive (no admin needed)
$btnEject.Add_Click({
    $d = Get-SelectedDrive; if (-not $d) { return }
    try {
        $shell = New-Object -ComObject Shell.Application
        $shell.Namespace(17).ParseName($d.Letter).InvokeVerb("Eject")
        Write-Log "Sent Safe Eject signal to $($d.Letter)."
        Start-Sleep -Milliseconds 900
        Load-RemovableDrives
    } catch {
        Write-Log "Could not eject $($d.Letter): $($_.Exception.Message)"
    }
})

Update-AdminHeader
Load-RemovableDrives
[void]$window.ShowDialog()