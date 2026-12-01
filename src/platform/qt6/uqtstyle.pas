{
   Double Commander
   -------------------------------------------------------------------------
   Optional interface styles for the Qt6 widgetset

   "Default" keeps the native Qt style (on Windows 11 this is the
   "windows11" style). "Pixel" gives a retro pixel-art look: square
   corners, thick solid borders, hard shadows on buttons, blocky
   progress bars and crisp text without anti-aliasing.
   "Modern" gives a soft, flat look: light pastel colors, round
   corners, thin borders and a slightly bigger, friendly font.

   The pixel style only uses palette() colors, so it works with both
   light and dark mode. The modern style has its own light palette.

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
  isModern  = 2;

{en
   Applies an interface style (isDefault, isPixel or isModern).
   It can be called again at any time to switch the style.
}
procedure ApplyInterfaceStyle(AStyle: Integer);

implementation

uses
  SysUtils, qt6, KASStyle;

// Pastel colors used by the modern style
//   #EEF3FB  window (light blue-gray)    #FFFFFF  cards, buttons, lists
//   #1F3B73  text (deep navy)            #2D6CDF  accent (soft blue)
//   #DCE5F5  thin borders                #E6EEFC  hover / selection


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

  ModernStyleSheet =
    'QPushButton {' +
    '  background: #FFFFFF; color: #1F3B73; border: 1px solid #D6E1F5;' +
    '  border-radius: 10px; padding: 3px 16px; }' +
    'QPushButton:hover { background: #F2F6FE; border-color: #B9CBEE; }' +
    'QPushButton:pressed { background: #E3ECFC; }' +
    'QPushButton:default { background: #E6EEFC; border: 2px solid #2D6CDF; }' +
    'QPushButton:default:hover { background: #D6E4FB; }' +
    'QPushButton:disabled { color: #9AAACB; background: #F4F7FD; border-color: #E3EAF7; }' +

    'QToolButton { background: transparent; border: 1px solid transparent;' +
    '  border-radius: 8px; padding: 4px; }' +
    'QToolButton:hover { background: #DCE7FA; }' +
    'QToolButton:pressed, QToolButton:checked { background: #CCDDF8; }' +

    'QLineEdit, QComboBox, QSpinBox, QDoubleSpinBox, QDateTimeEdit {' +
    '  background: #F7F9FE; color: #1F3B73; border: 1px solid #DCE5F5;' +
    '  border-radius: 10px; padding: 3px 10px;' +
    '  selection-background-color: #2D6CDF; selection-color: #FFFFFF; }' +
    'QLineEdit:hover, QComboBox:hover, QSpinBox:hover { border-color: #B9CBEE; }' +
    'QLineEdit:focus, QComboBox:focus, QSpinBox:focus, QDoubleSpinBox:focus {' +
    '  border: 1px solid #2D6CDF; background: #FFFFFF; }' +
    'QLineEdit:disabled, QComboBox:disabled { color: #9AAACB; }' +
    'QComboBox QAbstractItemView { background: #FFFFFF; border: 1px solid #DCE5F5;' +
    '  outline: 0px; selection-background-color: #E6EEFC; selection-color: #1F3B73; }' +
    'QComboBox QAbstractItemView::item { padding: 5px 10px; border-radius: 6px; }' +

    // Double Commander's own controls (file panels, toolbars) are scroll areas
    // too. They get a smaller radius and only 1px of inner space, so their
    // content keeps its size but stays inside the round corners
    'QAbstractScrollArea {' +
    '  background: #FFFFFF; border: 1px solid #DCE5F5; border-radius: 6px; padding: 1px; }' +
    // Controls that asked for no frame keep no frame (panels, our own buttons)
    'QAbstractScrollArea[frameShape="NoFrame"] { border: none; padding: 0px; background: transparent; }' +
    // Real lists and text boxes get a big radius. Inner space keeps the
    // items, headers and scroll bars inside the round border
    'QAbstractItemView, QPlainTextEdit, QTextEdit {' +
    '  background: #FFFFFF; border: 1px solid #DCE5F5; border-radius: 10px; padding: 4px; }' +
    'QAbstractScrollArea::corner { background: transparent; border: none; }' +
    'QAbstractItemView { selection-background-color: #E6EEFC; selection-color: #1F3B73;' +
    '  alternate-background-color: #F7F9FE; outline: 0px; }' +
    'QAbstractItemView::item { padding: 4px 6px; border-radius: 6px; }' +
    'QAbstractItemView::item:hover { background: #F2F6FE; }' +
    'QAbstractItemView::item:selected { background: #E6EEFC; color: #1F3B73; }' +

    'QCheckBox, QRadioButton { spacing: 8px; padding: 2px 0px; }' +
    'QCheckBox::indicator, QRadioButton::indicator {' +
    '  width: 16px; height: 16px; border: 1px solid #B9CBEE; background: #FFFFFF; }' +
    'QCheckBox::indicator { border-radius: 5px; }' +
    'QRadioButton::indicator { border-radius: 9px; }' +
    'QCheckBox::indicator:hover, QRadioButton::indicator:hover { border-color: #2D6CDF; }' +
    'QCheckBox::indicator:checked { background: #2D6CDF; border-color: #2D6CDF; }' +
    'QRadioButton::indicator:checked { background: #FFFFFF; border: 5px solid #2D6CDF;' +
    '  width: 8px; height: 8px; }' +
    'QCheckBox::indicator:indeterminate { background: #9FB6E2; border-color: #9FB6E2; }' +

    'QTabWidget::pane { background: #FFFFFF; border: 1px solid #DCE5F5;' +
    '  border-radius: 12px; top: -1px; }' +
    'QTabBar::tab { background: transparent; color: #5B73A3; border: none;' +
    '  border-top-left-radius: 10px; border-top-right-radius: 10px;' +
    '  padding: 7px 16px; margin-right: 4px; }' +
    'QTabBar::tab:hover { background: #E6EEFC; color: #1F3B73; }' +
    'QTabBar::tab:selected { background: #FFFFFF; color: #2D6CDF;' +
    '  border-bottom: 3px solid #2D6CDF; }' +

    // Keep scroll bars away from the round corners
    'QScrollBar:vertical { width: 12px; background: transparent; margin: 5px 2px 5px 2px; }' +
    'QScrollBar:horizontal { height: 12px; background: transparent; margin: 2px 5px 2px 5px; }' +
    'QScrollBar::handle { background: #C9D6EE; border-radius: 4px; }' +
    'QScrollBar::handle:vertical { min-height: 24px; }' +
    'QScrollBar::handle:horizontal { min-width: 24px; }' +
    'QScrollBar::handle:hover { background: #9FB6E2; }' +
    'QScrollBar::add-line, QScrollBar::sub-line { width: 0px; height: 0px; border: none; }' +
    'QScrollBar::add-page, QScrollBar::sub-page { background: none; }' +

    'QMenuBar { background: #EEF3FB; padding: 2px; }' +
    'QMenuBar::item { padding: 4px 10px; background: transparent; border-radius: 8px; }' +
    'QMenuBar::item:selected { background: #DCE7FA; }' +
    'QMenu { background: #FFFFFF; border: 1px solid #DCE5F5; padding: 4px; }' +
    'QMenu::item { padding: 6px 28px 6px 28px; border-radius: 8px; }' +
    'QMenu::item:selected { background: #E6EEFC; color: #1F3B73; }' +
    'QMenu::item:disabled { color: #9AAACB; }' +
    'QMenu::separator { height: 1px; background: #E3EAF7; margin: 4px 8px; }' +

    'QProgressBar { background: #E3EAF7; border: none; border-radius: 8px;' +
    '  text-align: center; color: #1F3B73; min-height: 16px; }' +
    'QProgressBar::chunk { background: #2D6CDF; border-radius: 8px; }' +

    'QGroupBox { background: #FFFFFF; border: 1px solid #DCE5F5; border-radius: 12px;' +
    '  margin-top: 1.4em; padding: 12px 10px 10px 10px; }' +
    'QGroupBox::title { subcontrol-origin: margin; left: 12px; padding: 0px 4px;' +
    '  color: #2D6CDF; font-weight: bold; }' +

    'QHeaderView { background: transparent; border: none; }' +
    'QHeaderView::section:first { border-top-left-radius: 8px; }' +
    'QHeaderView::section:last { border-top-right-radius: 8px; }' +
    'QHeaderView::section { background: #F4F7FD; color: #5B73A3; padding: 4px 8px;' +
    '  border: none; border-right: 1px solid #E3EAF7; border-bottom: 1px solid #E3EAF7; }' +

    'QToolTip { background: #1F3B73; color: #FFFFFF; border: none; padding: 4px 6px; }' +

    'QSplitter::handle { background: #EEF3FB; }' +
    'QStatusBar { background: #EEF3FB; color: #5B73A3; }' +

    'QSlider::groove:horizontal { height: 6px; background: #E3EAF7; border-radius: 3px; }' +
    'QSlider::groove:vertical { width: 6px; background: #E3EAF7; border-radius: 3px; }' +
    'QSlider::sub-page:horizontal { background: #2D6CDF; border-radius: 3px; }' +
    'QSlider::handle { background: #FFFFFF; border: 2px solid #2D6CDF;' +
    '  width: 14px; height: 14px; margin: -6px; border-radius: 9px; }';

var
  FCurrentStyle: Integer = isDefault;
  FSavedStyleName: WideString = '';
  FSavedFont: QFontH = nil;
  FSavedPalette: QPaletteH = nil;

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

{ Remember how the application looks in the default style,
  so we can bring it back later }
procedure SaveDefaults;
var
  AName: WideString;
begin
  AName:= '';
  QObject_objectName(QApplication_style(), @AName);
  FSavedStyleName:= AName;

  if (FSavedFont = nil) then
  begin
    FSavedFont:= QFont_create();
    QApplication_font(FSavedFont);
  end;
  if (FSavedPalette = nil) then
  begin
    FSavedPalette:= QPalette_create();
    QGuiApplication_palette(FSavedPalette);
  end;
end;

procedure RestoreDefaults;
begin
  SetStyleSheet('');
  if Assigned(FSavedFont) then
    QApplication_setFont(FSavedFont);
  if (Length(FSavedStyleName) > 0) then
    QApplication_setStyle(QStyleFactory_create(@FSavedStyleName));
  if Assigned(FSavedPalette) then
    QApplication_setPalette(FSavedPalette);
end;

procedure SetFusionStyle;
const
  FusionName: WideString = 'fusion';
begin
  // Style sheets work best on top of the plain Fusion style
  QApplication_setStyle(QStyleFactory_create(@FusionName));
end;

procedure SetPixelFont;
var
  AFont: QFontH;
begin
  // Same font, but drawn without anti-aliasing: sharp, "pixel" edges
  AFont:= QFont_create(FSavedFont);
  try
    QFont_setStyleStrategy(AFont, QFontNoAntialias);
    QApplication_setFont(AFont);
  finally
    QFont_destroy(AFont);
  end;
end;

procedure SetModernFont;
var
  AFont: QFontH;
{$IFDEF MSWINDOWS}
  AFamily: WideString;
{$ENDIF}
begin
  // A clean, friendly font at a comfortable size
  AFont:= QFont_create(FSavedFont);
  try
{$IFDEF MSWINDOWS}
    AFamily:= 'Segoe UI';
    QFont_setFamily(AFont, @AFamily);
{$ENDIF}
    if (QFont_pointSize(AFont) < 10) then
      QFont_setPointSize(AFont, 10);
    QFont_setStyleStrategy(AFont, QFontPreferAntialias);
    QApplication_setFont(AFont);
  finally
    QFont_destroy(AFont);
  end;
end;

{ A flat combo box arrow. It uses an arrow picture built into Qt,
  so no extra file is needed. The picture name differs between
  Qt versions, so look for it first. If there is none, keep the
  arrow of the Fusion style }
function ComboArrowSheet: WideString;
const
  ArrowFiles: array[0..1] of WideString = (
    ':/qt-project.org/styles/commonstyle/images/arrow-down-16.png', // Qt 6.9+
    ':/qt-project.org/styles/commonstyle/images/down-16.png'
  );
var
  Index: Integer;
  AFile: WideString;
begin
  Result:= '';
  for Index:= Low(ArrowFiles) to High(ArrowFiles) do
  begin
    AFile:= ArrowFiles[Index];
    if QFile_exists(@AFile) then
    begin
      Result:= 'QComboBox::drop-down { border: none; width: 22px; }' +
               'QComboBox::down-arrow { image: url(' + AFile + ');' +
               '  width: 10px; height: 10px; }';
      Break;
    end;
  end;
end;

procedure SetModernPalette;
const
  // QPalette::PlaceholderText (not in the Pascal bindings yet)
  QPalettePlaceholderText = 20;
var
  AColor: TQColor;
  APalette: QPaletteH;

  function QColor(ARGB: Cardinal): PQColor;
  begin
    Result:= @AColor;
    QColor_fromRgb(Result, (ARGB shr 16) and $FF, (ARGB shr 8) and $FF, ARGB and $FF);
  end;

begin
  APalette:= QPalette_create();
  try
    QPalette_setColor(APalette, QPaletteWindow, QColor($EEF3FB));
    QPalette_setColor(APalette, QPaletteWindowText, QColor($1F3B73));
    QPalette_setColor(APalette, QPaletteBase, QColor($FFFFFF));
    QPalette_setColor(APalette, QPaletteAlternateBase, QColor($F7F9FE));
    QPalette_setColor(APalette, QPaletteText, QColor($1F3B73));
    QPalette_setColor(APalette, QPaletteButton, QColor($FFFFFF));
    QPalette_setColor(APalette, QPaletteButtonText, QColor($1F3B73));
    QPalette_setColor(APalette, QPaletteBrightText, QColor($E36FA0));
    QPalette_setColor(APalette, QPaletteLight, QColor($F7FAFF));
    QPalette_setColor(APalette, QPaletteMidlight, QColor($E6EEFC));
    QPalette_setColor(APalette, QPaletteMid, QColor($C9D6EE));
    QPalette_setColor(APalette, QPaletteDark, QColor($B8C7E6));
    QPalette_setColor(APalette, QPaletteShadow, QColor($9FB6E2));
    QPalette_setColor(APalette, QPaletteHighlight, QColor($2D6CDF));
    QPalette_setColor(APalette, QPaletteHighlightedText, QColor($FFFFFF));
    QPalette_setColor(APalette, QPaletteToolTipBase, QColor($1F3B73));
    QPalette_setColor(APalette, QPaletteToolTipText, QColor($FFFFFF));
    QPalette_setColor(APalette, QPalettePlaceholderText, QColor($8AA2CC));
    QPalette_setColor(APalette, QPaletteLink, QColor($2D6CDF));
    QPalette_setColor(APalette, QPaletteLinkVisited, QColor($6C63FF));
    QPalette_setColor(APalette, QPaletteDisabled, QPaletteWindowText, QColor($9AAACB));
    QPalette_setColor(APalette, QPaletteDisabled, QPaletteText, QColor($9AAACB));
    QPalette_setColor(APalette, QPaletteDisabled, QPaletteButtonText, QColor($9AAACB));
    QPalette_setColor(APalette, QPaletteDisabled, QPaletteHighlight, QColor($C9D6EE));
    QApplication_setPalette(APalette);
  finally
    QPalette_destroy(APalette);
  end;
end;

procedure ApplyInterfaceStyle(AStyle: Integer);
begin
  if (AStyle = FCurrentStyle) then Exit;

  // First go back to the default look, then add the new one
  if (FCurrentStyle = isDefault) then
    SaveDefaults
  else begin
    RestoreDefaults;
  end;

  case AStyle of
    isPixel:
      begin
        SetFusionStyle;
        SetPixelFont;
        SetStyleSheet(PixelStyleSheet);
      end;
    isModern:
      begin
        SetFusionStyle;
        SetModernPalette;
        SetModernFont;
        SetStyleSheet(ModernStyleSheet + ComboArrowSheet);
      end;
    else
      AStyle:= isDefault;
  end;
  // Controls that Double Commander draws itself (file panels, trees,
  // small buttons) follow the round look too
  gRoundedStyle:= (AStyle = isModern);
  FCurrentStyle:= AStyle;
end;

finalization
  if Assigned(FSavedFont) then QFont_destroy(FSavedFont);
  if Assigned(FSavedPalette) then QPalette_destroy(FSavedPalette);

end.
