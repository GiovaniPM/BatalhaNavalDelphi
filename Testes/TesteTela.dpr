program TesteTela;
// Dirige a janela principal e salva imagens das telas em Testes\telas.
// Atenção: grava opções e placar em %APPDATA%\BatalhaNaval.

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Winapi.Messages,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.ExtCtrls,
  Vcl.Imaging.pngimage,
  uTexts in '..\uTexts.pas',
  uEngine in '..\uEngine.pas',
  uGame in '..\uGame.pas',
  uDraw in '..\uDraw.pas',
  uSound in '..\uSound.pas',
  uControls in '..\uControls.pas',
  uBoard in '..\uBoard.pas',
  uDialogs in '..\uDialogs.pas',
  uMain in '..\uMain.pas';

type
  TGrabber = class
    Name: string;
    Timer: TTimer;
    procedure Grab(Sender: TObject);
    procedure Fail(Sender: TObject; E: Exception);
  end;

var
  Dir: string;
  Grabber: TGrabber;
  Report: TStringList;

procedure Save(F: TCustomForm; const Name: string);
var
  B: TBitmap;
  P: TPngImage;
  DC: HDC;
  P0: TPoint;
begin
  F.Update;
  if F <> MainForm then
  begin
    SetWindowPos(F.Handle, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE);
    F.Repaint;
    Sleep(200);
    Application.ProcessMessages;
  end;
  if F = MainForm then
    B := F.GetFormImage
  else
  begin
    // as janelas são lidas da tela: o PaintTo deixa o RichEdit em branco
    B := TBitmap.Create;
    B.SetSize(F.ClientWidth, F.ClientHeight);
    DC := GetDC(0);
    P0 := F.ClientToScreen(Point(0, 0));
    BitBlt(B.Canvas.Handle, 0, 0, B.Width, B.Height, DC, P0.X, P0.Y, SRCCOPY);
    ReleaseDC(0, DC);
  end;
  P := TPngImage.Create;
  P.Assign(B);
  P.SaveToFile(Dir + Name + '.png');
  P.Free;
  B.Free;
end;

procedure TGrabber.Grab(Sender: TObject);
begin
  if Screen.ActiveCustomForm = MainForm then
    Exit;
  Timer.Enabled := False;
  Save(Screen.ActiveCustomForm, Name);
  Screen.ActiveCustomForm.ModalResult := mrCancel;
end;

// qualquer exceção: registra e encerra, sem abrir janela de erro
procedure TGrabber.Fail(Sender: TObject; E: Exception);
begin
  Report.Add('EXCECAO ' + E.ClassName + ': ' + E.Message);
  Report.SaveToFile(Dir + 'relatorio.txt');
  Halt(2);
end;

procedure Dialog(const Name: string);
begin
  Grabber.Name := Name;
  Grabber.Timer.Enabled := True;
end;

// tempo médio para desenhar um tabuleiro
procedure Measure(const Name: string);
var
  A, B, F: Int64;
  I: Integer;
begin
  QueryPerformanceFrequency(F);
  QueryPerformanceCounter(A);
  for I := 1 to 20 do
    MainForm.Board(sdMe).Repaint;
  QueryPerformanceCounter(B);
  Report.Add(Format('%s: %.1f ms por quadro, %dx%d px, ppi %d', [Name, (B - A) * 1000 / F / 20,
    MainForm.Board(sdMe).Width, MainForm.Board(sdMe).Height, MainForm.CurrentPPI]));
  Report.SaveToFile(Dir + 'relatorio.txt');
end;

// cliques e teclas enviados como mensagens aos próprios controles
procedure Input;
var
  B: TBoardView;
  G1: TGrid;

  procedure Check(Ok: Boolean; const What: string);
  begin
    if Ok then Report.Add('ok     ' + What) else Report.Add('FALHOU ' + What);
  end;

  procedure Click(View: TBoardView; C: Integer);
  var
    FS, Cell: Double;
    P: LPARAM;
  begin
    FS := View.Height - View.HeightFor(0);
    Cell := (FS - 4) / 10.6;
    P := MakeLParam(Round((View.Width - FS) / 2 + Cell * 0.6 + (C mod 10 + 0.5) * Cell),
      Round(30 + Cell * 0.6 + (C div 10 + 0.5) * Cell));
    View.Perform(WM_LBUTTONDOWN, MK_LBUTTON, P);
    View.Perform(WM_LBUTTONUP, 0, P);
  end;

  procedure Key(W: TWinControl; K: Word);
  begin
    W.Perform(WM_KEYDOWN, K, 0);
    W.Perform(WM_KEYUP, K, 0);
  end;

begin
  B := MainForm.Board(sdMe);
  G1 := G.Grid[sdMe];
  Click(B, 0);
  Check((G1.Ships[0].X = 0) and (G1.Ships[0].Y = 0) and (G1.Ships[0].D = 0), 'clique posiciona o porta-avioes em A1');
  Key(B, Ord('R'));
  Check(G.Dir = 1, 'tecla R gira');
  Click(B, 10);
  Check(G1.Ships[1].X < 0, 'navio encostado e recusado');
  Click(B, 20);
  Check((G1.Ships[1].X = 0) and (G1.Ships[1].Y = 2) and (G1.Ships[1].D = 1), 'clique posiciona o encouracado em A3, vertical');
  Click(B, 20);
  Check(G1.Ships[1].X < 0, 'com outro navio selecionado, o clique retira o navio tocado, como no original');
  MainForm.NewGame(1234);
  B.Cur := 0;
  Key(B, VK_RIGHT);
  Key(B, VK_DOWN);
  Key(B, VK_RETURN);
  Check((G1 <> G.Grid[sdMe]) and (G.Grid[sdMe].Ships[0].X = 1) and (G.Grid[sdMe].Ships[0].Y = 1), 'setas e Enter posicionam em B2');
  MainForm.AutoPlace;
  MainForm.StartBattle;
  Click(MainForm.Board(sdFoe), 55);
  MainForm.Advance(1500);
  for var I := 0 to 99 do
    if G.Grid[sdFoe].Shot[I] <> 0 then
      Report.Add(Format('       tiro na casa %d (tiros=%d)', [I, G.St[sdMe].Shots]));
  Check((G.St[sdMe].Shots = 1) and (G.Grid[sdFoe].Shot[55] <> 0), 'clique atira em F6');
  MainForm.Advance(6000);
  Check(G.St[sdFoe].Shots >= 1, 'o inimigo responde');
  MainForm.NewGame(1234);
end;

procedure Run;
var
  C, Shots: Integer;
  Cine, Mid: Boolean;
begin
  MainForm.AskSetupOnShow := False;
  MainForm.Show;
  SoundEnable(False);
  for C := 0 to MainForm.ComponentCount - 1 do   // o teste avança o tempo sozinho
    if MainForm.Components[C] is TTimer then
      TTimer(MainForm.Components[C]).Enabled := False;
  Opts := Default(TOptions);
  Opts.Level := lvHard;
  Opts.First := ftMe;
  Opts.Speed := spNormal;
  MainForm.NewGame(1234);
  Application.ProcessMessages;
  MainForm.Advance(100);
  Save(MainForm, '1-posicionamento');
  Input;
  MainForm.AutoPlace;
  MainForm.StartBattle;
  Measure('batalha');
  Shots := 0;
  Cine := False;
  Mid := False;
  C := 0;
  while (G.Phase = phBattle) and (C < 100) do
  begin
    if (G.Turn = sdMe) and not G.Busy then
    begin
      MainForm.Shoot(C);
      Inc(C);
      Inc(Shots);
    end;
    MainForm.Advance(200);
    if MainForm.Board(sdFoe).InCinema and not Cine then
    begin
      MainForm.Advance(1200);
      Save(MainForm, '3-naufragio');
      Cine := True;
      Report.Add('naufragio salvo, tiro ' + IntToStr(C));
      Report.SaveToFile(Dir + 'relatorio.txt');
    end;
    if (Shots >= 25) and not Mid and (G.Turn = sdMe) and not G.Busy then
    begin
      Save(MainForm, '2-batalha');
      Mid := True;
    end;
    Application.ProcessMessages;
    Report.SaveToFile(Dir + 'relatorio.txt');
  end;
  Report.Add(Format('fim=%s tiros=%d/%d acertos=%d/%d naufragio=%s', [BoolToStr(G.Over, True),
    G.St[sdMe].Shots, G.St[sdFoe].Shots, G.St[sdMe].Hits, G.St[sdFoe].Hits, BoolToStr(Cine, True)]));
  Dialog('4-fim');
  MainForm.Advance(8000);
  MainForm.ToggleTheme;
  Opts.Mode := mdSalvo;
  Opts.BigFleet := True;
  MainForm.SetLanguage(lgIt);
  MainForm.NewGame(99);
  MainForm.AutoPlace;
  MainForm.StartBattle;
  MainForm.Shoot(11);
  MainForm.Shoot(22);
  MainForm.Shoot(33);
  MainForm.Advance(100);
  Save(MainForm, '5-salva-escuro');
  Dialog('6-opcoes');
  ShowSetup(MainForm);
  Dialog('7-regras');
  ShowRules(MainForm);
  Measure('salva italiano');
  // volta ao tema claro e ao português
  MainForm.ToggleTheme;
  MainForm.SetLanguage(lgPt);
end;

begin
  Dir := ExtractFilePath(ParamStr(0)) + 'telas\';
  ForceDirectories(Dir);
  Report := TStringList.Create;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Grabber := TGrabber.Create;
  Grabber.Timer := TTimer.Create(nil);
  Grabber.Timer.Enabled := False;
  Grabber.Timer.Interval := 400;
  Grabber.Timer.OnTimer := Grabber.Grab;
  Application.OnException := Grabber.Fail;
  try
    Run;
    Report.Add('ok');
  except
    on E: Exception do
      Report.Add(E.ClassName + ': ' + E.Message);
  end;
  Report.SaveToFile(Dir + 'relatorio.txt');
  FreeAndNil(MainForm);
end.
