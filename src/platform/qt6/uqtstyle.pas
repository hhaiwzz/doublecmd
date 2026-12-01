{
   Double Commander
   -------------------------------------------------------------------------
   Optional interface styles for the Qt6 widgetset

   "Default" keeps the native Qt style (on Windows 11 this is the
   "windows11" style). "Pixel" gives a retro pixel-art look: square
   corners, thick solid borders, hard shadows on buttons, blocky
   progress bars and crisp text without anti-aliasing.

   The pixel style only uses palette() colors, so it works with both
   light and dark mode.

   This program is free software; you can redistribute it and/or
   modify it under the terms of the GNU General Public License as
   published by the Free Software Foundation; either version 2 of the
   License, or (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
   General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program. If not, see <http://www.gnu.org/licenses/>.
}

unit uQtStyle;

{$mode objfpc}{$H+}

interface

const
  isDefault = 0;
  isPixel   = 1;

{en
   Applies an interface style (isDefault or isPixel).
   It can be called again at any time to switch the style.
}
procedure ApplyInterfaceStyle(AStyle: Integer);

implementation

uses
  SysUtils, qt6;

const
  PixelStyleSheet =
    '* { border-radius: 0px; }' +

    'QPushButton, QToolButton {' +
    '  background: palette(button); color: palette(button-text);' +
    '  border: 2px solid palette(window-text);' +
    '  border-right-width: 4px; border-bottom-width: 4px;' +
    '  padding: 2px 8px; min-height: 16px; }' +
    'QToolButton { padding: 2px; }' +
    'QPushButton:hover, QToolButton:hover { background: palette(light); }' +
    'QPushButton:pressed, QToolButton:pressed, QToolButton:checked {' +
    '  background: palette(midlight);' +
    '  border-left-width: 4px; border-top-width: 4px;' +
    '  border-right-width: 2px; border-bottom-width: 2px; }' +
    'QPushButton:default { border-color: palette(highlight); }' +
    'QPushButton:disabled, QToolButton:disabled { color: palette(mid); border-color: palette(mid); }' +
    'QToolBar QToolButton { border: 2px solid transparent; background: transparent; }' +
    'QToolBar QToolButton:hover { border: 2px solid palette(window-text); background: palette(light); }' +

    'QLineEdit, QComboBox, QSpinBox, QDoubleSpinBox, QDateTimeEdit,' +
    'QAbstractScrollArea, QPlainTextEdit, QTextEdit {' +
    '  border: 2px solid palette(window-text); background: palette(base); }' +
    'QLineEdit:focus, QComboBox:focus, QSpinBox:focus, QAbstractScrollArea:focus {' +
    '  border-color: palette(highlight); }' +
    'QComboBox { padding: 1px 4px; }' +
    'QComboBox QAbstractItemView { border: 2px solid palette(window-text);' +
    '  selection-background-color: palette(highlight); }' +
    'QComboBox QAbstractItemView::item { padding: 2px 4px; }' +

    'QCheckBox::indicator, QRadioButton::indicator {' +
    '  width: 10px; height: 10px; border: 2px solid palette(window-text);' +
    '  background: palette(base); }' +
    'QCheckBox::indicator:checked, QRadioButton::indicator:checked {' +
    '  background: palette(highlight); }' +
    'QCheckBox::indicator:indeterminate { background: palette(mid); }' +

    'QTabWidget::pane { border: 2px solid palette(window-text); }' +
    'QTabBar::tab { background: palette(button); border: 2px solid palette(window-text);' +
    '  padding: 3px 10px; margin-right: -2px; }' +
    'QTabBar::tab:selected { background: palette(base); }' +
    'QTabBar::tab:hover { background: palette(light); }' +

    'QScrollBar:vertical { width: 14px; background: palette(window);' +
    '  border-left: 2px solid palette(window-text); }' +
    'QScrollBar:horizontal { height: 14px; background: palette(window);' +
    '  border-top: 2px solid palette(window-text); }' +
    'QScrollBar::handle { background: palette(button); border: 2px solid palette(window-text); }' +
    'QScrollBar::handle:vertical { min-height: 16px; }' +
    'QScrollBar::handle:horizontal { min-width: 16px; }' +
    'QScrollBar::handle:hover { background: palette(light); }' +
    'QScrollBar::add-line, QScrollBar::sub-line { width: 0px; height: 0px; border: none; }' +
    'QScrollBar::add-page, QScrollBar::sub-page { background: none; }' +

    'QMenuBar { border-bottom: 2px solid palette(window-text); }' +
    'QMenuBar::item { padding: 3px 8px; background: transparent; }' +
    'QMenuBar::item:selected, QMenu::item:selected {' +
    '  background: palette(highlight); color: palette(highlighted-text); }' +
    'QMenu { background: palette(window); border: 2px solid palette(window-text); }' +
    'QMenu::item { padding: 3px 20px 3px 24px; }' +
    'QMenu::separator { height: 2px; background: palette(window-text); margin: 3px 4px; }' +

    'QProgressBar { border: 2px solid palette(window-text); background: palette(base);' +
    '  text-align: center; }' +
    'QProgressBar::chunk { background: palette(highlight); width: 8px; margin: 1px; }' +

    'QGroupBox { border: 2px solid palette(window-text); margin-top: 1.2em; padding-top: 4px; }' +
    'QGroupBox::title { subcontrol-origin: margin; left: 8px; padding: 0px 4px; }' +

    'QHeaderView::section { background: palette(button); padding: 2px 4px;' +
    '  border: none; border-right: 2px solid palette(window-text);' +
    '  border-bottom: 2px solid palette(window-text); }' +

    'QToolTip { background: palette(tooltip-base); color: palette(tooltip-text);' +
    '  border: 2px solid palette(window-text); padding: 2px; }' +

    'QSplitter::handle { background: palette(mid); }' +
    'QStatusBar { border-top: 2px solid palette(window-text); }' +

    'QSlider::groove:horizontal { height: 4px; background: palette(window-text); }' +
    'QSlider::groove:vertical { width: 4px; background: palette(window-text); }' +
    'QSlider::handle { background: palette(button); border: 2px solid palette(window-text);' +
    '  width: 10px; height: 10px; margin: -6px; }';

var
  FCurrentStyle: Integer = isDefault;
  FSavedStyleName: WideString = '';
  FSavedFont: QFontH = nil;

function App: QApplicationH; inline;
begin
  Result:= QApplicationH(QCoreApplication_instance());
end;

procedure SetStyleSheet(const ASheet: WideString);
var
  AText: WideString;
begin
  AText:= ASheet;
  QApplication_setStyleSheet(App, @AText);
end;

procedure SetPixelFont;
var
  AFont: QFontH;
begin
  // Keep the original font, so we can bring it back later
  if (FSavedFont = nil) then
  begin
    FSavedFont:= QFont_create();
    QApplication_font(FSavedFont);
  end;
  // Same font, but drawn without anti-aliasing: sharp, "pixel" edges
  AFont:= QFont_create(FSavedFont);
  try
    QFont_setStyleStrategy(AFont, QFontNoAntialias);
    QApplication_setFont(AFont);
  finally
    QFont_destroy(AFont);
  end;
end;

procedure RestoreFont;
begin
  if Assigned(FSavedFont) then
  begin
    QApplication_setFont(FSavedFont);
  end;
end;

procedure ApplyInterfaceStyle(AStyle: Integer);
const
  FusionName: WideString = 'fusion';
var
  AName: WideString;
begin
  if (AStyle = FCurrentStyle) then Exit;

  case AStyle of
    isPixel:
      begin
        // Remember the native style (for example "windows11")
        AName:= '';
        QObject_objectName(QApplication_style(), @AName);
        FSavedStyleName:= AName;
        // Style sheets work best on top of the plain Fusion style
        if (LowerCase(UTF8Encode(AName)) <> 'fusion') then
          QApplication_setStyle(QStyleFactory_create(@FusionName));
        SetPixelFont;
        SetStyleSheet(PixelStyleSheet);
      end;
    else
      begin
        SetStyleSheet('');
        RestoreFont;
        if (Length(FSavedStyleName) > 0) then
        begin
          QApplication_setStyle(QStyleFactory_create(@FSavedStyleName));
        end;
        AStyle:= isDefault;
      end;
  end;
  FCurrentStyle:= AStyle;
end;

finalization
  if Assigned(FSavedFont) then QFont_destroy(FSavedFont);

end.
