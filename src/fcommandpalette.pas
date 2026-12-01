{
   Double Commander
   -------------------------------------------------------------------------
   Command palette: a small pop-up to find and run any internal command
   by typing a few letters of its name (fuzzy search).

   This program is free software; you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation; either version 2 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program. If not, see <http://www.gnu.org/licenses/>.
}

unit fCommandPalette;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, StdCtrls, ExtCtrls, Graphics, LCLType;

type

  { TCommandPaletteItem }

  TCommandPaletteItem = class
    Command: String;   // for example: cm_SyncDirs
    Caption: String;   // for example: Synchronize directories...
    HotKey: String;    // for example: Ctrl+Shift+P
    Category: String;  // for example: Tools
    Score: Integer;
  end;

  { TfrmCommandPalette }

  TfrmCommandPalette = class(TForm)
  private
    pnlFrame: TPanel;
    edtSearch: TEdit;
    lbCommands: TListBox;
    lblNoMatch: TLabel;
    FItems: TList;     // all commands (owns the items)
    FLastCommand: String;
    procedure LoadCommands;
    procedure ApplyFilter;
    procedure MoveSelection(Delta: Integer);
    procedure Accept;
    procedure edtSearchChange(Sender: TObject);
    procedure edtSearchKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure lbCommandsDblClick(Sender: TObject);
    procedure lbCommandsDrawItem(Control: TWinControl; Index: Integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure FormShowHandler(Sender: TObject);
  public
    constructor CreatePalette(AOwner: TComponent; const LastCommand: String);
    destructor Destroy; override;
  end;

{ Shows the palette. Returns True and the chosen command name
  (for example "cm_SyncDirs") when the user pressed Enter. }
function ShowCommandPalette(const LastCommand: String; out Command: String): Boolean;

{ Fuzzy match score of Pattern inside Text, or -1 when it does not match.
  Every letter of Pattern must appear in Text in the same order.
  Letters that follow each other, or start a word, give a higher score.
  Example: "sync" and "sd" both match "Synchronize directories". }
function CommandPaletteFuzzyScore(const Pattern, Text: String): Integer;

implementation

uses
  LazUTF8, uFormCommands, uLng, uPixMapManager, fMain;

const
  ITEM_PADDING = 4;
  ICON_SIZE = 16;
  MAX_VISIBLE_ITEMS = 14;

function ShowCommandPalette(const LastCommand: String; out Command: String): Boolean;
var
  Palette: TfrmCommandPalette;
begin
  Command := '';
  Palette := TfrmCommandPalette.CreatePalette(Application, LastCommand);
  try
    Result := (Palette.ShowModal = mrOK) and (Palette.lbCommands.ItemIndex >= 0);
    if Result then
      Command := TCommandPaletteItem(Palette.lbCommands.Items.Objects[Palette.lbCommands.ItemIndex]).Command;
  finally
    Palette.Free;
  end;
end;

function IsWordStart(const Text: String; Index: Integer; CaseKnown: Boolean): Boolean;
begin
  if Index <= 1 then
    Exit(True);
  // After a space, "_", "-", "." or "/" a new word starts
  if Text[Index - 1] in [' ', '_', '-', '.', '/', '(', '&'] then
    Exit(True);
  // camelCase: "SyncDirs" -> "S" and "D" start words
  Result := CaseKnown and (Text[Index] in ['A'..'Z']) and not (Text[Index - 1] in ['A'..'Z']);
end;

function ScoreOneWord(const Pattern, Text, LowerText: String; CaseKnown: Boolean): Integer;
var
  P, T, FirstMatch, LastMatch, Loose: Integer;
begin
  if Pattern = '' then
    Exit(0);

  // A plain substring is the best kind of match
  P := Pos(Pattern, LowerText);
  if P > 0 then
  begin
    if IsWordStart(Text, P, CaseKnown) then
    begin
      // "sync" in "Synchronize directories"
      Result := 150 + 10 * Length(Pattern);
      if P = 1 then
        Inc(Result, 25);
    end
    else
      // "nt" in "Contents": inside a word, so it is worth less
      Result := 40 + 5 * Length(Pattern);
    Exit;
  end;

  // Otherwise every letter must appear in the same order (a "subsequence")
  Result := 0;
  P := 1;
  FirstMatch := 0;
  LastMatch := 0;
  Loose := 0;
  for T := 1 to Length(LowerText) do
  begin
    if P > Length(Pattern) then
      Break;
    if LowerText[T] = Pattern[P] then
    begin
      Inc(Result, 2);
      if (LastMatch > 0) and (T = LastMatch + 1) then
        Inc(Result, 6)                     // letters next to each other
      else if IsWordStart(Text, T, CaseKnown) then
        Inc(Result, 8)                     // letter starts a word
      else
        Inc(Loose);                        // letter in the middle of a word
      if FirstMatch = 0 then
        FirstMatch := T;
      LastMatch := T;
      Inc(P);
    end;
  end;

  if P <= Length(Pattern) then
    Exit(-1); // not all letters were found

  // Too many letters picked from the middle of words: just noise.
  // "cpy" still finds "Copy", but "sync" does not find "Select any command".
  if Loose > 1 then
    Exit(-1);

  // Every letter starts a word: "nt" -> "New Tab", "sd" -> "SyncDirs"
  if Loose = 0 then
    Inc(Result, 60);

  // Matches spread far apart are worth less
  Dec(Result, (LastMatch - FirstMatch + 1 - Length(Pattern)) div 2);
  if Result < 1 then
    Result := 1;
end;

function CommandPaletteFuzzyScore(const Pattern, Text: String): Integer;
var
  Words: TStringList;
  LowerText, Original: String;
  CaseKnown: Boolean;
  I, S: Integer;
begin
  LowerText := UTF8LowerCase(Text);
  // Camel case detection only works when lower casing kept the byte length
  CaseKnown := Length(LowerText) = Length(Text);
  if not CaseKnown then
    Original := LowerText
  else
    Original := Text;

  Words := TStringList.Create;
  try
    // "sync dir" -> both "sync" and "dir" must match
    ExtractStrings([' '], [], PChar(UTF8LowerCase(Pattern)), Words);
    Result := 0;
    for I := 0 to Words.Count - 1 do
    begin
      S := ScoreOneWord(Words[I], Original, LowerText, CaseKnown);
      if S < 0 then
        Exit(-1);
      Inc(Result, S);
    end;
  finally
    Words.Free;
  end;
end;

function CompareByScore(Item1, Item2: Pointer): Integer;
begin
  Result := TCommandPaletteItem(Item2).Score - TCommandPaletteItem(Item1).Score;
  if Result = 0 then
    Result := UTF8CompareText(TCommandPaletteItem(Item1).Caption, TCommandPaletteItem(Item2).Caption);
end;

{ TfrmCommandPalette }

constructor TfrmCommandPalette.CreatePalette(AOwner: TComponent; const LastCommand: String);
begin
  inherited CreateNew(AOwner);
  FLastCommand := LastCommand;
  FItems := TList.Create;

  Caption := rsCmdPaletteTitle;
  BorderStyle := bsNone;
  BorderIcons := [];
  ShowInTaskBar := stNever;
  KeyPreview := False;
  Width := Scale96ToForm(600);
  OnShow := @FormShowHandler;

  pnlFrame := TPanel.Create(Self);
  pnlFrame.Parent := Self;
  pnlFrame.Align := alClient;
  pnlFrame.BevelOuter := bvRaised;
  pnlFrame.BorderWidth := Scale96ToForm(4);

  edtSearch := TEdit.Create(Self);
  edtSearch.Parent := pnlFrame;
  edtSearch.Align := alTop;
  edtSearch.TextHint := rsCmdPaletteSearchHint;
  edtSearch.OnChange := @edtSearchChange;
  edtSearch.OnKeyDown := @edtSearchKeyDown;

  lblNoMatch := TLabel.Create(Self);
  lblNoMatch.Parent := pnlFrame;
  lblNoMatch.Align := alTop;
  lblNoMatch.Top := edtSearch.Top + edtSearch.Height + 1;
  lblNoMatch.BorderSpacing.Around := Scale96ToForm(6);
  lblNoMatch.Caption := rsCmdPaletteNoMatch;
  lblNoMatch.Font.Color := clGrayText;
  lblNoMatch.Visible := False;

  lbCommands := TListBox.Create(Self);
  lbCommands.Parent := pnlFrame;
  lbCommands.Align := alClient;
  lbCommands.BorderSpacing.Top := Scale96ToForm(4);
  lbCommands.Style := lbOwnerDrawFixed;
  lbCommands.ItemHeight := Canvas.TextHeight('Wg') + 2 * Scale96ToForm(ITEM_PADDING);
  if lbCommands.ItemHeight < Scale96ToForm(ICON_SIZE + 2 * ITEM_PADDING) then
    lbCommands.ItemHeight := Scale96ToForm(ICON_SIZE + 2 * ITEM_PADDING);
  lbCommands.OnDrawItem := @lbCommandsDrawItem;
  lbCommands.OnDblClick := @lbCommandsDblClick;
  lbCommands.TabStop := False;

  Height := edtSearch.Height + lbCommands.ItemHeight * MAX_VISIBLE_ITEMS +
            Scale96ToForm(20);

  LoadCommands;
  ApplyFilter;
end;

destructor TfrmCommandPalette.Destroy;
var
  I: Integer;
begin
  if Assigned(FItems) then
  begin
    for I := 0 to FItems.Count - 1 do
      TCommandPaletteItem(FItems[I]).Free;
    FItems.Free;
  end;
  inherited Destroy;
end;

procedure TfrmCommandPalette.LoadCommands;
var
  FormCommands: IFormCommands;
  List: TStringList;
  I: Integer;
  sCategory, sCommand, sHint, sHotKey: String;
  IsTitle: Boolean;
  Item: TCommandPaletteItem;
begin
  FormCommands := frmMain as IFormCommands;
  List := TStringList.Create;
  try
    // Same list as "Execute internal command...": "cm_Name|HotKey|Hint|Category"
    FormCommands.GetCommandsListForACommandCategory(List, '(' + rsSimpleWordAll + ')', csAlphabetical);
    for I := 0 to List.Count - 1 do
    begin
      sCategory := ''; sCommand := ''; sHint := ''; sHotKey := '';
      IsTitle := False;
      FormCommands.ExtractCommandFields(List[I], sCategory, sCommand, sHint, sHotKey, IsTitle);
      if IsTitle or (sCommand = '') or SameText(sCommand, 'cm_CommandPalette') then
        Continue;
      Item := TCommandPaletteItem.Create;
      Item.Command := sCommand;
      Item.Caption := sHint;
      if Item.Caption = '' then
        Item.Caption := Copy(sCommand, 4, MaxInt);
      Item.HotKey := sHotKey;
      Item.Category := sCategory;
      FItems.Add(Item);
    end;
  finally
    List.Free;
  end;
end;

procedure TfrmCommandPalette.ApplyFilter;
var
  Pattern: String;
  Matches: TList;
  Item: TCommandPaletteItem;
  I, NameScore: Integer;
begin
  Pattern := Trim(edtSearch.Text);
  Matches := TList.Create;
  try
    for I := 0 to FItems.Count - 1 do
    begin
      Item := TCommandPaletteItem(FItems[I]);
      if Pattern = '' then
      begin
        // Empty box: show the last used command first, the rest A-Z
        if SameText(Item.Command, FLastCommand) then
          Item.Score := 1
        else
          Item.Score := 0;
      end
      else
      begin
        // Look in the description ("Synchronize directories")
        // and in the command name ("SyncDirs" from "cm_SyncDirs")
        Item.Score := CommandPaletteFuzzyScore(Pattern, Item.Caption);
        NameScore := CommandPaletteFuzzyScore(Pattern, Copy(Item.Command, 4, MaxInt));
        if NameScore >= 0 then
          Dec(NameScore, 5); // prefer the description a little
        if NameScore > Item.Score then
          Item.Score := NameScore;
        if (Item.Score >= 0) and SameText(Item.Command, FLastCommand) then
          Inc(Item.Score, 3);
      end;
      if Item.Score >= 0 then
        Matches.Add(Item);
    end;

    Matches.Sort(@CompareByScore);

    lbCommands.Items.BeginUpdate;
    try
      lbCommands.Items.Clear;
      for I := 0 to Matches.Count - 1 do
        lbCommands.Items.AddObject(TCommandPaletteItem(Matches[I]).Caption, TObject(Matches[I]));
    finally
      lbCommands.Items.EndUpdate;
    end;
  finally
    Matches.Free;
  end;

  if lbCommands.Items.Count > 0 then
    lbCommands.ItemIndex := 0;
  lblNoMatch.Visible := lbCommands.Items.Count = 0;
end;

procedure TfrmCommandPalette.MoveSelection(Delta: Integer);
var
  NewIndex: Integer;
begin
  if lbCommands.Items.Count = 0 then
    Exit;
  NewIndex := lbCommands.ItemIndex + Delta;
  if NewIndex < 0 then
    NewIndex := 0;
  if NewIndex >= lbCommands.Items.Count then
    NewIndex := lbCommands.Items.Count - 1;
  lbCommands.ItemIndex := NewIndex;
  lbCommands.MakeCurrentVisible;
end;

procedure TfrmCommandPalette.Accept;
begin
  if lbCommands.ItemIndex >= 0 then
    ModalResult := mrOK;
end;

procedure TfrmCommandPalette.edtSearchChange(Sender: TObject);
begin
  ApplyFilter;
end;

procedure TfrmCommandPalette.edtSearchKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  case Key of
    VK_DOWN:  MoveSelection(1);
    VK_UP:    MoveSelection(-1);
    VK_NEXT:  MoveSelection(MAX_VISIBLE_ITEMS - 1);
    VK_PRIOR: MoveSelection(-(MAX_VISIBLE_ITEMS - 1));
    VK_RETURN: Accept;
    VK_ESCAPE: ModalResult := mrCancel;
    else
      Exit;
  end;
  Key := 0;
end;

procedure TfrmCommandPalette.lbCommandsDblClick(Sender: TObject);
begin
  Accept;
end;

procedure TfrmCommandPalette.lbCommandsDrawItem(Control: TWinControl;
  Index: Integer; ARect: TRect; State: TOwnerDrawState);
var
  Item: TCommandPaletteItem;
  ACanvas: TCanvas;
  Bitmap: TBitmap;
  X, Y, HotKeyWidth, IconSize, Padding: Integer;
  SecondaryColor: TColor;
  Extra: String;
begin
  Item := TCommandPaletteItem(lbCommands.Items.Objects[Index]);
  ACanvas := lbCommands.Canvas;
  Padding := Scale96ToForm(ITEM_PADDING);
  IconSize := Scale96ToForm(ICON_SIZE);

  if odSelected in State then
  begin
    ACanvas.Brush.Color := clHighlight;
    ACanvas.Font.Color := clHighlightText;
    SecondaryColor := clHighlightText;
  end
  else
  begin
    ACanvas.Brush.Color := lbCommands.Color;
    ACanvas.Font.Color := clWindowText;
    SecondaryColor := clGrayText;
  end;
  ACanvas.FillRect(ARect);
  ACanvas.Brush.Style := bsClear;

  // Icon
  X := ARect.Left + Padding;
  Bitmap := PixMapManager.LoadBitmapEnhanced(LowerCase(Item.Command), IconSize, True, clNone, nil);
  if Assigned(Bitmap) then
  try
    ACanvas.Draw(X, ARect.Top + (ARect.Height - IconSize) div 2, Bitmap);
  finally
    Bitmap.Free;
  end;
  Inc(X, IconSize + Padding * 2);

  Y := ARect.Top + (ARect.Height - ACanvas.TextHeight('Wg')) div 2;

  // Hot key on the right side
  HotKeyWidth := 0;
  if Item.HotKey <> '' then
  begin
    HotKeyWidth := ACanvas.TextWidth(Item.HotKey);
    ACanvas.Font.Color := SecondaryColor;
    ACanvas.TextOut(ARect.Right - Padding * 2 - HotKeyWidth, Y, Item.HotKey);
    HotKeyWidth := HotKeyWidth + Padding * 4;
  end;

  // Description, then the command name and category in gray
  if odSelected in State then
    ACanvas.Font.Color := clHighlightText
  else
    ACanvas.Font.Color := clWindowText;
  ACanvas.TextRect(Rect(X, ARect.Top, ARect.Right - HotKeyWidth, ARect.Bottom), X, Y, Item.Caption);
  Inc(X, ACanvas.TextWidth(Item.Caption) + Padding * 3);

  if X < ARect.Right - HotKeyWidth then
  begin
    Extra := Item.Command;
    if Item.Category <> '' then
      Extra := Item.Category + ': ' + Extra;
    ACanvas.Font.Color := SecondaryColor;
    ACanvas.TextRect(Rect(X, ARect.Top, ARect.Right - HotKeyWidth, ARect.Bottom), X, Y, Extra);
  end;
  ACanvas.Brush.Style := bsSolid;
end;

procedure TfrmCommandPalette.FormShowHandler(Sender: TObject);
var
  MainForm: TCustomForm;
begin
  // Put the palette at the top center of the main window, like in code editors
  MainForm := frmMain;
  if Assigned(MainForm) then
  begin
    if Width > MainForm.Width - Scale96ToForm(40) then
      Width := MainForm.Width - Scale96ToForm(40);
    Left := MainForm.Left + (MainForm.Width - Width) div 2;
    Top := MainForm.Top + Scale96ToForm(60);
  end;
  edtSearch.SetFocus;
end;

end.
