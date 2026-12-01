@echo off

rem Build Qt6Pas6.dll: the Free Pascal bindings library for Qt6.
rem Double Commander built with the Qt6 widgetset needs it next to doublecmd.exe.
rem
rem Qt6Pas is made for the MinGW compiler, so use the MinGW build of Qt
rem and have MinGW (g++, mingw32-make) in PATH, for example
rem C:\Qt\Tools\mingw1310_64\bin.
rem Needs:
rem   QT6_DIR      - Qt6 folder, for example C:\Qt\6.8.3\mingw_64
rem   LAZARUS_HOME - Lazarus folder (found from lazbuild.exe if not set)
rem Result:
rem   install\windows\lib\x86_64\Qt6Pas6.dll

if "%QT6_DIR%" == "" set QT6_DIR=%QT_ROOT_DIR%
if "%QT6_DIR%" == "" (
  echo ERROR: Set QT6_DIR to the Qt6 folder, for example C:\Qt\6.8.3\mingw_64
  exit /B 1
)

if "%LAZARUS_HOME%" == "" (
  for /f "delims=" %%i in ('where lazbuild') do set LAZARUS_HOME=%%~dpi
)

set QT6PAS_SRC=%LAZARUS_HOME%\lcl\interfaces\qt6\cbindings
set QT6PAS_OUT=%~dp0..\lib\x86_64
set QT6PAS_TMP=%TEMP%\qt6pas-build

if not exist "%QT6PAS_SRC%\Qt6Pas.pro" (
  echo ERROR: Qt6Pas sources not found in %QT6PAS_SRC%
  exit /B 1
)

rmdir /S /Q "%QT6PAS_TMP%" 2> NUL
mkdir "%QT6PAS_TMP%"
mkdir "%QT6PAS_OUT%" 2> NUL

pushd "%QT6PAS_TMP%"
"%QT6_DIR%\bin\qmake.exe" "CONFIG+=release" "DESTDIR=%QT6PAS_OUT%" "%QT6PAS_SRC%\Qt6Pas.pro" || goto :error
rem Compile several files at the same time, one per CPU core
mingw32-make -j%NUMBER_OF_PROCESSORS% || goto :error
popd

rmdir /S /Q "%QT6PAS_TMP%"
echo Qt6Pas6.dll saved to %QT6PAS_OUT%
exit /B 0

:error
popd
echo ERROR: Qt6Pas6.dll build failed
exit /B 1
