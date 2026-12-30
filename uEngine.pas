unit uEngine;
// Motor do jogo e computador adversário. Porte fiel do JavaScript:
// a mesma semente gera a mesma frota inimiga e as mesmas jogadas.

interface

const
  N = 10;
  NC = N * N;
  Cols = 'ABCDEFGHIJ';

type
  TShipType = (stCarrier, stBattleship, stCruiser, stSub, stDestroyer);
  TLevel = (lvEasy, lvNormal, lvHard);

const
  ShipLen: array[TShipType] of Integer = (5, 4, 3, 3, 2);
  ShipWidth: array[TShipType] of Single = (0.80, 0.62, 0.56, 0.44, 0.50);
  ShipKey: array[TShipType] of string = ('s_carrier', 's_battleship', 's_cruiser', 's_sub', 's_destroyer');

type
  // gerador mulberry32, igual ao do original
  TRng = record
    A: Cardinal;
    procedure Seed(AValue: Cardinal);
    function Next: Double;
  end;

  TCells = TArray<Integer>;

  TShip = class
    Idx: Integer;
    Tp: TShipType;
    Len: Integer;
    Num: Integer;          // 0 quando é o único do tipo
    X, Y, D: Integer;      // D: 0 horizontal, 1 vertical
    Hits: Integer;
    Mask: array[0..4] of Boolean;
    Sunk: Boolean;
    Ph: Double;            // fase da animação
    WkT, WkD: Double;      // naufrágio: tempo e duração
    function Cells: TCells; overload;
    function CellsAt(AX, AY, AD: Integer): TCells; overload;
    function WreckP: Double;
  end;

  THit = record
    Hit, Sunk: Boolean;
    Ship: TShip;
  end;

  TGrid = class
  public
    Ships: TArray<TShip>;
    Shot: array[0..NC - 1] of Byte;   // 0 nada, 1 água, 2 acerto
    Occ: array[0..NC - 1] of Integer; // índice do navio ou -1
    constructor Create(Big: Boolean; var Fx: TRng);
    destructor Destroy; override;
    // 1 cabe, 0 não cabe, -1 encostaria em outro
    function Fits(S: TShip; AX, AY, AD: Integer; Touch: Boolean): Integer;
    procedure Unplace(S: TShip);
    procedure Place(S: TShip; AX, AY, AD: Integer);
    function RandomFleet(var Rng: TRng; Touch: Boolean): Boolean;
    function Resolve(C: Integer): THit;
    function Afloat: Integer;
    function AllSunk: Boolean;
    function AllPlaced: Boolean;
  end;

function CellIdx(X, Y: Integer): Integer; inline;
function InBoard(X, Y: Integer): Boolean; inline;
function CellName(C: Integer): string;
// O computador só usa os tiros dados e os navios afundados, que são anunciados.
function AiPick(B: TGrid; Level: TLevel; Touch: Boolean; Parity, Count: Integer; var Rng: TRng): TCells;

implementation

uses
  System.SysUtils;

{$Q-}{$R-}
procedure TRng.Seed(AValue: Cardinal);
begin
  A := AValue;
end;

function TRng.Next: Double;
var
  X: Cardinal;
begin
  A := A + $6D2B79F5;
  X := (A xor (A shr 15)) * (A or 1);
  X := (X + (X xor (X shr 7)) * (X or 61)) xor X;
  Result := (X xor (X shr 14)) / 4294967296.0;
end;
{$Q+}{$R+}

function CellIdx(X, Y: Integer): Integer;
begin
  Result := Y * N + X;
end;

function InBoard(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < N) and (Y < N);
end;

function CellName(C: Integer): string;
begin
  Result := Cols[(C mod N) + 1] + IntToStr(C div N + 1);
end;

const
  Orth: array[0..3, 0..1] of Integer = ((1, 0), (-1, 0), (0, 1), (0, -1));
  Diag: array[0..3, 0..1] of Integer = ((1, 1), (1, -1), (-1, 1), (-1, -1));

function Around(C: Integer; const Dirs: array of Integer): TCells;
var
  I, X, Y: Integer;
begin
  Result := nil;
  I := 0;
  while I < Length(Dirs) do
  begin
    X := C mod N + Dirs[I];
    Y := C div N + Dirs[I + 1];
    if InBoard(X, Y) then
      Result := Result + [CellIdx(X, Y)];
    Inc(I, 2);
  end;
end;

function OrthOf(C: Integer): TCells;
begin
  Result := Around(C, [1, 0, -1, 0, 0, 1, 0, -1]);
end;

function DiagOf(C: Integer): TCells;
begin
  Result := Around(C, [1, 1, 1, -1, -1, 1, -1, -1]);
end;

function Nbr8(C: Integer): TCells;
begin
  Result := OrthOf(C) + DiagOf(C);
end;

{ TShip }

function TShip.CellsAt(AX, AY, AD: Integer): TCells;
var
  K: Integer;
begin
  SetLength(Result, Len);
  for K := 0 to Len - 1 do
    if AD = 1 then
      Result[K] := CellIdx(AX, AY + K)
    else
      Result[K] := CellIdx(AX + K, AY);
end;

function TShip.Cells: TCells;
begin
  Result := CellsAt(X, Y, D);
end;

function TShip.WreckP: Double;
begin
  if WkD <= 0 then
    Exit(1);
  Result := WkT / WkD;
  if Result > 1 then
    Result := 1;
end;

{ TGrid }

constructor TGrid.Create(Big: Boolean; var Fx: TRng);
const
  Classic: array[0..4] of TShipType = (stCarrier, stBattleship, stCruiser, stSub, stDestroyer);
  Large: array[0..8] of TShipType = (stCarrier, stBattleship, stCruiser, stCruiser, stSub, stSub,
    stDestroyer, stDestroyer, stDestroyer);
var
  Fleet: TArray<TShipType>;
  Count, Seen: array[TShipType] of Integer;
  I: Integer;
  S: TShip;
  Tp: TShipType;
begin
  inherited Create;
  if Big then
  begin
    SetLength(Fleet, Length(Large));
    for I := 0 to High(Large) do Fleet[I] := Large[I];
  end
  else
  begin
    SetLength(Fleet, Length(Classic));
    for I := 0 to High(Classic) do Fleet[I] := Classic[I];
  end;
  for Tp := Low(TShipType) to High(TShipType) do
  begin
    Count[Tp] := 0;
    Seen[Tp] := 0;
  end;
  for Tp in Fleet do
    Inc(Count[Tp]);
  SetLength(Ships, Length(Fleet));
  for I := 0 to High(Fleet) do
  begin
    S := TShip.Create;
    S.Idx := I;
    S.Tp := Fleet[I];
    S.Len := ShipLen[S.Tp];
    Inc(Seen[S.Tp]);
    if Count[S.Tp] > 1 then
      S.Num := Seen[S.Tp];
    S.X := -1;
    S.Y := -1;
    S.Ph := Fx.Next * 6.28;
    Ships[I] := S;
  end;
  for I := 0 to NC - 1 do
    Occ[I] := -1;
end;

destructor TGrid.Destroy;
var
  S: TShip;
begin
  for S in Ships do
    S.Free;
  inherited;
end;

function TGrid.Fits(S: TShip; AX, AY, AD: Integer; Touch: Boolean): Integer;
var
  C, Nb: Integer;
begin
  if (AX < 0) or (AY < 0) or ((AD = 0) and (AX + S.Len > N)) or ((AD = 1) and (AY + S.Len > N)) then
    Exit(0);
  for C in S.CellsAt(AX, AY, AD) do
  begin
    if (Occ[C] >= 0) and (Occ[C] <> S.Idx) then
      Exit(0);
    if not Touch then
      for Nb in Nbr8(C) do
        if (Occ[Nb] >= 0) and (Occ[Nb] <> S.Idx) then
          Exit(-1);
  end;
  Result := 1;
end;

procedure TGrid.Unplace(S: TShip);
var
  C: Integer;
begin
  if S.X < 0 then
    Exit;
  for C in S.Cells do
    if Occ[C] = S.Idx then
      Occ[C] := -1;
  S.X := -1;
  S.Y := -1;
end;

procedure TGrid.Place(S: TShip; AX, AY, AD: Integer);
var
  C: Integer;
begin
  Unplace(S);
  S.X := AX;
  S.Y := AY;
  S.D := AD;
  for C in S.Cells do
    Occ[C] := S.Idx;
end;

function TGrid.RandomFleet(var Rng: TRng; Touch: Boolean): Boolean;
var
  Att, K, AD, AX, AY: Integer;
  S: TShip;
  Ok, Done: Boolean;
begin
  for Att := 0 to 499 do
  begin
    for S in Ships do
      Unplace(S);
    Ok := True;
    for S in Ships do
    begin
      Done := False;
      K := 0;
      while (K < 400) and not Done do
      begin
        if Rng.Next < 0.5 then AD := 0 else AD := 1;
        if AD = 1 then
        begin
          AX := Trunc(Rng.Next * N);
          AY := Trunc(Rng.Next * (N - S.Len + 1));
        end
        else
        begin
          AX := Trunc(Rng.Next * (N - S.Len + 1));
          AY := Trunc(Rng.Next * N);
        end;
        if Fits(S, AX, AY, AD, Touch) = 1 then
        begin
          Place(S, AX, AY, AD);
          Done := True;
        end;
        Inc(K);
      end;
      if not Done then
      begin
        Ok := False;
        Break;
      end;
    end;
    if Ok then
      Exit(True);
  end;
  Result := False;
end;

function TGrid.Resolve(C: Integer): THit;
var
  S: TShip;
  Cs: TCells;
  K: Integer;
begin
  Result := Default(THit);
  if Occ[C] < 0 then
  begin
    Shot[C] := 1;
    Exit;
  end;
  Shot[C] := 2;
  S := Ships[Occ[C]];
  Inc(S.Hits);
  Cs := S.Cells;
  for K := 0 to High(Cs) do
    if Cs[K] = C then
      S.Mask[K] := True;
  if S.Hits = S.Len then
    S.Sunk := True;
  Result.Hit := True;
  Result.Sunk := S.Sunk;
  Result.Ship := S;
end;

function TGrid.Afloat: Integer;
var
  S: TShip;
begin
  Result := 0;
  for S in Ships do
    if not S.Sunk then
      Inc(Result);
end;

function TGrid.AllSunk: Boolean;
begin
  Result := Afloat = 0;
end;

function TGrid.AllPlaced: Boolean;
var
  S: TShip;
begin
  for S in Ships do
    if S.X < 0 then
      Exit(False);
  Result := True;
end;

{ Computador }

// K: 0 desconhecido, 1 água, 2 acerto, 3 afundado, 4 impossível, 5 já escolhido
type
  TKnow = array[0..NC - 1] of Byte;

procedure Knowledge(B: TGrid; Touch: Boolean; out K: TKnow);
var
  C, Nb: Integer;
  S: TShip;
begin
  for C := 0 to NC - 1 do
    K[C] := B.Shot[C];
  for S in B.Ships do
    if S.Sunk then
      for C in S.Cells do
        K[C] := 3;
  if Touch then
    Exit;
  for S in B.Ships do
    if S.Sunk then
      for C in S.Cells do
        for Nb in Nbr8(C) do
          if K[Nb] = 0 then
            K[Nb] := 4;
  for C := 0 to NC - 1 do
    if K[C] = 2 then
      for Nb in DiagOf(C) do
        if K[Nb] = 0 then
          K[Nb] := 4;
end;

function PickFrom(const Arr: TCells; var Rng: TRng): Integer;
begin
  if Length(Arr) = 0 then
    Exit(-1);
  Result := Arr[Trunc(Rng.Next * Length(Arr))];
end;

function CellsWhere(const K: TKnow; V: Byte): TCells;
var
  C: Integer;
begin
  Result := nil;
  for C := 0 to NC - 1 do
    if K[C] = V then
      Result := Result + [C];
end;

function Contains(const A: TCells; V: Integer): Boolean;
var
  X: Integer;
begin
  for X in A do
    if X = V then
      Exit(True);
  Result := False;
end;

function PickHard(B: TGrid; const K: TKnow; Touch: Boolean; var Rng: TRng): Integer;
var
  Sc: array[0..NC - 1] of Double;
  C, D, X, Y, L, I, H, V, Nb, MaxX, MaxY: Integer;
  S: TShip;
  Open, Ok: Boolean;
  Cs, Cand: TCells;
  W, Best: Double;
begin
  Open := False;
  for C := 0 to NC - 1 do
  begin
    Sc[C] := 0;
    if K[C] = 2 then
      Open := True;
  end;
  for S in B.Ships do
  begin
    if S.Sunk then
      Continue;
    L := S.Len;
    for D := 0 to 1 do
    begin
      if D = 1 then begin MaxY := N - L; MaxX := N - 1; end
      else begin MaxY := N - 1; MaxX := N - L; end;
      for Y := 0 to MaxY do
        for X := 0 to MaxX do
        begin
          Ok := True;
          H := 0;
          Cs := S.CellsAt(X, Y, D);
          for I := 0 to L - 1 do
          begin
            V := K[Cs[I]];
            if (V = 1) or (V = 3) or (V = 4) then
            begin
              Ok := False;
              Break;
            end;
            if V = 2 then
              Inc(H);
          end;
          if not Ok then
            Continue;
          if not Touch then
            for C in Cs do
              for Nb in OrthOf(C) do
                if (K[Nb] = 2) and not Contains(Cs, Nb) then
                  Ok := False;
          if not Ok then
            Continue;
          if Open and (H > 0) then W := 1 + H * 40 else W := 1;
          for C in Cs do
            if K[C] = 0 then
              Sc[C] := Sc[C] + W;
        end;
    end;
  end;
  Best := 0;
  Cand := nil;
  for C := 0 to NC - 1 do
  begin
    if K[C] <> 0 then
      Continue;
    if Sc[C] > Best + 1e-9 then
    begin
      Best := Sc[C];
      Cand := [C];
    end
    else if (Sc[C] > 0) and (Abs(Sc[C] - Best) <= 1e-9) then
      Cand := Cand + [C];
  end;
  if Length(Cand) = 0 then
    Cand := CellsWhere(K, 0);
  Result := PickFrom(Cand, Rng);
end;

function PickNormal(const K: TKnow; Parity: Integer; var Rng: TRng): Integer;
var
  Open, A: TCells;
  Mark: array[0..NC - 1] of Boolean;
  C, X, Y, DirI, Dx, Dy, Sg, St, Nx, Ny, Nb: Integer;
  Line, Any: Boolean;

  function IsHit(AX, AY: Integer): Boolean;
  begin
    Result := InBoard(AX, AY) and (K[CellIdx(AX, AY)] = 2);
  end;

begin
  Open := CellsWhere(K, 2);
  if Length(Open) > 0 then
  begin
    for C := 0 to NC - 1 do
      Mark[C] := False;
    Any := False;
    for C in Open do
    begin
      X := C mod N;
      Y := C div N;
      for DirI := 0 to 1 do
      begin
        Dx := 1 - DirI;
        Dy := DirI;
        Line := IsHit(X + Dx, Y + Dy) or IsHit(X - Dx, Y - Dy);
        if not Line then
          Continue;
        for Sg in [0, 1] do
        begin
          St := 1;
          while IsHit(X + (1 - 2 * Sg) * Dx * St, Y + (1 - 2 * Sg) * Dy * St) do
            Inc(St);
          Nx := X + (1 - 2 * Sg) * Dx * St;
          Ny := Y + (1 - 2 * Sg) * Dy * St;
          if InBoard(Nx, Ny) and (K[CellIdx(Nx, Ny)] = 0) then
          begin
            Mark[CellIdx(Nx, Ny)] := True;
            Any := True;
          end;
        end;
      end;
    end;
    if not Any then
      for C in Open do
        for Nb in OrthOf(C) do
          if K[Nb] = 0 then
          begin
            Mark[Nb] := True;
            Any := True;
          end;
    if Any then
    begin
      A := nil;
      for C := 0 to NC - 1 do
        if Mark[C] then
          A := A + [C];
      Exit(PickFrom(A, Rng));
    end;
  end;
  A := nil;
  for C := 0 to NC - 1 do
    if (K[C] = 0) and (((C mod N) + (C div N)) mod 2 = Parity) then
      A := A + [C];
  if Length(A) = 0 then
    A := CellsWhere(K, 0);
  Result := PickFrom(A, Rng);
end;

function PickEasy(const K: TKnow; var Rng: TRng): Integer;
var
  Open, Cand: TCells;
  C, Nb: Integer;
begin
  Open := CellsWhere(K, 2);
  if (Length(Open) > 0) and (Rng.Next < 0.45) then
  begin
    Cand := nil;
    for C in Open do
      for Nb in OrthOf(C) do
        if (K[Nb] = 0) or (K[Nb] = 4) then
          Cand := Cand + [Nb];
    if Length(Cand) > 0 then
      Exit(PickFrom(Cand, Rng));
  end;
  Cand := nil;
  for C := 0 to NC - 1 do
    if (K[C] = 0) or (K[C] = 4) then
      Cand := Cand + [C];
  Result := PickFrom(Cand, Rng);
end;

function AiPick(B: TGrid; Level: TLevel; Touch: Boolean; Parity, Count: Integer; var Rng: TRng): TCells;
var
  K: TKnow;
  I, C: Integer;
begin
  Result := nil;
  Knowledge(B, Touch, K);
  for I := 0 to Count - 1 do
  begin
    case Level of
      lvHard: C := PickHard(B, K, Touch, Rng);
      lvNormal: C := PickNormal(K, Parity, Rng);
    else
      C := PickEasy(K, Rng);
    end;
    if C < 0 then
      Break;
    Result := Result + [C];
    K[C] := 5;
  end;
end;

end.
