program BatalhaNaval;

uses
  System.SysUtils,
  Vcl.Forms,
  uTexts in 'uTexts.pas',
  uEngine in 'uEngine.pas',
  uGame in 'uGame.pas',
  uDraw in 'uDraw.pas',
  uSound in 'uSound.pas',
  uControls in 'uControls.pas',
  uBoard in 'uBoard.pas',
  uDialogs in 'uDialogs.pas',
  uMain in 'uMain.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  // a janela é montada em código, sem .dfm
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
  // libera a janela antes de o GDI+ ser encerrado nas finalizações
  FreeAndNil(MainForm);
end.
