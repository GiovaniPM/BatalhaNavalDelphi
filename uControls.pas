unit uControls;
// Botão desenhado, para acompanhar os temas claro e escuro.

interface

uses
  Winapi.Windows, Winapi.Messages, Winapi.GDIPAPI, Winapi.GDIPOBJ,
  System.Classes, System.Math, Vcl.Controls, uDraw;

type
  TButtonKind = (bkNormal, bkPrimary, bkFire, bkShip, bkChip);

  TFlatButton = class(TCustomControl)
  private
    FKind: TButtonKind;
    FChecked, FDone, FHot: Boolean;
    FCells: Integer;
    procedure CMEnabledChanged(var Msg: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Msg: TMessage); message CM_TEXTCHANGED;
    procedure CMMouseEnter(var Msg: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Msg: TMessage); message CM_MOUSELEAVE;
    procedure CMWantSpecialKey(var Msg: TCMWantSpecialKey); message CM_WANTSPECIALKEY;
  protected
    procedure Paint; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    ChipColor, ChipBack: Cardinal;
    constructor Create(AOwner: TComponent); override;
    procedure Setup(AKind: TButtonKind; AChecked: Boolean = False; ADone: Boolean = False; ACells: Integer = 0);
    function IdealWidth: Integer;
    property Caption;
    property OnClick;
  end;

implementation

constructor TFlatButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := [csCaptureMouse, csClickEvents, csOpaque];
  TabStop := True;
  Width := 100;
  Height := 40;
end;

procedure TFlatButton.Setup(AKind: TButtonKind; AChecked, ADone: Boolean; ACells: Integer);
begin
  FKind := AKind;
  FChecked := AChecked;
  FDone := ADone;
  FCells := ACells;
  TabStop := AKind <> bkChip;
  Invalidate;
end;

function TFlatButton.IdealWidth: Integer;
var
  Gr: TGPGraphics;
  DC: HDC;
  W: Single;
begin
  DC := GetDC(0);
  Gr := TGPGraphics.Create(DC);
  W := TextW(Gr, Caption, 14, FKind in [bkPrimary, bkFire]);
  Gr.Free;
  ReleaseDC(0, DC);
  Result := Round((W + 24) * CurrentPPI / 96);
end;

procedure TFlatButton.Paint;
var
  Gr: TGPGraphics;
  P: TGPGraphicsPath;
  K, W, H, X: Single;
  Back, Border, Fore: ARGB;
  I: Integer;
begin
  Gr := TGPGraphics.Create(Canvas.Handle);
  K := CurrentPPI / 96;
  Gr.ScaleTransform(K, K);
  Gr.SetSmoothingMode(SmoothingModeAntiAlias);
  Gr.SetTextRenderingHint(TextRenderingHintAntiAlias);
  W := Width / K;
  H := Height / K;
  Gr.Clear(Theme.Bg);
  Back := Theme.Surface;
  Border := Theme.Line;
  Fore := Theme.Ink;
  case FKind of
    bkPrimary: begin Back := Theme.Accent; Border := Theme.Accent; Fore := Theme.AccentInk; end;
    bkFire:
      begin
        Back := Theme.Bad; Border := Theme.Bad;
        if Theme.Dark then Fore := $FF2A0D0D else Fore := $FFFFFFFF;
      end;
    bkShip:
      if FChecked then begin Back := Theme.GoldSoft; Border := Theme.Gold; end
      else Back := Theme.Surface2;
    bkChip: begin Back := ChipBack; Border := ChipBack; Fore := ChipColor; end;
  end;
  if (FHot and Enabled and (FKind in [bkNormal, bkShip])) then
    Border := Theme.Accent;
  if not Enabled then
    GAlpha := 0.45;
  if FKind = bkChip then
    P := RoundRect(1, 1, W - 2, H - 2, H / 2)
  else
    P := RoundRect(1.5, 1.5, W - 3, H - 3, 10);
  FillPath(Gr, P, Back);
  StrokePath(Gr, P, Border, IfThen(FKind = bkShip, 2, 1));
  if Focused then
    StrokePath(Gr, P, Theme.Gold, 3);
  P.Free;
  if FKind = bkShip then
  begin
    TextOut(Gr, Caption, 10, H / 2 - 7, 12, Fore, False, StringAlignmentNear);
    X := 10;
    for I := 0 to FCells - 1 do
    begin
      if FDone then FillR(Gr, X, H / 2 + 5, 12, 9, Theme.Accent)
      else FillR(Gr, X, H / 2 + 5, 12, 9, $FF7F8A92);
      X := X + 14;
    end;
  end
  else
    TextOut(Gr, Caption, W / 2, H / 2, IfThen(FKind = bkChip, 11.5, 14), Fore,
      FKind in [bkPrimary, bkFire, bkChip]);
  GAlpha := 1;
  Gr.Free;
end;

procedure TFlatButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_RETURN) or (Key = VK_SPACE) then
  begin
    Key := 0;
    if Enabled then
      Click;
  end;
end;

procedure TFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if (FKind <> bkChip) and CanFocus then
    SetFocus;
end;

procedure TFlatButton.DoEnter;
begin
  inherited;
  Invalidate;
end;

procedure TFlatButton.DoExit;
begin
  inherited;
  Invalidate;
end;

procedure TFlatButton.CMEnabledChanged(var Msg: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TFlatButton.CMTextChanged(var Msg: TMessage);
begin
  inherited;
  Invalidate;
end;

// Enter no botão focado aciona ele, não o botão padrão da janela
procedure TFlatButton.CMWantSpecialKey(var Msg: TCMWantSpecialKey);
begin
  inherited;
  if Msg.CharCode = VK_RETURN then
    Msg.Result := 1;
end;

procedure TFlatButton.CMMouseEnter(var Msg: TMessage);
begin
  inherited;
  FHot := True;
  Invalidate;
end;

procedure TFlatButton.CMMouseLeave(var Msg: TMessage);
begin
  inherited;
  FHot := False;
  Invalidate;
end;

end.
