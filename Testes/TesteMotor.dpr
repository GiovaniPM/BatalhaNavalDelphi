program TesteMotor;
// Joga partidas completas do computador e grava as jogadas, para comparar com o JavaScript.

uses
  System.SysUtils,
  System.Classes,
  uEngine in '..\uEngine.pas';

var
  Saida: TStringList;
  Seed, Parity, I, C: Integer;
  Level: TLevel;
  Touch, Big, Salvo: Boolean;
  Rng, Fx: TRng;
  Foe, Me: TGrid;
  Line: string;
  Cells: TCells;
begin
  Saida := TStringList.Create;
  for Seed := 1 to 60 do
    for Level := lvEasy to lvHard do
      for I := 0 to 7 do
      begin
        Touch := I and 1 <> 0;
        Big := I and 2 <> 0;
        Salvo := I and 4 <> 0;
        Rng.Seed(Seed * 7919);
        Fx.Seed(1);
        Foe := TGrid.Create(Big, Fx);
        Me := TGrid.Create(Big, Fx);
        Foe.RandomFleet(Rng, Touch);
        if Rng.Next < 0.5 then Parity := 0 else Parity := 1;
        Me.RandomFleet(Rng, Touch);
        Line := Format('%d %d %d:', [Seed, Ord(Level), I]);
        for C := 0 to 99 do
          Line := Line + Format('%d,%d;', [Foe.Occ[C], Me.Occ[C]]);
        while not Me.AllSunk do
        begin
          if Salvo then
            Cells := AiPick(Me, Level, Touch, Parity, 3, Rng)
          else
            Cells := AiPick(Me, Level, Touch, Parity, 1, Rng);
          if Length(Cells) = 0 then
            Break;
          for C in Cells do
          begin
            Me.Resolve(C);
            Line := Line + ' ' + IntToStr(C);
          end;
        end;
        if not Me.AllSunk then
          Line := Line + ' INCOMPLETA';
        Saida.Add(Line);
        Foe.Free;
        Me.Free;
      end;
  Saida.SaveToFile(ExtractFilePath(ParamStr(0)) + 'motor-delphi.txt');
  Saida.Free;
end.
