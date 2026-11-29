#Requires -Version 5.1
# KL Optimizer - ejecutar con:
#   irm https://raw.githubusercontent.com/mclovin552/KL-Optimizer/main/KLOptimizer.ps1 | iex

$ScriptUrl = 'https://raw.githubusercontent.com/mclovin552/KL-Optimizer/main/KLOptimizer.ps1'

# ---------- Auto-elevar a administrador ----------
$esAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $esAdmin) {
    if ($PSCommandPath) {
        $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    } else {
        $arg = "-NoProfile -ExecutionPolicy Bypass -Command `"irm '$ScriptUrl' | iex`""
    }
    Start-Process powershell -Verb RunAs -ArgumentList $arg
    return
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# ---------- Ayudantes ----------
function Set-Reg {
    param($Path, $Name, $Value, $Type = 'DWord')
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}
function Remove-Reg {
    param($Path, $Name)
    Remove-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
}
function Set-Svc {
    param($Name, $Mode)
    if (-not (Get-Service -Name $Name -ErrorAction SilentlyContinue)) { return }
    Set-Service -Name $Name -StartupType $Mode -ErrorAction SilentlyContinue
    if ($Mode -eq 'Disabled') { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue }
    elseif ($Mode -eq 'Automatic') { Start-Service -Name $Name -ErrorAction SilentlyContinue }
}

$MM   = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$CDM  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$PERS = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$UltimateGuid = '99999999-9999-9999-9999-999999999999'

# ---------- Lista de ajustes (Apply = activar, Undo = desactivar/revertir) ----------
$Tweaks = @(
    [ordered]@{
        Name = 'Plan de energia Maximo rendimiento'; Risk = 'Bajo'
        Desc = 'Evita que la CPU baje frecuencia. Mas calor y consumo, util en PC de escritorio.'
        Apply = {
            powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 $UltimateGuid | Out-Null
            powercfg -setactive $UltimateGuid
        }
        Undo = {
            powercfg -setactive 381b4222-f694-41f0-9685-ff5bb260df2e
            powercfg -delete $UltimateGuid | Out-Null
        }
    },
    [ordered]@{
        Name = 'Prioridad al juego y al programa activo'; Risk = 'Bajo'
        Desc = 'Ajusta el planificador y el perfil multimedia (SystemResponsiveness, GPU/CPU Priority).'
        Apply = {
            Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' Win32PrioritySeparation 38
            Set-Reg $MM SystemResponsiveness 0
            Set-Reg $MM NetworkThrottlingIndex 0xFFFFFFFF
            Set-Reg "$MM\Tasks\Games" 'GPU Priority' 8
            Set-Reg "$MM\Tasks\Games" Priority 6
            Set-Reg "$MM\Tasks\Games" 'Scheduling Category' 'High' 'String'
        }
        Undo = {
            Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' Win32PrioritySeparation 2
            Set-Reg $MM SystemResponsiveness 20
            Set-Reg $MM NetworkThrottlingIndex 10
            Set-Reg "$MM\Tasks\Games" 'GPU Priority' 8
            Set-Reg "$MM\Tasks\Games" Priority 2
            Set-Reg "$MM\Tasks\Games" 'Scheduling Category' 'Medium' 'String'
        }
    },
    [ordered]@{
        Name = 'Desactivar Power Throttling'; Risk = 'Bajo'
        Desc = 'Windows deja de limitar apps en segundo plano para ahorrar energia.'
        Apply = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' PowerThrottlingOff 1 }
        Undo  = { Remove-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' PowerThrottlingOff }
    },
    [ordered]@{
        Name = 'Desactivar Game Bar y captura en segundo plano'; Risk = 'Bajo'
        Desc = 'Quita Game DVR y el overlay de Xbox Game Bar.'
        Apply = {
            Set-Reg 'HKCU:\System\GameConfigStore' GameDVR_Enabled 0
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' AllowGameDVR 0
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 0
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' ShowStartupPanel 0
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 0
        }
        Undo = {
            Set-Reg 'HKCU:\System\GameConfigStore' GameDVR_Enabled 1
            Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' AllowGameDVR
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 1
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' ShowStartupPanel 1
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' AppCaptureEnabled 1
        }
    },
    [ordered]@{
        Name = 'Activar Modo Juego'; Risk = 'Bajo'
        Desc = 'Windows prioriza el juego y evita que Windows Update interrumpa.'
        Apply = {
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' AutoGameModeEnabled 1
            Set-Reg 'HKCU:\Software\Microsoft\GameBar' AllowAutoGameMode 1
        }
        Undo = {
            Remove-Reg 'HKCU:\Software\Microsoft\GameBar' AutoGameModeEnabled
            Remove-Reg 'HKCU:\Software\Microsoft\GameBar' AllowAutoGameMode
        }
    },
    [ordered]@{
        Name = 'Desactivar aceleracion del raton'; Risk = 'Bajo'
        Desc = 'Puntero 1:1, mejor puntería en shooters. Es cambio de sensacion, no de FPS.'
        Apply = {
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseSpeed '0' 'String'
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseThreshold1 '0' 'String'
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseThreshold2 '0' 'String'
        }
        Undo = {
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseSpeed '1' 'String'
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseThreshold1 '6' 'String'
            Set-Reg 'HKCU:\Control Panel\Mouse' MouseThreshold2 '10' 'String'
        }
    },
    [ordered]@{
        Name = 'Desactivar efectos visuales'; Risk = 'Bajo'
        Desc = 'Animaciones y sombras fuera. Se nota en PCs con poca RAM. Requiere cerrar sesion.'
        Apply = {
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' VisualFXSetting 2
            Set-Reg 'HKCU:\Control Panel\Desktop' UserPreferencesMask ([byte[]](0x90,0x12,0x03,0x80,0x10,0,0,0)) 'Binary'
            Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' MinAnimate '0' 'String'
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' TaskbarAnimations 0
        }
        Undo = {
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' VisualFXSetting 0
            Set-Reg 'HKCU:\Control Panel\Desktop' UserPreferencesMask ([byte[]](0x9E,0x3E,0x07,0x80,0x12,0,0,0)) 'Binary'
            Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' MinAnimate '1' 'String'
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' TaskbarAnimations 1
        }
    },
    [ordered]@{
        Name = 'Desactivar transparencias'; Risk = 'Bajo'
        Desc = 'Menos carga para la GPU integrada.'
        Apply = { Set-Reg $PERS EnableTransparency 0 }
        Undo  = { Set-Reg $PERS EnableTransparency 1 }
    },
    [ordered]@{
        Name = 'Menus sin retardo'; Risk = 'Bajo'
        Desc = 'Los menus se abren al instante.'
        Apply = { Set-Reg 'HKCU:\Control Panel\Desktop' MenuShowDelay '0' 'String' }
        Undo  = { Set-Reg 'HKCU:\Control Panel\Desktop' MenuShowDelay '400' 'String' }
    },
    [ordered]@{
        Name = 'Desactivar notificaciones emergentes'; Risk = 'Bajo'
        Desc = 'Sin avisos que interrumpan mientras juegas.'
        Apply = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' ToastEnabled 0 }
        Undo  = { Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' ToastEnabled 1 }
    },
    [ordered]@{
        Name = 'Desactivar sugerencias y anuncios'; Risk = 'Bajo'
        Desc = 'Quita anuncios en Inicio, Configuracion y pantalla de bloqueo.'
        Apply = {
            foreach ($n in 'SubscribedContent-338387Enabled','SubscribedContent-338388Enabled','SubscribedContent-338389Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled') { Set-Reg $CDM $n 0 }
        }
        Undo = {
            foreach ($n in 'SubscribedContent-338387Enabled','SubscribedContent-338388Enabled','SubscribedContent-338389Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled') { Set-Reg $CDM $n 1 }
        }
    },
    [ordered]@{
        Name = 'Reducir programas de inicio'; Risk = 'Bajo'
        Desc = 'Deshabilita las apps de inicio del usuario (como el Administrador de tareas). Se revierte igual.'
        Apply = {
            $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
            $run = Get-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
            if ($run) { foreach ($p in $run.Property) { Set-Reg $k $p ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) 'Binary' } }
        }
        Undo = {
            $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
            $run = Get-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue
            if ($run) { foreach ($p in $run.Property) { Set-Reg $k $p ([byte[]](2,0,0,0,0,0,0,0,0,0,0,0)) 'Binary' } }
        }
    },
    [ordered]@{
        Name = 'Suspension USB selectiva desactivada'; Risk = 'Bajo'
        Desc = 'Los perifericos USB (teclado, raton, mando) no se duermen.'
        Apply = {
            powercfg -setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
            powercfg -setactive SCHEME_CURRENT
        }
        Undo = {
            powercfg -setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1
            powercfg -setactive SCHEME_CURRENT
        }
    },
    [ordered]@{
        Name = 'Red sin ahorro de energia'; Risk = 'Bajo'
        Desc = 'El adaptador de red no se suspende, ping mas estable.'
        Apply = { Get-NetAdapter -Physical | ForEach-Object { Disable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } }
        Undo  = { Get-NetAdapter -Physical | ForEach-Object { Enable-NetAdapterPowerManagement -Name $_.Name -NoRestart -ErrorAction SilentlyContinue } }
    },
    [ordered]@{
        Name = 'Desactivar telemetria'; Risk = 'Medio'
        Desc = 'Politica de telemetria al minimo y servicios DiagTrack / dmwappushservice apagados.'
        Apply = {
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' AllowTelemetry 0
            Set-Svc DiagTrack Disabled
            Set-Svc dmwappushservice Disabled
            foreach ($t in '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser','\Microsoft\Windows\Application Experience\ProgramDataUpdater','\Microsoft\Windows\Customer Experience Improvement Program\Consolidator') {
                schtasks /change /tn $t /disable 2>&1 | Out-Null
            }
        }
        Undo = {
            Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' AllowTelemetry
            Set-Svc DiagTrack Automatic
            Set-Service dmwappushservice -StartupType Manual -ErrorAction SilentlyContinue
            foreach ($t in '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser','\Microsoft\Windows\Application Experience\ProgramDataUpdater','\Microsoft\Windows\Customer Experience Improvement Program\Consolidator') {
                schtasks /change /tn $t /enable 2>&1 | Out-Null
            }
        }
    },
    [ordered]@{
        Name = 'Desactivar Cortana y busqueda web'; Risk = 'Medio'
        Desc = 'La busqueda de Inicio ya no consulta Bing.'
        Apply = {
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' AllowCortana 0
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' DisableWebSearch 1
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' BingSearchEnabled 0
        }
        Undo = {
            Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' AllowCortana
            Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' DisableWebSearch
            Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' BingSearchEnabled 1
        }
    },
    [ordered]@{
        Name = 'Bloquear OneDrive'; Risk = 'Medio'
        Desc = 'Impide la sincronizacion y el inicio de OneDrive.'
        Apply = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' DisableFileSyncNGSC 1 }
        Undo  = { Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' DisableFileSyncNGSC }
    },
    [ordered]@{
        Name = 'Desactivar NTFS LastAccess'; Risk = 'Medio'
        Desc = 'Menos escrituras en disco al leer archivos.'
        Apply = { fsutil behavior set disablelastaccess 1 | Out-Null }
        Undo  = { fsutil behavior set disablelastaccess 2 | Out-Null }
    },
    [ordered]@{
        Name = 'Desactivar Nagle (TCP)'; Risk = 'Medio'
        Desc = 'Menos latencia en juegos online segun el juego y la conexion. Requiere reinicio.'
        Apply = {
            Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object {
                Set-ItemProperty -Path $_.PSPath -Name TcpAckFrequency -Value 1 -Type DWord
                Set-ItemProperty -Path $_.PSPath -Name TCPNoDelay -Value 1 -Type DWord
            }
        }
        Undo = {
            Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object {
                Remove-ItemProperty -Path $_.PSPath -Name TcpAckFrequency -ErrorAction SilentlyContinue
                Remove-ItemProperty -Path $_.PSPath -Name TCPNoDelay -ErrorAction SilentlyContinue
            }
        }
    },
    [ordered]@{
        Name = 'Desactivar hibernacion e inicio rapido'; Risk = 'Medio'
        Desc = 'Libera varios GB en disco (hiberfil.sys).'
        Apply = { powercfg -h off }
        Undo  = { powercfg -h on }
    },
    [ordered]@{
        Name = 'Desactivar SysMain (Superfetch)'; Risk = 'Medio'
        Desc = 'Puede ayudar en HDD con poca RAM; en SSD casi no cambia.'
        Apply = { Set-Svc SysMain Disabled }
        Undo  = { Set-Svc SysMain Automatic }
    },
    [ordered]@{
        Name = 'Desactivar indexacion de busqueda'; Risk = 'Medio'
        Desc = 'Menos uso de disco; las busquedas de archivos seran mas lentas.'
        Apply = { Set-Svc WSearch Disabled }
        Undo  = { Set-Svc WSearch Automatic }
    },
    [ordered]@{
        Name = 'Desactivar Print Spooler'; Risk = 'Medio'
        Desc = 'Solo si no usas impresora.'
        Apply = { Set-Svc Spooler Disabled }
        Undo  = { Set-Svc Spooler Automatic }
    },
    [ordered]@{
        Name = 'Desactivar Windows Update'; Risk = 'Alto'
        Desc = 'Te deja sin parches de seguridad. Windows puede reactivarlo solo.'
        Apply = {
            Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' NoAutoUpdate 1
            Set-Svc wuauserv Disabled
            Set-Svc UsoSvc Disabled
        }
        Undo = {
            Remove-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' NoAutoUpdate
            Set-Service wuauserv -StartupType Manual -ErrorAction SilentlyContinue
            Set-Service UsoSvc -StartupType Manual -ErrorAction SilentlyContinue
            Start-Service wuauserv -ErrorAction SilentlyContinue
        }
    },
    [ordered]@{
        Name = 'Eliminar bloatware'; Risk = 'Alto'
        Desc = 'Quita Noticias, Clima, Solitario, Tu Telefono, etc. No tiene boton de revertir.'
        Apply = {
            foreach ($n in 'Microsoft.BingNews','Microsoft.BingWeather','Microsoft.GetHelp','Microsoft.Getstarted','Microsoft.MicrosoftSolitaireCollection','Microsoft.People','Microsoft.WindowsFeedbackHub','Microsoft.YourPhone','Microsoft.ZuneMusic','Microsoft.ZuneVideo','Microsoft.SkypeApp','Microsoft.MixedReality.Portal') {
                Get-AppxPackage -AllUsers -Name $n | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            }
        }
        Undo = $null
    },
    [ordered]@{
        Name = 'Limpiar temporales y cache DNS'; Risk = 'Bajo'
        Desc = 'Libera espacio. Es una accion de una sola vez, no se revierte.'
        Apply = {
            Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
            Remove-Item "$env:SystemRoot\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
            ipconfig /flushdns | Out-Null
        }
        Undo = $null
    }
)

# ---------- Categorias ----------
$Cat = @{
    'Plan de energia Maximo rendimiento'        = 'Rendimiento'
    'Desactivar Power Throttling'               = 'Rendimiento'
    'Desactivar efectos visuales'               = 'Rendimiento'
    'Desactivar transparencias'                 = 'Rendimiento'
    'Menus sin retardo'                         = 'Rendimiento'
    'Reducir programas de inicio'               = 'Rendimiento'
    'Desactivar hibernacion e inicio rapido'    = 'Rendimiento'
    'Desactivar SysMain (Superfetch)'           = 'Rendimiento'
    'Desactivar NTFS LastAccess'                = 'Rendimiento'
    'Desactivar indexacion de busqueda'         = 'Rendimiento'
    'Prioridad al juego y al programa activo'   = 'Juegos'
    'Desactivar Game Bar y captura en segundo plano' = 'Juegos'
    'Activar Modo Juego'                        = 'Juegos'
    'Desactivar aceleracion del raton'          = 'Perifericos y red'
    'Suspension USB selectiva desactivada'      = 'Perifericos y red'
    'Red sin ahorro de energia'                 = 'Perifericos y red'
    'Desactivar Nagle (TCP)'                    = 'Perifericos y red'
    'Desactivar telemetria'                     = 'Privacidad'
    'Desactivar Cortana y busqueda web'         = 'Privacidad'
    'Desactivar notificaciones emergentes'      = 'Privacidad'
    'Desactivar sugerencias y anuncios'         = 'Privacidad'
    'Bloquear OneDrive'                         = 'Privacidad'
    'Desactivar Print Spooler'                  = 'Sistema'
    'Desactivar Windows Update'                 = 'Sistema'
    'Eliminar bloatware'                        = 'Limpieza'
    'Limpiar temporales y cache DNS'            = 'Limpieza'
}
foreach ($t in $Tweaks) { $t['Category'] = $Cat[$t.Name] }

$script:SectionDesc = @{
    'Inicio'            = 'Resumen de tu equipo y acciones rapidas.'
    'Rendimiento'       = 'Ajustes que reducen la carga del sistema, pensados para PCs lentos.'
    'Juegos'            = 'Prioridades y funciones para jugar con menos tirones.'
    'Perifericos y red' = 'Raton, USB y conexion de red.'
    'Privacidad'        = 'Telemetria, busqueda web, anuncios y notificaciones.'
    'Sistema'           = 'Cambian el comportamiento de Windows. Revisalos antes de aplicar.'
    'Limpieza'          = 'Libera espacio y quita apps preinstaladas.'
}

# ---------- Interfaz ----------
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="KL Optimizer" Width="1080" Height="740"
        WindowStartupLocation="CenterScreen" WindowStyle="None" AllowsTransparency="True"
        Background="Transparent" ResizeMode="CanMinimize"
        FontFamily="Segoe UI Variable Text, Segoe UI" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Background" Value="#2E2E33"/>
      <Setter Property="Foreground" Value="#F2F2F5"/>
      <Setter Property="Padding" Value="16,8"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid>
              <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="8"/>
              <Border x:Name="hl" Background="White" Opacity="0" CornerRadius="8" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="hl" Property="Opacity" Value="0.10"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="hl" Property="Opacity" Value="0.18"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#A5A5AE"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="bd" CornerRadius="8" Padding="12,10" Margin="0,2" Background="Transparent">
              <StackPanel Orientation="Horizontal">
                <TextBlock Text="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}"
                           FontFamily="Segoe MDL2 Assets" FontSize="16" Width="28" VerticalAlignment="Center"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="bd" Property="Background" Value="#222226"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#27344D"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Tick" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="box" Width="22" Height="22" CornerRadius="6" Background="Transparent"
                    BorderBrush="#6B6B74" BorderThickness="1.5">
              <Path x:Name="tick" Data="M5,11.5 L9.5,16 L17,7" Stroke="White" StrokeThickness="2"
                    StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Visibility="Collapsed"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#3A86FF"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="box" Property="Background" Value="#3A86FF"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#3A86FF"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Track x:Name="PART_Track" IsDirectionReversed="True">
              <Track.Thumb>
                <Thumb>
                  <Thumb.Template>
                    <ControlTemplate TargetType="Thumb">
                      <Border Background="#4A4A52" CornerRadius="4" Margin="1"/>
                    </ControlTemplate>
                  </Thumb.Template>
                </Thumb>
              </Track.Thumb>
            </Track>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border Margin="10" CornerRadius="12" Background="#1C1C1E" BorderBrush="#303036" BorderThickness="1">
    <Border.Effect><DropShadowEffect BlurRadius="22" ShadowDepth="0" Opacity="0.55"/></Border.Effect>
    <Grid>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="220"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <Border x:Name="Sidebar" Grid.Column="0" Background="#151517" CornerRadius="12,0,0,12" Padding="14,18,14,14">
        <DockPanel>
          <StackPanel DockPanel.Dock="Top" Margin="8,4,0,26">
            <TextBlock Text="KL Optimizer" Foreground="#F2F2F5" FontSize="20" FontWeight="SemiBold"/>
            <TextBlock Text="Optimizador para Windows" Foreground="#80808A" FontSize="12" Margin="0,2,0,0"/>
          </StackPanel>
          <TextBlock DockPanel.Dock="Bottom" Text="Ejecutar como administrador" Foreground="#5E5E67" FontSize="11" Margin="8,0,0,0"/>
          <StackPanel x:Name="NavPanel"/>
        </DockPanel>
      </Border>

      <Grid Grid.Column="1">
        <Grid.RowDefinitions>
          <RowDefinition Height="40"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="84"/>
        </Grid.RowDefinitions>

        <Grid x:Name="TitleBar" Grid.Row="0" Background="Transparent">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,6,10,0">
            <Button x:Name="BtnMin" Background="Transparent" Padding="0" Width="40" Height="28"
                    FontFamily="Segoe MDL2 Assets" FontSize="10" Content="&#xE921;"/>
            <Button x:Name="BtnClose" Background="Transparent" Padding="0" Width="40" Height="28"
                    FontFamily="Segoe MDL2 Assets" FontSize="10" Content="&#xE8BB;"/>
          </StackPanel>
        </Grid>

        <StackPanel Grid.Row="1" Margin="28,0,28,16">
          <TextBlock x:Name="HeadTitle" Foreground="#F2F2F5" FontSize="26" FontWeight="SemiBold"/>
          <TextBlock x:Name="HeadDesc" Foreground="#8E8E98" FontSize="13" Margin="0,4,0,0" TextWrapping="Wrap"/>
        </StackPanel>

        <ScrollViewer x:Name="Scroll" Grid.Row="2" Margin="28,0,12,0" VerticalScrollBarVisibility="Auto">
          <StackPanel x:Name="Content"/>
        </ScrollViewer>

        <Border x:Name="ActionBar" Grid.Row="3" Margin="28,12,28,0" Padding="12,10" CornerRadius="10"
                Background="#232327" BorderBrush="#303036" BorderThickness="1">
          <DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="BtnUndo" Content="Revertir seleccionadas" Background="#3A2C30" Foreground="#FF9A9A"/>
              <Button x:Name="BtnApply" Content="Aplicar seleccionadas" Background="#3A86FF" Foreground="White" Margin="8,0,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <TextBlock x:Name="CountText" Foreground="#8E8E98" FontSize="13" VerticalAlignment="Center" Margin="4,0,14,0" Text="0 seleccionadas"/>
              <Button x:Name="BtnRec" Content="Recomendadas" Padding="12,6" FontSize="12"/>
              <Button x:Name="BtnNone" Content="Limpiar" Padding="12,6" FontSize="12" Margin="6,0,0,0"/>
            </StackPanel>
          </DockPanel>
        </Border>

        <Border Grid.Row="4" Margin="28,10,28,20" CornerRadius="10" Background="#121214" BorderBrush="#26262B" BorderThickness="1">
          <TextBox x:Name="Log" IsReadOnly="True" Background="Transparent" Foreground="#8FD6A8" BorderThickness="0"
                   FontFamily="Consolas" FontSize="12" Padding="10,8" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Parse($xaml)
$script:Window    = $window
$script:Log       = $window.FindName('Log')
$script:HeadTitle = $window.FindName('HeadTitle')
$script:HeadDesc  = $window.FindName('HeadDesc')
$script:Scroll    = $window.FindName('Scroll')
$script:ActionBar = $window.FindName('ActionBar')
$script:CountText = $window.FindName('CountText')
$ContentPanel     = $window.FindName('Content')
$NavPanel         = $window.FindName('NavPanel')

function Brush($hex) { (New-Object Windows.Media.BrushConverter).ConvertFromString($hex) }

function Write-Log($msg) {
    $script:Log.AppendText("$msg`r`n")
    $script:Log.ScrollToEnd()
    $script:Window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Render)
}

function Invoke-Tweak($t, $mode) {
    $block = if ($mode -eq 'Apply') { $t.Apply } else { $t.Undo }
    if (-not $block) { Write-Log "[$($t.Name)] no tiene reversion automatica."; return }
    $verbo = if ($mode -eq 'Apply') { 'aplicando' } else { 'revirtiendo' }
    Write-Log "[$($t.Name)] $verbo..."
    try { & $block | Out-Null; Write-Log '   OK' }
    catch { Write-Log "   ERROR: $($_.Exception.Message)" }
}

function Update-Count {
    $n = @($script:Rows | Where-Object { $_.Check.IsChecked }).Count
    $script:CountText.Text = "$n seleccionadas"
}

function Select-Recommended {
    foreach ($r in $script:Rows) { $r.Check.IsChecked = [bool]($r.Tweak.Risk -eq 'Bajo' -and $r.Tweak.Undo) }
    Update-Count
}

function Invoke-Selected($mode) {
    $sel = @($script:Rows | Where-Object { $_.Check.IsChecked })
    if ($sel.Count -eq 0) { Write-Log 'No hay nada seleccionado.'; return }
    $accion = if ($mode -eq 'Apply') { 'aplicar' } else { 'revertir' }
    $msg = "Se van a $accion $($sel.Count) ajustes."
    if ($mode -eq 'Apply' -and @($sel | Where-Object { $_.Tweak.Risk -eq 'Alto' }).Count -gt 0) {
        $msg += "`n`nIncluye ajustes de riesgo ALTO (Windows Update o bloatware). Revisalos antes de continuar."
    }
    $msg += "`n`nContinuar?"
    if ([System.Windows.MessageBox]::Show($msg, 'KL Optimizer', 'YesNo', 'Question') -ne 'Yes') { return }
    foreach ($r in $sel) { Invoke-Tweak $r.Tweak $mode }
    Write-Log 'Listo. Reinicia el PC para que todo surta efecto.'
}

function Invoke-Restore {
    Write-Log 'Creando punto de restauracion...'
    try {
        Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' SystemRestorePointCreationFrequency 0
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop
        Checkpoint-Computer -Description 'antes_de_KL_Optimizer' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Write-Log '   Punto de restauracion creado.'
    } catch { Write-Log "   ERROR: $($_.Exception.Message)" }
}

function Show-Section($name) {
    foreach ($k in @($script:Panels.Keys)) {
        $script:Panels[$k].Visibility = if ($k -eq $name) { 'Visible' } else { 'Collapsed' }
    }
    $script:HeadTitle.Text = $name
    $script:HeadDesc.Text  = $script:SectionDesc[$name]
    $script:ActionBar.Visibility = if ($name -eq 'Inicio') { 'Collapsed' } else { 'Visible' }
    $script:Scroll.ScrollToTop()
}

function New-Card {
    $b = New-Object Windows.Controls.Border
    $b.Background = Brush '#26262A'
    $b.BorderBrush = Brush '#34343A'
    $b.BorderThickness = New-Object Windows.Thickness(1)
    $b.CornerRadius = New-Object Windows.CornerRadius(10)
    $b.Padding = New-Object Windows.Thickness(16, 14, 16, 14)
    $b.Margin = New-Object Windows.Thickness(0, 0, 12, 12)
    $b.Width = 372
    return $b
}

# ---------- Cabecera de ventana ----------
$window.FindName('TitleBar').Add_MouseLeftButtonDown({ $script:Window.DragMove() })
$window.FindName('Sidebar').Add_MouseLeftButtonDown({ $script:Window.DragMove() })
$window.FindName('BtnMin').Add_Click({ $script:Window.WindowState = 'Minimized' })
$window.FindName('BtnClose').Add_Click({ $script:Window.Close() })

# ---------- Paneles ----------
$script:Panels = @{}
$script:Rows = @()

# Inicio
$homePanel = New-Object Windows.Controls.StackPanel
$info = [ordered]@{}
try { $cs = Get-CimInstance Win32_ComputerSystem; $info['Equipo'] = ("$($cs.Manufacturer) $($cs.Model)").Trim() } catch {}
try { $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1; $info['Procesador'] = "$($cpu.Name.Trim()) - $($cpu.NumberOfCores) nucleos" } catch {}
$ramGB = 0
try { $ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB); $info['Memoria RAM'] = "$ramGB GB" } catch {}
try { $info['Grafica'] = (Get-CimInstance Win32_VideoController | Select-Object -First 1).Name } catch {}
try { $d = Get-PhysicalDisk | Select-Object -First 1; $info['Disco'] = "$($d.MediaType) - $([math]::Round($d.Size / 1GB)) GB" } catch {}
try { $os = Get-CimInstance Win32_OperatingSystem; $info['Windows'] = "$($os.Caption) (build $($os.BuildNumber))" } catch {}

$wrapInfo = New-Object Windows.Controls.WrapPanel
foreach ($k in $info.Keys) {
    $card = New-Card
    $sp = New-Object Windows.Controls.StackPanel
    $l = New-Object Windows.Controls.TextBlock; $l.Text = $k.ToUpper(); $l.FontSize = 11; $l.Foreground = Brush '#80808A'
    $v = New-Object Windows.Controls.TextBlock; $v.Text = [string]$info[$k]; $v.FontSize = 14; $v.Foreground = Brush '#F2F2F5'
    $v.TextWrapping = 'Wrap'; $v.Margin = New-Object Windows.Thickness(0, 4, 0, 0)
    $sp.Children.Add($l) | Out-Null; $sp.Children.Add($v) | Out-Null
    $card.Child = $sp
    $wrapInfo.Children.Add($card) | Out-Null
}
$homePanel.Children.Add($wrapInfo) | Out-Null

$consejo = 'Empieza creando un punto de restauracion y luego aplica las recomendadas.'
if ($ramGB -gt 0 -and $ramGB -le 4) { $consejo = 'Tienes 4 GB de RAM o menos: ampliarla es la mejora mas grande. Estos ajustes ayudan, pero no hacen milagros.' }
$tip = New-Object Windows.Controls.TextBlock
$tip.Text = $consejo; $tip.Foreground = Brush '#8E8E98'; $tip.FontSize = 13; $tip.TextWrapping = 'Wrap'
$tip.Margin = New-Object Windows.Thickness(0, 4, 12, 16)
$homePanel.Children.Add($tip) | Out-Null

$quick = New-Object Windows.Controls.StackPanel
$quick.Orientation = 'Horizontal'
$bR = New-Object Windows.Controls.Button
$bR.Content = 'Crear punto de restauracion'; $bR.Background = Brush '#3A86FF'; $bR.Foreground = Brush '#FFFFFF'
$bR.Add_Click({ Invoke-Restore })
$bA = New-Object Windows.Controls.Button
$bA.Content = 'Aplicar recomendadas'; $bA.Margin = New-Object Windows.Thickness(8, 0, 0, 0)
$bA.Add_Click({ Select-Recommended; Invoke-Selected 'Apply' })
$quick.Children.Add($bR) | Out-Null; $quick.Children.Add($bA) | Out-Null
$homePanel.Children.Add($quick) | Out-Null
$script:Panels['Inicio'] = $homePanel

# Categorias con ajustes
$riskStyle = @{
    'Bajo'  = @('#1F3A2A', '#7EE2A8')
    'Medio' = @('#3D3420', '#F2C94C')
    'Alto'  = @('#402326', '#FF8585')
}
foreach ($catName in 'Rendimiento', 'Juegos', 'Perifericos y red', 'Privacidad', 'Sistema', 'Limpieza') {
    $wrap = New-Object Windows.Controls.WrapPanel
    foreach ($t in ($Tweaks | Where-Object { $_.Category -eq $catName })) {
        $card = New-Card
        $grid = New-Object Windows.Controls.Grid
        $grid.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition)) | Out-Null
        $rd = New-Object Windows.Controls.RowDefinition; $rd.Height = [Windows.GridLength]::Auto
        $grid.RowDefinitions.Add($rd) | Out-Null
        $c1 = New-Object Windows.Controls.ColumnDefinition
        $c2 = New-Object Windows.Controls.ColumnDefinition; $c2.Width = [Windows.GridLength]::Auto
        $grid.ColumnDefinitions.Add($c1) | Out-Null
        $grid.ColumnDefinitions.Add($c2) | Out-Null

        $stack = New-Object Windows.Controls.StackPanel
        $title = New-Object Windows.Controls.TextBlock
        $title.Text = $t.Name; $title.FontSize = 14; $title.FontWeight = 'SemiBold'
        $title.Foreground = Brush '#F2F2F5'; $title.TextWrapping = 'Wrap'
        $desc = New-Object Windows.Controls.TextBlock
        $desc.Text = $t.Desc; $desc.FontSize = 12; $desc.Foreground = Brush '#8E8E98'
        $desc.TextWrapping = 'Wrap'; $desc.Margin = New-Object Windows.Thickness(0, 4, 10, 12)
        $stack.Children.Add($title) | Out-Null; $stack.Children.Add($desc) | Out-Null
        [Windows.Controls.Grid]::SetRow($stack, 0); [Windows.Controls.Grid]::SetColumn($stack, 0)

        $chk = New-Object Windows.Controls.CheckBox
        $chk.Style = $window.FindResource('Tick')
        $chk.VerticalAlignment = 'Top'
        $chk.Add_Checked({ Update-Count }); $chk.Add_Unchecked({ Update-Count })
        [Windows.Controls.Grid]::SetRow($chk, 0); [Windows.Controls.Grid]::SetColumn($chk, 1)

        $bottom = New-Object Windows.Controls.DockPanel
        $pill = New-Object Windows.Controls.Border
        $pill.CornerRadius = New-Object Windows.CornerRadius(10)
        $pill.Padding = New-Object Windows.Thickness(9, 2, 9, 2)
        $pill.Background = Brush $riskStyle[$t.Risk][0]
        $pill.VerticalAlignment = 'Center'
        $pt = New-Object Windows.Controls.TextBlock
        $pt.Text = "Riesgo $($t.Risk.ToLower())"; $pt.FontSize = 11
        $pt.Foreground = Brush $riskStyle[$t.Risk][1]
        $pill.Child = $pt

        $btns = New-Object Windows.Controls.StackPanel; $btns.Orientation = 'Horizontal'
        [Windows.Controls.DockPanel]::SetDock($btns, 'Right')
        $bOn = New-Object Windows.Controls.Button
        $bOn.Content = 'Aplicar'; $bOn.Padding = New-Object Windows.Thickness(12, 4, 12, 4); $bOn.FontSize = 12
        $bOn.Tag = $t
        $bOn.Add_Click({ param($s, $e) Invoke-Tweak $s.Tag 'Apply' })
        $bOff = New-Object Windows.Controls.Button
        $bOff.Content = 'Revertir'; $bOff.Padding = New-Object Windows.Thickness(12, 4, 12, 4); $bOff.FontSize = 12
        $bOff.Margin = New-Object Windows.Thickness(6, 0, 0, 0)
        $bOff.Tag = $t
        if (-not $t.Undo) { $bOff.IsEnabled = $false }
        $bOff.Add_Click({ param($s, $e) Invoke-Tweak $s.Tag 'Undo' })
        $btns.Children.Add($bOn) | Out-Null; $btns.Children.Add($bOff) | Out-Null
        $bottom.Children.Add($btns) | Out-Null
        $bottom.Children.Add($pill) | Out-Null
        [Windows.Controls.Grid]::SetRow($bottom, 1); [Windows.Controls.Grid]::SetColumnSpan($bottom, 2)

        $grid.Children.Add($stack) | Out-Null
        $grid.Children.Add($chk) | Out-Null
        $grid.Children.Add($bottom) | Out-Null
        $card.Child = $grid
        $wrap.Children.Add($card) | Out-Null
        $script:Rows += [pscustomobject]@{ Check = $chk; Tweak = $t }
    }
    $script:Panels[$catName] = $wrap
}

foreach ($k in $script:Panels.Keys) { $ContentPanel.Children.Add($script:Panels[$k]) | Out-Null }

# ---------- Menu lateral ----------
$navItems = @(
    @{ N = 'Inicio';            G = [char]0xE80F },
    @{ N = 'Rendimiento';       G = [char]0xE945 },
    @{ N = 'Juegos';            G = [char]0xE7FC },
    @{ N = 'Perifericos y red'; G = [char]0xE774 },
    @{ N = 'Privacidad';        G = [char]0xEA18 },
    @{ N = 'Sistema';           G = [char]0xE713 },
    @{ N = 'Limpieza';          G = [char]0xE74D }
)
$firstNav = $null
foreach ($n in $navItems) {
    $rb = New-Object Windows.Controls.RadioButton
    $rb.Content = $n.N
    $rb.Tag = [string]$n.G
    $rb.GroupName = 'nav'
    $rb.Style = $window.FindResource('Nav')
    $rb.Add_Checked({ param($s, $e) Show-Section $s.Content })
    $NavPanel.Children.Add($rb) | Out-Null
    if (-not $firstNav) { $firstNav = $rb }
}

# ---------- Botones de la barra de acciones ----------
$window.FindName('BtnApply').Add_Click({ Invoke-Selected 'Apply' })
$window.FindName('BtnUndo').Add_Click({ Invoke-Selected 'Undo' })
$window.FindName('BtnRec').Add_Click({ Select-Recommended })
$window.FindName('BtnNone').Add_Click({
    foreach ($r in $script:Rows) { $r.Check.IsChecked = $false }
    Update-Count
})

$firstNav.IsChecked = $true
Write-Log 'KL Optimizer listo. Se recomienda crear un punto de restauracion primero.'
$window.ShowDialog() | Out-Null
