/// Apoio comum aos documentos fiscais eletrônicos (DF-e): leitura do XML e formatação dos
/// campos para os documentos auxiliares. Não assina, não transmite e não consulta nada.
/// Não depende de VCL nem de Windows: o XML é lido com o OmniXML, que vem na RTL.
unit Remalina.DFe;

interface

uses
  System.SysUtils, System.Math, System.DateUtils, System.Generics.Collections,
  Xml.xmldom, Xml.XMLIntf, Xml.XMLDoc, Xml.omnixmldom,
  Remalina.Tipos;

type
  /// Data e hora como no XML: o horário escrito e a diferença dele para o UTC.
  TDataHoraDFe = record
    Horario: TDateTime;
    /// Em minutos: -180 para -03:00.
    Deslocamento: Integer;
    /// O mesmo instante em outro fuso.
    function NoFuso(ADeslocamento: Integer): TDateTime;
  end;

/// O texto de um XML em UTF-8, como os dos DF-e. Outra codificação gera erro.
function DecodificarXMLDFe(const ADados: TBytes): string;
/// Carrega o XML. Documentos com DOCTYPE são recusados.
function CarregarXMLDFe(const ATexto: string): IXMLDocument;

/// O primeiro elemento do caminho ("emit/enderEmit"), ou nil. Os prefixos são ignorados.
function ElementoDFe(const ANo: IXMLNode; const ACaminho: string): IXMLNode;
/// Todos os elementos filhos com este nome.
function ElementosDFe(const ANo: IXMLNode; const ANome: string): TArray<IXMLNode>;
/// O texto do elemento do caminho (com o caminho vazio, o do próprio elemento), sem espaços
/// nas pontas; vazio se ele não existir.
function TextoDFe(const ANo: IXMLNode; const ACaminho: string): string;
/// Como TextoDFe, mas gera erro se o texto estiver vazio.
function CampoDFe(const ANo: IXMLNode; const ACaminho: string): string;
/// O nome do elemento sem o prefixo.
function NomeDFe(const ANo: IXMLNode): string;

/// Número do XML ("1234.50") convertido para contas. Gera erro se não for um número.
function ValorDFe(const ATexto: string): Currency;
/// Número do XML no formato brasileiro, sem arredondar: os zeros além de ACasasMinimas são
/// retirados e o ponto separa os milhares. "1234.5000" com 2 casas vira "1.234,50".
function FormatarDecimalDFe(const ATexto: string; ACasasMinimas: Integer): string;
/// Lê "AAAA-MM-DDThh:mm:ss-03:00".
function LerDataHoraDFe(const ATexto: string): TDataHoraDFe;

/// 99.999.999/9999-99, também com letras (CNPJ alfanumérico). Outro tamanho não é alterado.
function FormatarCNPJ(const ACNPJ: string): string;
/// 999.999.999-99. Outro tamanho não é alterado.
function FormatarCPF(const ACPF: string): string;
/// 99999-999. Outro tamanho não é alterado.
function FormatarCEP(const ACEP: string): string;
/// A chave de acesso em blocos de quatro caracteres.
function FormatarChaveDeAcesso(const AChave: string): string;

implementation

function Digitos(const ATexto: string; AInicio, AQuantidade: Integer): Boolean;
var
  I: Integer;
begin
  Result := (AQuantidade > 0) and (AInicio >= 1) and (AInicio + AQuantidade - 1 <= Length(ATexto));
  if Result then
    for I := AInicio to AInicio + AQuantidade - 1 do
      if not CharInSet(ATexto[I], ['0'..'9']) then
        Exit(False);
end;

function TDataHoraDFe.NoFuso(ADeslocamento: Integer): TDateTime;
begin
  Result := IncMinute(Horario, ADeslocamento - Deslocamento);
end;

function DecodificarXMLDFe(const ADados: TBytes): string;
var
  Inicio: Integer;
begin
  Inicio := 0;
  if (Length(ADados) >= 3) and (ADados[0] = $EF) and (ADados[1] = $BB) and (ADados[2] = $BF) then
    Inicio := 3;
  if Length(ADados) = Inicio then
    raise ERemalina.Create('O XML está vazio.');
  try
    Result := TEncoding.UTF8.GetString(ADados, Inicio, Length(ADados) - Inicio);
  except
    on EEncodingError do
      Result := '';
  end;
  if Result = '' then
    raise ERemalina.Create('O XML não está em UTF-8.');
end;

function CarregarXMLDFe(const ATexto: string): IXMLDocument;
var
  Documento: TXMLDocument;
begin
  if Trim(ATexto) = '' then
    raise ERemalina.Create('O XML está vazio.');
  // Um documento fiscal não tem DTD, e entidades definidas nele poderiam esgotar a memória.
  if Pos('<!DOCTYPE', ATexto) > 0 then
    raise ERemalina.Create('XML com DOCTYPE não é aceito.');

  Documento := TXMLDocument.Create(nil);
  Result := Documento;
  Documento.DOMVendor := GetDOMVendor(sOmniXmlVendor);
  try
    Result.LoadFromXML(ATexto);
    Result.Active := True;
  except
    on E: Exception do
      raise ERemalina.CreateFmt('XML inválido: %s', [E.Message]);
  end;
  if Result.DocumentElement = nil then
    raise ERemalina.Create('XML inválido: não há elemento principal.');
end;

function NomeDFe(const ANo: IXMLNode): string;
begin
  Result := ANo.NodeName;
  Result := Copy(Result, Pos(':', Result) + 1, MaxInt);
end;

function ElementosDFe(const ANo: IXMLNode; const ANome: string): TArray<IXMLNode>;
var
  Lista: TList<IXMLNode>;
  Filho: IXMLNode;
  I: Integer;
begin
  if ANo = nil then
    Exit(nil);
  Lista := TList<IXMLNode>.Create;
  try
    for I := 0 to ANo.ChildNodes.Count - 1 do
    begin
      Filho := ANo.ChildNodes[I];
      if (Filho.NodeType = ntElement) and (NomeDFe(Filho) = ANome) then
        Lista.Add(Filho);
    end;
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

function ElementoDFe(const ANo: IXMLNode; const ACaminho: string): IXMLNode;
var
  Nome: string;
  Achados: TArray<IXMLNode>;
begin
  Result := ANo;
  for Nome in ACaminho.Split(['/']) do
  begin
    Achados := ElementosDFe(Result, Nome);
    if Length(Achados) = 0 then
      Exit(nil);
    Result := Achados[0];
  end;
end;

function TextoDFe(const ANo: IXMLNode; const ACaminho: string): string;
var
  Elemento, Filho: IXMLNode;
  I: Integer;
begin
  Result := '';
  if ACaminho = '' then
    Elemento := ANo
  else
    Elemento := ElementoDFe(ANo, ACaminho);
  if Elemento = nil then
    Exit;
  for I := 0 to Elemento.ChildNodes.Count - 1 do
  begin
    Filho := Elemento.ChildNodes[I];
    if Filho.NodeType in [ntText, ntCData] then
      Result := Result + Filho.Text;
  end;
  Result := Trim(Result);
end;

function CampoDFe(const ANo: IXMLNode; const ACaminho: string): string;
begin
  Result := TextoDFe(ANo, ACaminho);
  if Result = '' then
    if ANo = nil then
      raise ERemalina.CreateFmt('O XML não tem o campo "%s".', [ACaminho])
    else
      raise ERemalina.CreateFmt('O XML não tem o campo "%s/%s".', [NomeDFe(ANo), ACaminho]);
end;

/// Separa um número do XML em sinal, parte inteira e casas decimais.
procedure SepararNumero(const ATexto: string; out ASinal, AInteiro, ADecimais: string);
var
  Resto: string;
  Ponto: Integer;
begin
  Resto := Trim(ATexto);
  ASinal := '';
  if Resto.StartsWith('-') then
  begin
    ASinal := '-';
    Delete(Resto, 1, 1);
  end;
  Ponto := Pos('.', Resto);
  if Ponto = 0 then
  begin
    AInteiro := Resto;
    ADecimais := '';
  end
  else
  begin
    AInteiro := Copy(Resto, 1, Ponto - 1);
    ADecimais := Copy(Resto, Ponto + 1, MaxInt);
  end;
  if not Digitos(AInteiro, 1, Length(AInteiro)) or
    ((Ponto > 0) and not Digitos(ADecimais, 1, Length(ADecimais))) then
    raise ERemalina.CreateFmt('Número inválido no XML: "%s".', [ATexto]);
end;

function ValorDFe(const ATexto: string): Currency;
var
  Sinal, Inteiro, Decimais: string;
  Formato: TFormatSettings;
begin
  SepararNumero(ATexto, Sinal, Inteiro, Decimais);
  Formato := TFormatSettings.Create;
  Formato.DecimalSeparator := '.';
  if not TryStrToCurr(Sinal + Inteiro + '.' + Copy(Decimais + '0000', 1, 4), Result, Formato) then
    raise ERemalina.CreateFmt('Número grande demais no XML: "%s".', [ATexto]);
end;

function FormatarDecimalDFe(const ATexto: string; ACasasMinimas: Integer): string;
var
  Sinal, Inteiro, Decimais: string;
  Posicao: Integer;
begin
  SepararNumero(ATexto, Sinal, Inteiro, Decimais);
  while (Length(Inteiro) > 1) and (Inteiro[1] = '0') do
    Delete(Inteiro, 1, 1);
  while (Length(Decimais) > ACasasMinimas) and (Decimais[Length(Decimais)] = '0') do
    SetLength(Decimais, Length(Decimais) - 1);
  while Length(Decimais) < ACasasMinimas do
    Decimais := Decimais + '0';

  Posicao := Length(Inteiro) - 3;
  while Posicao > 0 do
  begin
    Insert('.', Inteiro, Posicao + 1);
    Dec(Posicao, 3);
  end;
  Result := Sinal + Inteiro;
  if Decimais <> '' then
    Result := Result + ',' + Decimais;
end;

function LerDataHoraDFe(const ATexto: string): TDataHoraDFe;
var
  Texto, Fuso: string;
  Valido: Boolean;

  function Numero(AInicio, AQuantidade: Integer): Word;
  begin
    if not Digitos(Texto, AInicio, AQuantidade) then
    begin
      Valido := False;
      Exit(0);
    end;
    Result := StrToInt(Copy(Texto, AInicio, AQuantidade));
  end;

var
  Ano, Mes, Dia, Hora, Minuto, Segundo, HorasDoFuso, MinutosDoFuso: Word;
begin
  Texto := Trim(ATexto);
  Valido := (Length(Texto) >= 20) and (Texto[5] = '-') and (Texto[8] = '-') and
    (Texto[11] = 'T') and (Texto[14] = ':') and (Texto[17] = ':');
  Ano := Numero(1, 4);
  Mes := Numero(6, 2);
  Dia := Numero(9, 2);
  Hora := Numero(12, 2);
  Minuto := Numero(15, 2);
  Segundo := Numero(18, 2);

  Fuso := Copy(Texto, 20, MaxInt);
  Result.Deslocamento := 0;
  if Fuso <> 'Z' then
    if (Length(Fuso) = 6) and CharInSet(Fuso[1], ['+', '-']) and (Fuso[4] = ':') then
    begin
      HorasDoFuso := Numero(21, 2);
      MinutosDoFuso := Numero(24, 2);
      Result.Deslocamento := HorasDoFuso * 60 + MinutosDoFuso;
      if Fuso[1] = '-' then
        Result.Deslocamento := -Result.Deslocamento;
    end
    else
      Valido := False;

  if Valido then
    Valido := TryEncodeDateTime(Ano, Mes, Dia, Hora, Minuto, Segundo, 0, Result.Horario);
  if not Valido then
    raise ERemalina.CreateFmt('Data e hora inválidas no XML: "%s".', [ATexto]);
end;

function FormatarCNPJ(const ACNPJ: string): string;
begin
  if Length(ACNPJ) <> 14 then
    Exit(ACNPJ);
  Result := Copy(ACNPJ, 1, 2) + '.' + Copy(ACNPJ, 3, 3) + '.' + Copy(ACNPJ, 6, 3) + '/' +
    Copy(ACNPJ, 9, 4) + '-' + Copy(ACNPJ, 13, 2);
end;

function FormatarCPF(const ACPF: string): string;
begin
  if Length(ACPF) <> 11 then
    Exit(ACPF);
  Result := Copy(ACPF, 1, 3) + '.' + Copy(ACPF, 4, 3) + '.' + Copy(ACPF, 7, 3) + '-' +
    Copy(ACPF, 10, 2);
end;

function FormatarCEP(const ACEP: string): string;
begin
  if Length(ACEP) <> 8 then
    Exit(ACEP);
  Result := Copy(ACEP, 1, 5) + '-' + Copy(ACEP, 6, 3);
end;

function FormatarChaveDeAcesso(const AChave: string): string;
var
  Inicio: Integer;
begin
  Result := '';
  Inicio := 1;
  while Inicio <= Length(AChave) do
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + Copy(AChave, Inicio, 4);
    Inc(Inicio, 4);
  end;
end;

end.
