unit uMain;
// Janela principal: layout, posicionamento, turnos e interface.

interface

uses
  Winapi.Windows, Winapi.Messages, Winapi.ShellAPI, System.SysUtils, System.Classes, System.Math,
  System.DateUtils, Vcl.Forms, Vcl.Controls, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics, Vcl.Dialogs,
  uEngine, uGame, uBoard, uControls, uDraw, uTexts, uSound, uDialogs;

type
  THitProc = TProc<Boolean>;

  TMainForm = class(TForm)
  private
    FTimer: TTimer;
    FSched: TScheduler;
    FLast: Int64;
    FTitle, FSubtitle, FStatus, FPlaceTitle, FHint, FSalvoInfo, FLegend, FFoot: TLabel;
    bNew, bRules, bSound, bTheme, bChip, bRotate, bRandom, bClear, bBattle, bSalvoClear, bSalvoFire, bLog: TFlatButton;
    FLang: TComboBox;
    FLog: TMemo;
    FDock: array[0..8] of TFlatButton;
    FBoards: array[TSide] of TBoardView;
    FAsked: Boolean;
    function NewButton(const Click: TNotifyEvent; Kind: TButtonKind = bkNormal): TFlatButton;
    function NewLabel(Size: Integer; Bold: Boolean = False): TLabel;
    procedure Tick(Sender: TObject);
    procedure Relayout;
    procedure UpdateUI;
    procedure RenderDock;
    procedure ApplyLang;
    procedure ApplyTheme(Dark: Boolean);
    procedure SetStatus(const S: string);
    procedure Log(const S: string);
    function ShipName(S: TShip): string;
    procedure CellClick(Side: TSide; C: Integer);
    procedure PlaceAt(C: Integer);
    procedure FoeAction(C: Integer);
    procedure PlayerTurn(const Prefix: string);
    procedure EnemyTurn;
    procedure EnemyFire;
    procedure Volley(const Cells: TCells);
    procedure FireAll(const Cells: TCells; Side: TSide; const AllDone: THitProc);
    procedure ScheduleShot(Delay: Integer; Side: TSide; C: Integer; const Done: THitProc);
    procedure ShotAt(Side: TSide; C: Integer; const Done: THitProc);
    procedure EndGame(Win: Boolean);
    procedure PresentEnd(Win: Boolean);
    procedure NewClick(Sender: TObject);
    procedure RulesClick(Sender: TObject);
    procedure SoundClick(Sender: TObject);
    procedure ThemeClick(Sender: TObject);
    procedure LangChange(Sender: TObject);
    procedure DockClick(Sender: TObject);
    procedure RotateClick(Sender: TObject);
    procedure RandomClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure BattleClick(Sender: TObject);
    procedure SalvoFireClick(Sender: TObject);
    procedure SalvoClearClick(Sender: TObject);
    procedure LogClick(Sender: TObject);
    procedure FootClick(Sender: TObject);
    procedure FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormResized(Sender: TObject);
    procedure FormShown(Sender: TObject);
  protected
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Dummy: Integer = 0); override;
    destructor Destroy; override;
    procedure NewGame(Seed: Cardinal);
    procedure RandomSeedGame;
    // usados pelo teste automatizado
    procedure Advance(Ms: Integer);
    procedure AutoPlace;
    procedure StartBattle;
    procedure Shoot(C: Integer);
    procedure ToggleTheme;
    procedure SetLanguage(L: TLang);
    function Board(Side: TSide): TBoardView;
    property AskSetupOnShow: Boolean read FAsked write FAsked;
  end;

var
  MainForm: TMainForm;

implementation

function FreshSeed: Cardinal;
var
  Q: Int64;
begin
  QueryPerformanceCounter(Q);
  Result := Cardinal((DateTimeToUnix(Now) * 1000 xor Q) mod 1000000000);
end;

{ criação }

constructor TMainForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);  // sem .dfm
end;

function TMainForm.NewButton(const Click: TNotifyEvent; Kind: TButtonKind): TFlatButton;
begin
  Result := TFlatButton.Create(Self);
  Result.Parent := Self;
  Result.OnClick := Click;
  Result.Setup(Kind);
end;

function TMainForm.NewLabel(Size: Integer; Bold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.AutoSize := False;
  Result.Transparent := True;
  Result.ShowAccelChar := False;
  Result.Layout := tlCenter;
  Result.Font.Size := Size;
  if Bold then
    Result.Font.Style := [fsBold];
end;

constructor TMainForm.CreateNew(AOwner: TComponent; Dummy: Integer);
var
  I: Integer;
  Side: TSide;
  L: TLang;
  Code: string;
  Dark: Boolean;
begin
  inherited;
  Font.Name := 'Segoe UI';
  Font.Size := 10;
  Position := poScreenCenter;
  KeyPreview := True;
  OnKeyDown := FormKey;
  OnShow := FormShown;
  FAsked := True;
  FSched := TScheduler.Create;

  FTitle := NewLabel(16, True);
  FTitle.Font.Name := 'Georgia';
  FSubtitle := NewLabel(9);
  bNew := NewButton(NewClick, bkPrimary);
  bRules := NewButton(RulesClick);
  bSound := NewButton(SoundClick);
  bTheme := NewButton(ThemeClick);
  FLang := TComboBox.Create(Self);
  FLang.Parent := Self;
  FLang.Style := csDropDownList;
  FLang.Items.CommaText := 'PT,EN,IT,ES';
  FLang.OnChange := LangChange;

  bChip := NewButton(nil, bkChip);
  FStatus := NewLabel(11, True);
  FStatus.WordWrap := True;

  FPlaceTitle := NewLabel(11, True);
  for I := 0 to High(FDock) do
  begin
    FDock[I] := NewButton(DockClick, bkShip);
    FDock[I].Tag := I;
  end;
  bRotate := NewButton(RotateClick);
  bRandom := NewButton(RandomClick);
  bClear := NewButton(ClearClick);
  bBattle := NewButton(BattleClick, bkPrimary);
  FHint := NewLabel(9);
  FHint.WordWrap := True;

  FSalvoInfo := NewLabel(11, True);
  bSalvoClear := NewButton(SalvoClearClick);
  bSalvoFire := NewButton(SalvoFireClick, bkFire);

  for Side := Low(TSide) to High(TSide) do
  begin
    FBoards[Side] := TBoardView.Create(Self);
    FBoards[Side].Parent := Self;
    FBoards[Side].Side := Side;
    FBoards[Side].OnCell := CellClick;
  end;
  FBoards[sdMe].Other := FBoards[sdFoe];
  FBoards[sdFoe].Other := FBoards[sdMe];

  FLegend := NewLabel(9);
  FLegend.Alignment := taCenter;
  bLog := NewButton(LogClick);
  FLog := TMemo.Create(Self);
  FLog.Parent := Self;
  FLog.ReadOnly := True;
  FLog.ScrollBars := ssVertical;
  FLog.Visible := False;
  FFoot := NewLabel(9);
  FFoot.Alignment := taCenter;
  FFoot.Cursor := crHandPoint;
  FFoot.OnClick := FootClick;

  // preferências
  LoadOptions;
  case PrimaryLangID(GetUserDefaultUILanguage) of
    LANG_PORTUGUESE: Code := 'pt';
    LANG_ITALIAN: Code := 'it';
    LANG_SPANISH: Code := 'es';
    LANG_ENGLISH: Code := 'en';
  else
    Code := 'pt';
  end;
  Code := Ini.ReadString('ui', 'lang', Code);
  for L := Low(TLang) to High(TLang) do
    if LangCode[L] = Code then
      uTexts.Lang := L;
  FLang.ItemIndex := Ord(uTexts.Lang);
  SoundEnable(Ini.ReadBool('ui', 'sound', True));
  Dark := Ini.ReadBool('ui', 'dark', False);

  Constraints.MinWidth := ScaleValue(860);
  Constraints.MinHeight := ScaleValue(660);
  ClientWidth := Min(ScaleValue(1120), Screen.WorkAreaWidth - 40);
  ClientHeight := Min(ScaleValue(860), Screen.WorkAreaHeight - 60);

  NewGame(FreshSeed);
  ApplyTheme(Dark);
  ApplyLang;
  OnResize := FormResized;

  FLast := GetTickCount64;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 30;   // cerca de 32 quadros por segundo
  FTimer.OnTimer := Tick;
end;

destructor TMainForm.Destroy;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  FSched.Free;
  FBoards[sdMe].Reset;
  FBoards[sdFoe].Reset;
  inherited;
  FreeAndNil(uGame.G);
end;

procedure TMainForm.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited;
  if FLegend <> nil then
    Relayout;
end;

procedure TMainForm.FormShown(Sender: TObject);
begin
  Relayout;
  if FAsked then
  begin
    FAsked := False;
    // depois que a janela aparecer
    FSched.After(50,
      procedure
      begin
        if ShowSetup(Self) then
          if Opts.Seed <> '' then NewGame(StrToUInt(Opts.Seed))
          else RandomSeedGame;
      end);
  end;
end;

{ laço }

procedure TMainForm.Advance(Ms: Integer);
var
  Side: TSide;
  Dt: Integer;
begin
  while Ms > 0 do
  begin
    Dt := Min(Ms, 33);
    Dec(Ms, Dt);
    FSched.Tick(Dt);
    for Side := Low(TSide) to High(TSide) do
      FBoards[Side].Step(Dt / 1000);
  end;
end;

procedure TMainForm.Tick(Sender: TObject);
var
  Now_: Int64;
  Ms: Integer;
begin
  Now_ := GetTickCount64;
  Ms := Min(100, Now_ - FLast);
  FLast := Now_;
  if Ms > 0 then
    Advance(Ms);
end;

{ layout }

procedure TMainForm.Relayout;
var
  W, H, X, Y, M, I, BW, BoardPx, ColW, Avail, BelowH: Integer;
  Side: TSide;
  Place, Salvo: Boolean;

  function S(V: Integer): Integer;
  begin
    Result := ScaleValue(V);
  end;

  procedure Right(B: TControl; AW: Integer);
  begin
    Dec(X, AW);
    B.SetBounds(X, S(10), AW, S(38));
    Dec(X, S(6));
  end;

  procedure Flow(B: TFlatButton; AW: Integer);
  begin
    if X + AW > W - M then
    begin
      X := M;
      Inc(Y, S(46));
    end;
    B.SetBounds(X, Y, AW, S(40));
    Inc(X, AW + S(6));
  end;

begin
  if (uGame.G = nil) or (FLegend = nil) then
    Exit;
  W := ClientWidth;
  H := ClientHeight;
  M := S(12);
  // topo
  X := W - M;
  FLang.SetBounds(X - S(70), S(15), S(70), S(28));
  Dec(X, S(76));
  Right(bTheme, S(42));
  Right(bSound, Max(S(80), bSound.IdealWidth));
  Right(bRules, bRules.IdealWidth);
  Right(bNew, bNew.IdealWidth);
  FTitle.SetBounds(M, S(4), X - M, S(30));
  FSubtitle.SetBounds(M, S(34), X - M, S(18));
  FSubtitle.Visible := W >= S(960);
  // situação
  Y := S(60);
  bChip.SetBounds(M, Y + S(3), S(130), S(28));
  FStatus.SetBounds(M + S(140), Y, W - 2 * M - S(140), S(36));
  Inc(Y, S(42));

  Place := G.Phase = phPlace;
  Salvo := (G.Phase = phBattle) and (G.Opts.Mode = mdSalvo) and (G.Turn = sdMe) and not G.Busy;
  FPlaceTitle.Visible := Place;
  bRotate.Visible := Place;
  bRandom.Visible := Place;
  bClear.Visible := Place;
  bBattle.Visible := Place;
  FHint.Visible := Place;
  for I := 0 to High(FDock) do
    FDock[I].Visible := Place and (I < Length(G.Grid[sdMe].Ships));
  FSalvoInfo.Visible := Salvo;
  bSalvoClear.Visible := Salvo;
  bSalvoFire.Visible := Salvo;
  if Place then
  begin
    FPlaceTitle.SetBounds(M, Y, W - 2 * M, S(22));
    Inc(Y, S(24));
    X := M;
    for I := 0 to High(G.Grid[sdMe].Ships) do
    begin
      BW := Max(FDock[I].IdealWidth, S(20 + 14 * 5));
      Flow(FDock[I], BW);
    end;
    X := M;
    Inc(Y, S(46));
    Flow(bRotate, bRotate.IdealWidth);
    Flow(bRandom, bRandom.IdealWidth);
    Flow(bClear, bClear.IdealWidth);
    bBattle.SetBounds(W - M - bBattle.IdealWidth - S(20), Y, bBattle.IdealWidth + S(20), S(40));
    Inc(Y, S(44));
    FHint.SetBounds(M, Y, W - 2 * M, S(34));
    Inc(Y, S(38));
  end
  else if (G.Opts.Mode = mdSalvo) then
  begin
    // o espaço da barra fica reservado para o tabuleiro não mudar de tamanho
    FSalvoInfo.SetBounds(M, Y, S(300), S(40));
    bSalvoFire.SetBounds(W - M - S(160), Y, S(160), S(40));
    bSalvoClear.SetBounds(W - M - S(330), Y, S(160), S(40));
    Inc(Y, S(46));
  end;

  // legenda, diário e rodapé, de baixo para cima
  BelowH := S(22 + 40 + 22);
  if FLog.Visible then
    Inc(BelowH, S(100));
  ColW := (W - 3 * M) div 2;
  Avail := H - Y - BelowH - S(4);
  BoardPx := ColW - S(20);
  Dec(Avail, FBoards[sdMe].HeightFor(0));
  BoardPx := Max(S(220), Min(Min(BoardPx, Avail), S(520)));
  for Side := Low(TSide) to High(TSide) do
  begin
    FBoards[Side].SetBoardSize(BoardPx);
    FBoards[Side].SetBounds(M + Ord(Side) * (ColW + M), Y, ColW, FBoards[Side].HeightFor(BoardPx));
  end;
  Inc(Y, FBoards[sdMe].Height + S(2));
  FLegend.SetBounds(M, Y, W - 2 * M, S(20));
  Inc(Y, S(22));
  bLog.SetBounds(M, Y, bLog.IdealWidth, S(34));
  Inc(Y, S(38));
  if FLog.Visible then
  begin
    FLog.SetBounds(M, Y, W - 2 * M, S(96));
    Inc(Y, S(100));
  end;
  FFoot.SetBounds(M, Max(Y, H - S(22)), W - 2 * M, S(20));
  Invalidate;
end;

procedure TMainForm.FormResized(Sender: TObject);
begin
  Relayout;
end;

{ textos, tema e estado }

function TMainForm.ShipName(S: TShip): string;
begin
  Result := T(ShipKey[S.Tp]);
  if S.Num > 0 then
    Result := Result + ' ' + IntToStr(S.Num);
end;

procedure TMainForm.SetStatus(const S: string);
begin
  FStatus.Caption := S;
end;

procedure TMainForm.Log(const S: string);
begin
  FLog.Lines.Add(IntToStr(FLog.Lines.Count + 1) + '. ' + S);
end;

procedure TMainForm.RenderDock;
var
  I: Integer;
  S: TShip;
begin
  for I := 0 to High(G.Grid[sdMe].Ships) do
  begin
    S := G.Grid[sdMe].Ships[I];
    if S.X >= 0 then FDock[I].Caption := #$2713' ' + ShipName(S) + ' (' + IntToStr(S.Len) + ')'
    else FDock[I].Caption := ShipName(S) + ' (' + IntToStr(S.Len) + ')';
    FDock[I].Setup(bkShip, G.Sel = I, S.X >= 0, S.Len);
  end;
  if G.Dir = 1 then bRotate.Caption := T('rotateV')
  else bRotate.Caption := T('rotateH');
  bBattle.Enabled := G.Grid[sdMe].AllPlaced;
end;

procedure TMainForm.UpdateUI;
var
  N_: Integer;
begin
  if G.Phase = phPlace then
  begin
    bChip.Caption := AnsiUpperCase(T('placing'));
    bChip.ChipBack := Theme.Surface2;
    bChip.ChipColor := Theme.Muted;
    RenderDock;
  end
  else
  begin
    if G.Over then bChip.Caption := AnsiUpperCase(T('chipOver'))
    else if G.Turn = sdMe then bChip.Caption := AnsiUpperCase(T('chipMe'))
    else bChip.Caption := AnsiUpperCase(T('chipFoe'));
    if G.Over then
    begin
      bChip.ChipBack := Theme.Surface2;
      bChip.ChipColor := Theme.Muted;
    end
    else if G.Turn = sdMe then
    begin
      bChip.ChipBack := Theme.AccentSoft;
      bChip.ChipColor := Theme.Accent;
    end
    else
    begin
      bChip.ChipBack := Theme.GoldSoft;
      bChip.ChipColor := Theme.GoldInk;
    end;
  end;
  bChip.Invalidate;
  Relayout;
  if (G.Phase = phBattle) and (G.Opts.Mode = mdSalvo) and (G.Turn = sdMe) and not G.Busy then
  begin
    N_ := G.SalvoN;
    FSalvoInfo.Caption := T('salvoInfo', [IntToStr(Length(G.Salvo)), IntToStr(N_)]);
    bSalvoFire.Enabled := Length(G.Salvo) >= N_;
    bSalvoClear.Enabled := Length(G.Salvo) > 0;
  end;
  FBoards[sdMe].Invalidate;
  FBoards[sdFoe].Invalidate;
end;

procedure TMainForm.ApplyTheme(Dark: Boolean);
var
  I: Integer;
  Muted: TColor;
begin
  uDraw.SetTheme(Dark);
  Color := TC(Theme.Bg);
  Font.Color := TC(Theme.Ink);
  Muted := TC(Theme.Muted);
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TLabel then
      TLabel(Controls[I]).Font.Color := TC(Theme.Ink);
  FSubtitle.Font.Color := Muted;
  FHint.Font.Color := Muted;
  FLegend.Font.Color := Muted;
  FFoot.Font.Color := Muted;
  FLog.Color := TC(Theme.Surface);
  FLog.Font.Color := TC(Theme.Ink);
  FLang.Color := TC(Theme.Surface);
  UpdateUI;
  for I := 0 to ControlCount - 1 do
    Controls[I].Invalidate;
  Invalidate;
end;

procedure TMainForm.ApplyLang;
begin
  Caption := T('title') + ' '#$B7' Giovani Perotto Mesquita';
  Application.Title := T('title');
  FTitle.Caption := T('title');
  FSubtitle.Caption := T('subtitle');
  bNew.Caption := T('newGame');
  bRules.Caption := T('rules');
  if SoundEnabled then bSound.Caption := T('sound') + ' '#$2713
  else bSound.Caption := T('sound') + ' '#$2715;
  bTheme.Caption := #$25D0;
  bTheme.Hint := T('theme');
  bTheme.ShowHint := True;
  FPlaceTitle.Caption := T('placeTitle');
  bRandom.Caption := T('random');
  bClear.Caption := T('clear');
  bBattle.Caption := T('startBattle');
  FHint.Caption := T('placeHint');
  bSalvoClear.Caption := T('clearTargets');
  bSalvoFire.Caption := T('fire');
  FLegend.Caption := #$25CE' ' + T('lgMiss') + '     ' + #$2716' ' + T('lgHit') + '     ' + #$25AC' ' + T('lgSunk');
  bLog.Caption := T('log');
  FFoot.Caption := T('foot') + ' '#$B7' ' + T('more');
  UpdateUI;
  if G.Phase = phPlace then
  begin
    if G.Sel < 0 then SetStatus(T('fleetReady')) else SetStatus(T('selectShip'));
  end
  else if G.Over then
  begin
    if G.Grid[sdFoe].AllSunk then SetStatus(T('win')) else SetStatus(T('lose'));
  end
  else if (G.Turn = sdMe) and not G.Busy then
  begin
    if G.Opts.Mode = mdSalvo then SetStatus(T('yourTurnSalvo', [IntToStr(G.SalvoN)]))
    else SetStatus(T('yourTurn'));
  end
  else if G.Turn = sdFoe then
    SetStatus(T('enemyTurn'));
end;

{ partida }

procedure TMainForm.NewGame(Seed: Cardinal);
var
  Old: TGame;
begin
  FSched.Clear;
  FBoards[sdMe].Reset;
  FBoards[sdFoe].Reset;
  Old := uGame.G;
  uGame.G := TGame.Create(Seed, Opts);
  Old.Free;
  FLog.Clear;
  SetStatus(T('selectShip'));
  UpdateUI;
end;

procedure TMainForm.RandomSeedGame;
begin
  NewGame(FreshSeed);
end;

function TMainForm.Board(Side: TSide): TBoardView;
begin
  Result := FBoards[Side];
end;

{ posicionamento }

procedure TMainForm.PlaceAt(C: Integer);
var
  B: TGrid;
  S, O: TShip;
  X, Y, F: Integer;

  procedure PickUp(Ship: TShip);
  begin
    G.Sel := Ship.Idx;
    G.Dir := Ship.D;
    B.Unplace(Ship);
    SetStatus(T('pickedUp', [ShipName(Ship)]));
    UpdateUI;
  end;

begin
  B := G.Grid[sdMe];
  if (G.Sel < 0) or (B.Ships[G.Sel].X >= 0) then
  begin
    if B.Occ[C] >= 0 then PickUp(B.Ships[B.Occ[C]])
    else SetStatus(T('selectShip'));
    Exit;
  end;
  S := B.Ships[G.Sel];
  X := C mod N;
  Y := C div N;
  if G.Dir = 1 then Y := Min(Y, N - S.Len)
  else X := Min(X, N - S.Len);
  F := B.Fits(S, X, Y, G.Dir, G.Opts.Touch);
  if F <> 1 then
  begin
    if (B.Occ[C] >= 0) and (B.Occ[C] <> S.Idx) then
    begin
      O := B.Ships[B.Occ[C]];
      PickUp(O);
    end
    else if F = -1 then
      SetStatus(T('cantTouch'))
    else
      SetStatus(T('cantPlace'));
    Exit;
  end;
  B.Place(S, X, Y, G.Dir);
  SoundPlay(skClank);
  if G.Anim then
    FBoards[sdMe].PlaceFoam(S);
  G.Sel := G.NextUnplaced;
  if G.Sel < 0 then SetStatus(T('fleetReady'))
  else SetStatus(T('placed', [ShipName(S), CellName(CellIdx(X, Y))]));
  UpdateUI;
  if (G.Sel < 0) and bBattle.CanFocus then
    bBattle.SetFocus;
end;

procedure TMainForm.DockClick(Sender: TObject);
var
  S: TShip;
begin
  S := G.Grid[sdMe].Ships[TControl(Sender).Tag];
  if S.X >= 0 then
  begin
    G.Dir := S.D;
    G.Grid[sdMe].Unplace(S);
    SetStatus(T('pickedUp', [ShipName(S)]));
  end;
  G.Sel := S.Idx;
  UpdateUI;
  if FBoards[sdMe].CanFocus then
    FBoards[sdMe].SetFocus;
end;

procedure TMainForm.RotateClick(Sender: TObject);
begin
  if G.Phase <> phPlace then
    Exit;
  G.Dir := G.Dir xor 1;
  UpdateUI;
end;

procedure TMainForm.AutoPlace;
var
  R: TRng;
begin
  R.Seed(Cardinal(Trunc(G.Fx.Next * 4294967295.0)));
  if G.Grid[sdMe].RandomFleet(R, G.Opts.Touch) then
  begin
    G.Sel := -1;
    SoundPlay(skClank);
    SetStatus(T('fleetReady'));
    UpdateUI;
  end;
end;

procedure TMainForm.RandomClick(Sender: TObject);
begin
  AutoPlace;
end;

procedure TMainForm.ClearClick(Sender: TObject);
var
  S: TShip;
begin
  for S in G.Grid[sdMe].Ships do
    G.Grid[sdMe].Unplace(S);
  G.Sel := 0;
  SetStatus(T('selectShip'));
  UpdateUI;
end;

{ batalha }

procedure TMainForm.StartBattle;
var
  First: TSide;
  Msg: string;
begin
  if (G.Phase <> phPlace) or not G.Grid[sdMe].AllPlaced then
    Exit;
  G.Phase := phBattle;
  G.Sel := -1;
  case G.Opts.First of
    ftMe: First := sdMe;
    ftFoe: First := sdFoe;
  else
    if G.Rng.Next < 0.5 then First := sdMe else First := sdFoe;
  end;
  if First = sdMe then Msg := T('youStart') else Msg := T('foeStart');
  Log(Msg);
  if First = sdMe then
  begin
    PlayerTurn(Msg);
    if FBoards[sdFoe].CanFocus then
      FBoards[sdFoe].SetFocus;
  end
  else
    EnemyTurn;
end;

procedure TMainForm.BattleClick(Sender: TObject);
begin
  StartBattle;
end;

procedure TMainForm.PlayerTurn(const Prefix: string);
var
  M: string;
begin
  G.Turn := sdMe;
  G.Busy := False;
  G.Salvo := nil;
  UpdateUI;
  SoundPlay(skPing);
  if G.Opts.Mode = mdSalvo then M := T('yourTurnSalvo', [IntToStr(G.SalvoN)])
  else M := T('yourTurn');
  if Prefix <> '' then SetStatus(Prefix + ' ' + M)
  else SetStatus(M);
end;

procedure TMainForm.CellClick(Side: TSide; C: Integer);
begin
  if (G.Phase = phPlace) and (Side = sdMe) then PlaceAt(C)
  else if Side = sdFoe then FoeAction(C);
end;

procedure TMainForm.Shoot(C: Integer);
begin
  FoeAction(C);
end;

procedure TMainForm.FoeAction(C: Integer);
var
  I, J, N_: Integer;
  NewSalvo: TCells;
begin
  if (G.Phase <> phBattle) or (G.Turn <> sdMe) or G.Busy then
    Exit;
  if G.Grid[sdFoe].Shot[C] <> 0 then
  begin
    SetStatus(T('alreadyShot', [CellName(C)]));
    Exit;
  end;
  if G.Opts.Mode <> mdSalvo then
  begin
    Volley([C]);
    Exit;
  end;
  N_ := G.SalvoN;
  J := -1;
  for I := 0 to High(G.Salvo) do
    if G.Salvo[I] = C then
      J := I;
  if J >= 0 then
  begin
    NewSalvo := nil;
    for I := 0 to High(G.Salvo) do
      if I <> J then
        NewSalvo := NewSalvo + [G.Salvo[I]];
    G.Salvo := NewSalvo;
  end
  else if Length(G.Salvo) < N_ then
    G.Salvo := G.Salvo + [C];
  UpdateUI;
  if Length(G.Salvo) >= N_ then
    SetStatus(T('salvoFull'));
end;

procedure TMainForm.ScheduleShot(Delay: Integer; Side: TSide; C: Integer; const Done: THitProc);
begin
  FSched.After(Delay,
    procedure
    begin
      ShotAt(Side, C, Done);
    end);
end;

// equivale ao Promise.all: chama AllDone quando todos os tiros terminam
procedure TMainForm.FireAll(const Cells: TCells; Side: TSide; const AllDone: THitProc);
var
  I, Left: Integer;
  AnyHit: Boolean;
  One: THitProc;
begin
  Left := Length(Cells);
  AnyHit := False;
  One :=
    procedure(Hit: Boolean)
    begin
      AnyHit := AnyHit or Hit;
      Dec(Left);
      if Left = 0 then
        AllDone(AnyHit);
    end;
  for I := 0 to High(Cells) do
    ScheduleShot(I * StaggerMs[G.Opts.Speed], Side, Cells[I], One);
end;

// Side é quem atira
procedure TMainForm.ShotAt(Side: TSide; C: Integer; const Done: THitProc);
var
  Target: TSide;
begin
  if Side = sdMe then Target := sdFoe else Target := sdMe;
  Inc(G.St[Side].Shots);
  FBoards[Target].Launch(C, ShellMs[G.Opts.Speed],
    procedure
    var
      R: THit;
      Nm, Msg: string;
    begin
      R := G.Grid[Target].Resolve(C);
      Nm := CellName(C);
      if not R.Hit then
      begin
        FBoards[Target].ShotSplash(C);
        if Side = sdMe then Msg := T('youMiss', [Nm]) else Msg := T('foeMiss', [Nm]);
      end
      else
      begin
        Inc(G.St[Side].Hits);
        FBoards[Target].ShotHit(C, R.Ship);
        if R.Sunk then
        begin
          if Side = sdMe then Msg := T('youSunk', [Nm, ShipName(R.Ship)])
          else Msg := T('foeSunk', [Nm, ShipName(R.Ship)]);
          SetStatus(Msg);
          Log(Msg);
          UpdateUI;
          FBoards[Target].SinkShip(R.Ship,
            procedure
            begin
              Done(True);
            end);
          Exit;
        end;
        if Side = sdMe then Msg := T('youHit', [Nm]) else Msg := T('foeHit', [Nm, ShipName(R.Ship)]);
      end;
      SetStatus(Msg);
      Log(Msg);
      UpdateUI;
      Done(R.Hit);
    end);
end;

procedure TMainForm.Volley(const Cells: TCells);
begin
  G.Busy := True;
  Inc(G.Turns);
  UpdateUI;
  FBoards[sdMe].Muzzle(Length(Cells));
  FireAll(Cells, sdMe,
    procedure(AnyHit: Boolean)
    begin
      if G.Grid[sdFoe].AllSunk then
        EndGame(True)
      else if (G.Opts.Mode = mdExtra) and AnyHit then
      begin
        G.Busy := False;
        UpdateUI;
        SetStatus(FStatus.Caption + ' ' + T('extraShot'));
      end
      else
        EnemyTurn;
    end);
end;

procedure TMainForm.EnemyTurn;
begin
  G.Turn := sdFoe;
  G.Busy := True;
  G.Salvo := nil;
  UpdateUI;
  SetStatus(T('enemyTurn'));
  FSched.After(DelayMs[G.Opts.Speed], procedure begin EnemyFire end);
end;

procedure TMainForm.EnemyFire;
var
  Count: Integer;
  Cells: TCells;
begin
  if G.Opts.Mode = mdSalvo then Count := G.Grid[sdFoe].Afloat else Count := 1;
  Cells := AiPick(G.Grid[sdMe], G.Opts.Level, G.Opts.Touch, G.Parity, Count, G.Rng);
  if Length(Cells) = 0 then
  begin
    PlayerTurn(FStatus.Caption);
    Exit;
  end;
  SoundPlay(skCannonFar);
  FireAll(Cells, sdFoe,
    procedure(AnyHit: Boolean)
    begin
      if G.Grid[sdMe].AllSunk then
        EndGame(False)
      else if (G.Opts.Mode = mdExtra) and AnyHit then
        FSched.After(DelayMs[G.Opts.Speed], procedure begin EnemyFire end)
      else
        PlayerTurn(FStatus.Caption);
    end);
end;

procedure TMainForm.EndGame(Win: Boolean);
begin
  G.Over := True;
  G.Phase := phOver;
  G.Busy := True;
  G.Reveal := True;
  Ini.WriteInteger('stats', 'games', Ini.ReadInteger('stats', 'games', 0) + 1);
  if Win then
    Ini.WriteInteger('stats', 'wins', Ini.ReadInteger('stats', 'wins', 0) + 1);
  Ini.UpdateFile;
  UpdateUI;
  if Win then
  begin
    Log(T('win'));
    SetStatus(T('win'));
  end
  else
  begin
    Log(T('lose'));
    SetStatus(T('lose'));
  end;
  FSched.After(EndMs[G.Opts.Speed], procedure begin PresentEnd(Win) end);
end;

procedure TMainForm.PresentEnd(Win: Boolean);
var
  Choice: TEndChoice;
begin
  Choice := ShowEnd(Self, Win, Ini.ReadInteger('stats', 'games', 0), Ini.ReadInteger('stats', 'wins', 0));
  case Choice of
    ecAgain:
      if Opts.Seed <> '' then NewGame(G.Seed + 1)
      else RandomSeedGame;
    ecOptions:
      if ShowSetup(Self) then
        if Opts.Seed <> '' then NewGame(StrToUInt(Opts.Seed))
        else RandomSeedGame;
  end;
end;

{ botões }

procedure TMainForm.NewClick(Sender: TObject);
begin
  if (G.Phase = phBattle) and not G.Over then
    if MessageDlg(T('confirmNew'), mtConfirmation, [mbOK, mbCancel], 0) <> mrOk then
      Exit;
  if ShowSetup(Self) then
    if Opts.Seed <> '' then NewGame(StrToUInt(Opts.Seed))
    else RandomSeedGame;
end;

procedure TMainForm.RulesClick(Sender: TObject);
begin
  ShowRules(Self);
end;

procedure TMainForm.SoundClick(Sender: TObject);
begin
  SoundEnable(not SoundEnabled);
  Ini.WriteBool('ui', 'sound', SoundEnabled);
  Ini.UpdateFile;
  if SoundEnabled then bSound.Caption := T('sound') + ' '#$2713
  else bSound.Caption := T('sound') + ' '#$2715;
end;

procedure TMainForm.ThemeClick(Sender: TObject);
begin
  Ini.WriteBool('ui', 'dark', not Theme.Dark);
  Ini.UpdateFile;
  ApplyTheme(not Theme.Dark);
end;

procedure TMainForm.ToggleTheme;
begin
  ThemeClick(nil);
end;

procedure TMainForm.SetLanguage(L: TLang);
begin
  FLang.ItemIndex := Ord(L);
  LangChange(nil);
end;

procedure TMainForm.LangChange(Sender: TObject);
begin
  uTexts.Lang := TLang(FLang.ItemIndex);
  Ini.WriteString('ui', 'lang', LangCode[uTexts.Lang]);
  Ini.UpdateFile;
  ApplyLang;
end;

procedure TMainForm.SalvoFireClick(Sender: TObject);
begin
  if (Length(G.Salvo) > 0) and not G.Busy then
    Volley(Copy(G.Salvo));
end;

procedure TMainForm.SalvoClearClick(Sender: TObject);
begin
  G.Salvo := nil;
  UpdateUI;
end;

procedure TMainForm.LogClick(Sender: TObject);
begin
  FLog.Visible := not FLog.Visible;
  Relayout;
end;

procedure TMainForm.FootClick(Sender: TObject);
var
  Url: string;
begin
  Url := 'https://giovanipm.github.io/projects.html';
  if uTexts.Lang <> lgPt then
    Url := Url + '#' + LangCode[uTexts.Lang];
  ShellExecute(Handle, 'open', PChar(Url), nil, nil, SW_SHOWNORMAL);
end;

procedure TMainForm.FormKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Shift * [ssCtrl, ssAlt] <> []) or (ActiveControl = FLang) then
    Exit;
  if (Key = Ord('R')) and (G.Phase = phPlace) then
  begin
    Key := 0;
    RotateClick(nil);
  end
  else if (Key = Ord('F')) and bSalvoFire.Visible and bSalvoFire.Enabled then
  begin
    Key := 0;
    SalvoFireClick(nil);
  end;
end;

end.
