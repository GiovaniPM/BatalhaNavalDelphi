// Desenho do TBoardView (incluído por uBoard.pas).

// o campo T (relógio) esconde a função T dos textos
function T_(const Key: string): string; overload;
begin
  Result := uTexts.T(Key);
end;

function T_(const Key: string; const Args: array of string): string; overload;
begin
  Result := uTexts.T(Key, Args);
end;

// ---------- cascos ----------

type
  TPen2D = record     // MoveTo/LineTo/curvas como no canvas
    Path: TGPGraphicsPath;
    X, Y: Single;
    procedure Start(AX, AY: Single);
    procedure LineTo(AX, AY: Single);
    procedure Quad(CX, CY, AX, AY: Single);
    procedure Cubic(C1X, C1Y, C2X, C2Y, AX, AY: Single);
  end;

procedure TPen2D.Start(AX, AY: Single);
begin
  Path := TGPGraphicsPath.Create;
  X := AX;
  Y := AY;
end;

procedure TPen2D.LineTo(AX, AY: Single);
begin
  Path.AddLine(X, Y, AX, AY);
  X := AX;
  Y := AY;
end;

procedure TPen2D.Cubic(C1X, C1Y, C2X, C2Y, AX, AY: Single);
begin
  Path.AddBezier(X, Y, C1X, C1Y, C2X, C2Y, AX, AY);
  X := AX;
  Y := AY;
end;

procedure TPen2D.Quad(CX, CY, AX, AY: Single);
begin
  Cubic(X + 2 / 3 * (CX - X), Y + 2 / 3 * (CY - Y), AX + 2 / 3 * (CX - AX), AY + 2 / 3 * (CY - AY), AX, AY);
end;

function Hull(Tp: TShipType; L, W: Single): TGPGraphicsPath;
var
  HX, HW, Bow: Single;
  P: TPen2D;
begin
  HX := L / 2;
  HW := W / 2;
  case Tp of
    stSub:
      begin
        P.Start(-HX, 0);
        P.Cubic(-HX, -HW * 0.9, -HX + L * 0.15, -HW, -HX + L * 0.25, -HW);
        P.LineTo(HX - L * 0.22, -HW);
        P.Cubic(HX - L * 0.05, -HW, HX, -HW * 0.45, HX, 0);
        P.Cubic(HX, HW * 0.45, HX - L * 0.05, HW, HX - L * 0.22, HW);
        P.LineTo(-HX + L * 0.25, HW);
        P.Cubic(-HX + L * 0.15, HW, -HX, HW * 0.9, -HX, 0);
      end;
    stCarrier:
      begin
        P.Start(-HX, -HW * 0.82);
        P.LineTo(HX - L * 0.13, -HW);
        P.Quad(HX, -HW * 0.75, HX, -HW * 0.1);
        P.LineTo(HX, HW * 0.2);
        P.Quad(HX - L * 0.02, HW * 0.82, HX - L * 0.16, HW * 0.86);
        P.LineTo(-HX + L * 0.05, HW * 0.86);
        P.LineTo(-HX, HW * 0.6);
      end;
  else
    if Tp = stDestroyer then Bow := L * 0.32 else Bow := L * 0.25;
    P.Start(-HX, -HW * 0.72);
    P.Quad(-HX, -HW, -HX + HW * 0.6, -HW);
    P.LineTo(HX - Bow, -HW);
    P.Quad(HX - Bow * 0.25, -HW * 0.85, HX, 0);
    P.Quad(HX - Bow * 0.25, HW * 0.85, HX - Bow, HW);
    P.LineTo(-HX + HW * 0.6, HW);
    P.Quad(-HX, HW, -HX, HW * 0.72);
  end;
  P.Path.CloseFigure;
  Result := P.Path;
end;

procedure HullFill(Gr: TGPGraphics; Tp: TShipType; L, W: Single; C: ARGB);
var
  P: TGPGraphicsPath;
begin
  P := Hull(Tp, L, W);
  FillPath(Gr, P, C);
  P.Free;
end;

procedure HullStroke(Gr: TGPGraphics; Tp: TShipType; L, W: Single; C: ARGB; PenW: Single);
var
  P: TGPGraphicsPath;
begin
  P := Hull(Tp, L, W);
  StrokePath(Gr, P, C, PenW);
  P.Free;
end;

procedure HullClip(Gr: TGPGraphics; Tp: TShipType; L, W: Single);
var
  P: TGPGraphicsPath;
begin
  P := Hull(Tp, L, W);
  Gr.SetClip(P, CombineModeIntersect);
  P.Free;
end;

procedure Turret(Gr: TGPGraphics; X, R: Single; Dir, Barrels: Integer);
var
  I: Integer;
  YY: Single;
begin
  for I := 0 to Barrels - 1 do
  begin
    YY := (I - (Barrels - 1) / 2) * R * 0.5;
    Line(Gr, X, YY, X + Dir * R * 2.2, YY, RGBA($2A, $30, $36), Max(1, R * 0.3), True);
  end;
  Radial(Gr, X, 0, R, [Stop(0, RGBA($B9, $C1, $C6)), Stop(1, RGBA($5E, $67, $6D))]);
  StrokeC(Gr, X, 0, R, RGBA(20, 25, 30, 0.6), 1);
end;

procedure Block(Gr: TGPGraphics; X, Y, W, H: Single; C1, C2: ARGB);
var
  P: TGPGraphicsPath;
begin
  if (W < 0.5) or (H < 0.5) then
    Exit;
  P := RoundRect(X, Y, W, H, Min(W, H) * 0.2);
  LinearFill(Gr, P, X, Y, X, Y + H, [Stop(0, C1), Stop(1, C2)]);
  StrokePath(Gr, P, RGBA(20, 25, 30, 0.45), 1);
  P.Free;
end;

procedure Funnel(Gr: TGPGraphics; X, R: Single);
begin
  FillE(Gr, X, 0, R * 1.25, R, RGBA($54, $5D, $63));
  FillE(Gr, X, 0, R * 0.8, R * 0.6, RGBA($16, $1A, $1E));
end;

procedure Plane(Gr: TGPGraphics; X, Y, S, A: Single);
const
  Pts: array[0..15, 0..1] of Single = ((1, 0), (0.3, -0.12), (0, -0.95), (-0.2, -0.95), (-0.05, -0.12),
    (-0.7, -0.1), (-0.9, -0.45), (-1, -0.45), (-0.9, 0), (-1, 0.45), (-0.9, 0.45), (-0.7, 0.1),
    (-0.05, 0.12), (-0.2, 0.95), (0, 0.95), (0.3, 0.12));
var
  P: TGPGraphicsPath;
  Poly: array[0..15] of TGPPointF;
  I: Integer;
  St: GraphicsState;
begin
  St := Gr.Save;
  Gr.TranslateTransform(X, Y);
  Gr.RotateTransform(RadToDeg(A));
  for I := 0 to 15 do
    Poly[I] := MakePoint(Pts[I][0] * S, Pts[I][1] * S);
  P := TGPGraphicsPath.Create;
  P.AddPolygon(PGPPointF(@Poly[0]), 16);
  FillPath(Gr, P, RGBA($CB, $D2, $D6));
  StrokePath(Gr, P, RGBA(0, 0, 0, 0.35), 0.8);
  P.Free;
  Gr.Restore(St);
end;

procedure DashLine(Gr: TGPGraphics; X1, Y1, X2, Y2: Single; C: ARGB; W, On_, Off_: Single);
var
  Pen: TGPPen;
  D: array[0..1] of Single;
begin
  Pen := TGPPen.Create(Fade(C), W);
  D[0] := Max(0.1, On_ / W);
  D[1] := Max(0.1, Off_ / W);
  Pen.SetDashPattern(@D[0], 2);
  Gr.DrawLine(Pen, X1, Y1, X2, Y2);
  Pen.Free;
end;

procedure Details(Gr: TGPGraphics; Tp: TShipType; L, W: Single);
var
  HX, R, S, YY: Single;
  St: GraphicsState;
  Pen: TGPPen;
  I: Integer;
begin
  HX := L / 2;
  case Tp of
    stCarrier:
      begin
        St := Gr.Save;
        HullClip(Gr, Tp, L * 0.96, W * 0.9);
        DashLine(Gr, -HX * 0.92, -W * 0.05, HX * 0.85, -W * 0.05, RGBA(255, 255, 255, 0.75), 1.2, L * 0.03, L * 0.025);
        DashLine(Gr, -HX * 0.9, W * 0.22, HX * 0.2, -W * 0.36, RGBA(255, 214, 90, 0.8), 1.2, L * 0.03, L * 0.025);
        Pen := TGPPen.Create(RGBA(255, 255, 255, 0.5), 1);
        Gr.DrawRectangle(Pen, HX * 0.55, -W * 0.3, L * 0.1, W * 0.22);
        Pen.Free;
        Gr.Restore(St);
        Block(Gr, -L * 0.02, W * 0.2, L * 0.16, W * 0.2, RGBA($B3, $BB, $C0), RGBA($7A, $84, $8A));
        Line(Gr, L * 0.06, W * 0.3, L * 0.06, W * 0.12, RGBA($2A, $30, $36), 1.4);
        FillC(Gr, L * 0.06, W * 0.12, W * 0.05, RGBA($C9, $D0, $D4));
        S := W * 0.16;
        Plane(Gr, -L * 0.34, -W * 0.2, S, 0);
        Plane(Gr, -L * 0.22, -W * 0.2, S, 0);
        Plane(Gr, -L * 0.1, -W * 0.22, S, 0.2);
        Plane(Gr, L * 0.32, W * 0.12, S, Pi);
      end;
    stSub:
      begin
        FillE(Gr, 0, -W * 0.18, L * 0.38, W * 0.12, RGBA(255, 255, 255, 0.08));
        Block(Gr, L * 0.02, -W * 0.2, L * 0.17, W * 0.4, RGBA($2E, $38, $3F), RGBA($15, $1B, $20));
        Line(Gr, L * 0.1, -W * 0.42, L * 0.1, W * 0.42, RGBA($1A, $20, $25), 2);
        Line(Gr, -HX * 0.98, -W * 0.45, -HX * 0.98, W * 0.45, RGBA($1A, $20, $25), 2);
        Line(Gr, -HX * 1.04, 0, -HX * 0.85, 0, RGBA($1A, $20, $25), 2);
      end;
    stBattleship:
      begin
        R := W * 0.27;
        Turret(Gr, L * 0.3, R, 1, 3);
        Turret(Gr, L * 0.15, R * 1.05, 1, 3);
        Turret(Gr, -L * 0.3, R, -1, 3);
        Block(Gr, -L * 0.17, -W * 0.24, L * 0.24, W * 0.48, RGBA($C3, $CA, $CE), RGBA($7F, $89, $8F));
        Block(Gr, 0, -W * 0.15, L * 0.07, W * 0.3, RGBA($D4, $DA, $DD), RGBA($95, $9E, $A4));
        Funnel(Gr, -L * 0.07, W * 0.13);
        for I := 0 to 3 do
        begin
          if I < 2 then S := -L * 0.2 else S := L * 0.04;
          if Odd(I) then YY := W * 0.32 else YY := -W * 0.32;
          FillC(Gr, S, YY, W * 0.07, RGBA($5E, $67, $6D));
        end;
      end;
    stCruiser:
      begin
        R := W * 0.25;
        Turret(Gr, L * 0.29, R, 1, 2);
        Turret(Gr, L * 0.13, R * 0.9, 1, 2);
        Turret(Gr, -L * 0.3, R, -1, 2);
        Block(Gr, -L * 0.15, -W * 0.22, L * 0.22, W * 0.44, RGBA($C3, $CA, $CE), RGBA($7F, $89, $8F));
        Funnel(Gr, -L * 0.06, W * 0.12);
        Funnel(Gr, -L * 0.16, W * 0.1);
      end;
    stDestroyer:
      begin
        Turret(Gr, L * 0.27, W * 0.23, 1, 1);
        Turret(Gr, -L * 0.33, W * 0.2, -1, 1);
        Block(Gr, L * 0.02, -W * 0.22, L * 0.14, W * 0.44, RGBA($C9, $D0, $D4), RGBA($84, $8E, $94));
        Funnel(Gr, -L * 0.07, W * 0.12);
        FillR(Gr, -L * 0.24, -W * 0.09, L * 0.1, W * 0.18, RGBA($4B, $54, $5A));
        for I := 0 to 2 do
          Line(Gr, -L * 0.24, -W * 0.06 + I * W * 0.06, -L * 0.14, -W * 0.06 + I * W * 0.06, RGBA($2A, $30, $36), 1);
      end;
  end;
end;

procedure Jag(Gr: TGPGraphics; X, Y, R: Single; Seed: Cardinal; C: ARGB);
var
  Q: TRng;
  I: Integer;
  A, RR: Single;
  Pts: array[0..8] of TGPPointF;
  P: TGPGraphicsPath;
begin
  Q.Seed(Seed);
  for I := 0 to 8 do
  begin
    A := I / 9 * 2 * Pi;
    RR := R * (0.55 + Q.Next * 0.6);
    Pts[I] := MakePoint(X + Cos(A) * RR, Y + Sin(A) * RR);
  end;
  P := TGPGraphicsPath.Create;
  P.AddPolygon(PGPPointF(@Pts[0]), 9);
  FillPath(Gr, P, C);
  P.Free;
end;

procedure ShipBody(Gr: TGPGraphics; S: TShip; L, W, C, T: Single; Foam, Anim: Boolean);
var
  Tp: TShipType;
  P: TGPGraphicsPath;
  Pts: array[0..3] of TGPPointF;
  St: GraphicsState;
  K: Integer;
  LX: Single;
begin
  Tp := S.Tp;
  if Foam then   // espuma da linha d'água
  begin
    HullFill(Gr, Tp, L * 1.04, W * 1.3, RGBA(235, 248, 255, 0.16 + Ord(Anim) * 0.06 * Sin(T * 2.1 + S.Ph)));
    if Tp <> stSub then
    begin
      Pts[0] := MakePoint(L / 2 + C * 0.06, 0.0);
      Pts[1] := MakePoint(L / 2 - L * 0.18, -W * 0.75);
      Pts[2] := MakePoint(L / 2 - L * 0.12, 0.0);
      Pts[3] := MakePoint(L / 2 - L * 0.18, W * 0.75);
      P := TGPGraphicsPath.Create;
      P.AddPolygon(PGPPointF(@Pts[0]), 4);
      FillPath(Gr, P, RGBA(235, 248, 255, 0.22));
      P.Free;
    end;
  end;
  // sombra
  St := Gr.Save;
  Gr.TranslateTransform(C * 0.05, C * 0.07, MatrixOrderPrepend);
  HullFill(Gr, Tp, L * 1.02, W * 1.08, RGBA(0, 10, 25, 0.38));
  Gr.Restore(St);
  P := Hull(Tp, L, W);
  case Tp of
    stSub: LinearFill(Gr, P, 0, -W / 2, 0, W / 2, [Stop(0, RGBA($46, $52, $5A)), Stop(1, RGBA($16, $1D, $22))]);
    stCarrier: LinearFill(Gr, P, 0, -W / 2, 0, W / 2, [Stop(0, RGBA($6E, $77, $7E)), Stop(1, RGBA($40, $48, $4E))]);
  else
    LinearFill(Gr, P, 0, -W / 2, 0, W / 2,
      [Stop(0, RGBA($B1, $BA, $C0)), Stop(0.55, RGBA($8C, $96, $9D)), Stop(1, RGBA($5D, $67, $6E))]);
  end;
  StrokePath(Gr, P, RGBA(15, 20, 25, 0.7), 1.2);
  P.Free;
  if (Tp <> stSub) and (Tp <> stCarrier) then
    HullStroke(Gr, Tp, L * 0.9, W * 0.74, RGBA(255, 255, 255, 0.18), 1);
  Details(Gr, Tp, L, W);
  // água sobre a popa do submarino e avarias
  St := Gr.Save;
  HullClip(Gr, Tp, L, W);
  if (Tp = stSub) and not S.Sunk then
    FillR(Gr, -L / 2, -W / 2, L * 0.38, W, RGBA(25, 90, 130, 0.28));
  for K := 0 to S.Len - 1 do
  begin
    if not S.Mask[K] then
      Continue;
    LX := -S.Len * C / 2 + (K + 0.5) * C;
    Radial(Gr, LX, 0, W * 0.8, [Stop(0, RGBA(18, 10, 4, 0.95)), Stop(0.6, RGBA(30, 18, 8, 0.6)), Stop(1, RGBA(30, 18, 8, 0))]);
    Jag(Gr, LX, 0, W * 0.26, S.Idx * 31 + K, RGBA($0B, $07, $05));
    if (not S.Sunk) or ((S.WkD > 0) and (S.WkT < S.WkD * 0.7)) then
      Jag(Gr, LX, 0, W * 0.14, S.Idx * 17 + K,
        RGBA(255, Round(100 + 40 * Sin(T * 13 + K)), 20, 0.55 + 0.3 * Sin(T * 9 + K * 2)));
  end;
  Gr.Restore(St);
end;

// casco virado: fundo com tinta antivegetativa, quilha, hélices e leme
procedure ShipBottom(Gr: TGPGraphics; S: TShip; L, W, C: Single);
var
  P: TGPGraphicsPath;
  K: ARGB;
begin
  P := Hull(S.Tp, L, W);
  LinearFill(Gr, P, 0, -W / 2, 0, W / 2, [Stop(0, RGBA($9A, $45, $35)), Stop(1, RGBA($4A, $1A, $14))]);
  StrokePath(Gr, P, RGBA($2A, $2F, $33), 2.2);
  P.Free;
  Line(Gr, -L * 0.46, 0, L * 0.47, 0, RGBA(20, 8, 5, 0.6), 2);
  K := RGBA(20, 8, 5, 0.6);
  Line(Gr, -L * 0.15, -W * 0.28, L * 0.2, -W * 0.28, K, 1.2);
  Line(Gr, -L * 0.15, W * 0.28, L * 0.2, W * 0.28, K, 1.2);
  FillC(Gr, -L / 2 + C * 0.2, -W * 0.2, W * 0.1, RGBA($B0, $8A, $3E));
  FillC(Gr, -L / 2 + C * 0.2, W * 0.2, W * 0.1, RGBA($B0, $8A, $3E));
  FillR(Gr, -L / 2 + C * 0.02, -W * 0.05, C * 0.12, W * 0.1, RGBA($3A, $24, $20));
end;

// Mode: 0 normal, 1 fantasma, 2 revelado
procedure TBoardView.DrawShip(Gr: TGPGraphics; S: TShip; Mode, GX, GY, GD: Integer);
var
  C, L, W, CX, CY, Rot: Single;
  St: GraphicsState;
  Pen: TGPPen;
  P: TGPGraphicsPath;
begin
  C := FCell;
  L := S.Len * C - C * 0.14;
  W := C * ShipWidth[S.Tp];
  if GD = 1 then
  begin
    CX := FOX + GX * C + C / 2;
    CY := FOY + GY * C + S.Len * C / 2;
  end
  else
  begin
    CX := FOX + GX * C + S.Len * C / 2;
    CY := FOY + GY * C + C / 2;
  end;
  St := Gr.Save;
  Gr.TranslateTransform(CX, CY);
  Rot := GD * 90;
  if G.Anim then
    Rot := Rot + RadToDeg(Sin(T * 0.9 + S.Ph) * 0.012);
  Gr.RotateTransform(Rot);
  case Mode of
    1: GAlpha := 0.72;
    2: GAlpha := 0.62;
  end;
  ShipBody(Gr, S, L, W, C, T, Mode <> 1, G.Anim);
  if Mode = 2 then
  begin
    Pen := TGPPen.Create(Fade(RGBA($FF, $E0, $8A)), 1.5);
    Pen.SetDashStyle(DashStyleDash);
    P := Hull(S.Tp, L * 1.05, W * 1.15);
    Gr.DrawPath(Pen, P);
    P.Free;
    Pen.Free;
  end;
  GAlpha := 1;
  Gr.Restore(St);
end;

// ---------- naufrágios ----------

function Ease(X: Single): Single;
begin
  if X <= 0 then Result := 0
  else if X >= 1 then Result := 1
  else Result := X * X * (3 - 2 * X);
end;

function Seg(P, A, B: Single): Single;
begin
  Result := Ease((P - A) / (B - A));
end;

// um pedaço do casco, recortado com borda irregular no ponto de quebra
procedure WreckPart(Gr: TGPGraphics; S: TShip; L, W, C, T, X0, X1: Single; JagSide: Integer;
  PX, Rot, DX, DY, Sink: Single; Bottom, Anim: Boolean);
var
  St: GraphicsState;
  H, BX, Far_, Old, Sc, K: Single;
  I: Integer;
  Pts: array[0..10] of TGPPointF;
  P: TGPGraphicsPath;
begin
  St := Gr.Save;
  Gr.TranslateTransform(PX, 0);
  Gr.RotateTransform(RadToDeg(Rot));
  Gr.TranslateTransform(-PX + DX, DY);
  Sc := 1 - 0.1 * Sink;
  Gr.ScaleTransform(Sc, Sc);
  Old := GAlpha;
  GAlpha := GAlpha * (1 - 0.42 * Sink);
  H := W * 1.4;
  P := TGPGraphicsPath.Create;
  if JagSide = 0 then
    P.AddRectangle(MakeRect(X0, -H, X1 - X0, 2 * H))
  else
  begin
    if JagSide > 0 then begin BX := X1; Far_ := X0; end
    else begin BX := X0; Far_ := X1; end;
    Pts[0] := MakePoint(Far_, -H);
    for I := 0 to 8 do
    begin
      if I mod 3 <> 0 then K := 1 else K := 0.4;
      Pts[I + 1] := MakePoint(BX + (2 * (I mod 2) - 1) * C * 0.06 * JagSide * K, -H + 2 * H * I / 8);
    end;
    Pts[10] := MakePoint(Far_, H);
    P.AddPolygon(PGPPointF(@Pts[0]), 11);
  end;
  Gr.SetClip(P, CombineModeIntersect);
  P.Free;
  if Bottom then ShipBottom(Gr, S, L, W, C)
  else ShipBody(Gr, S, L, W, C, T, False, Anim);
  HullFill(Gr, S.Tp, L, W, RGBA(8, 45, 75, 0.08 + 0.62 * Sink));
  if (JagSide <> 0) and (Sink < 0.9) then   // brasa na borda da quebra
  begin
    if JagSide > 0 then BX := X1 else BX := X0;
    Radial(Gr, BX, 0, W * 0.9, [Stop(0, RGBA(255, 150, 40, 0.8 * (1 - Sink))), Stop(1, RGBA(255, 80, 20, 0))]);
  end;
  GAlpha := Old;
  Gr.Restore(St);
end;

// água cobrindo o casco a partir da popa (ou da proa)
procedure WaterFill(Gr: TGPGraphics; Tp: TShipType; L, W, Front: Single; FromBow: Boolean; Sink: Single);
var
  P: TGPGraphicsPath;
  A, Z, X0: Single;
  Deep, Top: ARGB;
begin
  Deep := RGBA(8, 45, 75, 0.62);
  Top := RGBA(8, 45, 75, 0.12 + 0.5 * Sink);
  A := EnsureRange(Front - 0.08, 0.001, 0.998);
  Z := EnsureRange(Front + 0.08, A + 0.001, 0.999);
  if FromBow then X0 := L / 2 else X0 := -L / 2;
  P := Hull(Tp, L, W);
  LinearFill(Gr, P, X0, 0, -X0, 0, [Stop(0, Deep), Stop(A, Deep), Stop(Z, Top), Stop(1, Top)]);
  P.Free;
end;

procedure TBoardView.DrawWreck(Gr: TGPGraphics; S: TShip);
var
  C, L, W, CX, CY, P, BX, E, Sink, Roll, SY, List, Dive, Sc: Single;
  St: GraphicsState;
begin
  C := FCell;
  L := S.Len * C - C * 0.14;
  W := C * ShipWidth[S.Tp];
  ShipCenter(S, CX, CY);
  P := S.WreckP;
  St := Gr.Save;
  Gr.TranslateTransform(CX, CY);
  Gr.RotateTransform(S.D * 90);
  case S.Tp of
    stBattleship:   // paiol explode e o casco parte em dois
      begin
        BX := -L * 0.14;
        E := Seg(P, 0.18, 0.8);
        Sink := Seg(P, 0.3, 1);
        WreckPart(Gr, S, L, W, C, T, -L / 2 - C, BX, 1, BX, -0.24 * E, -C * 0.24 * E, C * 0.06 * E, Sink, False, G.Anim);
        WreckPart(Gr, S, L, W, C, T, BX, L / 2 + C, -1, BX, 0.34 * E, C * 0.2 * E, -C * 0.05 * E, Sink * 0.92, False, G.Anim);
      end;
    stDestroyer:    // quilha quebra no meio e o navio dobra em V
      begin
        E := Seg(P, 0.12, 0.6);
        Sink := Seg(P, 0.2, 0.92);
        WreckPart(Gr, S, L, W, C, T, -L / 2 - C, 0, 1, 0, -0.5 * E, -C * 0.08 * E, C * 0.12 * E, Sink, False, G.Anim);
        WreckPart(Gr, S, L, W, C, T, 0, L / 2 + C, -1, 0, 0.5 * E, C * 0.08 * E, C * 0.12 * E, Sink, False, G.Anim);
      end;
    stCruiser:      // aderna, emborca e mostra o fundo
      begin
        Roll := Seg(P, 0.12, 0.62) * Pi;
        SY := Cos(Roll);
        Sink := Seg(P, 0.5, 1);
        Gr.TranslateTransform(0, W * 0.35 * Sin(Roll));
        Gr.ScaleTransform(1, Max(0.07, Abs(SY)));
        WreckPart(Gr, S, L, W, C, T, -L / 2 - C, L / 2 + C, 0, 0, 0, 0, 0, Sink, SY < 0, G.Anim);
      end;
    stCarrier:      // incêndio no convés, adernamento e afundamento pela popa
      begin
        Sink := Seg(P, 0.25, 1);
        List := Seg(P, 0.18, 0.9);
        Gr.RotateTransform(RadToDeg(-0.07 * List));
        GAlpha := 1 - 0.3 * Sink;
        Gr.ScaleTransform(1 - 0.06 * Sink, 1 - 0.06 * Sink - 0.14 * List);
        ShipBody(Gr, S, L, W, C, T, False, G.Anim);
        WaterFill(Gr, stCarrier, L, W, Seg(P, 0.2, 1) * 1.1, False, Sink);
      end;
  else              // submarino: mergulha de proa e implode
    Dive := Seg(P, 0.08, 0.62);
    Sink := Seg(P, 0.08, 1);
    GAlpha := Max(0.5, 1 - 0.6 * Sink);
    Sc := 1 - 0.18 * Sink;
    Gr.ScaleTransform(Sc, Sc);
    ShipBody(Gr, S, L, W, C, T, False, G.Anim);
    WaterFill(Gr, stSub, L, W, Dive * 1.15, True, Sink);
  end;
  GAlpha := 1;
  Gr.Restore(St);
end;

// ---------- tabuleiro ----------

procedure TBoardView.BuildSea(Size: Integer; GW: Single);
var
  Gr: TGPGraphics;
  Inner, Outer: ARGB;
begin
  FSea.Free;
  FSea := TGPBitmap.Create(Size, Size, PixelFormat32bppPARGB);
  FSeaDark := Theme.Dark;
  Gr := TGPGraphics.Create(FSea);
  Gr.ScaleTransform(Size / GW, Size / GW);
  if Theme.Dark then begin Inner := RGBA($1C, $5B, $86); Outer := RGBA($0A, $27, $41); end
  else begin Inner := RGBA($2C, $7D, $B3); Outer := RGBA($11, $40, $66); end;
  Gr.Clear(Outer);
  Radial(Gr, GW * 0.45, GW * 0.42, GW * 0.8, [Stop(0, Inner), Stop(1, Outer)]);
  Radial(Gr, GW * 0.3, GW * 0.25, GW * 0.45, [Stop(0, RGBA(255, 255, 240, 0.13)), Stop(1, RGBA(255, 255, 240, 0))]);
  Gr.Free;
end;

procedure TBoardView.DrawSea(Gr: TGPGraphics);
const
  VX: array[0..2] of Single = (-5, 9, -6);
  VY: array[0..2] of Single = (7, 5, -4);
var
  GW, TT, P, Q: Single;
  I, Size: Integer;
  Br: TGPTextureBrush;
  Pen: TGPPen;
begin
  GW := N * FCell;
  // fundo fixo desenhado uma vez por tamanho e tema
  Size := Ceil(GW * Scale);
  if (FSea = nil) or (Integer(FSea.GetWidth) <> Size) or (FSeaDark <> Theme.Dark) then
    BuildSea(Size, GW);
  Gr.DrawImage(FSea, FOX, FOY, GW, GW);
  if G.Anim then TT := T else TT := 0;
  Gr.SetInterpolationMode(InterpolationModeNearestNeighbor);   // texturas já no tamanho final
  for I := 0 to 2 do
  begin
    Size := Tiles[I].GetWidth;
    Br := TGPTextureBrush.Create(Tiles[I], WrapModeTile);
    Br.TranslateTransform(FOX - FMod(FMod(VX[I] * TT, Size) + Size, Size), FOY - FMod(FMod(VY[I] * TT, Size) + Size, Size));
    Gr.FillRectangle(Br, FOX, FOY, GW, GW);
    Br.Free;
  end;
  Gr.SetInterpolationMode(InterpolationModeBilinear);
  Pen := TGPPen.Create(RGBA(255, 255, 255, 0.2), 1);
  for I := 1 to N - 1 do
  begin
    P := FOX + I * FCell;
    Q := FOY + I * FCell;
    Gr.DrawLine(Pen, P, FOY, P, FOY + GW);
    Gr.DrawLine(Pen, FOX, Q, FOX + GW, Q);
  end;
  Pen.Free;
end;

procedure TBoardView.DrawMarks(Gr: TGPGraphics);
var
  CC, Pass: Integer;
  X, Y, C, Pu, M, MX, MY, W: Single;
  S: TShip;
  Col: ARGB;
begin
  C := FCell;
  for CC := 0 to NC - 1 do
  begin
    if Grid.Shot[CC] <> 2 then
      Continue;
    Center(CC, X, Y);
    S := Grid.Ships[Grid.Occ[CC]];
    if (Side = sdFoe) and (not S.Sunk) and (not G.Reveal) then
      Radial(Gr, X, Y, C * 0.45, [Stop(0, RGBA(20, 12, 6, 0.85)), Stop(1, RGBA(20, 12, 6, 0))]);
    if S.Sunk then
      Continue;
    if not G.Anim then
      FillC(Gr, X, Y, C * 0.3, RGBA(255, 122, 31, 0.6));
    if Side = sdFoe then
    begin
      M := C * 0.2; MX := X; MY := Y;
    end
    else
    begin
      M := C * 0.11; MX := X + C * 0.28; MY := Y - C * 0.28;
    end;
    for Pass := 0 to 1 do
    begin
      if Pass = 0 then begin W := Max(3, C * 0.14); Col := RGBA(20, 10, 5, 0.9); end
      else begin W := Max(1.5, C * 0.07); Col := RGBA($FF, $B1, $5C); end;
      Line(Gr, MX - M, MY - M, MX + M, MY + M, Col, W, True);
      Line(Gr, MX + M, MY - M, MX - M, MY + M, Col, W, True);
    end;
  end;
  // água
  for CC := 0 to NC - 1 do
    if Grid.Shot[CC] = 1 then
    begin
      Center(CC, X, Y);
      if G.Anim then Pu := Sin(T * 2 + CC) * 0.06 else Pu := 0;
      StrokeC(Gr, X, Y, C * (0.24 + Pu), RGBA(255, 255, 255, 0.55), 1.3);
      FillC(Gr, X, Y, C * 0.1, RGBA(255, 255, 255, 0.92));
    end;
end;

function RgbA_(Col: Cardinal; A: Single): ARGB;
begin
  Result := RGBA((Col shr 16) and $FF, (Col shr 8) and $FF, Col and $FF, A);
end;

procedure TBoardView.DrawParticles(Gr: TGPGraphics);
var
  P: TPart;
  F: TEffect;
  Sh: TShell;
  K, R, Up, U, X, Y, Hgt: Single;
  Col: Cardinal;
  St: GraphicsState;
  Pen: TGPPen;
begin
  for P in FParts do
  begin
    if P.T < 0 then
      Continue;
    K := P.T / P.Life;
    case P.K of
      pkSmoke:
        FillC(Gr, P.X, P.Y, P.R0 + (P.R1 - P.R0) * Sqrt(K), RGBA(P.Gray, P.Gray, P.Gray + 4, P.A * (1 - K) * Min(1, K * 6)));
      pkFoam:
        FillC(Gr, P.X, P.Y, P.R0 + (P.R1 - P.R0) * K, RGBA(240, 250, 255, 0.5 * (1 - K)));
      pkDrop:
        FillC(Gr, P.X, P.Y, P.R * (1 + K), RGBA(235, 248, 255, 1 - K));
      pkDebris:
        begin
          St := Gr.Save;
          Gr.TranslateTransform(P.X, P.Y);
          Gr.RotateTransform(RadToDeg(P.Rot));
          FillR(Gr, -P.R, -P.R * 0.6, P.R * 2, P.R * 1.2, RGBA(25, 20, 18, 1 - K * 0.7));
          Gr.Restore(St);
        end;
      pkPlane:
        begin
          GAlpha := 1 - K;
          Plane(Gr, P.X, P.Y, P.R * (1 - K * 0.4), P.Rot);
          GAlpha := 1;
        end;
      pkBubble:
        StrokeC(Gr, P.X, P.Y, P.R * (0.6 + K * 0.6), RGBA(230, 248, 255, 0.8 * (1 - K)), 1);
    end;
  end;
  // fogo por cima
  for P in FParts do
  begin
    if not (P.K in [pkFlame, pkFire]) or (P.T < 0) then
      Continue;
    K := P.T / P.Life;
    R := P.R * (1 - K * 0.5);
    if K < 0.25 then Col := $FFECAA
    else if K < 0.5 then Col := $FFAA3C
    else if K < 0.8 then Col := $E65014
    else Col := $781E0A;
    Radial(Gr, P.X, P.Y, R, [Stop(0, RgbA_(Col, 0.9 * (1 - K))), Stop(1, RgbA_(Col, 0))]);
  end;
  for F in FFx do
  begin
    if F.T < 0 then
      Continue;
    K := F.T / F.Life;
    case F.K of
      fkFlash:
        Radial(Gr, F.X, F.Y, F.R * (0.5 + K * 0.7), [Stop(0, RGBA(255, 250, 220, 1 - K)),
          Stop(0.4, RGBA(255, 190, 90, 0.7 * (1 - K))), Stop(1, RGBA(255, 120, 30, 0))]);
      fkRing:
        StrokeC(Gr, F.X, F.Y, F.R0 + (F.R1 - F.R0) * (1 - Sqr(1 - K)), RgbA_(F.Col, 0.7 * (1 - K)), F.W * (1 - K * 0.6));
      fkColumn:
        begin
          if K < 0.3 then Up := K / 0.3 else Up := 1 - (K - 0.3) / 0.7;
          R := F.R * (0.4 + 0.6 * Up);
          Radial(Gr, F.X, F.Y, R, [Stop(0, RGBA(255, 255, 255, 0.95 * Up)),
            Stop(0.6, RGBA(210, 235, 250, 0.6 * Up)), Stop(1, RGBA(210, 235, 250, 0))]);
        end;
    end;
  end;
  // projéteis
  for Sh in FShells do
  begin
    U := Min(1, Sh.T / Sh.Dur);
    X := Sh.SX + (Sh.TX - Sh.SX) * U;
    Y := Sh.SY + (Sh.TY - Sh.SY) * U;
    Hgt := Sh.H * 4 * U * (1 - U);
    FillE(Gr, X, Y, FCell * 0.1 * (1 + Hgt / Sh.H * 0.6), FCell * 0.06, RGBA(0, 10, 20, 0.25 + 0.35 * U));
    if Sh.TrailN > 1 then
    begin
      Pen := TGPPen.Create(RGBA(255, 220, 160, 0.45), 2);
      Gr.DrawLines(Pen, PGPPointF(@Sh.Trail[0]), Sh.TrailN);
      Pen.Free;
    end;
    R := FCell * (0.07 + 0.05 * Hgt / Sh.H);
    Radial(Gr, X, Y - Hgt, R * 2.2, [Stop(0, RGBA(255, 245, 210)), Stop(0.4, RGBA(255, 180, 80, 0.9)),
      Stop(1, RGBA(255, 120, 30, 0))]);
  end;
end;

procedure TBoardView.DrawAim(Gr: TGPGraphics);
var
  Act, I, CC, GX, GY: Integer;
  S: TShip;
  Ok, Aim, Live: Boolean;
  X, Y, C, R, Sp2, E, L, CX, CY: Single;
  Col: ARGB;
  SX, SY: Integer;
begin
  C := FCell;
  if Hover >= 0 then Act := Hover
  else if Kb then Act := Cur
  else Act := -1;
  // alvos marcados da salva
  if Side = sdFoe then
    for I := 0 to High(G.Salvo) do
    begin
      Center(G.Salvo[I], X, Y);
      StrokeC(Gr, X, Y, C * 0.34, RGBA($FF, $5A, $4F), 2.5);
      TextOut(Gr, IntToStr(I + 1), X, Y + 1, C * 0.34, RGBA($FF, $5A, $4F));
    end;
  // fantasma do posicionamento
  if (G.Phase = phPlace) and (Side = sdMe) and (G.Sel >= 0) and (Act >= 0) and (Grid.Ships[G.Sel].X < 0) then
  begin
    S := Grid.Ships[G.Sel];
    GX := Act mod N;
    GY := Act div N;
    if G.Dir = 1 then GY := Min(GY, N - S.Len)
    else GX := Min(GX, N - S.Len);
    Ok := Grid.Fits(S, GX, GY, G.Dir, G.Opts.Touch) = 1;
    if Ok then Col := RGBA(60, 220, 120, 0.32) else Col := RGBA(240, 70, 60, 0.42);
    for CC in S.CellsAt(GX, GY, G.Dir) do
      FillR(Gr, FOX + (CC mod N) * C + 1, FOY + (CC div N) * C + 1, C - 2, C - 2, Col);
    DrawShip(Gr, S, 1, GX, GY, G.Dir);
    if G.Dir = 1 then begin CX := FOX + GX * C + C / 2; CY := FOY + GY * C + S.Len * C / 2; end
    else begin CX := FOX + GX * C + S.Len * C / 2; CY := FOY + GY * C + C / 2; end;
    if Ok then Col := RGBA($1E, $7B, $3A) else Col := RGBA($B3, $26, $1E);
    FillC(Gr, CX, CY, C * 0.26, Col);
    if Ok then TextOut(Gr, #$2713, CX, CY + 1, C * 0.32, RGBA(255, 255, 255))
    else TextOut(Gr, #$2715, CX, CY + 1, C * 0.32, RGBA(255, 255, 255));
  end;
  // mira
  Aim := ((Side = sdFoe) and (G.Phase = phBattle)) or
    ((Side = sdMe) and (G.Phase = phPlace) and ((G.Sel < 0) or (Grid.Ships[G.Sel].X >= 0)));
  if (Act < 0) or not Aim or (FCine <> nil) then
    Exit;
  Center(Act, X, Y);
  R := C * 0.46;
  if G.Anim then Sp2 := Sin(T * 5) * C * 0.04 else Sp2 := 0;
  Live := (Side = sdFoe) and (G.Turn = sdMe) and not G.Busy;
  if not Live then Col := RGBA(255, 255, 255, 0.7)
  else if Grid.Shot[Act] <> 0 then Col := RGBA(255, 255, 255, 0.6)
  else Col := RGBA($FF, $D2, $5A);
  if Side = sdFoe then
  begin
    Line(Gr, FOX, Y, FOX + N * C, Y, (Col and $00FFFFFF) or $40000000, 2);
    Line(Gr, X, FOY, X, FOY + N * C, (Col and $00FFFFFF) or $40000000, 2);
  end;
  E := R + Sp2;
  L := C * 0.16;
  for SY := 0 to 1 do
    for SX := 0 to 1 do
    begin
      CX := X + (SX * 2 - 1) * E;
      CY := Y + (SY * 2 - 1) * E;
      Line(Gr, CX, CY, CX - (SX * 2 - 1) * L, CY, Col, 2);
      Line(Gr, CX, CY, CX, CY - (SY * 2 - 1) * L, Col, 2);
    end;
end;

procedure TBoardView.DrawCinemaFrame(Gr: TGPGraphics; Env: Single);
var
  S, H, K, Ta: Single;
  Sh: TShip;
  Title: string;
  Cs: TCells;
begin
  S := FS;
  if FWhite > 0 then
    FillR(Gr, 0, 0, S, S, RGBA(255, 246, 225, FWhite * 0.75));
  if (Env <= 0) or (FCine = nil) then
    Exit;
  Radial(Gr, S / 2, S / 2, S * 0.75, [Stop(0, RGBA(0, 0, 0, 0)), Stop(0.34, RGBA(0, 0, 0, 0)),
    Stop(1, RGBA(0, 0, 0, 0.6 * Env))]);
  FillR(Gr, 0, 0, S, S, RGBA(40, 20, 0, 0.12 * Env));
  H := S * 0.11 * Env;
  FillR(Gr, 0, 0, S, H, RGBA(0, 0, 0, 0.94));
  FillR(Gr, 0, S - H, S, H, RGBA(0, 0, 0, 0.94));
  K := FCine.T / FCine.D;
  Ta := EnsureRange((K - 0.1) / 0.1, 0, 1) * Env;
  if Ta <= 0 then
    Exit;
  Sh := FCine.Ship;
  Title := T_(ShipKey[Sh.Tp]);
  if Sh.Num > 0 then
    Title := Title + ' ' + IntToStr(Sh.Num);
  TextOut(Gr, T_('cineSunk', [AnsiUpperCase(Title)]), S / 2, S - H / 2, Max(13, S * 0.046),
    RGBA(255, 232, 176, Ta), True, StringAlignmentCenter, 'Georgia');
  if Side = sdMe then Title := T_('yourFleet') else Title := T_('enemyWaters');
  Cs := Sh.Cells;
  TextOut(Gr, AnsiUpperCase(Title) + ' '#$B7' ' + CellName(Cs[0]) + #$2013 + CellName(Cs[High(Cs)]),
    S / 2, H / 2, Max(10, S * 0.026), RGBA(255, 255, 255, 0.7 * Ta));
end;

procedure TBoardView.DrawFleet(Gr: TGPGraphics; W, Y: Single);
var
  S: TShip;
  X, TW, IW: Single;
  Nm: string;
  K: Integer;
  Show: Boolean;
  Pen: TGPPen;
begin
  X := 12;
  Show := (Side = sdMe) or G.Reveal;
  for S in Grid.Ships do
  begin
    Nm := T_(ShipKey[S.Tp]);
    if S.Num > 0 then
      Nm := Nm + ' ' + IntToStr(S.Num);
    TW := TextW(Gr, Nm, 12, False);
    IW := TW + S.Len * 11 + 6;
    if S.Sunk then
      IW := IW + 12;
    if (X + IW > W - 8) and (X > 12) then
    begin
      X := 12;
      Y := Y + 20;
    end;
    if S.Sunk then
    begin
      TextOut(Gr, Nm, X, Y, 12, Theme.Muted, False, StringAlignmentNear);
      Line(Gr, X + 3, Y, X + TW - 3, Y, Theme.Muted, 1.2);
    end
    else
      TextOut(Gr, Nm, X, Y, 12, Theme.Ink, False, StringAlignmentNear);
    Pen := TGPPen.Create(Theme.Muted, 1);
    for K := 0 to S.Len - 1 do
      if (Show or S.Sunk) and (S.Sunk or S.Mask[K]) then
        FillR(Gr, X + TW + 3 + K * 11, Y - 4.5, 9, 9, Theme.Bad)
      else
        Gr.DrawRectangle(Pen, X + TW + 3 + K * 11, Y - 4.5, 8.0, 8.0);
    Pen.Free;
    if S.Sunk then
      TextOut(Gr, #$2715, X + TW + 3 + S.Len * 11 + 5, Y, 11, Theme.Bad);
    X := X + IW + 14;
  end;
end;

procedure TBoardView.Paint;
var
  Gr: TGPGraphics;
  Path: TGPGraphicsPath;
  K, W, H, C, Env, Z, Half, SX, SY, Bar, FX, FY, GW: Single;
  St, St2: GraphicsState;
  Act, I: Integer;
  S: TShip;
  Sl: TSlick;
  Active: Boolean;
  Count: Integer;
  Title: string;
  Img: TGPBitmap;
begin
  if (G = nil) or (Width < 10) or (Height < 10) then
    Exit;
  InitTiles;
  if (FBack.Width <> Width) or (FBack.Height <> Height) then
    FBack.SetSize(Width, Height);
  // GDI+ direto nos pixels do DIB: bem mais rápido do que desenhar num HDC
  Img := TGPBitmap.Create(Width, Height, NativeInt(FBack.ScanLine[1]) - NativeInt(FBack.ScanLine[0]),
    PixelFormat32bppPARGB, PByte(FBack.ScanLine[0]));
  Gr := TGPGraphics.Create(Img);
  try
    K := Scale;
    Gr.ScaleTransform(K, K);
    Gr.SetSmoothingMode(SmoothingModeAntiAlias);
    Gr.SetTextRenderingHint(TextRenderingHintAntiAlias);
    W := Width / K;
    H := Height / K;
    C := FCell;
    GW := N * C;
    GAlpha := 1;
    // moldura
    Gr.Clear(Theme.Bg);
    Path := RoundRect(1, 1, W - 2, H - 2, 14);
    FillPath(Gr, Path, Theme.Surface);
    Active := (G.Phase = phBattle) and (((Side = sdFoe) and (G.Turn = sdMe)) or ((Side = sdMe) and (G.Turn = sdFoe)));
    if Active then StrokePath(Gr, Path, Theme.Gold, 3)
    else if Focused then StrokePath(Gr, Path, Theme.Accent, 2)
    else StrokePath(Gr, Path, Theme.Line, 2);
    Path.Free;
    if Side = sdMe then Title := T_('yourFleet') else Title := T_('enemyWaters');
    TextOut(Gr, Title, 12, 17, 16, Theme.Ink, True, StringAlignmentNear, 'Georgia');
    Count := Grid.Afloat;
    TextOut(Gr, T_('afloat', [IntToStr(Count), IntToStr(Length(Grid.Ships))]), W - 12, 17, 12, Theme.Muted,
      False, StringAlignmentFar);

    FBoardX := (W - FS) / 2;
    St2 := Gr.Save;
    Gr.TranslateTransform(FBoardX, HeadH);
    Gr.SetClip(MakeRect(0.0, 0.0, FS, FS), CombineModeIntersect);
    St := Gr.Save;
    if FShake > 0 then
      Gr.TranslateTransform((Rnd - 0.5) * C * 0.3 * FShake, (Rnd - 0.5) * C * 0.3 * FShake);
    Env := 0;
    if FCine <> nil then
      Env := Min(Ease(FCine.T / FCine.D / 0.12), Ease((1 - FCine.T / FCine.D) / 0.14));
    if Env > 0 then
      FillR(Gr, -FS, -FS, FS * 3, FS * 3, RGBA(6, 12, 22, Env));
    if (FCine <> nil) and not ReducedMotion then   // câmera aproxima do navio
    begin
      if G.Opts.Speed = spFast then Z := 1 + 0.3 * Env else Z := 1 + 0.6 * Env;
      Half := FS / (2 * Z);
      ShipCenter(FCine.Ship, SX, SY);
      Bar := FS * 0.11 * Env / Z;
      FX := Min(FS - Half, Max(Half, FS / 2 + (SX - FS / 2) * Env));
      FY := Min(FS - Half + Bar, Max(Half - Bar, FS / 2 + (SY - FS / 2) * Env));
      Gr.TranslateTransform(FS / 2, FS / 2);
      Gr.ScaleTransform(Z, Z);
      Gr.TranslateTransform(-FX, -FY);
    end;
    // rótulos
    if Hover >= 0 then Act := Hover
    else if Kb then Act := Cur
    else Act := -1;
    for I := 0 to N - 1 do
    begin
      if (Act >= 0) and (Act mod N = I) then
        TextOut(Gr, Cols[I + 1], FOX + (I + 0.5) * C, FOY / 2 + 1, Max(10, C * 0.34), Theme.Gold)
      else
        TextOut(Gr, Cols[I + 1], FOX + (I + 0.5) * C, FOY / 2 + 1, Max(10, C * 0.34), Theme.Muted);
      if (Act >= 0) and (Act div N = I) then
        TextOut(Gr, IntToStr(I + 1), FOX / 2, FOY + (I + 0.5) * C, Max(10, C * 0.34), Theme.Gold)
      else
        TextOut(Gr, IntToStr(I + 1), FOX / 2, FOY + (I + 0.5) * C, Max(10, C * 0.34), Theme.Muted);
    end;
    // mar, óleo, navios e efeitos, recortados no quadrado de água
    Path := RoundRect(FOX, FOY, GW, GW, 10);
    St := Gr.Save;
    Gr.SetClip(Path, CombineModeIntersect);
    DrawSea(Gr);
    for Sl in FSlicks do
    begin
      Z := Sl.R * (0.3 + 0.7 * Sl.T);
      RadialE(Gr, Sl.X, Sl.Y, Z * 1.3, Z, [Stop(0, RGBA(15, 10, 6, 0.5)), Stop(0.7, RGBA(40, 25, 40, 0.3)),
        Stop(1, RGBA(60, 40, 80, 0))]);
    end;
    for S in Grid.Ships do
    begin
      if S.X < 0 then
        Continue;
      if S.Sunk then DrawWreck(Gr, S)
      else if Side = sdMe then DrawShip(Gr, S, 0, S.X, S.Y, S.D)
      else if G.Reveal then DrawShip(Gr, S, 2, S.X, S.Y, S.D);
    end;
    DrawMarks(Gr);
    DrawParticles(Gr);
    DrawAim(Gr);
    Gr.Restore(St);
    StrokePath(Gr, Path, RGBA(255, 255, 255, 0.35), 1.5);
    Path.Free;
    Gr.Restore(St2);
    // moldura de cinema, sem o tremor nem o zoom
    St2 := Gr.Save;
    Gr.TranslateTransform(FBoardX, HeadH);
    Gr.SetClip(MakeRect(0.0, 0.0, FS, FS), CombineModeIntersect);
    DrawCinemaFrame(Gr, Env);
    Gr.Restore(St2);
    DrawFleet(Gr, W, HeadH + FS + 14);
    // escurece este lado enquanto o outro está em cena
    if (Other <> nil) and Other.InCinema and not InCinema then
      FillR(Gr, 0, 0, W, H, (Theme.Bg and $00FFFFFF) or $99000000);
  finally
    Gr.Free;
    Img.Free;
  end;
  Canvas.Draw(0, 0, FBack);
end;
