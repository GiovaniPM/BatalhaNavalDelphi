unit uDraw;
// Atalhos GDI+ com a mesma lógica do canvas 2D do original, e as cores dos temas.

interface

uses
  Winapi.Windows, Winapi.GDIPAPI, Winapi.GDIPOBJ, Vcl.Graphics;

type
  TStop = record
    P: Single;       // 0 = centro / início, 1 = borda / fim
    C: ARGB;
  end;

  TTheme = record
    Bg, Surface, Surface2, Ink, Text, Muted, Line, Accent, AccentInk, AccentSoft, Gold, GoldInk, GoldSoft, Bad: ARGB;
    Dark: Boolean;
  end;

var
  Theme: TTheme;
  GAlpha: Single = 1;   // equivale ao globalAlpha do canvas

procedure SetTheme(Dark: Boolean);
function TC(C: ARGB): TColor;
function RGBA(R, G, B: Integer; A: Single = 1): ARGB;
function Fade(C: ARGB): ARGB;
function Stop(P: Single; C: ARGB): TStop;

procedure FillC(G: TGPGraphics; X, Y, R: Single; C: ARGB);
procedure StrokeC(G: TGPGraphics; X, Y, R: Single; C: ARGB; W: Single);
procedure FillE(G: TGPGraphics; X, Y, RX, RY: Single; C: ARGB);
procedure FillR(G: TGPGraphics; X, Y, W, H: Single; C: ARGB);
procedure Line(G: TGPGraphics; X1, Y1, X2, Y2: Single; C: ARGB; W: Single; Round: Boolean = False);
procedure Radial(G: TGPGraphics; X, Y, R: Single; const Stops: array of TStop);
procedure RadialE(G: TGPGraphics; X, Y, RX, RY: Single; const Stops: array of TStop);
function RoundRect(X, Y, W, H, R: Single): TGPGraphicsPath;
procedure FillPath(G: TGPGraphics; P: TGPGraphicsPath; C: ARGB);
procedure StrokePath(G: TGPGraphics; P: TGPGraphicsPath; C: ARGB; W: Single);
procedure LinearFill(G: TGPGraphics; P: TGPGraphicsPath; X1, Y1, X2, Y2: Single; const Stops: array of TStop);
procedure TextOut(G: TGPGraphics; const S: string; X, Y, Size: Single; C: ARGB; Bold: Boolean = True;
  Align: TStringAlignment = StringAlignmentCenter; const Face: string = 'Segoe UI');
function TextW(G: TGPGraphics; const S: string; Size: Single; Bold: Boolean = True): Single;

implementation

function RGBA(R, G, B: Integer; A: Single): ARGB;
var
  V: Integer;
begin
  V := Round(A * GAlpha * 255);
  if V < 0 then V := 0;
  if V > 255 then V := 255;
  Result := MakeColor(V, R, G, B);
end;

function Fade(C: ARGB): ARGB;
var
  A: Integer;
begin
  A := Round((C shr 24) * GAlpha);
  if A > 255 then A := 255;
  if A < 0 then A := 0;
  Result := (C and $00FFFFFF) or (ARGB(A) shl 24);
end;

function Solid(V: Cardinal): ARGB;
begin
  Result := $FF000000 or V;
end;

procedure SetTheme(Dark: Boolean);
begin
  Theme.Dark := Dark;
  if Dark then
  begin
    Theme.Bg := Solid($1A1328); Theme.Surface := Solid($241A36); Theme.Surface2 := Solid($2D2244);
    Theme.Ink := Solid($F7F0FF); Theme.Text := Solid($E2D8F0); Theme.Muted := Solid($A898C0);
    Theme.Line := Solid($3A2D52); Theme.Accent := Solid($5FD3C4); Theme.AccentInk := Solid($10231F);
    Theme.AccentSoft := Solid($1D3A38); Theme.Gold := Solid($FFC94D); Theme.GoldInk := Solid($FFC94D);
    Theme.GoldSoft := Solid($3A2E12); Theme.Bad := Solid($FF8A8A);
  end
  else
  begin
    Theme.Bg := Solid($FFF7EC); Theme.Surface := Solid($FFFFFF); Theme.Surface2 := Solid($FBF1E3);
    Theme.Ink := Solid($2B1B3D); Theme.Text := Solid($3E3350); Theme.Muted := Solid($756986);
    Theme.Line := Solid($F1E2CF); Theme.Accent := Solid($0E8074); Theme.AccentInk := Solid($FFFFFF);
    Theme.AccentSoft := Solid($E2F6F2); Theme.Gold := Solid($FFB703); Theme.GoldInk := Solid($B35300);
    Theme.GoldSoft := Solid($FFF1C9); Theme.Bad := Solid($C62828);
  end;
end;

function TC(C: ARGB): TColor;
begin
  Result := TColor(Winapi.Windows.RGB((C shr 16) and $FF, (C shr 8) and $FF, C and $FF));
end;

function Stop(P: Single; C: ARGB): TStop;
begin
  Result.P := P;
  Result.C := C;
end;

procedure FillE(G: TGPGraphics; X, Y, RX, RY: Single; C: ARGB);
var
  B: TGPSolidBrush;
begin
  B := TGPSolidBrush.Create(Fade(C));
  G.FillEllipse(B, X - RX, Y - RY, RX * 2, RY * 2);
  B.Free;
end;

procedure FillC(G: TGPGraphics; X, Y, R: Single; C: ARGB);
begin
  FillE(G, X, Y, R, R, C);
end;

procedure StrokeC(G: TGPGraphics; X, Y, R: Single; C: ARGB; W: Single);
var
  P: TGPPen;
begin
  P := TGPPen.Create(Fade(C), W);
  G.DrawEllipse(P, X - R, Y - R, R * 2, R * 2);
  P.Free;
end;

procedure FillR(G: TGPGraphics; X, Y, W, H: Single; C: ARGB);
var
  B: TGPSolidBrush;
begin
  B := TGPSolidBrush.Create(Fade(C));
  G.FillRectangle(B, X, Y, W, H);
  B.Free;
end;

procedure Line(G: TGPGraphics; X1, Y1, X2, Y2: Single; C: ARGB; W: Single; Round: Boolean);
var
  P: TGPPen;
begin
  P := TGPPen.Create(Fade(C), W);
  if Round then
  begin
    P.SetStartCap(LineCapRound);
    P.SetEndCap(LineCapRound);
  end;
  G.DrawLine(P, X1, Y1, X2, Y2);
  P.Free;
end;

procedure RadialE(G: TGPGraphics; X, Y, RX, RY: Single; const Stops: array of TStop);
var
  Path: TGPGraphicsPath;
  Br: TGPPathGradientBrush;
  Cols: array of ARGB;
  Pos: array of Single;
  I, N, Count: Integer;
  Edge: ARGB;
begin
  if (RX < 0.5) or (RY < 0.5) then
    Exit;
  Path := TGPGraphicsPath.Create;
  Path.AddEllipse(X - RX, Y - RY, RX * 2, RY * 2);
  Br := TGPPathGradientBrush.Create(Path);
  N := Length(Stops);
  // no GDI+ a posição 0 é a borda e 1 é o centro
  SetLength(Cols, N);
  SetLength(Pos, N);
  for I := 0 to N - 1 do
  begin
    Cols[I] := Fade(Stops[N - 1 - I].C);
    Pos[I] := 1 - Stops[N - 1 - I].P;
  end;
  Pos[0] := 0;
  Pos[N - 1] := 1;
  Br.SetCenterPoint(MakePoint(X, Y));
  Edge := Cols[0];
  Count := 1;
  Br.SetSurroundColors(@Edge, Count);
  Br.SetInterpolationColors(@Cols[0], @Pos[0], N);
  G.FillPath(Br, Path);
  Br.Free;
  Path.Free;
end;

procedure Radial(G: TGPGraphics; X, Y, R: Single; const Stops: array of TStop);
begin
  RadialE(G, X, Y, R, R, Stops);
end;

function RoundRect(X, Y, W, H, R: Single): TGPGraphicsPath;
var
  D: Single;
begin
  Result := TGPGraphicsPath.Create;
  D := R * 2;
  if D > W then D := W;
  if D > H then D := H;
  if D < 0.1 then
  begin
    Result.AddRectangle(MakeRect(X, Y, W, H));
    Exit;
  end;
  Result.AddArc(X, Y, D, D, 180, 90);
  Result.AddArc(X + W - D, Y, D, D, 270, 90);
  Result.AddArc(X + W - D, Y + H - D, D, D, 0, 90);
  Result.AddArc(X, Y + H - D, D, D, 90, 90);
  Result.CloseFigure;
end;

procedure FillPath(G: TGPGraphics; P: TGPGraphicsPath; C: ARGB);
var
  B: TGPSolidBrush;
begin
  B := TGPSolidBrush.Create(Fade(C));
  G.FillPath(B, P);
  B.Free;
end;

procedure StrokePath(G: TGPGraphics; P: TGPGraphicsPath; C: ARGB; W: Single);
var
  Pen: TGPPen;
begin
  Pen := TGPPen.Create(Fade(C), W);
  G.DrawPath(Pen, P);
  Pen.Free;
end;

procedure LinearFill(G: TGPGraphics; P: TGPGraphicsPath; X1, Y1, X2, Y2: Single; const Stops: array of TStop);
var
  Br: TGPLinearGradientBrush;
  Cols: array of ARGB;
  Pos: array of Single;
  I, N: Integer;
begin
  N := Length(Stops);
  SetLength(Cols, N);
  SetLength(Pos, N);
  for I := 0 to N - 1 do
  begin
    Cols[I] := Fade(Stops[I].C);
    Pos[I] := Stops[I].P;
  end;
  Pos[0] := 0;
  Pos[N - 1] := 1;
  Br := TGPLinearGradientBrush.Create(MakePoint(X1, Y1), MakePoint(X2, Y2), Cols[0], Cols[N - 1]);
  Br.SetWrapMode(WrapModeTileFlipXY);
  Br.SetInterpolationColors(@Cols[0], @Pos[0], N);
  G.FillPath(Br, P);
  Br.Free;
end;

function MakeFont(const Face: string; Size: Single; Bold: Boolean): TGPFont;
begin
  if Bold then
    Result := TGPFont.Create(Face, Size, FontStyleBold, UnitPixel)
  else
    Result := TGPFont.Create(Face, Size, FontStyleRegular, UnitPixel);
end;

procedure TextOut(G: TGPGraphics; const S: string; X, Y, Size: Single; C: ARGB; Bold: Boolean;
  Align: TStringAlignment; const Face: string);
var
  F: TGPFont;
  B: TGPSolidBrush;
  Fm: TGPStringFormat;
begin
  F := MakeFont(Face, Size, Bold);
  B := TGPSolidBrush.Create(Fade(C));
  Fm := TGPStringFormat.Create;
  Fm.SetAlignment(Align);
  Fm.SetLineAlignment(StringAlignmentCenter);
  Fm.SetFormatFlags(StringFormatFlagsNoWrap or StringFormatFlagsNoClip);
  G.DrawString(S, -1, F, MakePoint(X, Y), Fm, B);
  Fm.Free;
  B.Free;
  F.Free;
end;

function TextW(G: TGPGraphics; const S: string; Size: Single; Bold: Boolean): Single;
var
  F: TGPFont;
  R: TGPRectF;
begin
  F := MakeFont('Segoe UI', Size, Bold);
  G.MeasureString(S, -1, F, MakePoint(0.0, 0.0), R);
  Result := R.Width;
  F.Free;
end;

initialization
  SetTheme(False);

end.
