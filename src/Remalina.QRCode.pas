/// Gerador de QR Code (modelo 2, ISO/IEC 18004): versões 1 a 40 e os quatro níveis de
/// correção de erros. Os dados vão em um só segmento: numérico, alfanumérico ou bytes (em
/// UTF-8, declarado no símbolo quando há acentos). Não desenha nada e não depende de VCL.
unit Remalina.QRCode;

interface

uses
  System.SysUtils, System.Math,
  Remalina.Tipos;

const
  /// Margem em branco obrigatória em volta do símbolo, em módulos.
  ZonaQR = 4;

type
  /// O símbolo pronto, sem a margem em branco.
  TMatrizQR = record
  private
    /// Módulos escuros, linha a linha.
    FEscuros: TArray<Boolean>;
  public
    /// Módulos de cada lado: de 21 (versão 1) a 177 (versão 40).
    Tamanho: Integer;
    Versao: Integer;
    Nivel: TNivelQR;
    /// Padrão de máscara usado, de 0 a 7.
    Mascara: Integer;
    /// Coluna e linha começam em 0, no canto superior esquerdo.
    function Escuro(AColuna, ALinha: Integer): Boolean;
  end;

/// Gera o menor símbolo que comporte os dados no nível pedido, a partir de AVersaoMinima.
/// AMascara -1 escolhe a máscara de melhor leitura, como manda a norma.
function GerarQRCode(const ADados: string; ANivel: TNivelQR = qrM; AMascara: Integer = -1;
  AVersaoMinima: Integer = 1): TMatrizQR;

/// Os bytes de dados do símbolo (modo, tamanho, conteúdo e enchimento), antes da correção
/// de erros.
function DadosDoQR(const ADados: string; ANivel: TNivelQR; AVersaoMinima: Integer;
  out AVersao: Integer): TBytes;
/// Bytes de correção de erros Reed-Solomon do bloco.
function CorrecaoDeErrosQR(const ABloco: TBytes; AQuantidade: Integer): TBytes;
/// Os 15 bits que informam o nível e a máscara, já protegidos e mascarados.
function BitsDeFormatoQR(ANivel: TNivelQR; AMascara: Integer): Integer;
/// Os 18 bits que informam a versão, usados da versão 7 em diante.
function BitsDeVersaoQR(AVersao: Integer): Integer;

implementation

const
  /// Bytes de correção em cada bloco, por nível e versão (tabela da norma).
  CorrecaoPorBloco: array[TNivelQR, 1..40] of Byte = (
    (7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28,
     28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30),
    (10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26,
     26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28),
    (13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30,
     28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30),
    (17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28,
     30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30));

  /// Quantidade de blocos, por nível e versão (tabela da norma).
  Blocos: array[TNivelQR, 1..40] of Byte = (
    (1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8,
     8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25),
    (1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16,
     17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49),
    (1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20,
     23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68),
    (1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25,
     25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81));

  Alfanumericos = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:';
  /// Código do UTF-8 na lista de conjuntos de caracteres do QR (ECI).
  ECIUTF8 = 26;

type
  TModo = (mdNumerico, mdAlfanumerico, mdBytes);

  /// Sequência de bits, do mais significativo para o menos.
  TBits = record
    Bytes: TBytes;
    Quantidade: Integer;
    procedure Acrescentar(AValor, ABits: Integer);
  end;

  /// Distâncias ao centro de um quadrado concêntrico.
  TDistancias = set of 0..4;

  /// Monta os módulos do símbolo.
  TSimbolo = record
    Tamanho: Integer;
    Escuros: TArray<Boolean>;
    /// Módulos dos padrões fixos: não recebem dados nem máscara.
    Fixos: TArray<Boolean>;
    procedure Iniciar(AVersao: Integer);
    procedure Fixar(AColuna, ALinha: Integer; AEscuro: Boolean);
    procedure PadroesFixos(AVersao: Integer);
    procedure Formato(ANivel: TNivelQR; AMascara: Integer);
    procedure Dados(const ACodigos: TBytes);
    procedure Mascarar(AMascara: Integer);
    function Penalidade: Integer;
  end;

function TMatrizQR.Escuro(AColuna, ALinha: Integer): Boolean;
begin
  if (AColuna < 0) or (AColuna >= Tamanho) or (ALinha < 0) or (ALinha >= Tamanho) then
    raise ERemalina.CreateFmt('Módulo (%d, %d) fora do QR Code de %d módulos.',
      [AColuna, ALinha, Tamanho]);
  Result := FEscuros[ALinha * Tamanho + AColuna];
end;

{ TBits }

procedure TBits.Acrescentar(AValor, ABits: Integer);
var
  I: Integer;
begin
  for I := ABits - 1 downto 0 do
  begin
    if Quantidade div 8 >= Length(Bytes) then
      SetLength(Bytes, 2 * Length(Bytes) + 32);
    if (AValor shr I) and 1 = 1 then
      Bytes[Quantidade div 8] := Bytes[Quantidade div 8] or ($80 shr (Quantidade mod 8));
    Inc(Quantidade);
  end;
end;

/// Módulos que sobram para dados e correção, em bytes.
function TotalDeCodigos(AVersao: Integer): Integer;
var
  Modulos, Alinhamentos: Integer;
begin
  Modulos := (16 * AVersao + 128) * AVersao + 64;
  if AVersao >= 2 then
  begin
    Alinhamentos := AVersao div 7 + 2;
    Dec(Modulos, (25 * Alinhamentos - 10) * Alinhamentos - 55);
    if AVersao >= 7 then
      Dec(Modulos, 36);
  end;
  Result := Modulos div 8;
end;

function CapacidadeDeDados(AVersao: Integer; ANivel: TNivelQR): Integer;
begin
  Result := TotalDeCodigos(AVersao) -
    CorrecaoPorBloco[ANivel, AVersao] * Blocos[ANivel, AVersao];
end;

function ModoDosDados(const ADados: string): TModo;
var
  C: Char;
begin
  Result := mdNumerico;
  for C in ADados do
    if Pos(C, Alfanumericos) = 0 then
      Exit(mdBytes)
    else if (C < '0') or (C > '9') then
      Result := mdAlfanumerico;
end;

/// Bits do campo que informa a quantidade de caracteres.
function BitsDaContagem(AModo: TModo; AVersao: Integer): Integer;
const
  Faixas: array[TModo, 0..2] of Integer = ((10, 12, 14), (9, 11, 13), (8, 16, 16));
begin
  if AVersao <= 9 then
    Result := Faixas[AModo, 0]
  else if AVersao <= 26 then
    Result := Faixas[AModo, 1]
  else
    Result := Faixas[AModo, 2];
end;

function DadosDoQR(const ADados: string; ANivel: TNivelQR; AVersaoMinima: Integer;
  out AVersao: Integer): TBytes;
const
  Indicador: array[TModo] of Integer = (1, 2, 4);
  IndicadorECI = 7;
var
  Modo: TModo;
  Octetos: TBytes;
  ComECI: Boolean;
  Quantidade, Conteudo, Necessarios, Capacidade, Grupo, I: Integer;
  Bits: TBits;
  B: Byte;
begin
  if ADados = '' then
    raise ERemalina.Create('QR Code sem dados.');
  if (AVersaoMinima < 1) or (AVersaoMinima > 40) then
    raise ERemalina.CreateFmt('Versão de QR Code inválida: %d (1 a 40).', [AVersaoMinima]);

  Modo := ModoDosDados(ADados);
  Octetos := nil;
  ComECI := False;
  Quantidade := Length(ADados);
  case Modo of
    mdNumerico: Conteudo := 10 * (Quantidade div 3) + 3 * (Quantidade mod 3) +
        Ord(Quantidade mod 3 > 0);
    mdAlfanumerico: Conteudo := 11 * (Quantidade div 2) + 6 * (Quantidade mod 2);
  else
    Octetos := TEncoding.UTF8.GetBytes(ADados);
    Quantidade := Length(Octetos);
    for B in Octetos do
      if B > 127 then
        ComECI := True;
    Conteudo := 8 * Quantidade;
  end;

  AVersao := AVersaoMinima;
  repeat
    Capacidade := CapacidadeDeDados(AVersao, ANivel);
    Necessarios := 4 + BitsDaContagem(Modo, AVersao) + Conteudo + 12 * Ord(ComECI);
    if (Necessarios <= 8 * Capacidade) and
      (Quantidade < 1 shl BitsDaContagem(Modo, AVersao)) then
      Break;
    if AVersao = 40 then
      raise ERemalina.CreateFmt('Dados grandes demais para um QR Code neste nível de ' +
        'correção: %d caracteres.', [Length(ADados)]);
    Inc(AVersao);
  until False;

  Bits.Quantidade := 0;
  Bits.Bytes := nil;
  if ComECI then
  begin
    Bits.Acrescentar(IndicadorECI, 4);
    Bits.Acrescentar(ECIUTF8, 8);
  end;
  Bits.Acrescentar(Indicador[Modo], 4);
  Bits.Acrescentar(Quantidade, BitsDaContagem(Modo, AVersao));
  case Modo of
    mdNumerico:
      begin
        // Grupos de três dígitos; o resto usa menos bits.
        I := 1;
        while I <= Quantidade do
        begin
          Grupo := Min(3, Quantidade - I + 1);
          Bits.Acrescentar(StrToInt(Copy(ADados, I, Grupo)), 3 * Grupo + 1);
          Inc(I, Grupo);
        end;
      end;
    mdAlfanumerico:
      begin
        I := 1;
        while I < Quantidade do
        begin
          Bits.Acrescentar(45 * (Pos(ADados[I], Alfanumericos) - 1) +
            Pos(ADados[I + 1], Alfanumericos) - 1, 11);
          Inc(I, 2);
        end;
        if I = Quantidade then
          Bits.Acrescentar(Pos(ADados[I], Alfanumericos) - 1, 6);
      end;
  else
    for B in Octetos do
      Bits.Acrescentar(B, 8);
  end;

  // Terminador, alinhamento ao byte e enchimento alternado.
  Bits.Acrescentar(0, Min(4, 8 * Capacidade - Bits.Quantidade));
  Bits.Acrescentar(0, (8 - Bits.Quantidade mod 8) mod 8);
  I := 0;
  while Bits.Quantidade < 8 * Capacidade do
  begin
    if Odd(I) then
      Bits.Acrescentar($11, 8)
    else
      Bits.Acrescentar($EC, 8);
    Inc(I);
  end;
  Result := Copy(Bits.Bytes, 0, Capacidade);
end;

/// Multiplicação no corpo finito de 256 elementos do QR Code (polinômio $11D).
function Multiplicar(A, B: Byte): Byte;
var
  Produto, I: Integer;
begin
  Produto := 0;
  for I := 7 downto 0 do
  begin
    Produto := Produto shl 1;
    if Produto > $FF then
      Produto := Produto xor $11D;
    if (B shr I) and 1 = 1 then
      Produto := Produto xor A;
  end;
  Result := Produto;
end;

function CorrecaoDeErrosQR(const ABloco: TBytes; AQuantidade: Integer): TBytes;
var
  Gerador: TBytes;
  Raiz, Fator, B: Byte;
  I, J: Integer;
begin
  if AQuantidade < 1 then
    raise ERemalina.Create('A correção de erros precisa de pelo menos um byte.');
  // Polinômio gerador: o produto de (x - 2^i). O termo de maior grau, 1, fica implícito.
  SetLength(Gerador, AQuantidade);
  Gerador[AQuantidade - 1] := 1;
  Raiz := 1;
  for I := 0 to AQuantidade - 1 do
  begin
    for J := 0 to AQuantidade - 1 do
    begin
      Gerador[J] := Multiplicar(Gerador[J], Raiz);
      if J < AQuantidade - 1 then
        Gerador[J] := Gerador[J] xor Gerador[J + 1];
    end;
    Raiz := Multiplicar(Raiz, 2);
  end;

  // A correção é o resto da divisão dos dados pelo gerador.
  Result := nil;
  SetLength(Result, AQuantidade);
  for B in ABloco do
  begin
    Fator := B xor Result[0];
    for I := 0 to AQuantidade - 2 do
      Result[I] := Result[I + 1] xor Multiplicar(Gerador[I], Fator);
    Result[AQuantidade - 1] := Multiplicar(Gerador[AQuantidade - 1], Fator);
  end;
end;

/// Divide os dados em blocos, calcula a correção de cada um e intercala tudo.
function Intercalar(const ADados: TBytes; AVersao: Integer; ANivel: TNivelQR): TBytes;
var
  Quantidade, Correcao, Curtos, TamanhoCurto, Tamanho, Inicio, Posicao, I, J: Integer;
  Dados, Correcoes: TArray<TBytes>;
begin
  Quantidade := Blocos[ANivel, AVersao];
  Correcao := CorrecaoPorBloco[ANivel, AVersao];
  // Quando a divisão não é exata, os últimos blocos têm um byte a mais.
  Curtos := Quantidade - TotalDeCodigos(AVersao) mod Quantidade;
  TamanhoCurto := Length(ADados) div Quantidade;

  SetLength(Dados, Quantidade);
  SetLength(Correcoes, Quantidade);
  Inicio := 0;
  for I := 0 to Quantidade - 1 do
  begin
    Tamanho := TamanhoCurto + Ord(I >= Curtos);
    Dados[I] := Copy(ADados, Inicio, Tamanho);
    Correcoes[I] := CorrecaoDeErrosQR(Dados[I], Correcao);
    Inc(Inicio, Tamanho);
  end;

  SetLength(Result, TotalDeCodigos(AVersao));
  Posicao := 0;
  for J := 0 to TamanhoCurto do
    for I := 0 to Quantidade - 1 do
      if J < Length(Dados[I]) then
      begin
        Result[Posicao] := Dados[I][J];
        Inc(Posicao);
      end;
  for J := 0 to Correcao - 1 do
    for I := 0 to Quantidade - 1 do
    begin
      Result[Posicao] := Correcoes[I][J];
      Inc(Posicao);
    end;
end;

/// Resto da divisão usada para proteger os campos de formato e de versão.
function Proteger(AValor, AGerador, ABits: Integer): Integer;
var
  I: Integer;
begin
  Result := AValor;
  for I := 1 to ABits do
    Result := (Result shl 1) xor ((Result shr (ABits - 1)) * AGerador);
end;

function BitsDeFormatoQR(ANivel: TNivelQR; AMascara: Integer): Integer;
const
  CodigoDoNivel: array[TNivelQR] of Integer = (1, 0, 3, 2);
var
  Valor: Integer;
begin
  if (AMascara < 0) or (AMascara > 7) then
    raise ERemalina.CreateFmt('Máscara de QR Code inválida: %d (0 a 7).', [AMascara]);
  Valor := (CodigoDoNivel[ANivel] shl 3) or AMascara;
  Result := ((Valor shl 10) or Proteger(Valor, $537, 10)) xor $5412;
end;

function BitsDeVersaoQR(AVersao: Integer): Integer;
begin
  if (AVersao < 7) or (AVersao > 40) then
    raise ERemalina.CreateFmt('Só as versões 7 a 40 têm campo de versão: %d.', [AVersao]);
  Result := (AVersao shl 12) or Proteger(AVersao, $1F25, 12);
end;

{ TSimbolo }

procedure TSimbolo.Iniciar(AVersao: Integer);
begin
  Tamanho := 4 * AVersao + 17;
  Escuros := nil;
  Fixos := nil;
  SetLength(Escuros, Tamanho * Tamanho);
  SetLength(Fixos, Tamanho * Tamanho);
end;

procedure TSimbolo.Fixar(AColuna, ALinha: Integer; AEscuro: Boolean);
begin
  Escuros[ALinha * Tamanho + AColuna] := AEscuro;
  Fixos[ALinha * Tamanho + AColuna] := True;
end;

procedure TSimbolo.PadroesFixos(AVersao: Integer);
var
  Posicoes: TArray<Integer>;
  Quantidade, Passo, Bits, I, J: Integer;

  // Quadrado concêntrico; AClaros diz quais distâncias do centro ficam claras.
  procedure Quadrado(AColuna, ALinha, ARaio: Integer; AClaros: TDistancias);
  var
    X, Y: Integer;
  begin
    for Y := Max(0, ALinha - ARaio) to Min(Tamanho - 1, ALinha + ARaio) do
      for X := Max(0, AColuna - ARaio) to Min(Tamanho - 1, AColuna + ARaio) do
        Fixar(X, Y, not (Max(Abs(X - AColuna), Abs(Y - ALinha)) in AClaros));
  end;

begin
  // Linhas de sincronismo.
  for I := 0 to Tamanho - 1 do
  begin
    Fixar(6, I, not Odd(I));
    Fixar(I, 6, not Odd(I));
  end;

  // Os três localizadores, com a faixa clara em volta.
  Quadrado(3, 3, 4, [2, 4]);
  Quadrado(Tamanho - 4, 3, 4, [2, 4]);
  Quadrado(3, Tamanho - 4, 4, [2, 4]);

  // Padrões de alinhamento, menos onde já há localizadores.
  if AVersao >= 2 then
  begin
    Quantidade := AVersao div 7 + 2;
    // A versão 32 é a exceção da regra de espaçamento.
    if AVersao = 32 then
      Passo := 26
    else
      Passo := (AVersao * 4 + Quantidade * 2 + 1) div (Quantidade * 2 - 2) * 2;
    SetLength(Posicoes, Quantidade);
    Posicoes[0] := 6;
    for I := Quantidade - 1 downto 1 do
      Posicoes[I] := Tamanho - 7 - (Quantidade - 1 - I) * Passo;
    for I := 0 to Quantidade - 1 do
      for J := 0 to Quantidade - 1 do
        if not (((I = 0) and (J = 0)) or ((I = 0) and (J = Quantidade - 1)) or
          ((I = Quantidade - 1) and (J = 0))) then
          Quadrado(Posicoes[I], Posicoes[J], 2, [1]);
  end;

  // Informação de versão, em dois blocos de 6 por 3.
  if AVersao >= 7 then
  begin
    Bits := BitsDeVersaoQR(AVersao);
    for I := 0 to 17 do
    begin
      Fixar(Tamanho - 11 + I mod 3, I div 3, (Bits shr I) and 1 = 1);
      Fixar(I div 3, Tamanho - 11 + I mod 3, (Bits shr I) and 1 = 1);
    end;
  end;

  // Reserva o lugar do formato; os valores são gravados junto com a máscara.
  Formato(qrL, 0);
end;

procedure TSimbolo.Formato(ANivel: TNivelQR; AMascara: Integer);
var
  Bits, I: Integer;

  function Bit(AIndice: Integer): Boolean;
  begin
    Result := (Bits shr AIndice) and 1 = 1;
  end;

begin
  Bits := BitsDeFormatoQR(ANivel, AMascara);
  // Primeira cópia, em volta do localizador do canto superior esquerdo.
  for I := 0 to 5 do
    Fixar(8, I, Bit(I));
  Fixar(8, 7, Bit(6));
  Fixar(8, 8, Bit(7));
  Fixar(7, 8, Bit(8));
  for I := 9 to 14 do
    Fixar(14 - I, 8, Bit(I));
  // Segunda cópia, repartida entre os outros dois.
  for I := 0 to 7 do
    Fixar(Tamanho - 1 - I, 8, Bit(I));
  for I := 8 to 14 do
    Fixar(8, Tamanho - 15 + I, Bit(I));
  // Módulo sempre escuro.
  Fixar(8, Tamanho - 8, True);
end;

procedure TSimbolo.Dados(const ACodigos: TBytes);
var
  Direita, Passo, Lado, X, Y, Indice: Integer;
begin
  Indice := 0;
  // Pares de colunas, da direita para a esquerda, subindo e descendo alternadamente.
  Direita := Tamanho - 1;
  while Direita >= 1 do
  begin
    // A coluna do sincronismo é pulada.
    if Direita = 6 then
      Direita := 5;
    for Passo := 0 to Tamanho - 1 do
      for Lado := 0 to 1 do
      begin
        X := Direita - Lado;
        if (Direita + 1) and 2 = 0 then
          Y := Tamanho - 1 - Passo
        else
          Y := Passo;
        if not Fixos[Y * Tamanho + X] and (Indice < 8 * Length(ACodigos)) then
        begin
          Escuros[Y * Tamanho + X] := ACodigos[Indice div 8] and ($80 shr (Indice mod 8)) <> 0;
          Inc(Indice);
        end;
      end;
    Dec(Direita, 2);
  end;
end;

/// Aplica a máscara aos módulos de dados. Aplicar de novo desfaz.
procedure TSimbolo.Mascarar(AMascara: Integer);
var
  X, Y: Integer;
  Inverter: Boolean;
begin
  for Y := 0 to Tamanho - 1 do
    for X := 0 to Tamanho - 1 do
    begin
      case AMascara of
        0: Inverter := (X + Y) mod 2 = 0;
        1: Inverter := Y mod 2 = 0;
        2: Inverter := X mod 3 = 0;
        3: Inverter := (X + Y) mod 3 = 0;
        4: Inverter := (X div 3 + Y div 2) mod 2 = 0;
        5: Inverter := X * Y mod 2 + X * Y mod 3 = 0;
        6: Inverter := (X * Y mod 2 + X * Y mod 3) mod 2 = 0;
      else
        Inverter := ((X + Y) mod 2 + X * Y mod 3) mod 2 = 0;
      end;
      if Inverter and not Fixos[Y * Tamanho + X] then
        Escuros[Y * Tamanho + X] := not Escuros[Y * Tamanho + X];
    end;
end;

/// Pontos contra a leitura, pelas quatro regras da norma: quanto menos, melhor.
function TSimbolo.Penalidade: Integer;
var
  Pontos: Integer;

  /// Avalia uma linha ou coluna: sequências longas e trechos parecidos com um localizador.
  procedure Faixa(AInicio, AAvanco: Integer);
  const
    Localizador: array[0..6] of Boolean = (True, False, True, True, True, False, True);
  var
    I, J, Sequencia: Integer;
    Igual: Boolean;

    function Em(AIndice: Integer): Boolean;
    begin
      Result := (AIndice >= 0) and (AIndice < Tamanho) and
        Escuros[AInicio + AIndice * AAvanco];
    end;

    function Claros(ADe: Integer): Boolean;
    begin
      Result := not (Em(ADe) or Em(ADe + 1) or Em(ADe + 2) or Em(ADe + 3));
    end;

  begin
    Sequencia := 1;
    for I := 1 to Tamanho do
      if (I < Tamanho) and (Em(I) = Em(I - 1)) then
        Inc(Sequencia)
      else
      begin
        if Sequencia >= 5 then
          Inc(Pontos, Sequencia - 2);
        Sequencia := 1;
      end;

    for I := 0 to Tamanho - 7 do
    begin
      Igual := True;
      for J := 0 to 6 do
        if Em(I + J) <> Localizador[J] then
          Igual := False;
      if Igual and (Claros(I - 4) or Claros(I + 7)) then
        Inc(Pontos, 40);
    end;
  end;

var
  X, Y, Escurecidos, I: Integer;
  Cor: Boolean;
begin
  Pontos := 0;
  for I := 0 to Tamanho - 1 do
  begin
    Faixa(I * Tamanho, 1);
    Faixa(I, Tamanho);
  end;

  // Blocos de 2 por 2 da mesma cor.
  for Y := 0 to Tamanho - 2 do
    for X := 0 to Tamanho - 2 do
    begin
      I := Y * Tamanho + X;
      Cor := Escuros[I];
      if (Escuros[I + 1] = Cor) and (Escuros[I + Tamanho] = Cor) and
        (Escuros[I + Tamanho + 1] = Cor) then
        Inc(Pontos, 3);
    end;

  // Desequilíbrio entre claros e escuros, a cada 5%.
  Escurecidos := 0;
  for I := 0 to High(Escuros) do
    if Escuros[I] then
      Inc(Escurecidos);
  Inc(Pontos, Abs(2 * Escurecidos - Length(Escuros)) * 10 div Length(Escuros) * 10);
  Result := Pontos;
end;

function GerarQRCode(const ADados: string; ANivel: TNivelQR; AMascara,
  AVersaoMinima: Integer): TMatrizQR;
var
  Dados: TBytes;
  Simbolo: TSimbolo;
  Versao, Mascara, Melhor, Menor, Pontos: Integer;
begin
  if (AMascara < -1) or (AMascara > 7) then
    raise ERemalina.CreateFmt('Máscara de QR Code inválida: %d (-1 a 7).', [AMascara]);
  Dados := DadosDoQR(ADados, ANivel, AVersaoMinima, Versao);

  Simbolo.Iniciar(Versao);
  Simbolo.PadroesFixos(Versao);
  Simbolo.Dados(Intercalar(Dados, Versao, ANivel));

  Melhor := AMascara;
  if Melhor < 0 then
  begin
    Menor := MaxInt;
    for Mascara := 0 to 7 do
    begin
      Simbolo.Mascarar(Mascara);
      Simbolo.Formato(ANivel, Mascara);
      Pontos := Simbolo.Penalidade;
      if Pontos < Menor then
      begin
        Menor := Pontos;
        Melhor := Mascara;
      end;
      Simbolo.Mascarar(Mascara);
    end;
  end;
  Simbolo.Mascarar(Melhor);
  Simbolo.Formato(ANivel, Melhor);

  Result.Tamanho := Simbolo.Tamanho;
  Result.Versao := Versao;
  Result.Nivel := ANivel;
  Result.Mascara := Melhor;
  Result.FEscuros := Simbolo.Escuros;
end;

end.
