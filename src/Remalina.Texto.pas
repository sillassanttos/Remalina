/// Quebra de texto por palavra.
unit Remalina.Texto;

interface

uses
  System.SysUtils, System.Generics.Collections,
  Remalina.Tipos;

/// Divide o texto em linhas de no máximo ALargura caracteres, sem partir palavras. Só uma
/// palavra maior que a linha é partida. Quebras de linha do texto são mantidas; espaços
/// repetidos e os do começo das linhas são descartados. Linhas vazias no fim não contam.
function QuebrarPorPalavra(const ATexto: string; ALargura: Integer): TArray<string>;

implementation

function QuebrarPorPalavra(const ATexto: string; ALargura: Integer): TArray<string>;
var
  Linhas: TList<string>;

  procedure QuebrarTrecho(const ATrecho: string);
  var
    Palavra, Resto, Atual: string;
  begin
    Atual := '';
    for Palavra in ATrecho.Split([' ', #9]) do
    begin
      if Palavra = '' then
        Continue;
      if (Atual <> '') and (Length(Atual) + 1 + Length(Palavra) <= ALargura) then
      begin
        Atual := Atual + ' ' + Palavra;
        Continue;
      end;
      if Atual <> '' then
        Linhas.Add(Atual);
      Resto := Palavra;
      while Length(Resto) > ALargura do
      begin
        Linhas.Add(Copy(Resto, 1, ALargura));
        Delete(Resto, 1, ALargura);
      end;
      Atual := Resto;
    end;
    // Um trecho sem palavras vira uma linha em branco.
    Linhas.Add(Atual);
  end;

var
  Trecho: string;
begin
  if ALargura < 1 then
    raise ERemalina.Create('A linha precisa ter pelo menos um caractere.');

  Linhas := TList<string>.Create;
  try
    for Trecho in ATexto.Replace(#13#10, #10).Replace(#13, #10).Split([#10]) do
      QuebrarTrecho(Trecho);
    while (Linhas.Count > 0) and (Linhas.Last = '') do
      Linhas.Delete(Linhas.Count - 1);
    Result := Linhas.ToArray;
  finally
    Linhas.Free;
  end;
end;

end.
