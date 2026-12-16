@echo off
REM Compila el APK en una PC con Windows que ya tiene Flutter y Android Studio.
REM Requiere Git for Windows (trae "bash").
cd /d "%~dp0"
bash tool/preparar_android.sh || goto :error
call flutter pub get || goto :error
call dart run flutter_launcher_icons || goto :error
call flutter build apk --release || goto :error
echo.
echo Listo. El APK esta en: build\app\outputs\flutter-apk\app-release.apk
pause
exit /b 0
:error
echo.
echo Ocurrio un error al compilar. Revisa los mensajes de arriba.
pause
exit /b 1
