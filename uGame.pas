unit uGame;
// Opções, estado da partida, agendador (no lugar do async/await) e preferências salvas.

interface

uses
  System.SysUtils, System.Generics.Collections, System.IniFiles, uEngine;

type
  TMode = (mdClassic, mdExtra, mdSalvo);
  TFirst = (ftMe, ftFoe, ftRand);
  TSpeed = (spNormal, spFast, spOff);
  TPhase = (phPlace, phBattle, phOver);
  TSide = (sdMe, sdFoe);

  TOptions = record
    Level: TLevel;
    Mode: TMode;
    BigFleet, Touch: Boolean;
    First: TFirst;
    Speed: TSpeed;
    Seed: string;
  end;

  TStats = record
    Shots, Hits: Integer;
  end;

  TGame = class
  public
    Seed: Cardinal;
    Rng, Fx: TRng;       // Fx: efeitos visuais, não afeta a partida
    Opts: TOptions;
    Phase: TPhase;
    Turn: TSide;
    Busy, Over, Reveal: Boolean;  // Reveal: mostra a frota inimiga no fim
    Sel, Dir: Integer;
    Salvo: TCells;
    Parity, Turns: Integer;
    St: array[TSide] of TStats;
    Grid: array[TSide] of TGrid;
    constructor Create(ASeed: Cardinal; const AOpts: TOptions);
    destructor Destroy; override;
    function Anim: Boolean;
    function SalvoN: Integer;
    function NextUnplaced: Integer;
  end;

  TScheduler = class
  private type
    TJob = record
      Due: Double;
      Proc: TProc;
    end;
  private
    FJobs: TList<TJob>;
    FNow: Double;
  public
    constructor Create;
    destructor Destroy; override;
    procedure After(Ms: Double; const Proc: TProc);
    procedure Tick(Ms: Double);
    procedure Clear;
  end;

const
  ShellMs: array[TSpeed] of Integer = (780, 380, 0);
  DelayMs: array[TSpeed] of Integer = (650, 300, 120);
  StaggerMs: array[TSpeed] of Integer = (170, 90, 0);
  EndMs: array[TSpeed] of Integer = (1700, 900, 250);

var
  G: TGame = nil;
  Opts: TOptions;
  ReducedMotion: Boolean;

function Ini: TMemIniFile;
procedure LoadOptions;
procedure SaveOptions;

implementation

uses
  Winapi.Windows, System.IOUtils;

var
  FIni: TMemIniFile = nil;

function Ini: TMemIniFile;
var
  Dir: string;
begin
  if FIni = nil then
  begin
    Dir := TPath.Combine(GetEnvironmentVariable('APPDATA'), 'BatalhaNaval');
    ForceDirectories(Dir);
    FIni := TMemIniFile.Create(TPath.Combine(Dir, 'config.ini'), TEncoding.UTF8);
  end;
  Result := FIni;
end;

function Clamp(V, Max: Integer): Integer;
begin
  if (V < 0) or (V > Max) then
    Result := 0
  else
    Result := V;
end;

procedure LoadOptions;
var
  Animations: BOOL;
begin
  Animations := True;
  SystemParametersInfo($1042 { SPI_GETCLIENTAREAANIMATION }, 0, @Animations, 0);
  ReducedMotion := not Animations;
  Opts.Level := TLevel(Clamp(Ini.ReadInteger('opts', 'level', Ord(lvNormal)), 2));
  Opts.Mode := TMode(Clamp(Ini.ReadInteger('opts', 'mode', 0), 2));
  Opts.BigFleet := Ini.ReadBool('opts', 'big', False);
  Opts.Touch := Ini.ReadBool('opts', 'touch', False);
  Opts.First := TFirst(Clamp(Ini.ReadInteger('opts', 'first', Ord(ftRand)), 2));
  Opts.Speed := TSpeed(Clamp(Ini.ReadInteger('opts', 'speed', Ord(ReducedMotion)), 2));
  Opts.Seed := Ini.ReadString('opts', 'seed', '');
end;

procedure SaveOptions;
begin
  Ini.WriteInteger('opts', 'level', Ord(Opts.Level));
  Ini.WriteInteger('opts', 'mode', Ord(Opts.Mode));
  Ini.WriteBool('opts', 'big', Opts.BigFleet);
  Ini.WriteBool('opts', 'touch', Opts.Touch);
  Ini.WriteInteger('opts', 'first', Ord(Opts.First));
  Ini.WriteInteger('opts', 'speed', Ord(Opts.Speed));
  Ini.WriteString('opts', 'seed', Opts.Seed);
  Ini.UpdateFile;
end;

{ TGame }

constructor TGame.Create(ASeed: Cardinal; const AOpts: TOptions);
begin
  inherited Create;
  Seed := ASeed;
  Rng.Seed(ASeed);
  Fx.Seed(ASeed xor $5BD1E995);
  Opts := AOpts;
  Grid[sdMe] := TGrid.Create(Opts.BigFleet, Fx);
  Grid[sdFoe] := TGrid.Create(Opts.BigFleet, Fx);
  Grid[sdFoe].RandomFleet(Rng, Opts.Touch);
  if Rng.Next < 0.5 then Parity := 0 else Parity := 1;
end;

destructor TGame.Destroy;
begin
  Grid[sdMe].Free;
  Grid[sdFoe].Free;
  inherited;
end;

function TGame.Anim: Boolean;
begin
  Result := Opts.Speed <> spOff;
end;

function TGame.SalvoN: Integer;
var
  C, Free: Integer;
begin
  Free := 0;
  for C := 0 to NC - 1 do
    if Grid[sdFoe].Shot[C] = 0 then
      Inc(Free);
  Result := Grid[sdMe].Afloat;
  if Free < Result then
    Result := Free;
end;

function TGame.NextUnplaced: Integer;
var
  S: TShip;
begin
  for S in Grid[sdMe].Ships do
    if S.X < 0 then
      Exit(S.Idx);
  Result := -1;
end;

{ TScheduler }

constructor TScheduler.Create;
begin
  inherited;
  FJobs := TList<TJob>.Create;
end;

destructor TScheduler.Destroy;
begin
  FJobs.Free;
  inherited;
end;

procedure TScheduler.After(Ms: Double; const Proc: TProc);
var
  J: TJob;
begin
  J.Due := FNow + Ms;
  J.Proc := Proc;
  FJobs.Add(J);
end;

procedure TScheduler.Tick(Ms: Double);
var
  I, Best: Integer;
  P: TProc;
begin
  FNow := FNow + Ms;
  repeat
    Best := -1;
    for I := 0 to FJobs.Count - 1 do
      if (FJobs[I].Due <= FNow) and ((Best < 0) or (FJobs[I].Due < FJobs[Best].Due)) then
        Best := I;
    if Best < 0 then
      Break;
    P := FJobs[Best].Proc;
    FJobs.Delete(Best);
    P();
  until False;
end;

procedure TScheduler.Clear;
begin
  FJobs.Clear;
end;

initialization

finalization
  FreeAndNil(FIni);

end.
