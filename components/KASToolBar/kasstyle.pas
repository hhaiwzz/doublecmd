{
   Double Commander components
   -------------------------------------------------------------------------
   Shared settings for how our own controls draw themselves

   Some controls (file panels, tree views, small buttons) are painted by
   Double Commander itself, not by the widgetset. So a widgetset style
   sheet can not change their shape. The interface style turns on
   gRoundedStyle, and these controls then draw soft, round shapes.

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

unit KASStyle;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, ComCtrls;

type
  { Which ends of a bar get round corners. A selection bar in a grid is
    made of several cells: only the first cell has a round left end and
    only the last cell has a round right end }
  TRoundEnds = set of (reLeft, reRight);

var
  {en
     True when the interface style wants soft, round shapes
     (for example the "Modern" style of the Qt6 widgetset)
  }
  gRoundedStyle: Boolean = False;

  {en
     Colors for round buttons, set by the interface style
  }
  gRoundedButtonColor: TColor = clWhite;
  gRoundedButtonHotColor: TColor = $00FEF6F2;   // #F2F6FE
  gRoundedButtonDownColor: TColor = $00FCECE3;  // #E3ECFC
  gRoundedBorderColor: TColor = $00F5E1D6;      // #D6E1F5

{en
   Fills ARect with a bar that has round ends.
   ABackground is painted first, so the cut-off corners look clean.
}
procedure DrawRoundedBar(ACanvas: TCanvas; ARect: TRect; AColor, ABackground: TColor;
                         Ends: TRoundEnds = [reLeft, reRight]);

{en
   Draws a flat round button face with a thin border
}
procedure DrawRoundedButton(ACanvas: TCanvas; const ARect: TRect; AFill, ABorder, ABackground: TColor);

type

  { TRoundedTreeView }

  TRoundedTreeView = class
  public
    {en
       Paints the selected node of a tree view as a round bar.
       Use it as TTreeView.OnAdvancedCustomDrawItem:
         Tree.OnAdvancedCustomDrawItem:= @TRoundedTreeView.DrawItem;
       It does nothing while gRoundedStyle is False.
    }
    class procedure DrawItem(Sender: TCustomTreeView; Node: TTreeNode;
                             State: TCustomDrawState; Stage: TCustomDrawStage;
                             var PaintImages, DefaultDraw: Boolean);
  end;

implementation

uses
  Types, LCLType, LCLIntf, Math;

function Radius(const ARect: TRect): Integer;
begin
  // About a third of the height looks soft but not like a pill
  Result:= Max(4, Min(ARect.Height div 3, 10));
end;

procedure DrawRoundedBar(ACanvas: TCanvas; ARect: TRect; AColor,
  ABackground: TColor; Ends: TRoundEnds);
var
  R: Integer;
  AShape: TRect;
begin
  with ACanvas do
  begin
    Brush.Style:= bsSolid;
    Brush.Color:= ABackground;
    FillRect(ARect);

    // Leave a small gap between rows and at the round ends
    InflateRect(ARect, 0, -1);
    if (reLeft in Ends) then Inc(ARect.Left, 2);
    if (reRight in Ends) then Dec(ARect.Right, 2);

    if (Ends = []) then
    begin
      Brush.Color:= AColor;
      FillRect(ARect);
      Exit;
    end;

    // Draw a round rectangle that is longer than the cell on the side
    // without a round end, and clip it to the cell
    R:= Radius(ARect);
    AShape:= ARect;
    if not (reLeft in Ends) then Dec(AShape.Left, 2 * R);
    if not (reRight in Ends) then Inc(AShape.Right, 2 * R);

    Clipping:= True;
    try
      ClipRect:= ARect;
      Brush.Color:= AColor;
      Pen.Style:= psSolid;
      Pen.Color:= AColor;
      Pen.Width:= 1;
      RoundRect(AShape, 2 * R, 2 * R);
    finally
      Clipping:= False;
    end;
  end;
end;

procedure DrawRoundedButton(ACanvas: TCanvas; const ARect: TRect; AFill,
  ABorder, ABackground: TColor);
var
  R: Integer;
  AShape: TRect;
begin
  with ACanvas do
  begin
    Brush.Style:= bsSolid;
    Brush.Color:= ABackground;
    FillRect(ARect);

    AShape:= ARect;
    InflateRect(AShape, -1, -1);
    R:= Min(8, Min(AShape.Width, AShape.Height) div 2);
    Brush.Color:= AFill;
    Pen.Style:= psSolid;
    Pen.Color:= ABorder;
    Pen.Width:= 1;
    RoundRect(AShape, 2 * R, 2 * R);
  end;
end;

{ TRoundedTreeView }

class procedure TRoundedTreeView.DrawItem(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; Stage: TCustomDrawStage;
  var PaintImages, DefaultDraw: Boolean);
var
  X, Y: Integer;
  ARect: TRect;
  ATree: TTreeView;
begin
  if not (gRoundedStyle and (Stage = cdPostPaint) and (cdsSelected in State)) then
    Exit;

  ATree:= Sender as TTreeView;
  ARect:= Node.DisplayRect(False);
  with ATree.Canvas do
  begin
    // Paint over the square selection with a round one
    DrawRoundedBar(ATree.Canvas, ARect, ATree.SelectionColor, ATree.Color);

    // Draw the icon and the text again on top of it
    if Assigned(ATree.Images) and (Node.ImageIndex >= 0) then
    begin
      Y:= ARect.Top + (ARect.Height - ATree.Images.Height) div 2;
      ATree.Images.Draw(ATree.Canvas, Node.DisplayIconLeft, Y, Node.ImageIndex);
    end;

    X:= Node.DisplayTextLeft + 2;
    Brush.Style:= bsClear;
    if ATree.SelectionFontColorUsed then
      Font.Color:= ATree.SelectionFontColor
    else begin
      Font.Color:= clHighlightText;
    end;
    Y:= ARect.Top + (ARect.Height - TextHeight(Node.Text)) div 2;
    TextOut(X, Y, Node.Text);
  end;
end;

end.
