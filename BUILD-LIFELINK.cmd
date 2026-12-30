@echo off
setlocal
pushd "%~dp0" || exit /b 1
title LifeLink - Build Android update
echo LifeLink Step 7 - build on the same PC used for Step 6
echo.
if not exist "pubspec.yaml" goto wrongfolder
where flutter >nul 2>&1 || goto missing
echo Checking Flutter packages...
call flutter pub get
if errorlevel 1 goto failed
echo Building the Android update. Keep this window open.
call flutter build apk --debug
if errorlevel 1 goto failed
if not exist "build\app\outputs\flutter-apk\app-debug.apk" goto failed
echo.
echo Ready! Copy app-debug.apk to both phones. Choose Update when prompted.
echo Remember to publish the reviewed Step 7 Firestore rules for the new features.
start "" explorer.exe "%CD%\build\app\outputs\flutter-apk"
popd
pause
exit /b 0
:missing
echo Flutter was not found on PATH. Open the extracted folder in Android Studio.
echo Run flutter pub get and flutter build apk --debug in its terminal.
goto failed
:wrongfolder
echo Please extract the entire ZIP before running this file.
:failed
echo Build did not finish. Your Step 6 installation is unchanged.
echo Keep this window open to read the first error.
popd
pause
exit /b 1
