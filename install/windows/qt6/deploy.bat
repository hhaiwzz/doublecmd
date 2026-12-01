@echo off

rem Copy the Qt6 files that Double Commander (Qt6 widgetset) needs.
rem Usage: deploy.bat <folder with doublecmd.exe>
rem
rem Needs:
rem   QT6_DIR - Qt6 folder, for example C:\Qt\6.8.3\msvc2022_64
rem   Qt6Pas6.dll in the target folder (from install\windows\lib\x86_64,
rem   see build-qt6pas.bat)
rem
rem What gets copied:
rem   Qt6Core.dll, Qt6Gui.dll, Qt6Widgets.dll, ... - Qt libraries
rem   platforms\qwindows.dll                      - Windows platform plugin
rem   styles\qmodernwindowsstyle.dll              - Windows 11 / Vista look
rem   imageformats\*.dll                          - extra image formats
rem   vcruntime140.dll, msvcp140.dll, ...         - Visual C++ runtime

set DC_QT_TARGET=%~1
if "%DC_QT_TARGET%" == "" (
  echo ERROR: Target folder not set
  exit /B 1
)
if "%QT6_DIR%" == "" set QT6_DIR=%QT_ROOT_DIR%
if "%QT6_DIR%" == "" (
  echo ERROR: Set QT6_DIR to the Qt6 folder, for example C:\Qt\6.8.3\msvc2022_64
  exit /B 1
)
if not exist "%DC_QT_TARGET%\Qt6Pas6.dll" (
  echo ERROR: Qt6Pas6.dll not found in %DC_QT_TARGET%
  exit /B 1
)

rem Qt6Pas6.dll links to the Qt libraries, so windeployqt finds all of them from it
"%QT6_DIR%\bin\windeployqt.exe" --release --no-translations --no-system-d3d-compiler --no-opengl-sw --no-compiler-runtime --dir "%DC_QT_TARGET%" "%DC_QT_TARGET%\Qt6Pas6.dll" || exit /B 1

rem Native Windows 11 style (Qt 6.7 and newer), make sure it is there
if exist "%QT6_DIR%\plugins\styles\qmodernwindowsstyle.dll" (
  mkdir "%DC_QT_TARGET%\styles" 2> NUL
  copy /Y "%QT6_DIR%\plugins\styles\qmodernwindowsstyle.dll" "%DC_QT_TARGET%\styles\"
)

rem Visual C++ runtime, needed by Qt built with Visual Studio
if not "%VCToolsRedistDir%" == "" (
  copy /Y "%VCToolsRedistDir%x64\Microsoft.VC143.CRT\*.dll" "%DC_QT_TARGET%\"
)
exit /B 0
