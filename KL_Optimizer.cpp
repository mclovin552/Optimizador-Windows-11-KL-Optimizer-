#include <iostream>
#include <string>
#include <cstdlib>
#include <windows.h>
#include <shellapi.h>

void cmd(const std::string& c) { system(c.c_str()); }
void ps(const std::string& c) { system(("powershell -NoProfile -Command \"" + c + "\"").c_str()); }

void svc(const std::string& nombre) {
    system(("sc config " + nombre + " start= disabled >nul 2>&1").c_str());
    system(("sc stop " + nombre + " >nul 2>&1").c_str());
    std::cout << "Servicio " << nombre << " desactivado." << std::endl;
}

void tarea(const std::string& ruta) {
    int r = system(("schtasks /change /tn \"" + ruta + "\" /disable >nul 2>&1").c_str());
    if (r == 0) std::cout << "Tarea desactivada: " << ruta << std::endl;
    else std::cout << "Tarea no existe en este Windows (se omite): " << ruta << std::endl;
}

bool esAdministrador() {
    return system("net session >nul 2>&1") == 0;
}

void aplicar(int op) {
    switch (op) {
    case 1:
        ps(R"x(foreach($n in 'Microsoft.BingNews','Microsoft.BingWeather','Microsoft.GetHelp','Microsoft.Getstarted','Microsoft.MicrosoftSolitaireCollection','Microsoft.People','Microsoft.WindowsFeedbackHub','Microsoft.YourPhone','Microsoft.ZuneMusic','Microsoft.ZuneVideo','Microsoft.SkypeApp','Microsoft.MixedReality.Portal'){Get-AppxPackage -AllUsers -Name $n | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue})x");
        break;

    case 2:
        cmd("dism /online /Cleanup-Image /StartComponentCleanup /ResetBase");
        cmd("net stop wuauserv >nul 2>&1");
        cmd(R"(rd /s /q "C:\Windows\SoftwareDistribution\Download" 2>nul)");
        cmd("net start wuauserv >nul 2>&1");
        cmd(R"(del /q /f /s "%TEMP%\*" >nul 2>&1)");
        cmd(R"(del /q /f /s "C:\Windows\Temp\*" >nul 2>&1)");
        break;

    case 3:
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection" /v AllowTelemetry /t REG_DWORD /d 0 /f)");
        svc("DiagTrack");
        svc("dmwappushservice");
        tarea(R"(\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser)");
        tarea(R"(\Microsoft\Windows\Application Experience\ProgramDataUpdater)");
        tarea(R"(\Microsoft\Windows\Customer Experience Improvement Program\Consolidator)");
        break;

    case 4:
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" /v NoAutoUpdate /t REG_DWORD /d 1 /f)");
        svc("wuauserv");
        svc("UsoSvc");
        break;

    case 5:
        ps(R"x(foreach($s in 'MapsBroker','RetailDemo','Fax','WMPNetworkSvc','WerSvc','PcaSvc','DiagTrack','dmwappushservice','lfsvc','SharedAccess'){Set-Service $s -StartupType Disabled -ErrorAction SilentlyContinue; Stop-Service $s -Force -ErrorAction SilentlyContinue})x");
        break;

    case 6:
        ps(R"x($k='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'; if(!(Test-Path $k)){New-Item $k -Force | Out-Null}; (Get-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run').Property | ForEach-Object { Set-ItemProperty $k -Name $_ -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary })x");
        break;

    case 7:
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" /v VisualFXSetting /t REG_DWORD /d 2 /f)");
        cmd(R"(reg add "HKCU\Control Panel\Desktop" /v UserPreferencesMask /t REG_BINARY /d 9012038010000000 /f)");
        cmd(R"(reg add "HKCU\Control Panel\Desktop\WindowMetrics" /v MinAnimate /t REG_SZ /d 0 /f)");
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v TaskbarAnimations /t REG_DWORD /d 0 /f)");
        break;

    case 8:
        ps(R"x($g=(powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61) -replace '.*: ([a-f0-9-]{36}).*','$1'; powercfg -setactive $g)x");
        break;

    case 9:
        cmd(R"(del /q /f /s "%TEMP%\*" >nul 2>&1)");
        cmd(R"(del /q /f /s "C:\Windows\Temp\*" >nul 2>&1)");
        cmd(R"(del /q /f /s "C:\Windows\Prefetch\*" >nul 2>&1)");
        cmd("ipconfig /flushdns");
        break;

    case 10:
        svc("SysMain");
        break;

    case 11:
        cmd(R"(reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v OneDrive /f >nul 2>&1)");
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive" /v DisableFileSyncNGSC /t REG_DWORD /d 1 /f)");
        break;

    case 12:
        cmd(R"(reg add "HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl" /v Win32PrioritySeparation /t REG_DWORD /d 38 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v SystemResponsiveness /t REG_DWORD /d 0 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" /v NetworkThrottlingIndex /t REG_DWORD /d 4294967295 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" /v "GPU Priority" /t REG_DWORD /d 8 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" /v Priority /t REG_DWORD /d 6 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" /v "Scheduling Category" /t REG_SZ /d High /f)");
        cmd(R"(reg add "HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling" /v PowerThrottlingOff /t REG_DWORD /d 1 /f)");
        cmd(R"(reg add "HKCU\Control Panel\Desktop" /v MenuShowDelay /t REG_SZ /d 0 /f)");
        cmd("fsutil behavior set disablelastaccess 1");
        cmd("fsutil behavior set disable8dot3 1");
        break;

    case 13: {
        int seguras[] = {2,3,6,7,8,9,12,14,15,16,17,18,19,20,25,26};
        for (int o : seguras) aplicar(o);
        std::cout << "Optimizaciones aplicadas. Reinicia el PC." << std::endl;
        break;
    }

    case 14:
        cmd(R"(reg add "HKCU\System\GameConfigStore" /v GameDVR_Enabled /t REG_DWORD /d 0 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR" /v AllowGameDVR /t REG_DWORD /d 0 /f)");
        break;

    case 15:
        cmd(R"(reg add "HKCU\Software\Microsoft\GameBar" /v AutoGameModeEnabled /t REG_DWORD /d 1 /f)");
        cmd(R"(reg add "HKCU\Software\Microsoft\GameBar" /v AllowAutoGameMode /t REG_DWORD /d 1 /f)");
        break;

    case 16:
        cmd(R"(reg add "HKCU\Control Panel\Mouse" /v MouseSpeed /t REG_SZ /d 0 /f)");
        cmd(R"(reg add "HKCU\Control Panel\Mouse" /v MouseThreshold1 /t REG_SZ /d 0 /f)");
        cmd(R"(reg add "HKCU\Control Panel\Mouse" /v MouseThreshold2 /t REG_SZ /d 0 /f)");
        break;

    case 17:
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications" /v ToastEnabled /t REG_DWORD /d 0 /f)");
        break;

    case 18:
        cmd(R"(reg add "HKCU\Software\Microsoft\GameBar" /v UseNexusForGameBarEnabled /t REG_DWORD /d 0 /f)");
        cmd(R"(reg add "HKCU\Software\Microsoft\GameBar" /v ShowStartupPanel /t REG_DWORD /d 0 /f)");
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR" /v AppCaptureEnabled /t REG_DWORD /d 0 /f)");
        break;

    case 19:
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v EnableTransparency /t REG_DWORD /d 0 /f)");
        break;

    case 20:
        ps(R"x(foreach($n in 'SubscribedContent-338387Enabled','SubscribedContent-338388Enabled','SubscribedContent-338389Enabled','SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled'){Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name $n -Value 0 -Type DWord -ErrorAction SilentlyContinue})x");
        break;

    case 21:
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search" /v AllowCortana /t REG_DWORD /d 0 /f)");
        cmd(R"(reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search" /v DisableWebSearch /t REG_DWORD /d 1 /f)");
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Search" /v BingSearchEnabled /t REG_DWORD /d 0 /f)");
        break;

    case 22:
        svc("WSearch");
        break;

    case 23:
        cmd(R"(reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "com.squirrel.Teams.Teams" /f >nul 2>&1)");
        cmd(R"(reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" /v TaskbarMn /t REG_DWORD /d 0 /f)");
        break;

    case 24:
        svc("Spooler");
        break;

    case 25:
        cmd("powercfg -setacvalueindex scheme_current 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0");
        cmd("powercfg -setactive scheme_current");
        break;

    case 26:
        ps("Disable-NetAdapterPowerManagement -Name '*' -ErrorAction SilentlyContinue");
        break;

    case 27:
        ps(R"x(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' | ForEach-Object { Set-ItemProperty -Path $_.PSPath -Name TcpAckFrequency -Value 1 -Type DWord; Set-ItemProperty -Path $_.PSPath -Name TCPNoDelay -Value 1 -Type DWord })x");
        break;

    default:
        std::cout << "Opcion no valida" << std::endl;
    }
}

void mostrarMenu() {
    std::cout << std::endl << "Hola Bienvenido A KL Optimizer" << std::endl;
    std::cout << "[1] Eliminar Bloatware" << std::endl;
    std::cout << "[2] Liberar Espacio" << std::endl;
    std::cout << "[3] Quitar Telemetria" << std::endl;
    std::cout << "[4] Desactivar Windows update" << std::endl;
    std::cout << "[5] Desactivar Procesos" << std::endl;
    std::cout << "[6] Reducir programas de inicio" << std::endl;
    std::cout << "[7] Desactivar efectos visuales" << std::endl;
    std::cout << "[8] Plan de energia de alto rendimiento" << std::endl;
    std::cout << "[9] Limpiar archivos temporales" << std::endl;
    std::cout << "[10] Desactivar SysMain (Superfetch)" << std::endl;
    std::cout << "[11] Desactivar OneDrive al inicio" << std::endl;
    std::cout << "[12] Ajustes de registro seguros" << std::endl;
    std::cout << "[13] Aplicar todas las optimizaciones seguras" << std::endl;
    std::cout << "[14] Desactivar Game Bar y grabacion en segundo plano" << std::endl;
    std::cout << "[15] Activar modo Juego de Windows" << std::endl;
    std::cout << "[16] Desactivar aceleracion del raton (precision del puntero)" << std::endl;
    std::cout << "[17] Desactivar notificaciones emergentes" << std::endl;
    std::cout << "[18] Desactivar Xbox Game Bar overlay" << std::endl;
    std::cout << "[19] Desactivar transparencias de Windows" << std::endl;
    std::cout << "[20] Desactivar sugerencias y anuncios del sistema" << std::endl;
    std::cout << "[21] Desactivar Cortana" << std::endl;
    std::cout << "[22] Desactivar indexacion de busqueda" << std::endl;
    std::cout << "[23] Desactivar Teams al inicio" << std::endl;
    std::cout << "[24] Desactivar Print Spooler si no tienes impresora" << std::endl;
    std::cout << "[25] Optimizar perifericos: desactivar suspension USB selectiva" << std::endl;
    std::cout << "[26] Optimizar red: desactivar ahorro de energia del adaptador" << std::endl;
    std::cout << "[27] Desactivar Nagle en TCP (menos latencia en juegos online)" << std::endl;
    std::cout << "[0] Salir" << std::endl;
}

const char* URL_SCRIPT = "https://raw.githubusercontent.com/mclovin552/KL-Optimizer/main/KLOptimizer.ps1";

void relanzarComoAdmin() {
    char ruta[MAX_PATH];
    GetModuleFileNameA(NULL, ruta, MAX_PATH);
    ShellExecuteA(NULL, "runas", ruta, NULL, NULL, SW_SHOWNORMAL);
}

void abrirInterfaz() {
    char ruta[MAX_PATH];
    GetModuleFileNameA(NULL, ruta, MAX_PATH);
    std::string carpeta(ruta);
    carpeta = carpeta.substr(0, carpeta.find_last_of("\\/"));
    std::string script = carpeta + "\\KLOptimizer.ps1";

    if (GetFileAttributesA(script.c_str()) != INVALID_FILE_ATTRIBUTES) {
        std::cout << "Abriendo interfaz grafica..." << std::endl;
        system(("powershell -NoProfile -ExecutionPolicy Bypass -File \"" + script + "\"").c_str());
    } else {
        std::cout << "No encuentro KLOptimizer.ps1 junto al .exe. Descargandolo..." << std::endl;
        system((std::string("powershell -NoProfile -ExecutionPolicy Bypass -Command \"irm '") + URL_SCRIPT + "' | iex\"").c_str());
    }
}

void menuConsola() {
    int opciones = -1;
    do {
        mostrarMenu();
        std::cout << "Escoge una de estas: ";

        if (!(std::cin >> opciones)) {
            std::cin.clear();
            std::cin.ignore(10000, '\n');
            std::cout << "Escribe solo el numero de la opcion." << std::endl;
            opciones = -1;
            continue;
        }

        if (opciones != 0) {
            aplicar(opciones);
            std::cout << std::endl << "Listo. Presiona Enter para volver al menu...";
            std::cin.ignore(10000, '\n');
            std::cin.get();
        }
    } while (opciones != 0);
}

int main() {
    if (!esAdministrador()) {
        relanzarComoAdmin();
        return 0;
    }

    std::string Punto_restauracion;
    std::cout << "Hola Antes de entrar al menu de optimizar Primero Quieres Hacer un Punto de Restauracion" << std::endl;
    std::cout << "(S) (N) : ";
    std::cin >> Punto_restauracion;

    if (Punto_restauracion == "s" || Punto_restauracion == "S") {
        std::cout << "Creando Punto De Restauracion" << std::endl;
        system("powershell -Command \"Checkpoint-Computer -Description 'antes_del_Optimizador' -RestorePointType 'MODIFY_SETTINGS'; Get-ComputerRestorePoint | Select-Object -Last 1 | Format-List\"");
    } else {
        std::cout << "Es Recomendable Hacer Un Punto De Restauracion Pero Bueno Sigamos" << std::endl;
    }

    int modo = -1;
    do {
        std::cout << std::endl << "KL Optimizer" << std::endl;
        std::cout << "[1] Interfaz grafica" << std::endl;
        std::cout << "[2] Menu de consola" << std::endl;
        std::cout << "[0] Salir" << std::endl;
        std::cout << "Escoge una: ";

        if (!(std::cin >> modo)) {
            std::cin.clear();
            std::cin.ignore(10000, '\n');
            modo = -1;
            continue;
        }

        if (modo == 1) abrirInterfaz();
        else if (modo == 2) menuConsola();
    } while (modo != 0);

    return 0;
}
