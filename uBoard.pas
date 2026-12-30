unit uBoard;
// Um lado do jogo: título, mar animado, navios, efeitos, naufrágios e lista da frota.

interface

uses
  Winapi.Windows, Winapi.Messages, Winapi.GDIPAPI, Winapi.GDIPOBJ,
  System.SysUtils, System.Classes, System.Math, System.Types, System.Generics.Collections,
  Vcl.Graphics, Vcl.Controls, uEngine, uGame, uDraw, uTexts, uSound;

type
  TPartKind = (pkSmoke, pkFoam, pkDrop, pkFire, pkFlame, pkDebris, pkPlane, pkBubble);
  TFxKind = (fkRing, fkFlash, fkColumn);

  TPart = record
    K: TPartKind;
    X, Y, VX, VY, T, Life, R, R0, R1, A, Rot, VR: Single;
    Gray: Integer;
  end;

  TEffect = record
    K: TFxKind;
    X, Y, T, Life, R, R0, R1, W: Single;
    Col: Cardinal;
  end;

  TShell = record
    SX, SY, TX, TY, T, Dur, H: Single;
    Done: TProc;
    Trail: array[0..9] of TGPPointF;
    TrailN: Integer;
  end;

  TFire = record
    X, Y, Acc: Single;
    Ship: TShip;
  end;

  TSlick = record
    X, Y, T, R, Rot: Single;
    Ship: TShip;
  end;

  TCineEvent = record
    F: Single;
    Proc: TProc;
  end;

  TCine = class
    Ship: TShip;
    Done: TProc;
    T, D: Single;
    Events: TList<TCineEvent>;
    constructor Create;
    destructor Destroy; override;
    procedure At(F: Single; const Proc: TProc);
  end;

  TCellEvent = procedure(Side: TSide; Cell: Integer) of object;

  TBoardView = class(TCustomControl)
  private
    FParts: TList<TPart>;
    FFx: TList<TEffect>;
    FShells: TList<TShell>;
    FFires: TList<TFire>;
    FSlicks: TList<TSlick>;
    FCine: TCine;
    FQueue: TList<TCine>;
    FShake, FWhite, FSlowT, T: Single;
    FBack: Vcl.Graphics.TBitmap;
    FSea: TGPBitmap;
    FSeaDark: Boolean;
    FIdle: Single;
    FCell, FOX, FOY, FS, FBoardX: Single;
    FOnCell: TCellEvent;
    function Scale: Single;
    function Grid: TGrid;
    procedure Center(C: Integer; out X, Y: Single);
    procedure ShipCenter(S: TShip; out X, Y: Single);
    procedure Local(S: TShip; LX, LY: Single; out X, Y: Single);
    function CellAt(PX, PY: Integer): Integer;
    function Rnd: Single;
    procedure AddPart(const P: TPart);
    procedure AddRing(X, Y, T0, Life, R0, R1, W: Single; Col: Cardinal);
    procedure AddFx(K: TFxKind; X, Y, T0, Life, R: Single);
    procedure Smoke(X, Y: Single; Big: Boolean);
    procedure Flame(X, Y, K: Single);
    procedure Burst(K: TPartKind; X, Y: Single; Count: Integer; V0, VRange, Life0, LifeRange, R0, RRange: Single);
    procedure Splash(X, Y: Single);
    procedure Explode(X, Y: Single; Big: Boolean);
    procedure Mega(X, Y: Single);
    procedure Implode(X, Y: Single);
    procedure BubbleBurst(S: TShip; Count: Integer);
    procedure SplashRing(S: TShip);
    procedure PlanesSlide(S: TShip);
    procedure BuildEvents(C: TCine);
    procedure BoomAt(C: TCine; F, LX: Single; Big: Boolean);
    procedure NextCine;
    procedure BuildSea(Size: Integer; GW: Single);
    procedure DrawSea(Gr: TGPGraphics);
    procedure DrawShip(Gr: TGPGraphics; S: TShip; Mode, GX, GY, GD: Integer);
    procedure DrawWreck(Gr: TGPGraphics; S: TShip);
    procedure DrawMarks(Gr: TGPGraphics);
    procedure DrawParticles(Gr: TGPGraphics);
    procedure DrawAim(Gr: TGPGraphics);
    procedure DrawCinemaFrame(Gr: TGPGraphics; Env: Single);
    procedure DrawFleet(Gr: TGPGraphics; W, Y: Single);
    procedure WMGetDlgCode(var Msg: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure CMMouseLeave(var Msg: TMessage); message CM_MOUSELEAVE;
    procedure WMEraseBkgnd(var Msg: TWMEraseBkgnd); message WM_ERASEBKGND;
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    Side: TSide;
    Other: TBoardView;
    Hover, Cur: Integer;
    Kb: Boolean;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Reset;
    function InCinema: Boolean;
    // altura do controle para uma largura de tabuleiro (em pixels reais)
    function HeightFor(BoardPx: Integer): Integer;
    procedure SetBoardSize(BoardPx: Integer);
    procedure Step(Dt: Single);
    procedure Launch(C, Ms: Integer; const Done: TProc);
    procedure ShotSplash(C: Integer);
    procedure ShotHit(C: Integer; Ship: TShip);
    procedure SinkShip(S: TShip; const Done: TProc);
    procedure Muzzle(Count: Integer);
    procedure PlaceFoam(S: TShip);
    property OnCell: TCellEvent read FOnCell write FOnCell;
  end;

procedure InitTiles;

implementation

const
  HeadH = 30;
  White = $FFFFFF;

var
  Tiles: array[0..2] of TGPBitmap;

{ texturas do mar }

function MakeTile(Seed: Cardinal; Waves, Size: Integer; Caustic: Boolean; Alpha: Single): TGPBitmap;
const
  S = 256;
var
  R: TRng;
  W: array of array[0..2] of Double;
  I, XX, YY: Integer;
  V, Norm, A: Double;
  Src: TGPBitmap;
  Data: TBitmapData;
  Row: PCardinal;
  Gr: TGPGraphics;
  Rc: TGPRect;

  function Freq: Double;
  begin
    Result := 1 + Floor(R.Next * 5);
    if R.Next < 0.5 then
      Result := -Result;
  end;

begin
  R.Seed(Seed);
  SetLength(W, Waves);
  for I := 0 to Waves - 1 do
  begin
    W[I][0] := Freq;
    W[I][1] := Freq;
    W[I][2] := R.Next * 2 * Pi;
  end;
  Norm := Sqrt(Waves / 2);
  Src := TGPBitmap.Create(S, S, PixelFormat32bppARGB);
  Rc := MakeRect(0, 0, S, S);
  Src.LockBits(Rc, ImageLockModeWrite, PixelFormat32bppARGB, Data);
  for YY := 0 to S - 1 do
  begin
    Row := PCardinal(PByte(Data.Scan0) + YY * Data.Stride);
    for XX := 0 to S - 1 do
    begin
      V := 0;
      for I := 0 to Waves - 1 do
        V := V + Sin(2 * Pi * (W[I][0] * XX + W[I][1] * YY) / S + W[I][2]);
      V := V / Norm;
      if Caustic then
      begin
        A := Exp(-V * V * 9) * 120 * Alpha;
        Row^ := MakeColor(Round(A), 220, 245, 255);
      end
      else
        Row^ := MakeColor(Round(Max(0, V) * 34 * Alpha) and $FF, 0, 10, 30);
      Inc(Row);
    end;
  end;
  Src.UnlockBits(Data);
  // já no tamanho final, para o desenho de cada quadro ficar leve
  Result := TGPBitmap.Create(Size, Size, PixelFormat32bppPARGB);
  Gr := TGPGraphics.Create(Result);
  Gr.SetInterpolationMode(InterpolationModeHighQualityBilinear);
  Gr.DrawImage(Src, 0, 0, Size, Size);
  Gr.Free;
  Src.Free;
end;

procedure InitTiles;
begin
  if Tiles[0] <> nil then
    Exit;
  Tiles[0] := MakeTile(23, 6, 300, False, 1);
  Tiles[1] := MakeTile(11, 9, 170, True, 1);
  Tiles[2] := MakeTile(11, 9, 230, True, 0.55);
end;

{ TCine }

constructor TCine.Create;
begin
  inherited;
  Events := TList<TCineEvent>.Create;
end;

destructor TCine.Destroy;
begin
  Events.Free;
  inherited;
end;

procedure TCine.At(F: Single; const Proc: TProc);
var
  E: TCineEvent;
  I: Integer;
begin
  E.F := F;
  E.Proc := Proc;
  I := 0;
  while (I < Events.Count) and (Events[I].F <= F) do
    Inc(I);
  Events.Insert(I, E);
end;

{ TBoardView }

constructor TBoardView.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque];
  FParts := TList<TPart>.Create;
  FFx := TList<TEffect>.Create;
  FShells := TList<TShell>.Create;
  FFires := TList<TFire>.Create;
  FSlicks := TList<TSlick>.Create;
  FQueue := TList<TCine>.Create;
  FBack := Vcl.Graphics.TBitmap.Create;
  FBack.PixelFormat := pf32bit;
  TabStop := True;
  Cursor := crCross;
  Hover := -1;
  Cur := 44;
  SetBoardSize(400);
end;

destructor TBoardView.Destroy;
begin
  Reset;
  FQueue.Free;
  FSlicks.Free;
  FFires.Free;
  FShells.Free;
  FFx.Free;
  FParts.Free;
  FBack.Free;
  FSea.Free;
  inherited;
end;

procedure TBoardView.Reset;
var
  C: TCine;
begin
  FParts.Clear;
  FFx.Clear;
  FShells.Clear;
  FFires.Clear;
  FSlicks.Clear;
  for C in FQueue do
    C.Free;
  FQueue.Clear;
  FreeAndNil(FCine);
  FShake := 0;
  FWhite := 0;
  FSlowT := 0;
  Hover := -1;
  Cur := 44;
end;

function TBoardView.Scale: Single;
begin
  Result := CurrentPPI / 96;
end;

function TBoardView.Grid: TGrid;
begin
  Result := G.Grid[Side];
end;

function TBoardView.InCinema: Boolean;
begin
  Result := FCine <> nil;
end;

function TBoardView.HeightFor(BoardPx: Integer): Integer;
var
  Rows: Integer;
begin
  Rows := 2;
  if (G <> nil) and G.Opts.BigFleet then
    Rows := 3;
  Result := BoardPx + Round((HeadH + 10 + Rows * 20) * Scale);
end;

procedure TBoardView.SetBoardSize(BoardPx: Integer);
begin
  FS := BoardPx / Scale;
  FCell := (FS - 4) / (N + 0.6);
  FOX := FCell * 0.6;
  FOY := FOX;
end;

procedure TBoardView.Center(C: Integer; out X, Y: Single);
begin
  X := FOX + (C mod N + 0.5) * FCell;
  Y := FOY + (C div N + 0.5) * FCell;
end;

procedure TBoardView.ShipCenter(S: TShip; out X, Y: Single);
begin
  if S.D = 1 then
  begin
    X := FOX + S.X * FCell + FCell / 2;
    Y := FOY + S.Y * FCell + S.Len * FCell / 2;
  end
  else
  begin
    X := FOX + S.X * FCell + S.Len * FCell / 2;
    Y := FOY + S.Y * FCell + FCell / 2;
  end;
end;

procedure TBoardView.Local(S: TShip; LX, LY: Single; out X, Y: Single);
var
  CX, CY: Single;
begin
  ShipCenter(S, CX, CY);
  if S.D = 1 then
  begin
    X := CX - LY;
    Y := CY + LX;
  end
  else
  begin
    X := CX + LX;
    Y := CY + LY;
  end;
end;

function TBoardView.Rnd: Single;
begin
  Result := G.Fx.Next;
end;

{ entrada }

function TBoardView.CellAt(PX, PY: Integer): Integer;
var
  CX, CY: Integer;
begin
  FBoardX := (Width / Scale - FS) / 2;   // vale mesmo antes de o quadro ser redesenhado
  CX := Floor((PX / Scale - FBoardX - FOX) / FCell);
  CY := Floor((PY / Scale - HeadH - FOY) / FCell);
  if InBoard(CX, CY) then
    Result := CellIdx(CX, CY)
  else
    Result := -1;
end;

procedure TBoardView.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  Hover := CellAt(X, Y);
  if Hover >= 0 then
    Cur := Hover;
end;

procedure TBoardView.CMMouseLeave(var Msg: TMessage);
begin
  inherited;
  Hover := -1;
end;

procedure TBoardView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  C: Integer;
begin
  inherited;
  if Button <> mbLeft then
    Exit;
  C := CellAt(X, Y);
  if C < 0 then
    Exit;
  Cur := C;
  if Assigned(FOnCell) then
    FOnCell(Side, C);
end;

procedure TBoardView.WMGetDlgCode(var Msg: TWMGetDlgCode);
begin
  Msg.Result := DLGC_WANTARROWS;
end;

procedure TBoardView.WMEraseBkgnd(var Msg: TWMEraseBkgnd);
begin
  Msg.Result := 1;
end;

procedure TBoardView.KeyDown(var Key: Word; Shift: TShiftState);
var
  X, Y: Integer;
  Moved: Boolean;
begin
  inherited;
  X := Cur mod N;
  Y := Cur div N;
  Moved := True;
  case Key of
    VK_LEFT: X := Max(0, X - 1);
    VK_RIGHT: X := Min(N - 1, X + 1);
    VK_UP: Y := Max(0, Y - 1);
    VK_DOWN: Y := Min(N - 1, Y + 1);
    VK_HOME: X := 0;
    VK_END: X := N - 1;
  else
    Moved := False;
  end;
  if Moved then
  begin
    Hover := -1;
    Kb := True;
    Cur := CellIdx(X, Y);
    Key := 0;
  end
  else if (Key = VK_RETURN) or (Key = VK_SPACE) then
  begin
    Hover := -1;
    Key := 0;
    if Assigned(FOnCell) then
      FOnCell(Side, Cur);
  end;
end;

procedure TBoardView.DoEnter;
begin
  inherited;
  Kb := True;
end;

procedure TBoardView.DoExit;
begin
  inherited;
  Kb := False;
end;

{ partículas e efeitos }

procedure TBoardView.AddPart(const P: TPart);
begin
  if FParts.Count < 900 then
    FParts.Add(P);
end;

procedure TBoardView.AddRing(X, Y, T0, Life, R0, R1, W: Single; Col: Cardinal);
var
  F: TEffect;
begin
  F := Default(TEffect);
  F.K := fkRing;
  F.X := X; F.Y := Y; F.T := T0; F.Life := Life; F.R0 := R0; F.R1 := R1; F.W := W; F.Col := Col;
  FFx.Add(F);
end;

procedure TBoardView.AddFx(K: TFxKind; X, Y, T0, Life, R: Single);
var
  F: TEffect;
begin
  F := Default(TEffect);
  F.K := K;
  F.X := X; F.Y := Y; F.T := T0; F.Life := Life; F.R := R;
  FFx.Add(F);
end;

// partículas lançadas em todas as direções; velocidade e raio em casas
procedure TBoardView.Burst(K: TPartKind; X, Y: Single; Count: Integer; V0, VRange, Life0, LifeRange, R0, RRange: Single);
var
  I: Integer;
  P: TPart;
  A, V: Single;
begin
  for I := 0 to Count - 1 do
  begin
    A := Rnd * 2 * Pi;
    V := FCell * (V0 + Rnd * VRange);
    P := Default(TPart);
    P.K := K; P.X := X; P.Y := Y;
    P.VX := Cos(A) * V;
    P.VY := Sin(A) * V;
    P.Life := Life0 + Rnd * LifeRange;
    P.R := FCell * (R0 + Rnd * RRange);
    if K = pkDebris then
    begin
      P.Rot := Rnd * 6;
      P.VR := (Rnd - 0.5) * 22;
    end;
    AddPart(P);
  end;
end;

procedure TBoardView.PlaceFoam(S: TShip);
var
  I: Integer;
  CX, CY, W, H: Single;

  procedure Foam(X, Y: Single);
  var
    P: TPart;
  begin
    P := Default(TPart);
    P.K := pkFoam; P.X := X; P.Y := Y;
    P.Life := 0.7 + Rnd * 0.4;
    P.R0 := FCell * 0.05;
    P.R1 := FCell * 0.22;
    AddPart(P);
  end;

begin
  ShipCenter(S, CX, CY);
  if S.D = 1 then begin W := 0.8; H := S.Len; end
  else begin W := S.Len; H := 0.8; end;
  for I := 0 to 13 do
    Foam(CX + (Rnd - 0.5) * FCell * W, CY + (Rnd - 0.5) * FCell * H);
end;

procedure TBoardView.Smoke(X, Y: Single; Big: Boolean);
var
  P: TPart;
begin
  P := Default(TPart);
  P.K := pkSmoke;
  P.X := X + (Rnd - 0.5) * FCell * 0.2;
  P.Y := Y + (Rnd - 0.5) * FCell * 0.2;
  P.VX := 10 + Rnd * 8;
  P.VY := -6 - Rnd * 6;
  P.Life := 2 + Rnd * 1.6;
  P.R0 := FCell * 0.08;
  if Big then begin P.R1 := FCell * 0.75; P.A := 0.5; end
  else begin P.R1 := FCell * 0.5; P.A := 0.32; end;
  P.Gray := 40 + Trunc(Rnd * 40);
  AddPart(P);
end;

procedure TBoardView.Flame(X, Y, K: Single);
var
  P: TPart;
begin
  P := Default(TPart);
  P.K := pkFlame;
  P.X := X + (Rnd - 0.5) * FCell * 0.25;
  P.Y := Y + (Rnd - 0.5) * FCell * 0.25;
  P.VX := (Rnd - 0.5) * 8 + 4;
  P.VY := -8 - Rnd * 10;
  P.Life := 0.35 + Rnd * 0.35;
  P.R := FCell * (0.1 + Rnd * 0.1) * K;
  AddPart(P);
end;

procedure TBoardView.Splash(X, Y: Single);
var
  I: Integer;
  P: TPart;
begin
  SoundPlay(skSplash);
  if not G.Anim then
    Exit;
  AddRing(X, Y, 0, 1.1, FCell * 0.1, FCell * 0.7, 2, White);
  AddRing(X, Y, -0.18, 1.3, FCell * 0.1, FCell * 0.5, 1.5, White);
  AddFx(fkColumn, X, Y, 0, 0.9, FCell * 0.38);
  Burst(pkDrop, X, Y, 22, 1, 2.4, 0.45, 0.4, 0.03, 0.05);
  for I := 0 to 5 do
  begin
    P := Default(TPart);
    P.K := pkFoam;
    P.X := X + (Rnd - 0.5) * FCell * 0.4;
    P.Y := Y + (Rnd - 0.5) * FCell * 0.4;
    P.Life := 0.7 + Rnd * 0.4;
    P.R0 := FCell * 0.05;
    P.R1 := FCell * 0.22;
    AddPart(P);
  end;
end;

procedure TBoardView.Explode(X, Y: Single; Big: Boolean);
var
  K: Single;
  I: Integer;
begin
  if Big then SoundPlay(skBigBoom) else SoundPlay(skBoom);
  if not G.Anim then
    Exit;
  if Big then K := 1.5 else K := 1;
  AddFx(fkFlash, X, Y, 0, 0.35, FCell * 1.4 * K);
  AddRing(X, Y, 0, 0.55, FCell * 0.2, FCell * 1.5 * K, 3, $FFE6BE);
  AddRing(X, Y, 0.05, 1.2, FCell * 0.3, FCell * 0.9, 1.5, White);
  Burst(pkFire, X, Y, Round(26 * K), 0.6, 2.2, 0.35, 0.45, 0.12, 0.18);
  Burst(pkDebris, X, Y, Round(14 * K), 1.5, 3, 0.6, 0.6, 0.03, 0.05);
  for I := 1 to Round(8 * K) do
    Smoke(X, Y, True);
  if not ReducedMotion then
    if Big then FShake := Max(FShake, 0.55)
    else FShake := Max(FShake, 0.32);
end;

procedure TBoardView.Mega(X, Y: Single);
var
  I: Integer;
  P: TPart;
  A, V: Single;
begin
  SoundPlay(skMega);
  FWhite := 1;
  if not ReducedMotion then
  begin
    FSlowT := 0.8;
    FShake := 1;
  end;
  AddFx(fkFlash, X, Y, 0, 0.7, FCell * 3.4);
  AddRing(X, Y, 0, 1.1, FCell * 0.3, FCell * 3.6, 4, $FFECC8);
  AddRing(X, Y, -0.08, 1.1, FCell * 0.3, FCell * 2.6, 2.5, $FFECC8);
  AddRing(X, Y, -0.2, 1.1, FCell * 0.3, FCell * 4.4, 1.5, $FFECC8);
  Burst(pkFire, X, Y, 90, 0.8, 3.2, 0.5, 0.8, 0.18, 0.28);
  Burst(pkDebris, X, Y, 55, 2, 5, 0.9, 1.2, 0.04, 0.07);
  for I := 0 to 21 do
  begin
    A := Rnd * 2 * Pi;
    V := FCell * Rnd * 0.9;
    P := Default(TPart);
    P.K := pkSmoke;
    P.X := X + Cos(A) * FCell * 0.3;
    P.Y := Y + Sin(A) * FCell * 0.3;
    P.VX := Cos(A) * V + 8;
    P.VY := Sin(A) * V - 6;
    P.Life := 2.6 + Rnd * 2;
    P.R0 := FCell * 0.3;
    P.R1 := FCell * (1 + Rnd * 0.7);
    P.A := 0.42;
    P.Gray := 25 + Trunc(Rnd * 30);
    AddPart(P);
  end;
end;

procedure TBoardView.Implode(X, Y: Single);
begin
  SoundPlay(skImplode);
  if not ReducedMotion then
  begin
    FSlowT := 0.5;
    FShake := 0.6;
  end;
  AddFx(fkColumn, X, Y, 0, 1.5, FCell * 1.25);
  AddRing(X, Y, 0, 1.6, FCell * 0.3, FCell * 1.8, 2.5, White);
  AddRing(X, Y, -0.15, 1.6, FCell * 0.3, FCell * 2.6, 2.5, White);
  AddRing(X, Y, -0.35, 1.6, FCell * 0.3, FCell * 3.4, 2.5, White);
  Burst(pkDrop, X, Y, 40, 1, 3, 0.5, 0.6, 0.03, 0.06);
end;

procedure TBoardView.BubbleBurst(S: TShip; Count: Integer);
var
  I: Integer;
  P: TPart;
  Cs: TCells;
  X, Y: Single;
begin
  Cs := S.Cells;
  for I := 1 to Count do
  begin
    Center(Cs[Trunc(Rnd * Length(Cs))], X, Y);
    P := Default(TPart);
    P.K := pkBubble;
    P.X := X + (Rnd - 0.5) * FCell * 0.9;
    P.Y := Y + (Rnd - 0.5) * FCell * 0.9;
    P.T := -Rnd * 0.8;
    P.Life := 0.6 + Rnd * 0.9;
    P.R := FCell * (0.04 + Rnd * 0.1);
    AddPart(P);
  end;
end;

procedure TBoardView.SplashRing(S: TShip);
var
  C: Integer;
  X, Y: Single;
begin
  SoundPlay(skSplash);
  for C in S.Cells do
  begin
    Center(C, X, Y);
    AddRing(X, Y, -Rnd * 0.2, 1.4, FCell * 0.3, FCell * 1.1, 1.8, White);
  end;
end;

procedure TBoardView.PlanesSlide(S: TShip);
var
  L, W, V, X, Y: Single;
  I: Integer;
  P: TPart;
  Pos: array[0..3, 0..1] of Single;
begin
  L := S.Len * FCell - FCell * 0.14;
  W := FCell * ShipWidth[stCarrier];
  Pos[0][0] := -L * 0.34; Pos[0][1] := -W * 0.2;
  Pos[1][0] := -L * 0.22; Pos[1][1] := -W * 0.2;
  Pos[2][0] := -L * 0.1; Pos[2][1] := -W * 0.22;
  Pos[3][0] := L * 0.32; Pos[3][1] := W * 0.12;
  for I := 0 to 3 do
  begin
    Local(S, Pos[I][0], Pos[I][1], X, Y);
    V := FCell * (0.5 + Rnd * 0.4);
    P := Default(TPart);
    P.K := pkPlane;
    P.X := X; P.Y := Y;
    if S.D = 1 then begin P.VX := V; P.Rot := Pi / 2; end
    else P.VY := -V;
    P.T := -Rnd * 0.5;
    P.Life := 1.4 + Rnd * 0.5;
    P.R := W * 0.16;
    P.VR := (Rnd - 0.5) * 2.4;
    AddPart(P);
  end;
end;

{ cinema do naufrágio }

procedure TBoardView.BoomAt(C: TCine; F, LX: Single; Big: Boolean);
var
  S: TShip;
begin
  S := C.Ship;
  C.At(F,
    procedure
    var
      X, Y: Single;
    begin
      Local(S, LX, 0, X, Y);
      Explode(X, Y, Big);
    end);
end;

procedure TBoardView.BuildEvents(C: TCine);
var
  S: TShip;
  L: Single;
  I: Integer;

  procedure Snd(F: Single; K: TSoundKind);
  begin
    C.At(F, procedure begin SoundPlay(K) end);
  end;

  procedure Ring(F: Single);
  begin
    C.At(F, procedure begin SplashRing(S) end);
  end;

  procedure Bubbles(F: Single; Count: Integer);
  begin
    C.At(F, procedure begin BubbleBurst(S, Count) end);
  end;

begin
  S := C.Ship;
  L := S.Len * FCell;
  case S.Tp of
    stBattleship:
      begin
        BoomAt(C, 0.04, L * 0.25, False);
        C.At(0.16,
          procedure
          var
            X, Y: Single;
          begin
            Local(S, -S.Len * FCell * 0.14, 0, X, Y);
            Mega(X, Y);
          end);
        Snd(0.3, skCreak);
        BoomAt(C, 0.38, L * 0.3, False);
        BoomAt(C, 0.5, -L * 0.36, False);
        Ring(0.64);
        Bubbles(0.7, 30);
      end;
    stDestroyer:
      begin
        C.At(0.05,
          procedure
          var
            X, Y: Single;
          begin
            Local(S, 0, 0, X, Y);
            Explode(X, Y, True);
            if not ReducedMotion then
              FSlowT := 0.45;
          end);
        Snd(0.2, skCreak);
        Ring(0.55);
        Bubbles(0.62, 20);
      end;
    stCruiser:
      begin
        BoomAt(C, 0.04, -L * 0.25, False);
        BoomAt(C, 0.12, L * 0.2, True);
        Snd(0.25, skGroan);
        Ring(0.48);
        Bubbles(0.62, 36);
      end;
    stCarrier:
      begin
        for I := 0 to 4 do
          BoomAt(C, 0.04 + I * 0.1 + Ord(I = 4) * 0.02, -L * 0.4 + I * L * 0.2, I = 2);
        C.At(0.27, procedure begin PlanesSlide(S) end);
        Snd(0.4, skGroan);
        Ring(0.72);
        Bubbles(0.78, 40);
      end;
  else
    Bubbles(0.04, 30);
    C.At(0.42,
      procedure
      var
        X, Y: Single;
      begin
        Local(S, 0, 0, X, Y);
        Implode(X, Y);
      end);
    Bubbles(0.6, 50);
  end;
end;

procedure TBoardView.SinkShip(S: TShip; const Done: TProc);
var
  D, X, Y: Single;
  C: Integer;
  Sl: TSlick;
  Cine: TCine;
begin
  SoundPlay(skSink);
  if not G.Anim then D := 0
  else if (G.Opts.Speed = spFast) or ReducedMotion then D := 2.6
  else D := 5.2;
  if D > 0 then
  begin
    S.WkT := 0;
    S.WkD := D;
  end
  else
  begin
    S.WkT := 1;
    S.WkD := 1;
  end;
  for C in S.Cells do
  begin
    Center(C, X, Y);
    Sl.X := X;
    Sl.Y := Y;
    Sl.T := Ord(D = 0);
    Sl.R := FCell * (0.6 + Rnd * 0.3);
    if S.Tp = stSub then
      Sl.R := Sl.R * 1.5;
    Sl.Rot := Rnd * 3;
    Sl.Ship := S;
    FSlicks.Add(Sl);
  end;
  if D = 0 then
  begin
    Done();
    Exit;
  end;
  Cine := TCine.Create;
  Cine.Ship := S;
  Cine.D := D;
  Cine.Done := Done;
  FQueue.Add(Cine);
  if FCine = nil then
    NextCine;
end;

procedure TBoardView.NextCine;
begin
  FreeAndNil(FCine);
  if FQueue.Count = 0 then
    Exit;
  FCine := FQueue[0];
  FQueue.Delete(0);
  FCine.Ship.WkT := 0;
  BuildEvents(FCine);
end;

procedure TBoardView.ShotSplash(C: Integer);
var
  X, Y: Single;
begin
  Center(C, X, Y);
  Splash(X, Y);
end;

procedure TBoardView.ShotHit(C: Integer; Ship: TShip);
var
  X, Y: Single;
  F: TFire;
begin
  Center(C, X, Y);
  Explode(X, Y, Ship.Sunk);
  F.X := X;
  F.Y := Y;
  F.Acc := 0;
  F.Ship := Ship;
  FFires.Add(F);
end;

procedure TBoardView.Muzzle(Count: Integer);
var
  Live: TList<TShip>;
  S: TShip;
  Cs: TCells;
  I, J: Integer;
  X, Y: Single;
begin
  SoundPlay(skCannonNear);
  if not G.Anim then
    Exit;
  Live := TList<TShip>.Create;
  try
    for S in Grid.Ships do
      if (not S.Sunk) and (S.X >= 0) then
        Live.Add(S);
    if Live.Count = 0 then
      Exit;
    for I := 0 to Min(Count, 4) - 1 do
    begin
      S := Live[Trunc(Rnd * Live.Count)];
      Cs := S.Cells;
      Center(Cs[Trunc(Rnd * Length(Cs))], X, Y);
      AddFx(fkFlash, X, Y, -I * 0.08, 0.2, FCell * 0.7);
      for J := 0 to 3 do
        Smoke(X, Y, False);
    end;
  finally
    Live.Free;
  end;
end;

// o projétil vem do lado do outro tabuleiro
procedure TBoardView.Launch(C, Ms: Integer; const Done: TProc);
var
  Sh: TShell;
  TX, TY, DX, DY, M, D: Single;
begin
  if Ms = 0 then
  begin
    Done();
    Exit;
  end;
  Center(C, TX, TY);
  DX := 0;
  DY := 1;
  if Other <> nil then
  begin
    DX := Other.Left - Left;
    DY := Other.Top - Top;
    M := Hypot(DX, DY);
    if M > 0 then
    begin
      DX := DX / M;
      DY := DY / M;
    end
    else
      DY := 1;
  end;
  D := FS * 0.75;
  Sh := Default(TShell);
  Sh.SX := TX + DX * D;
  Sh.SY := TY + DY * D;
  Sh.TX := TX;
  Sh.TY := TY;
  Sh.Dur := Ms * (0.9 + Rnd * 0.25) / 1000;
  Sh.H := FCell * 2.6;
  Sh.Done := Done;
  SoundPlay(skWhistle, Round(Sh.Dur * 1000));
  FShells.Add(Sh);
end;

procedure TBoardView.Step(Dt: Single);
var
  I, K: Integer;
  P: TPart;
  F: TEffect;
  Sh: TShell;
  Fr: TFire;
  Sl: TSlick;
  Drag, Factor, U, X, Y: Single;
  Done: TProc;
  SunkDone: Boolean;
  Arrived: TList<TProc>;
begin
  T := T + Dt;
  if FSlowT > 0 then   // câmera lenta na explosão principal
  begin
    FSlowT := FSlowT - Dt;
    Dt := Dt * 0.3;
  end;
  if FCine <> nil then
  begin
    FCine.T := FCine.T + Dt;
    FCine.Ship.WkT := FCine.T;
    while (FCine.Events.Count > 0) and (FCine.T / FCine.D >= FCine.Events[0].F) do
    begin
      Done := FCine.Events[0].Proc;
      FCine.Events.Delete(0);
      Done();
    end;
    U := FCine.T / FCine.D;
    if (FCine.Ship.Tp in [stBattleship, stDestroyer]) and (U > 0.15) and (U < 0.85) and (Rnd < Dt * 26) then
    begin
      if FCine.Ship.Tp = stBattleship then
        Local(FCine.Ship, -FCine.Ship.Len * FCell * 0.14, 0, X, Y)
      else
        Local(FCine.Ship, 0, 0, X, Y);
      Flame(X, Y, 1.4);
      if Rnd < 0.5 then
        Smoke(X, Y, True);
    end;
    if (U < 0.9) and (Rnd < Dt * 10) then
      BubbleBurst(FCine.Ship, 1);
    if FCine.T >= FCine.D then
    begin
      FCine.Ship.WkT := FCine.D;
      Done := FCine.Done;
      NextCine;
      Done();
    end;
  end;
  FWhite := Max(0, FWhite - Dt * 2);
  for I := FParts.Count - 1 downto 0 do
  begin
    P := FParts[I];
    P.T := P.T + Dt;
    if P.T >= P.Life then
    begin
      FParts.Delete(I);
      if P.K = pkPlane then
        AddRing(P.X, P.Y, 0, 0.9, FCell * 0.1, FCell * 0.5, 1.5, White);
      Continue;
    end;
    if P.T >= 0 then
    begin
      P.X := P.X + P.VX * Dt;
      P.Y := P.Y + P.VY * Dt;
      case P.K of
        pkSmoke: Drag := 0.6;
        pkDrop: Drag := 0.05;
        pkFire: Drag := 0.02;
        pkDebris: Drag := 0.08;
      else
        Drag := 1;
      end;
      if Drag <> 1 then
      begin
        Factor := Power(Drag, Dt);
        P.VX := P.VX * Factor;
        P.VY := P.VY * Factor;
      end;
      if P.K = pkSmoke then
      begin
        P.VX := P.VX + 6 * Dt;
        P.VY := P.VY - 2 * Dt;
      end;
      P.Rot := P.Rot + P.VR * Dt;
    end;
    FParts[I] := P;
  end;
  for I := FFx.Count - 1 downto 0 do
  begin
    F := FFx[I];
    F.T := F.T + Dt;
    if F.T >= F.Life then
      FFx.Delete(I)
    else
      FFx[I] := F;
  end;
  Arrived := TList<TProc>.Create;
  try
    for I := FShells.Count - 1 downto 0 do
    begin
      Sh := FShells[I];
      Sh.T := Sh.T + Dt;
      U := Min(1, Sh.T / Sh.Dur);
      if Sh.TrailN = 10 then
      begin
        for K := 0 to 8 do
          Sh.Trail[K] := Sh.Trail[K + 1];
        Dec(Sh.TrailN);
      end;
      Sh.Trail[Sh.TrailN] := MakePoint(Sh.SX + (Sh.TX - Sh.SX) * U,
        Sh.SY + (Sh.TY - Sh.SY) * U - Sh.H * 4 * U * (1 - U));
      Inc(Sh.TrailN);
      if U >= 1 then
      begin
        Arrived.Add(Sh.Done);
        FShells.Delete(I);
      end
      else
        FShells[I] := Sh;
    end;
    for Done in Arrived do
      Done();
  finally
    Arrived.Free;
  end;
  for I := 0 to FSlicks.Count - 1 do
  begin
    Sl := FSlicks[I];
    if (Sl.T < 1) and ((FCine = nil) or (FCine.Ship <> Sl.Ship) or (FCine.T / FCine.D > 0.3)) then
    begin
      Sl.T := Min(1, Sl.T + Dt / 3);
      FSlicks[I] := Sl;
    end;
  end;
  if G.Anim then
    for I := 0 to FFires.Count - 1 do
    begin
      Fr := FFires[I];
      SunkDone := Fr.Ship.Sunk and (Fr.Ship.WreckP >= 0.75);
      if SunkDone then Fr.Acc := Fr.Acc + Dt * 0.35
      else Fr.Acc := Fr.Acc + Dt * 16;
      while Fr.Acc > 1 do
      begin
        Fr.Acc := Fr.Acc - 1;
        if not SunkDone then
          if Fr.Ship.Sunk then Flame(Fr.X, Fr.Y, 1.25)
          else Flame(Fr.X, Fr.Y, 1);
        if SunkDone or (Rnd < 0.3) then
          Smoke(Fr.X, Fr.Y, Fr.Ship.Sunk and not SunkDone);
      end;
      FFires[I] := Fr;
    end;
  FShake := Max(0, FShake - Dt * 1.4);
  FIdle := FIdle + Dt;
  if G.Anim or (FCine <> nil) or (FShells.Count > 0) or (FIdle >= 0.1) then
  begin
    FIdle := 0;
    Invalidate;
  end;
end;

{$I uBoardDraw.inc}

initialization

finalization
  Tiles[0].Free;
  Tiles[1].Free;
  Tiles[2].Free;

end.
