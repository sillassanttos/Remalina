/// Códigos de barras de uma dimensão: transforma os dados em barras e espaços, com os
/// dígitos verificadores. Não desenha nada e não depende de VCL.
unit Remalina.Codigos;

interface

uses
  System.SysUtils, System.Math,
  Remalina.Tipos;

type
  /// Um código pronto para desenhar. Cada elemento de Modulos tem a largura da barra mais
  /// fina; True é barra e False é espaço.
  TCodigoDeBarras = record
    Modulos: TArray<Boolean>;
    /// Espaço em branco que o leitor exige de cada lado, em módulos.
    ZonaEsquerda: Integer;
    ZonaDireita: Integer;
    /// Texto legível; no EAN, com o dígito verificador.
    Texto: string;
    /// Módulos mais as duas margens em branco.
    function TotalDeModulos: Integer;
    /// Os módulos escritos como '1' (barra) e '0' (espaço), sem as margens.
    function ComoTexto: string;
  end;

/// Gera ERemalina se os dados não servirem para a simbologia. Nada é alterado em silêncio:
/// letras minúsculas no Code 39 ou quantidade ímpar de dígitos no ITF são erros.
function CodificarBarras(ASimbologia: TSimbologia; const ADados: string): TCodigoDeBarras;
/// Dígito verificador GS1 (EAN-8, EAN-13, ITF-14 e outros), calculado sobre os dígitos
/// informados, sem o próprio verificador.
function DigitoVerificadorGS1(const ADigitos: string): Char;
/// Valores dos símbolos do Code 128: início, dados (com as trocas de conjunto),
/// verificador e parada. Usa a menor quantidade possível de símbolos.
function ValoresCode128(const ADados: string): TArray<Integer>;

implementation

const
  /// Dígitos do EAN no conjunto de paridade ímpar. Os outros dois conjuntos saem deste.
  EANImpar: array[0..9] of string = ('0001101', '0011001', '0010011', '0111101', '0100011',
    '0110001', '0101111', '0111011', '0110111', '0001011');
  /// No EAN-13, o primeiro dígito escolhe a paridade (Ímpar ou Par) dos seis seguintes.
  EANParidade: array[0..9] of string = ('IIIIII', 'IIPIPP', 'IIPPIP', 'IIPPPI', 'IPIIPP',
    'IPPIIP', 'IPPPII', 'IPIPIP', 'IPIPPI', 'IPPIPI');

  /// Larguras de cada dígito do ITF: 1 é um elemento largo.
  ITFLarguras: array[0..9] of string = ('00110', '10001', '01001', '11000', '00101', '10100',
    '01100', '00011', '10010', '01010');

  Alfabeto39 = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%';
  /// Nove elementos por caractere (barra, espaço, barra...), do bit 8 ao bit 0; 1 é largo.
  Padroes39: array[0..42] of Word = (
    $034, $121, $061, $160, $031, $130, $070, $025, $124, $064,
    $109, $049, $148, $019, $118, $058, $00D, $10C, $04C, $01C,
    $103, $043, $142, $013, $112, $052, $007, $106, $046, $016,
    $181, $0C1, $1C0, $091, $190, $0D0, $085, $184, $0C4, $0A8,
    $0A2, $08A, $02A);
  /// Início e fim do Code 39 (o asterisco).
  Limite39 = $094;

  /// Largura do elemento largo no ITF e no Code 39, em módulos.
  Largo = 3;

  /// Larguras alternadas de barras e espaços de cada valor do Code 128.
  Padroes128: array[0..106] of string = (
    '212222', '222122', '222221', '121223', '121322', '131222', '122213', '122312', '132212',
    '221213', '221312', '231212', '112232', '122132', '122231', '113222', '123122', '123221',
    '223211', '221132', '221231', '213212', '223112', '312131', '311222', '321122', '321221',
    '312212', '322112', '322211', '212123', '212321', '232121', '111323', '131123', '131321',
    '112313', '132113', '132311', '211313', '231113', '231311', '112133', '112331', '132131',
    '113123', '113321', '133121', '313121', '211331', '231131', '213113', '213311', '213131',
    '311123', '311321', '331121', '312113', '312311', '332111', '314111', '221411', '431111',
    '111224', '111422', '121124', '121421', '141122', '141221', '112214', '112412', '122114',
    '122411', '142112', '142211', '241211', '221114', '413111', '241112', '134111', '111242',
    '121142', '121241', '114212', '124112', '124211', '411212', '421112', '421211', '212141',
    '214121', '412121', '111143', '111341', '131141', '114113', '114311', '411113', '411311',
    '113141', '114131', '311141', '411131', '211412', '211214', '211232', '2331112');

  TrocaTemporaria = 98;
  IrParaC = 99;
  IrParaB = 100;
  IrParaA = 101;
  InicioA = 103;
  InicioB = 104;
  InicioC = 105;
  Parada = 106;

type
  /// Conjuntos do Code 128, na ordem de preferência em caso de empate.
  TConjunto = (cjC, cjA, cjB);

{ TCodigoDeBarras }

function TCodigoDeBarras.TotalDeModulos: Integer;
begin
  Result := ZonaEsquerda + Length(Modulos) + ZonaDireita;
end;

function TCodigoDeBarras.ComoTexto: string;
var
  I: Integer;
begin
  SetLength(Result, Length(Modulos));
  for I := 0 to High(Modulos) do
    if Modulos[I] then
      Result[I + 1] := '1'
    else
      Result[I + 1] := '0';
end;

function Montar(const AModulos: string; AZonaEsquerda, AZonaDireita: Integer;
  const ATexto: string): TCodigoDeBarras;
var
  I: Integer;
begin
  SetLength(Result.Modulos, Length(AModulos));
  for I := 0 to High(Result.Modulos) do
    Result.Modulos[I] := AModulos[I + 1] = '1';
  Result.ZonaEsquerda := AZonaEsquerda;
  Result.ZonaDireita := AZonaDireita;
  Result.Texto := ATexto;
end;

procedure ExigirDigitos(const ADados, ANome: string);
var
  C: Char;
begin
  if ADados = '' then
    raise ERemalina.CreateFmt('%s sem dados.', [ANome]);
  for C in ADados do
    if (C < '0') or (C > '9') then
      raise ERemalina.CreateFmt('%s aceita somente dígitos: "%s".', [ANome, ADados]);
end;

function DigitoVerificadorGS1(const ADigitos: string): Char;
var
  I, Soma, Peso: Integer;
begin
  ExigirDigitos(ADigitos, 'O dígito verificador');
  Soma := 0;
  // Pesos 3 e 1 alternados, da direita para a esquerda.
  Peso := 3;
  for I := Length(ADigitos) downto 1 do
  begin
    Inc(Soma, (Ord(ADigitos[I]) - Ord('0')) * Peso);
    Peso := 4 - Peso;
  end;
  Result := Char(Ord('0') + (10 - Soma mod 10) mod 10);
end;

/// Confere os dígitos de um EAN e devolve o número completo, com o verificador.
function NumeroEAN(const ADados, ANome: string; ATamanho: Integer): string;
var
  Verificador: Char;
begin
  ExigirDigitos(ADados, ANome);
  if (Length(ADados) <> ATamanho) and (Length(ADados) <> ATamanho - 1) then
    raise ERemalina.CreateFmt('%s precisa de %d dígitos, ou %d sem o verificador: "%s".',
      [ANome, ATamanho, ATamanho - 1, ADados]);
  Verificador := DigitoVerificadorGS1(Copy(ADados, 1, ATamanho - 1));
  if Length(ADados) = ATamanho - 1 then
    Exit(ADados + Verificador);
  if ADados[ATamanho] <> Verificador then
    raise ERemalina.CreateFmt('%s com dígito verificador errado em "%s": o certo é %s.',
      [ANome, ADados, Verificador]);
  Result := ADados;
end;

/// Os sete módulos de um dígito do EAN: 'I' (ímpar), 'P' (par) ou 'D' (lado direito).
function DigitoEAN(ADigito: Char; AConjunto: Char): string;
var
  I: Integer;
  Direito: string;
begin
  Result := EANImpar[Ord(ADigito) - Ord('0')];
  if AConjunto = 'I' then
    Exit;
  // O lado direito é o inverso do conjunto ímpar.
  Direito := Result;
  for I := 1 to Length(Direito) do
    if Direito[I] = '0' then
      Direito[I] := '1'
    else
      Direito[I] := '0';
  if AConjunto = 'D' then
    Exit(Direito);
  // O conjunto par é o lado direito de trás para a frente.
  for I := 1 to Length(Direito) do
    Result[I] := Direito[Length(Direito) + 1 - I];
end;

function CodificarEAN13(const ADados: string): TCodigoDeBarras;
var
  Numero, Paridade, Modulos: string;
  I: Integer;
begin
  Numero := NumeroEAN(ADados, 'EAN-13', 13);
  Paridade := EANParidade[Ord(Numero[1]) - Ord('0')];
  Modulos := '101';
  for I := 2 to 7 do
    Modulos := Modulos + DigitoEAN(Numero[I], Paridade[I - 1]);
  Modulos := Modulos + '01010';
  for I := 8 to 13 do
    Modulos := Modulos + DigitoEAN(Numero[I], 'D');
  Result := Montar(Modulos + '101', 11, 7, Numero);
end;

function CodificarEAN8(const ADados: string): TCodigoDeBarras;
var
  Numero, Modulos: string;
  I: Integer;
begin
  Numero := NumeroEAN(ADados, 'EAN-8', 8);
  Modulos := '101';
  for I := 1 to 4 do
    Modulos := Modulos + DigitoEAN(Numero[I], 'I');
  Modulos := Modulos + '01010';
  for I := 5 to 8 do
    Modulos := Modulos + DigitoEAN(Numero[I], 'D');
  Result := Montar(Modulos + '101', 7, 7, Numero);
end;

function Elemento(AModulo: Char; AEhLargo: Boolean): string;
begin
  if AEhLargo then
    Result := StringOfChar(AModulo, Largo)
  else
    Result := AModulo;
end;

function CodificarITF(const ADados: string): TCodigoDeBarras;
var
  Modulos: TStringBuilder;
  Barras, Espacos: string;
  I, J: Integer;
begin
  ExigirDigitos(ADados, 'ITF');
  if Odd(Length(ADados)) then
    raise ERemalina.CreateFmt('ITF precisa de uma quantidade par de dígitos: "%s" tem %d.',
      [ADados, Length(ADados)]);
  Modulos := TStringBuilder.Create;
  try
    Modulos.Append('1010');
    // Os dígitos vão aos pares: o primeiro nas barras, o segundo nos espaços entre elas.
    I := 1;
    while I < Length(ADados) do
    begin
      Barras := ITFLarguras[Ord(ADados[I]) - Ord('0')];
      Espacos := ITFLarguras[Ord(ADados[I + 1]) - Ord('0')];
      for J := 1 to 5 do
        Modulos.Append(Elemento('1', Barras[J] = '1'))
          .Append(Elemento('0', Espacos[J] = '1'));
      Inc(I, 2);
    end;
    Modulos.Append(Elemento('1', True)).Append('01');
    Result := Montar(Modulos.ToString, 10, 10, ADados);
  finally
    Modulos.Free;
  end;
end;

function CodificarCode39(const ADados: string): TCodigoDeBarras;
var
  Modulos: TStringBuilder;
  C: Char;

  procedure Caractere(APadrao: Word);
  var
    I: Integer;
    Modulo: Char;
  begin
    for I := 0 to 8 do
    begin
      if Odd(I) then
        Modulo := '0'
      else
        Modulo := '1';
      Modulos.Append(Elemento(Modulo, (APadrao shr (8 - I)) and 1 = 1));
    end;
  end;

begin
  if ADados = '' then
    raise ERemalina.Create('Code 39 sem dados.');
  Modulos := TStringBuilder.Create;
  try
    Caractere(Limite39);
    for C in ADados do
    begin
      if Pos(C, Alfabeto39) = 0 then
        raise ERemalina.CreateFmt('Code 39 não aceita o caractere "%s" em "%s". Use letras ' +
          'maiúsculas sem acento, dígitos, espaço e - . $ / + %%.', [string(C), ADados]);
      // Um espaço fino separa os caracteres.
      Modulos.Append('0');
      Caractere(Padroes39[Pos(C, Alfabeto39) - 1]);
    end;
    Modulos.Append('0');
    Caractere(Limite39);
    Result := Montar(Modulos.ToString, 10, 10, ADados);
  finally
    Modulos.Free;
  end;
end;

function ValoresCode128(const ADados: string): TArray<Integer>;
const
  Impossivel = MaxInt div 2;
var
  /// Menor quantidade de símbolos para os dados a partir de cada posição, estando em cada
  /// conjunto.
  Custo: TArray<array[TConjunto] of Integer>;
  Saida: TArray<Integer>;
  Quantidade: Integer;

  procedure Emitir(AValor: Integer);
  begin
    Saida[Quantidade] := AValor;
    Inc(Quantidade);
  end;

  function Digito(APosicao: Integer): Boolean;
  begin
    Result := (APosicao < Length(ADados)) and (ADados.Chars[APosicao] >= '0') and
      (ADados.Chars[APosicao] <= '9');
  end;

  /// Caracteres que um símbolo do conjunto consome nesta posição; zero se não servir.
  function Consome(APosicao: Integer; AConjunto: TConjunto): Integer;
  var
    C: Char;
  begin
    C := ADados.Chars[APosicao];
    Result := 0;
    case AConjunto of
      cjC:
        if Digito(APosicao) and Digito(APosicao + 1) then
          Result := 2;
      cjA:
        if C <= #95 then
          Result := 1;
      cjB:
        if (C >= #32) and (C <= #127) then
          Result := 1;
    end;
  end;

  /// Custo sem sair do conjunto: um símbolo, ou a troca temporária seguida do caractere.
  function SemTrocar(APosicao: Integer; AConjunto: TConjunto): Integer;
  var
    N: Integer;
  begin
    N := Consome(APosicao, AConjunto);
    if N > 0 then
      Result := 1 + Custo[APosicao + N][AConjunto]
    else if AConjunto <> cjC then
      // O caractere é do outro conjunto de um dígito (A ou B).
      Result := 2 + Custo[APosicao + 1][AConjunto]
    else
      Result := Impossivel;
  end;

  /// Custo de passar para outro conjunto e consumir os próximos caracteres nele.
  function Trocando(APosicao: Integer; ADestino: TConjunto): Integer;
  var
    N: Integer;
  begin
    N := Consome(APosicao, ADestino);
    if N > 0 then
      Result := 2 + Custo[APosicao + N][ADestino]
    else
      Result := Impossivel;
  end;

  procedure Simbolo(APosicao: Integer; AConjunto: TConjunto);
  var
    C: Integer;
  begin
    C := Ord(ADados.Chars[APosicao]);
    case AConjunto of
      cjC: Emitir(StrToInt(ADados.Substring(APosicao, 2)));
      // No conjunto A, os caracteres de controle vêm depois dos imprimíveis.
      cjA:
        if C < 32 then
          Emitir(C + 64)
        else
          Emitir(C - 32);
      cjB: Emitir(C - 32);
    end;
  end;

const
  Inicio: array[TConjunto] of Integer = (InicioC, InicioA, InicioB);
  IrPara: array[TConjunto] of Integer = (IrParaC, IrParaA, IrParaB);
  Outro: array[TConjunto] of TConjunto = (cjC, cjB, cjA);
var
  C: Char;
  I, N, Soma: Integer;
  Atual, Candidato: TConjunto;
begin
  if ADados = '' then
    raise ERemalina.Create('Code 128 sem dados.');
  for C in ADados do
    if C > #127 then
      raise ERemalina.CreateFmt('Code 128 não aceita o caractere "%s" em "%s": somente ASCII, ' +
        'sem acentos.', [string(C), ADados]);

  SetLength(Custo, Length(ADados) + 1);
  for Atual := Low(TConjunto) to High(TConjunto) do
    Custo[Length(ADados)][Atual] := 0;
  for I := Length(ADados) - 1 downto 0 do
    for Atual := Low(TConjunto) to High(TConjunto) do
    begin
      Custo[I][Atual] := SemTrocar(I, Atual);
      for Candidato := Low(TConjunto) to High(TConjunto) do
        if Candidato <> Atual then
          Custo[I][Atual] := Min(Custo[I][Atual], Trocando(I, Candidato));
    end;

  // Cada caractere usa no máximo dois símbolos; sobram início, verificador e parada.
  SetLength(Saida, 2 * Length(ADados) + 3);
  Quantidade := 0;
  Atual := cjC;
  for Candidato := cjA to cjB do
    if Custo[0][Candidato] < Custo[0][Atual] then
      Atual := Candidato;
  Emitir(Inicio[Atual]);

  I := 0;
  while I < Length(ADados) do
  begin
    if SemTrocar(I, Atual) = Custo[I][Atual] then
    begin
      N := Consome(I, Atual);
      if N > 0 then
        Simbolo(I, Atual)
      else
      begin
        Emitir(TrocaTemporaria);
        Simbolo(I, Outro[Atual]);
        N := 1;
      end;
    end
    else
    begin
      Candidato := Low(TConjunto);
      while (Candidato = Atual) or (Trocando(I, Candidato) <> Custo[I][Atual]) do
        Inc(Candidato);
      Atual := Candidato;
      Emitir(IrPara[Atual]);
      Simbolo(I, Atual);
      N := Consome(I, Atual);
    end;
    Inc(I, N);
  end;

  // O verificador é a soma ponderada pela posição; o início tem peso 1.
  Soma := Saida[0];
  for I := 1 to Quantidade - 1 do
    Soma := (Soma + I * Saida[I]) mod 103;
  Emitir(Soma mod 103);
  Emitir(Parada);
  SetLength(Saida, Quantidade);
  Result := Saida;
end;

function CodificarCode128(const ADados: string): TCodigoDeBarras;
var
  Modulos: TStringBuilder;
  Valor, I: Integer;
  Texto: string;
begin
  Modulos := TStringBuilder.Create;
  try
    for Valor in ValoresCode128(ADados) do
      for I := 1 to Length(Padroes128[Valor]) do
        // As posições ímpares são barras e as pares, espaços.
        if Odd(I) then
          Modulos.Append('1', Ord(Padroes128[Valor][I]) - Ord('0'))
        else
          Modulos.Append('0', Ord(Padroes128[Valor][I]) - Ord('0'));
    Texto := ADados;
    for I := 1 to Length(Texto) do
      if (Texto[I] < ' ') or (Texto[I] = #127) then
        Texto[I] := ' ';
    Result := Montar(Modulos.ToString, 10, 10, Texto);
  finally
    Modulos.Free;
  end;
end;

function CodificarBarras(ASimbologia: TSimbologia; const ADados: string): TCodigoDeBarras;
begin
  case ASimbologia of
    sbEAN13: Result := CodificarEAN13(ADados);
    sbEAN8: Result := CodificarEAN8(ADados);
    sbCode128: Result := CodificarCode128(ADados);
    sbITF: Result := CodificarITF(ADados);
    sbCode39: Result := CodificarCode39(ADados);
  else
    raise ERemalina.Create('Simbologia de código de barras desconhecida.');
  end;
end;

end.
