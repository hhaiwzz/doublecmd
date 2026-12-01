{
   Double Commander
   -------------------------------------------------------------------------
   Helpers to run fast external search tools from "Find files":
     fd      - https://github.com/sharkdp/fd       (search by file name)
     ripgrep - https://github.com/BurntSushi/ripgrep (search by file content)

   The external tools only make a quick list of candidate files.
   Double Commander still checks every candidate with its own filters,
   so the tools may return a little more than needed, but never decide
   alone what is shown.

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

unit uFindExternal;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSearchToolKind = (stkNone, stkFd, stkRipgrep);

  { Search options that can be passed on to fd or ripgrep }
  TExternalSearchParams = record
    StartPaths: array of String;
    FilesMasks: String;          // Double Commander masks, separated by ';'
    MasksAreRegExp: Boolean;     // FilesMasks is a regular expression
    ExcludeDirectories: String;  // Double Commander masks, separated by ';'
    MaxDepth: Integer;           // -1 = unlimited, 1 = only the start folder
    FollowSymLinks: Boolean;
    { Text search (ripgrep only) }
    FindText: String;
    CaseSensitive: Boolean;
    TextRegExp: Boolean;
    NotContainingText: Boolean;
    TextEncoding: String;        // ripgrep encoding name, '' = auto
  end;

  { Called for every path that the tool prints }
  TExternalFoundEvent = procedure(const FileName: String) of object;
  { Return True to stop the tool (user pressed Cancel) }
  TExternalAbortQuery = function: Boolean of object;

  TExternalRunResult = record
    Started: Boolean;    // False if the program could not be started
    Aborted: Boolean;
    ExitCode: Integer;
    FoundCount: Integer;
    ErrorText: String;   // first part of what the tool wrote to stderr
  end;

{ Turns Double Commander masks like '*.txt;*.pas' into glob patterns.
  Returns False if the masks can not be passed on safely; in that case the
  tool must list all files and Double Commander filters them by itself. }
function MasksToGlobs(const Masks: String; out Globs: TStringArray): Boolean;

{ Returns plain folder names (like 'node_modules') from the exclude list.
  Paths and unusual masks are skipped (Double Commander checks them later). }
function ExcludeDirsToGlobs(const Masks: String): TStringArray;

{ Maps a Double Commander encoding name to a ripgrep one.
  Returns False when ripgrep does not know this encoding. }
function RipgrepEncodingName(const Encoding: String; out RgName: String): Boolean;

procedure BuildFdArguments(const Params: TExternalSearchParams; Args: TStrings);
procedure BuildRipgrepArguments(const Params: TExternalSearchParams; Args: TStrings);

{ Finds the tool program. ACustomPath (from options) wins; if it is empty,
  the folders from the PATH environment variable are searched. }
function LocateExternalTool(Tool: TSearchToolKind; const ACustomPath: String): String;

{ Starts the tool, reads its output and calls OnFound for every path. }
function RunExternalTool(const Executable: String; Args: TStrings;
                         OnFound: TExternalFoundEvent;
                         IsAborted: TExternalAbortQuery): TExternalRunResult;

implementation

uses
{$IFDEF EXTERNAL_SEARCH_TEST}
  Process
{$ELSE}
  Process, DCProcessUtf8, DCOSUtils
{$ENDIF}
  ;

const
  // Characters that have a special meaning in glob patterns of fd/ripgrep
  // but are plain characters in Double Commander masks.
  GlobSpecialChars = ['[', ']', '{', '}', '\', '!', ','];

{$IFDEF EXTERNAL_SEARCH_TEST}
type
  TProcessUtf8 = TProcess;

function mbFileExists(const FileName: String): Boolean;
begin
  Result:= FileExists(FileName);
end;

function FindInSystemPath(var FileName: String): Boolean;
var
  Dir: String;
begin
  for Dir in GetEnvironmentVariable('PATH').Split([PathSeparator]) do
  begin
    if (Dir <> '') and FileExists(IncludeTrailingPathDelimiter(Dir) + FileName) then
    begin
      FileName:= IncludeTrailingPathDelimiter(Dir) + FileName;
      Exit(True);
    end;
  end;
  Result:= False;
end;
{$ENDIF}

function IsSimpleMask(const Mask: String): Boolean;
var
  C: Char;
begin
  if Length(Mask) = 0 then Exit(False);
  for C in Mask do
  begin
    if (C in GlobSpecialChars) or (C = '/') or (C = PathDelim) then
      Exit(False);
  end;
  Result:= True;
end;

function MasksToGlobs(const Masks: String; out Globs: TStringArray): Boolean;
var
  Mask: String;
begin
  Globs:= nil;
  for Mask in Masks.Split([';'], TStringSplitOptions.ExcludeEmpty) do
  begin
    // '*' matches everything, so no filter is needed at all
    if Mask = '*' then
    begin
      Globs:= nil;
      Exit(True);
    end;
    if not IsSimpleMask(Mask) then
    begin
      Globs:= nil;
      Exit(False);
    end;
    SetLength(Globs, Length(Globs) + 1);
    Globs[High(Globs)]:= Mask;
  end;
  Result:= True;
end;

function ExcludeDirsToGlobs(const Masks: String): TStringArray;
var
  Mask: String;
begin
  Result:= nil;
  for Mask in Masks.Split([';'], TStringSplitOptions.ExcludeEmpty) do
  begin
    if IsSimpleMask(Mask) and (Mask <> '*') then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)]:= Mask;
    end;
  end;
end;

function RipgrepEncodingName(const Encoding: String; out RgName: String): Boolean;
var
  S: String;
  N: Integer;
begin
  S:= LowerCase(Encoding);
  S:= StringReplace(S, '-', '', [rfReplaceAll]);
  S:= StringReplace(S, '_', '', [rfReplaceAll]);
  RgName:= EmptyStr;
  Result:= True;

  if (S = 'utf8') or (S = 'utf8bom') then
    RgName:= 'utf-8'
  else if (S = 'utf16le') or (S = 'ucs2le') then
    RgName:= 'utf-16le'
  else if (S = 'utf16be') or (S = 'ucs2be') then
    RgName:= 'utf-16be'
  else if (S = 'cp866') then
    RgName:= 'ibm866'
  else if (S = 'cp874') then
    RgName:= 'windows-874'
  else if (S = 'cp932') then
    RgName:= 'shift_jis'
  else if (S = 'cp936') then
    RgName:= 'gbk'
  else if (S = 'cp949') then
    RgName:= 'euc-kr'
  else if (S = 'cp950') then
    RgName:= 'big5'
  else if (S = 'koi8') or (S = 'koi8r') then
    RgName:= 'koi8-r'
  else if (S = 'koi8u') then
    RgName:= 'koi8-u'
  else if (S = 'macintosh') then
    RgName:= 'macintosh'
  else if (Copy(S, 1, 2) = 'cp') and TryStrToInt(Copy(S, 3, MaxInt), N) and
          (N >= 1250) and (N <= 1258) then
    RgName:= 'windows-' + IntToStr(N)
  else if (Copy(S, 1, 7) = 'iso8859') and TryStrToInt(Copy(S, 8, MaxInt), N) and
          (N in [1..8, 10, 13..16]) then
    RgName:= 'iso-8859-' + IntToStr(N)
  else
    Result:= False;
end;

procedure AddPaths(const Params: TExternalSearchParams; Args: TStrings);
var
  Path: String;
begin
  for Path in Params.StartPaths do
    Args.Add(Path);
end;

procedure BuildFdArguments(const Params: TExternalSearchParams; Args: TStrings);
var
  S, Glob: String;
  Globs: TStringArray;
begin
  Args.Clear;
  for S in Params.StartPaths do
    Args.Add('--search-path=' + S);
  Args.Add('--hidden');          // show hidden files, like Double Commander
  Args.Add('--no-ignore');       // do not skip files listed in .gitignore
  Args.Add('--absolute-path');
  Args.Add('--print0');          // separate names with #0 (names may contain new lines)
  Args.Add('--color=never');
  if Params.FollowSymLinks then
    Args.Add('--follow');
  if Params.MaxDepth > 0 then
    Args.Add('--max-depth=' + IntToStr(Params.MaxDepth));

  for Glob in ExcludeDirsToGlobs(Params.ExcludeDirectories) do
  begin
    // The trailing '/' means "only folders with this name"
    Args.Add('--exclude=' + Glob + '/');
  end;

  // Name filter. fd takes one pattern, so several masks are joined with {a,b}
  if (not Params.MasksAreRegExp) and MasksToGlobs(Params.FilesMasks, Globs) and
     (Length(Globs) > 0) then
  begin
    Args.Add('--ignore-case');
    Args.Add('--glob');
    if Length(Globs) = 1 then
      S:= Globs[0]
    else
      S:= '{' + String.Join(',', Globs) + '}';
    Args.Add('--');
    Args.Add(S);
  end;
  // Without a pattern fd lists everything
end;

procedure BuildRipgrepArguments(const Params: TExternalSearchParams; Args: TStrings);
var
  Glob: String;
  Globs: TStringArray;
begin
  Args.Clear;
  Args.Add('--no-config');       // ignore the user's ripgrep config file
  if Params.NotContainingText then
    Args.Add('--files-without-match')
  else
    Args.Add('--files-with-matches');
  Args.Add('--null');
  Args.Add('--no-messages');
  Args.Add('--hidden');
  Args.Add('--no-ignore');
  Args.Add('--text');            // search binary files too, like Double Commander
  Args.Add('--color=never');

  if Params.CaseSensitive then
    Args.Add('--case-sensitive')
  else
    Args.Add('--ignore-case');

  if Params.TextRegExp then
  begin
    // Double Commander matches a regular expression against the whole file
    // and '.' also matches a line break
    Args.Add('--multiline');
    Args.Add('--multiline-dotall');
  end
  else
    Args.Add('--fixed-strings');

  if Params.TextEncoding <> '' then
    Args.Add('--encoding=' + Params.TextEncoding);
  if Params.FollowSymLinks then
    Args.Add('--follow');
  if Params.MaxDepth > 0 then
    Args.Add('--max-depth=' + IntToStr(Params.MaxDepth));

  if (not Params.MasksAreRegExp) and MasksToGlobs(Params.FilesMasks, Globs) then
  begin
    for Glob in Globs do
      Args.Add('--iglob=' + Glob);
  end;

  for Glob in ExcludeDirsToGlobs(Params.ExcludeDirectories) do
    Args.Add('--iglob=!' + Glob + '/');

  // Use -e, so a search text that starts with '-' works too
  Args.Add('--regexp=' + Params.FindText);
  Args.Add('--');
  AddPaths(Params, Args);
end;

function LocateExternalTool(Tool: TSearchToolKind; const ACustomPath: String): String;
const
{$IFDEF MSWINDOWS}
  FdNames: array[0..0] of String = ('fd.exe');
  RgNames: array[0..0] of String = ('rg.exe');
{$ELSE}
  // Debian and Ubuntu name the fd program "fdfind"
  FdNames: array[0..1] of String = ('fd', 'fdfind');
  RgNames: array[0..0] of String = ('rg');
{$ENDIF}
var
  Name: String;
begin
  Result:= EmptyStr;
  if Tool = stkNone then Exit;

  if Length(ACustomPath) > 0 then
  begin
    if mbFileExists(ACustomPath) then
      Result:= ACustomPath;
    Exit;
  end;

  if Tool = stkFd then
  begin
    for Name in FdNames do
    begin
      Result:= Name;
      if FindInSystemPath(Result) then Exit;
    end;
  end
  else begin
    for Name in RgNames do
    begin
      Result:= Name;
      if FindInSystemPath(Result) then Exit;
    end;
  end;
  Result:= EmptyStr;
end;

function RunExternalTool(const Executable: String; Args: TStrings;
                         OnFound: TExternalFoundEvent;
                         IsAborted: TExternalAbortQuery): TExternalRunResult;
const
  MaxErrorText = 4096;
var
  Pending: String = '';
  Buffer: array[0..65535] of Byte;
  AProcess: TProcessUtf8;
  Res: TExternalRunResult;

  procedure FlushNames(Final: Boolean);
  var
    P: Integer;
    AName: String;
  begin
    repeat
      P:= Pos(#0, Pending);
      if P = 0 then Break;
      AName:= Copy(Pending, 1, P - 1);
      Delete(Pending, 1, P);
      if Length(AName) > 0 then
      begin
{$IFDEF MSWINDOWS}
        AName:= StringReplace(AName, '/', PathDelim, [rfReplaceAll]);
{$ENDIF}
        // fd ends folder names with a path delimiter
        if (Length(AName) > 1) and (AName[Length(AName)] = PathDelim) then
          SetLength(AName, Length(AName) - 1);
        Inc(Res.FoundCount);
        OnFound(AName);
      end;
    until False;
    if Final and (Length(Pending) > 0) then
    begin
      AName:= Pending;
      Pending:= EmptyStr;
      Inc(Res.FoundCount);
      OnFound(AName);
    end;
  end;

  // Reads what is ready now, returns True if something was read
  function ReadPipes: Boolean;
  var
    Count: Integer;
    Index: Integer;
  begin
    Result:= False;
    Count:= AProcess.Output.NumBytesAvailable;
    if Count > 0 then
    begin
      if Count > SizeOf(Buffer) then Count:= SizeOf(Buffer);
      Count:= AProcess.Output.Read(Buffer[0], Count);
      if Count > 0 then
      begin
        Index:= Length(Pending);
        SetLength(Pending, Index + Count);
        Move(Buffer[0], Pending[Index + 1], Count);
        FlushNames(False);
        Result:= True;
      end;
    end;
    // Always empty stderr, else the tool can hang when this pipe is full
    Count:= AProcess.Stderr.NumBytesAvailable;
    if Count > 0 then
    begin
      if Count > SizeOf(Buffer) then Count:= SizeOf(Buffer);
      Count:= AProcess.Stderr.Read(Buffer[0], Count);
      if Count > 0 then
      begin
        Index:= Length(Res.ErrorText);
        if Index < MaxErrorText then
        begin
          SetLength(Res.ErrorText, Index + Count);
          Move(Buffer[0], Res.ErrorText[Index + 1], Count);
        end;
        Result:= True;
      end;
    end;
  end;

begin
  Res.Started:= False;
  Res.Aborted:= False;
  Res.ExitCode:= -1;
  Res.FoundCount:= 0;
  Res.ErrorText:= EmptyStr;

  AProcess:= TProcessUtf8.Create(nil);
  try
    AProcess.Executable:= Executable;
    AProcess.Parameters.Assign(Args);
    AProcess.Options:= [poUsePipes, poNoConsole];
    AProcess.ShowWindow:= swoHide;
    try
      AProcess.Execute;
    except
      on E: Exception do
      begin
        Res.ErrorText:= E.Message;
        Exit(Res);
      end;
    end;
    Res.Started:= True;
    // We do not send anything to the tool
    AProcess.CloseInput;

    while True do
    begin
      if Assigned(IsAborted) and IsAborted() then
      begin
        Res.Aborted:= True;
        AProcess.Terminate(1);
        Break;
      end;
      if not ReadPipes then
      begin
        if not AProcess.Running then
        begin
          // The tool has finished: read what is still left in the pipes
          while ReadPipes do ;
          FlushNames(True);
          Res.ExitCode:= AProcess.ExitCode;
          Break;
        end;
        Sleep(5);
      end;
    end;
  finally
    AProcess.Free;
  end;
  Result:= Res;
end;

end.
