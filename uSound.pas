unit uSound;
// Sons sintetizados em memória (como o WebAudio do original) e misturados via waveOut.

interface

type
  TSoundKind = (skCannonNear, skCannonFar, skWhistle, skSplash, skBoom, skBigBoom, skSink, skPing,
    skCreak, skGroan, skMega, skImplode, skClank);

procedure SoundPlay(Kind: TSoundKind; Ms: Integer = 0);
procedure SoundEnable(Value: Boolean);
function SoundEnabled: Boolean;

implementation

uses
  Winapi.Windows, Winapi.MMSystem, System.Classes, System.SysUtils, System.Math,
  System.SyncObjs, System.Generics.Collections;

const
  Rate = 22050;
  BufSamples = 512;
  BufCount = 4;

type
  TSamples = TArray<Single>;

  TVoice = class
    Data: TSamples;
    Pos: Integer;
  end;

  TFilter = (flLow, flHigh, flBand);
  TWave = (wvSine, wvTriangle, wvSaw, wvSquare);

  TMixer = class(TThread)
  private
    FOut: HWAVEOUT;
    FHdr: array[0..BufCount - 1] of TWaveHdr;
    FBuf: array[0..BufCount - 1] of array[0..BufSamples - 1] of SmallInt;
    FAmb: TSamples;
    FAmbPos: Int64;
    FOk: Boolean;
    procedure Fill(I: Integer);
  protected
    procedure Execute; override;
  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  Lock: TCriticalSection;
  Voices: TObjectList<TVoice>;
  Mixer: TMixer;
  Noise: TSamples;
  Enabled: Boolean = True;

// envelope exponencial: sobe em A segundos até Peak e cai em Dec segundos
function Env(T, A, Peak, Dec: Double): Double;
begin
  if T < A then
    Result := 0.0001 * Power(Peak / 0.0001, T / A)
  else if T < A + Dec then
    Result := Peak * Power(0.0001 / Peak, (T - A) / Dec)
  else
    Result := 0;
end;

procedure Ensure(var S: TSamples; Len: Integer);
begin
  if Length(S) < Len then
    SetLength(S, Len);
end;

procedure NoiseHit(var S: TSamples; Kind: TFilter; F0, F1, Peak, Dec: Double; Q: Double = 0.7; Delay: Double = 0);
var
  I, N0, Len, P: Integer;
  T, F, W, Alpha, Cs, B0, B1, B2, A0, A1, A2, X, Y, X1, X2, Y1, Y2: Double;
begin
  N0 := Round(Delay * Rate);
  Len := Round((Dec + 0.1) * Rate);
  Ensure(S, N0 + Len);
  P := Random(Length(Noise));
  X1 := 0; X2 := 0; Y1 := 0; Y2 := 0;
  B0 := 0; B1 := 0; B2 := 0; A0 := 1; A1 := 0; A2 := 0;
  for I := 0 to Len - 1 do
  begin
    T := I / Rate;
    if I and 31 = 0 then
    begin
      F := F0 * Power(F1 / F0, Min(1, T / Dec));
      W := 2 * Pi * Min(F, Rate * 0.45) / Rate;
      Alpha := Sin(W) / (2 * Q);
      Cs := Cos(W);
      case Kind of
        flLow: begin B0 := (1 - Cs) / 2; B1 := 1 - Cs; B2 := B0; end;
        flHigh: begin B0 := (1 + Cs) / 2; B1 := -(1 + Cs); B2 := B0; end;
      else
        begin B0 := Alpha; B1 := 0; B2 := -Alpha; end;
      end;
      A0 := 1 + Alpha; A1 := -2 * Cs; A2 := 1 - Alpha;
    end;
    X := Noise[(P + I) mod Length(Noise)];
    Y := (B0 * X + B1 * X1 + B2 * X2 - A1 * Y1 - A2 * Y2) / A0;
    X2 := X1; X1 := X; Y2 := Y1; Y1 := Y;
    S[N0 + I] := S[N0 + I] + Y * Env(T, 0.008, Peak, Dec);
  end;
end;

procedure Tone(var S: TSamples; Wave: TWave; F0, F1, Peak, A, Dec: Double; Delay: Double = 0);
var
  I, N0, Len: Integer;
  T, F, Ph, V: Double;
begin
  N0 := Round(Delay * Rate);
  Len := Round((A + Dec + 0.05) * Rate);
  Ensure(S, N0 + Len);
  Ph := 0;
  for I := 0 to Len - 1 do
  begin
    T := I / Rate;
    F := F0 * Power(F1 / F0, Min(1, T / (A + Dec)));
    Ph := Frac(Ph + F / Rate);
    case Wave of
      wvSine: V := Sin(2 * Pi * Ph);
      wvTriangle: V := 4 * Abs(Ph - 0.5) - 1;
      wvSaw: V := 2 * Ph - 1;
    else
      if Ph < 0.5 then V := 1 else V := -1;
    end;
    S[N0 + I] := S[N0 + I] + V * Env(T, A, Peak, Dec);
  end;
end;

procedure Build(var S: TSamples; Kind: TSoundKind; Ms: Integer);
var
  I: Integer;
  V: Double;
begin
  case Kind of
    skCannonNear, skCannonFar:
      begin
        if Kind = skCannonNear then V := 1 else V := 0.35;
        NoiseHit(S, flLow, 1400, 120, 0.9 * V, 0.7);
        Tone(S, wvSine, 90, 35, 0.8 * V, 0.005, 0.5);
      end;
    skWhistle:
      if Ms >= 150 then
        Tone(S, wvTriangle, 1700, 520, 0.035, Ms / 1000 * 0.3, Ms / 1000 * 0.7);
    skSplash:
      begin
        NoiseHit(S, flBand, 1600, 500, 0.55, 0.55, 0.9);
        NoiseHit(S, flHigh, 3000, 2000, 0.12, 0.35);
      end;
    skBoom:
      begin
        NoiseHit(S, flLow, 2200, 90, 0.85, 1.1);
        Tone(S, wvSine, 70, 28, 0.8, 0.005, 0.8);
      end;
    skBigBoom:
      begin
        NoiseHit(S, flLow, 2200, 90, 1, 1.8);
        Tone(S, wvSine, 70, 28, 1, 0.005, 1.4);
      end;
    skSink:
      begin
        Tone(S, wvSaw, 62, 26, 0.08, 0.3, 2.6);
        NoiseHit(S, flLow, 500, 80, 0.4, 3);
      end;
    skPing: Tone(S, wvSine, 1180, 1150, 0.09, 0.01, 1.1);
    skCreak:
      begin
        Tone(S, wvSaw, 95, 68, 0.05, 0.15, 0.6);
        Tone(S, wvSaw, 112, 52, 0.05, 0.1, 1.0, 0.8);
        NoiseHit(S, flBand, 900, 300, 0.14, 1.3, 3);
      end;
    skGroan:
      begin
        Tone(S, wvSaw, 72, 36, 0.09, 0.4, 2.6);
        NoiseHit(S, flLow, 420, 80, 0.32, 2.8);
      end;
    skMega:
      begin
        Build(S, skBigBoom, 0);
        NoiseHit(S, flLow, 3200, 55, 1, 3.4);
        Tone(S, wvSine, 50, 17, 1, 0.01, 3.2);
      end;
    skImplode:
      begin
        Tone(S, wvSine, 130, 24, 1, 0.004, 0.55);
        NoiseHit(S, flLow, 650, 70, 0.7, 1.5);
        for I := 0 to 11 do
          Tone(S, wvSine, 280 + Random * 500, 900 + Random * 700, 0.045, 0.005, 0.08,
            0.28 + I * 0.085 + Random * 0.06);
      end;
    skClank:
      begin
        Tone(S, wvSquare, 220, 140, 0.05, 0.003, 0.12);
        NoiseHit(S, flBand, 2500, 1800, 0.08, 0.08, 4);
      end;
  end;
end;

{ TMixer }

constructor TMixer.Create;
var
  Fmt: TWaveFormatEx;
  I: Integer;
  Y, A: Double;
begin
  // ruído grave do mar (laço)
  SetLength(FAmb, Rate * 2);
  Y := 0;
  A := 1 - Exp(-2 * Pi * 380 / Rate);
  for I := 0 to High(FAmb) do
  begin
    Y := Y + A * (Noise[I mod Length(Noise)] - Y);
    FAmb[I] := Y;
  end;
  FillChar(Fmt, SizeOf(Fmt), 0);
  Fmt.wFormatTag := WAVE_FORMAT_PCM;
  Fmt.nChannels := 1;
  Fmt.nSamplesPerSec := Rate;
  Fmt.wBitsPerSample := 16;
  Fmt.nBlockAlign := 2;
  Fmt.nAvgBytesPerSec := Rate * 2;
  FOk := waveOutOpen(@FOut, WAVE_MAPPER, @Fmt, 0, 0, CALLBACK_NULL) = MMSYSERR_NOERROR;
  inherited Create(False);
end;

destructor TMixer.Destroy;
begin
  Terminate;
  WaitFor;
  inherited;
end;

procedure TMixer.Fill(I: Integer);
var
  K, V: Integer;
  Acc: array[0..BufSamples - 1] of Double;
  Vc: TVoice;
  G: Double;
begin
  for K := 0 to BufSamples - 1 do
  begin
    G := 0.05 + 0.035 * Sin(2 * Pi * 0.11 * (FAmbPos / Rate));
    Acc[K] := FAmb[FAmbPos mod Length(FAmb)] * G;
    Inc(FAmbPos);
  end;
  Lock.Enter;
  try
    for V := Voices.Count - 1 downto 0 do
    begin
      Vc := Voices[V];
      for K := 0 to BufSamples - 1 do
      begin
        if Vc.Pos >= Length(Vc.Data) then
          Break;
        Acc[K] := Acc[K] + Vc.Data[Vc.Pos];
        Inc(Vc.Pos);
      end;
      if Vc.Pos >= Length(Vc.Data) then
        Voices.Delete(V);
    end;
  finally
    Lock.Leave;
  end;
  for K := 0 to BufSamples - 1 do
    FBuf[I][K] := Round(EnsureRange(Acc[K] * 0.7, -1, 1) * 32000);
end;

procedure TMixer.Execute;
var
  I: Integer;
begin
  if not FOk then
    Exit;
  for I := 0 to BufCount - 1 do
  begin
    FillChar(FHdr[I], SizeOf(TWaveHdr), 0);
    FHdr[I].lpData := PAnsiChar(@FBuf[I][0]);
    FHdr[I].dwBufferLength := BufSamples * 2;
    waveOutPrepareHeader(FOut, @FHdr[I], SizeOf(TWaveHdr));
    FHdr[I].dwFlags := FHdr[I].dwFlags or WHDR_DONE;
  end;
  while not Terminated do
  begin
    if Enabled then
      for I := 0 to BufCount - 1 do
        if FHdr[I].dwFlags and WHDR_DONE <> 0 then
        begin
          Fill(I);
          waveOutWrite(FOut, @FHdr[I], SizeOf(TWaveHdr));
        end;
    Sleep(5);
  end;
  waveOutReset(FOut);
  for I := 0 to BufCount - 1 do
    waveOutUnprepareHeader(FOut, @FHdr[I], SizeOf(TWaveHdr));
  waveOutClose(FOut);
end;

procedure SoundPlay(Kind: TSoundKind; Ms: Integer);
var
  V: TVoice;
begin
  if not Enabled then
    Exit;
  if Mixer = nil then
    Mixer := TMixer.Create;
  V := TVoice.Create;
  Build(V.Data, Kind, Ms);
  Lock.Enter;
  try
    Voices.Add(V);
  finally
    Lock.Leave;
  end;
end;

procedure SoundEnable(Value: Boolean);
begin
  Enabled := Value;
  if not Value then
  begin
    Lock.Enter;
    try
      Voices.Clear;
    finally
      Lock.Leave;
    end;
  end
  else if Mixer = nil then
    Mixer := TMixer.Create;
end;

function SoundEnabled: Boolean;
begin
  Result := Enabled;
end;

procedure InitNoise;
var
  I: Integer;
begin
  SetLength(Noise, Rate * 2);
  for I := 0 to High(Noise) do
    Noise[I] := Random * 2 - 1;
end;

initialization
  Lock := TCriticalSection.Create;
  Voices := TObjectList<TVoice>.Create(True);
  InitNoise;

finalization
  FreeAndNil(Mixer);
  Voices.Free;
  Lock.Free;

end.
