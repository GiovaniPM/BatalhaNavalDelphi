unit uDialogs;
// Janelas de nova partida, regras e fim de jogo (criadas em código).

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math, Vcl.Forms, Vcl.Controls,
  Vcl.StdCtrls, Vcl.ComCtrls, Vcl.Graphics, uEngine, uGame, uDraw, uTexts;

type
  TEndChoice = (ecView, ecOptions, ecAgain);

// True se a pessoa escolheu Começar; as opções ficam gravadas em uGame.Opts
function ShowSetup(Owner: TForm): Boolean;
procedure ShowRules(Owner: TForm);
function ShowEnd(Owner: TForm; Win: Boolean; Games, Wins: Integer): TEndChoice;
function Percent(Hits, Shots: Integer): string;

implementation

uses
  uControls;

function NewDialog(Owner: TForm; const Title: string; W, H: Integer): TForm;
begin
  Result := TForm.CreateNew(Owner);
  Result.Caption := Title;
  Result.BorderStyle := bsDialog;
  Result.Position := poOwnerFormCenter;
  Result.Font.Name := 'Segoe UI';
  Result.Font.Size := 10;
  Result.Color := TC(Theme.Surface);
  Result.Font.Color := TC(Theme.Ink);
  Result.ClientWidth := Owner.ScaleValue(W);
  Result.ClientHeight := Owner.ScaleValue(H);
  Result.PopupParent := Owner;
end;

function Lbl(F: TForm; const Text: string; X, Y, W, H: Integer): TLabel;
var
  O: TForm;
begin
  O := TForm(F.Owner);
  Result := TLabel.Create(F);
  Result.Parent := F;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.ShowAccelChar := False;
  Result.Transparent := True;
  Result.SetBounds(O.ScaleValue(X), O.ScaleValue(Y), O.ScaleValue(W), O.ScaleValue(H));
  Result.Caption := Text;
end;

function Btn(F: TForm; const Text: string; Kind: TButtonKind; Modal: Integer; X, Y, W: Integer): TFlatButton;
var
  O: TForm;
  B: TButton;
begin
  O := TForm(F.Owner);
  Result := TFlatButton.Create(F);
  Result.Parent := F;
  Result.SetBounds(O.ScaleValue(X), O.ScaleValue(Y), O.ScaleValue(W), O.ScaleValue(40));
  Result.Caption := Text;
  Result.Setup(Kind);
  // botão invisível que faz o papel de Enter (principal) e Esc (cancelar)
  if (Kind = bkPrimary) or (Modal = mrCancel) then
  begin
    B := TButton.Create(F);
    B.Parent := F;
    B.SetBounds(-500, -500, 10, 10);
    B.TabStop := False;
    B.ModalResult := Modal;
    B.Default := Kind = bkPrimary;
    B.Cancel := Modal = mrCancel;
    Result.OnClick := B.OnClick;
  end;
  Result.Tag := Modal;
end;

type
  TCloser = class(TComponent)
    procedure Click(Sender: TObject);
  end;

procedure TCloser.Click(Sender: TObject);
begin
  TForm(Owner).ModalResult := TControl(Sender).Tag;
end;

procedure Wire(F: TForm; B: TFlatButton);
var
  C: TCloser;
begin
  C := TCloser.Create(F);
  B.OnClick := C.Click;
end;

function ShowSetup(Owner: TForm): Boolean;
var
  F: TForm;
  Combos: array[0..5] of TComboBox;
  Edit: TEdit;
  Start, Cancel: TFlatButton;
  S, Digits: string;
  C: Char;

  procedure Combo(I: Integer; const Key: string; const Items: array of string; Index: Integer);
  var
    X, Y, K: Integer;
  begin
    X := 16 + (I mod 2) * 272;
    Y := 14 + (I div 2) * 62;
    Lbl(F, T(Key), X, Y, 256, 20);
    Combos[I] := TComboBox.Create(F);
    Combos[I].Parent := F;
    Combos[I].Style := csDropDownList;
    Combos[I].SetBounds(Owner.ScaleValue(X), Owner.ScaleValue(Y + 22), Owner.ScaleValue(256), Owner.ScaleValue(28));
    Combos[I].Color := TC(Theme.Surface);
    for K := 0 to High(Items) do
      Combos[I].Items.Add(T(Items[K]));
    Combos[I].ItemIndex := Index;
  end;

begin
  F := NewDialog(Owner, T('setupTitle'), 560, 350);
  try
    Combo(0, 'level', ['lvEasy', 'lvNormal', 'lvHard'], Ord(Opts.Level));
    Combo(1, 'mode', ['mdClassic', 'mdExtra', 'mdSalvo'], Ord(Opts.Mode));
    Combo(2, 'fleet', ['flClassic', 'flBig'], Ord(Opts.BigFleet));
    Combo(3, 'touch', ['tcNo', 'tcYes'], Ord(Opts.Touch));
    Combo(4, 'first', ['ftMe', 'ftFoe', 'ftRand'], Ord(Opts.First));
    Combo(5, 'speed', ['spNormal', 'spFast', 'spOff'], Ord(Opts.Speed));
    Lbl(F, T('seed'), 16, 200, 528, 20);
    Edit := TEdit.Create(F);
    Edit.Parent := F;
    Edit.SetBounds(Owner.ScaleValue(16), Owner.ScaleValue(222), Owner.ScaleValue(528), Owner.ScaleValue(28));
    Edit.MaxLength := 10;
    Edit.Color := TC(Theme.Surface);
    Edit.Text := Opts.Seed;
    Lbl(F, T('seedHint'), 16, 254, 528, 40).Font.Color := TC(Theme.Muted);
    Cancel := Btn(F, T('cancel'), bkNormal, mrCancel, 270, 298, 120);
    Start := Btn(F, T('start'), bkPrimary, mrOk, 400, 298, 144);
    Wire(F, Cancel);
    Wire(F, Start);
    F.ActiveControl := Start;
    Result := F.ShowModal = mrOk;
    if not Result then
      Exit;
    Opts.Level := TLevel(Combos[0].ItemIndex);
    Opts.Mode := TMode(Combos[1].ItemIndex);
    Opts.BigFleet := Combos[2].ItemIndex = 1;
    Opts.Touch := Combos[3].ItemIndex = 1;
    Opts.First := TFirst(Combos[4].ItemIndex);
    Opts.Speed := TSpeed(Combos[5].ItemIndex);
    // primeiro grupo de dígitos, até 9
    S := Edit.Text;
    Digits := '';
    for C in S do
      if CharInSet(C, ['0'..'9']) then
        Digits := Digits + C
      else if Digits <> '' then
        Break;
    Opts.Seed := Copy(Digits, 1, 9);
    SaveOptions;
  finally
    F.Free;
  end;
end;

procedure ShowRules(Owner: TForm);
var
  F: TForm;
  R: TRichEdit;
  Line, S: string;
  CloseBtn: TFlatButton;

  procedure Add(const Text: string; Style: TFontStyles; Size, Indent: Integer);
  begin
    R.SelStart := R.GetTextLen;
    R.SelAttributes.Style := Style;
    R.SelAttributes.Size := Size;
    R.SelAttributes.Color := TC(Theme.Ink);
    R.Paragraph.LeftIndent := Indent;
    R.Paragraph.TabCount := 3;
    R.Paragraph.Tab[0] := 170;
    R.Paragraph.Tab[1] := 240;
    R.Paragraph.Tab[2] := 310;
    R.SelText := Text + #13#10;
  end;

begin
  F := NewDialog(Owner, T('rulesTitle'), 600, 600);
  try
    R := TRichEdit.Create(F);
    R.Parent := F;
    R.SetBounds(Owner.ScaleValue(16), Owner.ScaleValue(16), Owner.ScaleValue(568), Owner.ScaleValue(520));
    R.BorderStyle := bsNone;
    R.ReadOnly := True;
    R.ScrollBars := ssVertical;
    R.Color := TC(Theme.Surface);
    S := T('rulesBody');
    for Line in S.Split([#10]) do
      if Line.StartsWith('#') then Add(Line.Substring(1), [fsBold], 12, 0)
      else if Line.StartsWith('*') then Add(#$2022' ' + Line.Substring(1), [], 10, 10)
      else if Line.StartsWith('|') then Add(Line.Substring(1), [], 10, 4)
      else Add(Line, [], 10, 0);
    R.SelStart := 0;
    CloseBtn := Btn(F, T('close'), bkPrimary, mrCancel, 464, 548, 120);
    Wire(F, CloseBtn);
    F.ActiveControl := CloseBtn;
    F.ShowModal;
  finally
    F.Free;
  end;
end;

function Percent(Hits, Shots: Integer): string;
begin
  if Shots = 0 then
    Exit(#$2014);
  Result := IntToStr(Round(Hits / Shots * 100)) + '%';
end;

function ShowEnd(Owner: TForm; Win: Boolean; Games, Wins: Integer): TEndChoice;
const
  LevelKey: array[TLevel] of string = ('lvEasy', 'lvNormal', 'lvHard');
  Who: array[TSide] of string = ('you', 'enemy');
var
  F: TForm;
  L: TLabel;
  Side: TSide;
  Y: Integer;
  View, Options, Again: TFlatButton;
  Title, Body: string;

  procedure Row(const A, B, C, D: string; AY: Integer; Bold: Boolean);
  var
    Cells: array[0..3] of TLabel;
    I: Integer;
  begin
    Cells[0] := Lbl(F, A, 16, AY, 180, 22);
    Cells[1] := Lbl(F, B, 196, AY, 80, 22);
    Cells[2] := Lbl(F, C, 286, AY, 80, 22);
    Cells[3] := Lbl(F, D, 376, AY, 100, 22);
    for I := 0 to 3 do
    begin
      if I > 0 then
        Cells[I].Alignment := taRightJustify;
      if Bold then
        Cells[I].Font.Style := [fsBold];
    end;
  end;

begin
  if Win then
  begin
    Title := T('win');
    Body := T('winText', [IntToStr(G.St[sdMe].Shots), IntToStr(G.Turns)]);
  end
  else
  begin
    Title := T('lose');
    Body := T('loseText', [IntToStr(G.Grid[sdFoe].Afloat)]);
  end;
  F := NewDialog(Owner, Title, 500, 320);
  try
    if Win then L := Lbl(F, #$2714' ' + Title, 16, 10, 468, 44)
    else L := Lbl(F, #$2716' ' + Title, 16, 10, 468, 44);
    L.Alignment := taCenter;
    L.Font.Size := 20;
    if Win then L.Font.Color := TC(Theme.GoldInk) else L.Font.Color := TC(Theme.Bad);
    Lbl(F, Body, 16, 62, 468, 60);
    Row('', T('shots'), T('hits'), T('accuracy'), 128, True);
    Y := 154;
    for Side := Low(TSide) to High(TSide) do
    begin
      Row(T(Who[Side]), IntToStr(G.St[Side].Shots), IntToStr(G.St[Side].Hits),
        Percent(G.St[Side].Hits, G.St[Side].Shots), Y, False);
      Inc(Y, 26);
    end;
    L := Lbl(F, T('endMeta', [UIntToStr(G.Seed), T(LevelKey[G.Opts.Level]), IntToStr(Games), IntToStr(Wins)]),
      16, 214, 468, 40);
    L.Font.Color := TC(Theme.Muted);
    L.Font.Size := 9;
    View := Btn(F, T('viewBoard'), bkNormal, mrCancel, 16, 264, 160);
    Options := Btn(F, T('options'), bkNormal, mrNo, 186, 264, 130);
    Again := Btn(F, T('again'), bkPrimary, mrOk, 326, 264, 158);
    Wire(F, View);
    Wire(F, Options);
    Wire(F, Again);
    F.ActiveControl := Again;
    case F.ShowModal of
      mrOk: Result := ecAgain;
      mrNo: Result := ecOptions;
    else
      Result := ecView;
    end;
  finally
    F.Free;
  end;
end;

end.
