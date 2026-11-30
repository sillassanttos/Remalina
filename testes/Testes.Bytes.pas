/// Apoio aos testes de comandos de impressora: bytes em hexadecimal e arquivos de referência.
unit Testes.Bytes;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils,
  DUnitX.TestFramework;

/// Bytes escritos em hexadecimal, separados por espaços. Em cada linha, o que vem depois de
/// ";" é comentário.
function LerHexa(const ATexto: string): TBytes;
/// Os bytes como "1B 40 ...".
function EmHexa(const ABytes: TBytes): string;
/// Compara com um arquivo de testes\referencias e mostra o primeiro byte diferente.
procedure ConferirReferencia(const ANome: string; const ABytes: TBytes);
/// Posição do trecho nos bytes, a partir de ADesde, ou -1.
function Procurar(const ABytes, ATrecho: TBytes; ADesde: Integer = 0): Integer;
/// Quantas vezes o trecho aparece, sem sobreposição.
function Vezes(const ABytes, ATrecho: TBytes): Integer;

implementation

function LerHexa(const ATexto: string): TBytes;
var
  Linhas: TStringList;
  Linha, Parte, Limpa: string;
  Quantidade: Integer;
begin
  Result := nil;
  Quantidade := 0;
  Linhas := TStringList.Create;
  try
    Linhas.Text := ATexto;
    for Linha in Linhas do
    begin
      Limpa := Linha;
      if Pos(';', Limpa) > 0 then
        Limpa := Copy(Limpa, 1, Pos(';', Limpa) - 1);
      for Parte in Limpa.Split([' ']) do
        if Parte <> '' then
        begin
          if Length(Parte) <> 2 then
            raise Exception.CreateFmt('Hexadecimal inválido: "%s".', [Parte]);
          SetLength(Result, Quantidade + 1);
          Result[Quantidade] := StrToInt('$' + Parte);
          Inc(Quantidade);
        end;
    end;
  finally
    Linhas.Free;
  end;
end;

function EmHexa(const ABytes: TBytes): string;
var
  Valor: Byte;
  Texto: TStringBuilder;
begin
  Texto := TStringBuilder.Create;
  try
    for Valor in ABytes do
      Texto.Append(IntToHex(Valor, 2)).Append(' ');
    Result := Texto.ToString.TrimRight;
  finally
    Texto.Free;
  end;
end;

procedure ConferirReferencia(const ANome: string; const ABytes: TBytes);
var
  Arquivo: string;
  Esperados: TBytes;
  I, Inicio: Integer;
begin
  // O programa de testes fica em bin\<plataforma>\<configuração>.
  Arquivo := ExpandFileName(TPath.Combine(ExtractFilePath(ParamStr(0)),
    '..\..\..\testes\referencias\' + ANome));
  Esperados := LerHexa(TFile.ReadAllText(Arquivo, TEncoding.UTF8));
  I := 0;
  while (I < Length(ABytes)) and (I < Length(Esperados)) and (ABytes[I] = Esperados[I]) do
    Inc(I);
  if (I = Length(ABytes)) and (I = Length(Esperados)) then
  begin
    Assert.Pass;
    Exit;
  end;
  Inicio := I - 8;
  if Inicio < 0 then
    Inicio := 0;
  Assert.Fail(Format('%s: diferença no byte %d (esperados %d, gerados %d).' + sLineBreak +
    'Esperado: %s' + sLineBreak + 'Gerado..: %s', [ANome, I, Length(Esperados), Length(ABytes),
    EmHexa(Copy(Esperados, Inicio, 24)), EmHexa(Copy(ABytes, Inicio, 24))]));
end;

function Procurar(const ABytes, ATrecho: TBytes; ADesde: Integer): Integer;
var
  I: Integer;
begin
  for I := ADesde to Length(ABytes) - Length(ATrecho) do
    if CompareMem(@ABytes[I], @ATrecho[0], Length(ATrecho)) then
      Exit(I);
  Result := -1;
end;

function Vezes(const ABytes, ATrecho: TBytes): Integer;
var
  Posicao: Integer;
begin
  Result := 0;
  Posicao := Procurar(ABytes, ATrecho);
  while Posicao >= 0 do
  begin
    Inc(Result);
    Posicao := Procurar(ABytes, ATrecho, Posicao + Length(ATrecho));
  end;
end;

end.
