/// Comandos ESC/POS para impressoras térmicas de cupom. Só monta os bytes: quem envia é o
/// programa (ou Remalina.Impressao.Windows). Não depende de VCL nem de Windows.
///
/// A impressão é em modo texto, com as fontes da impressora: cada coluna da grade ocupa a
/// largura da fonte A (12 pontos) ou, em grades maiores, da fonte B (9 pontos). Itálico,
/// cores e fundos não existem aqui e ficam de fora; imagens não são impressas e são anotadas
/// em Avisos. Códigos de barras e QR Codes usam os comandos da impressora ou vão como imagem.
unit Remalina.Saida.ESCPOS;

interface

uses
  System.SysUtils, System.Classes, System.Math, System.Generics.Collections,
  Remalina.Tipos, Remalina.Documento, Remalina.Codigos, Remalina.QRCode,
  Remalina.Saida.Grade, Remalina.Saida.Arquivo;

const
  /// Pontos por linha em bobina de 80 mm a 203 pontos por polegada.
  PontosBobina80mm = 576;
  /// Pontos por linha da maioria das impressoras de 58 mm (a Epson TM-T20 usa 420).
  PontosBobina58mm = 384;

type
  /// Corte do papel no fim do trabalho. Impressoras sem guilhotina ignoram o comando.
  TCorte = (crNenhum, crParcial, crTotal);

  /// Códigos desenhados pela própria impressora ou enviados como imagem, iguais aos do PDF.
  TModoDosCodigos = (mcDaImpressora, mcImagem);

  TGeradorESCPOS = class
  private
    FLarguraEmPontos: Integer;
    FPontosPorPolegada: Integer;
    FPaginaDeCodigo: TPaginaDeCodigo;
    FMoldura: TMolduraImpressa;
    FCodigos: TModoDosCodigos;
    FCorte: TCorte;
    FCortarCadaPagina: Boolean;
    FEspacamentoDeLinha: Integer;
    FAvancoFinal: Integer;
    FAvisos: TStringList;

    // Estado durante a geração.
    FFluxo: TMemoryStream;
    FConfiguracao: TConfiguracaoPagina;
    /// Largura de uma coluna da grade, em pontos.
    FColuna: Integer;
    FEspacamento: Integer;
    FPagina: Integer;
    FFonteB: Boolean;
    FNegrito: Boolean;
    FSublinhado: Boolean;
    FExpandido: Boolean;

    procedure Gravar(const ABytes: array of Byte);
    procedure GravarDados(const ADados: TBytes);
    procedure Avisar(ALinha: Integer; const ATexto: string);
    procedure ExigirConfiguracao;
    procedure Preparar(ADocumento: TDocumento);
    function UsaFonteB(AEstilos: TEstilos): Boolean;
    function LarguraDoCaractere(AEstilos: TEstilos): Double;
    procedure Atributos(AFonteB, ANegrito, ASublinhado, AExpandido: Boolean);
    procedure Posicionar(AX: Integer);
    procedure MargemEsquerda(AX: Integer);
    procedure Avancar(APontos: Integer);
    procedure Cortar;
    procedure ImprimirLinha(const ATrechos: TLinhaImpressa; ALinha: Integer);
    procedure ImprimirImagem(const ABits: TBytes; ABytesPorLinha, ALinhas: Integer);
    procedure ImprimirBarras(AComando: TComandoBarras);
    procedure ImprimirTextoDasBarras(const ATexto: string; AEsquerda, ALargura: Integer);
    procedure ImprimirQR(AComando: TComandoQR);
    procedure GerarPagina(ADocumento: TDocumento; AIndice: Integer);
  public
    constructor Create;
    destructor Destroy; override;

    /// Os bytes do relatório inteiro.
    function Gerar(ADocumento: TDocumento): TBytes; overload;
    /// Só as páginas informadas, começando em 0, na ordem dada.
    function Gerar(ADocumento: TDocumento; const APaginas: TArray<Integer>): TBytes; overload;
    /// Grava os bytes em arquivo, criando a pasta se preciso.
    procedure SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);

    /// Pontos imprimíveis por linha (576 em 80 mm).
    property LarguraEmPontos: Integer read FLarguraEmPontos write FLarguraEmPontos;
    /// Resolução da impressora: 203 (padrão) ou 180.
    property PontosPorPolegada: Integer read FPontosPorPolegada write FPontosPorPolegada;
    property PaginaDeCodigo: TPaginaDeCodigo read FPaginaDeCodigo write FPaginaDeCodigo;
    property Moldura: TMolduraImpressa read FMoldura write FMoldura;
    property Codigos: TModoDosCodigos read FCodigos write FCodigos;
    property Corte: TCorte read FCorte write FCorte;
    /// Corta depois de cada página, e não só no fim.
    property CortarCadaPagina: Boolean read FCortarCadaPagina write FCortarCadaPagina;
    /// Altura de cada linha, em pontos. Zero segue as linhas por polegada do relatório.
    property EspacamentoDeLinha: Integer read FEspacamentoDeLinha write FEspacamentoDeLinha;
    /// Linhas em branco antes do corte (ou no fim, sem corte).
    property AvancoFinal: Integer read FAvancoFinal write FAvancoFinal;
    /// O que não pôde ser impresso como no relatório, na última geração.
    property Avisos: TStringList read FAvisos;
  end;

/// Os dados do Code 128 como o comando da impressora os espera, com as trocas de conjunto.
function DadosCode128ESCPOS(const ADados: string): TBytes;

implementation

const
  ESC = 27;
  GS = 29;
  LF = 10;

  /// Largura e altura, em pontos, das duas fontes.
  LarguraA = 12;
  AlturaA = 24;
  LarguraB = 9;
  AlturaB = 17;

  /// Número de cada página de código no comando ESC t.
  Tabela: array[TPaginaDeCodigo] of Byte = (2, 3, 19, 16);

  /// Abaixo destas medidas, em milímetros, a leitura começa a falhar.
  BarraMinima = 0.25;
  ModuloQRMinimo = 0.33;

  /// Linhas de pontos enviadas em cada imagem.
  LinhasPorImagem = 256;

  Folga = 0.01;

function DadosCode128ESCPOS(const ADados: string): TBytes;
var
  Valores: TArray<Integer>;
  Saida: TList<Byte>;
  Conjunto, Efetivo: Char;
  I, V: Integer;
  Trocado: Boolean;

  procedure Selecao(ALetra: Char);
  begin
    Saida.Add(Ord('{'));
    Saida.Add(Ord(ALetra));
  end;

begin
  Valores := ValoresCode128(ADados);
  Saida := TList<Byte>.Create;
  try
    case Valores[0] of
      103: Conjunto := 'A';
      104: Conjunto := 'B';
    else
      Conjunto := 'C';
    end;
    Selecao(Conjunto);
    Trocado := False;
    // Os dois últimos valores são o verificador e a parada, que a impressora calcula.
    for I := 1 to High(Valores) - 2 do
    begin
      V := Valores[I];
      Efetivo := Conjunto;
      if Trocado then
        if Conjunto = 'A' then
          Efetivo := 'B'
        else
          Efetivo := 'A';

      if not Trocado and (Efetivo <> 'C') and (V = 98) then
      begin
        Selecao('S');
        Trocado := True;
        Continue;
      end;
      Trocado := False;

      if (Efetivo = 'C') and (V < 100) then
        Saida.Add(V)
      else if (Efetivo <> 'C') and (V < 96) then
      begin
        if (Efetivo = 'A') and (V >= 64) then
          // Caracteres de controle do conjunto A.
          Saida.Add(V - 64)
        else
        begin
          Saida.Add(V + 32);
          // A chave literal é escrita duas vezes.
          if V + 32 = Ord('{') then
            Saida.Add(Ord('{'));
        end;
      end
      else
      begin
        case V of
          99: Conjunto := 'C';
          100: Conjunto := 'B';
          101: Conjunto := 'A';
        else
          raise ERemalina.CreateFmt('Símbolo %d do Code 128 sem comando na impressora.', [V]);
        end;
        Selecao(Conjunto);
      end;
    end;
    Result := Saida.ToArray;
  finally
    Saida.Free;
  end;
end;

constructor TGeradorESCPOS.Create;
begin
  inherited Create;
  FLarguraEmPontos := PontosBobina80mm;
  FPontosPorPolegada := 203;
  FPaginaDeCodigo := pcPC850;
  FMoldura := miGrafica;
  FCodigos := mcDaImpressora;
  FCorte := crParcial;
  FAvisos := TStringList.Create;
end;

destructor TGeradorESCPOS.Destroy;
begin
  FAvisos.Free;
  inherited;
end;

procedure TGeradorESCPOS.Gravar(const ABytes: array of Byte);
begin
  FFluxo.WriteBuffer(ABytes[0], Length(ABytes));
end;

procedure TGeradorESCPOS.GravarDados(const ADados: TBytes);
begin
  if Length(ADados) > 0 then
    FFluxo.WriteBuffer(ADados[0], Length(ADados));
end;

procedure TGeradorESCPOS.Avisar(ALinha: Integer; const ATexto: string);
begin
  FAvisos.Add(Format('Página %d, linha %d: %s', [FPagina, ALinha, ATexto]));
end;

procedure TGeradorESCPOS.ExigirConfiguracao;
begin
  if (FLarguraEmPontos < LarguraA) or (FLarguraEmPontos > 4096) then
    raise ERemalina.CreateFmt('Largura de %d pontos inválida (12 a 4096).', [FLarguraEmPontos]);
  if (FPontosPorPolegada < 1) or (FPontosPorPolegada > 255) then
    raise ERemalina.CreateFmt('Resolução de %d pontos por polegada inválida (1 a 255).',
      [FPontosPorPolegada]);
  if (FEspacamentoDeLinha < 0) or (FEspacamentoDeLinha > 255) then
    raise ERemalina.CreateFmt('Espaçamento de linha de %d pontos inválido (0 a 255).',
      [FEspacamentoDeLinha]);
  if (FAvancoFinal < 0) or (FAvancoFinal > 255) then
    raise ERemalina.CreateFmt('Avanço final de %d linhas inválido (0 a 255).', [FAvancoFinal]);
end;

procedure TGeradorESCPOS.Preparar(ADocumento: TDocumento);
var
  Colunas, Minimo: Integer;
begin
  FConfiguracao := ADocumento.Configuracao;
  if FConfiguracao.Entrelinha = lpp12 then
    raise ERemalina.Create('Em ESC/POS, use 6 ou 8 linhas por polegada.');
  Colunas := FConfiguracao.Colunas;
  if Colunas * LarguraA <= FLarguraEmPontos then
  begin
    FColuna := LarguraA;
    Minimo := AlturaA;
  end
  else if Colunas * LarguraB <= FLarguraEmPontos then
  begin
    FColuna := LarguraB;
    Minimo := AlturaB;
  end
  else
    raise ERemalina.CreateFmt('A grade tem %d colunas e a bobina de %d pontos comporta %d. ' +
      'Use menos colunas.', [Colunas, FLarguraEmPontos, FLarguraEmPontos div LarguraB]);

  FEspacamento := FEspacamentoDeLinha;
  if FEspacamento = 0 then
    FEspacamento := Min(255, Max(Minimo,
      Round(FPontosPorPolegada / LinhasPorPolegada(FConfiguracao.Entrelinha))));

  FFonteB := False;
  FNegrito := False;
  FSublinhado := False;
  FExpandido := False;
end;

// A fonte cuja largura mais se aproxima da densidade do texto.
function TGeradorESCPOS.UsaFonteB(AEstilos: TEstilos): Boolean;
var
  Desejada: Double;
begin
  Desejada := FColuna * CaracteresPorPolegada(FConfiguracao.Densidade) /
    CaracteresPorPolegada(DensidadeDoTexto(AEstilos, FConfiguracao.Densidade));
  Result := Desejada < (LarguraA + LarguraB) / 2;
end;

function TGeradorESCPOS.LarguraDoCaractere(AEstilos: TEstilos): Double;
begin
  if UsaFonteB(AEstilos) then
    Result := LarguraB
  else
    Result := LarguraA;
  if esExpandido in AEstilos then
    Result := Result * 2;
end;

// Envia só o que mudou.
procedure TGeradorESCPOS.Atributos(AFonteB, ANegrito, ASublinhado, AExpandido: Boolean);
begin
  if AFonteB <> FFonteB then
    Gravar([ESC, Ord('M'), Ord(AFonteB)]);
  if ANegrito <> FNegrito then
    Gravar([ESC, Ord('E'), Ord(ANegrito)]);
  if ASublinhado <> FSublinhado then
    Gravar([ESC, Ord('-'), Ord(ASublinhado)]);
  if AExpandido <> FExpandido then
    // Os quatro bits altos são a ampliação na largura.
    Gravar([GS, Ord('!'), $10 * Ord(AExpandido)]);
  FFonteB := AFonteB;
  FNegrito := ANegrito;
  FSublinhado := ASublinhado;
  FExpandido := AExpandido;
end;

procedure TGeradorESCPOS.Posicionar(AX: Integer);
begin
  Gravar([ESC, Ord('$'), Lo(Word(AX)), Hi(Word(AX))]);
end;

procedure TGeradorESCPOS.MargemEsquerda(AX: Integer);
begin
  Gravar([GS, Ord('L'), Lo(Word(AX)), Hi(Word(AX))]);
end;

procedure TGeradorESCPOS.Avancar(APontos: Integer);
begin
  while APontos > 0 do
  begin
    Gravar([ESC, Ord('J'), Min(APontos, 255)]);
    Dec(APontos, 255);
  end;
end;

procedure TGeradorESCPOS.Cortar;
begin
  if FAvancoFinal > 0 then
    Gravar([ESC, Ord('d'), FAvancoFinal]);
  // GS V 65 e 66: avança até a guilhotina e corta (total ou parcial).
  case FCorte of
    crTotal: Gravar([GS, Ord('V'), 65, 0]);
    crParcial: Gravar([GS, Ord('V'), 66, 0]);
  end;
end;

// As fontes da impressora podem ser mais largas que as do relatório. Um trecho que bate em
// outro vai para a direita e, se não couber, para uma linha a mais: nada é descartado.
procedure TGeradorESCPOS.ImprimirLinha(const ATrechos: TLinhaImpressa; ALinha: Integer);
var
  Saidas: TObjectList<TList<TTrechoImpresso>>;

  function Encaixar(ALista: TList<TTrechoImpresso>; var ATrecho: TTrechoImpresso): Boolean;
  var
    Outro: TTrechoImpresso;
    Mudou: Boolean;
    X: Double;
  begin
    X := ATrecho.X;
    repeat
      Mudou := False;
      for Outro in ALista do
        if (X < Outro.X + Outro.Largura - Folga) and (Outro.X < X + ATrecho.Largura - Folga) then
        begin
          X := Outro.X + Outro.Largura;
          // Uma coluna de espaço entre dois textos.
          if not Outro.Moldura then
            X := X + FColuna;
          Mudou := True;
        end;
    until not Mudou;
    Result := X + ATrecho.Largura <= FLarguraEmPontos + Folga;
    if Result then
    begin
      ATrecho.X := X;
      ALista.Add(ATrecho);
    end;
  end;

  procedure Colocar(const ATrecho: TTrechoImpresso);
  var
    Pedaco: TTrechoImpresso;
    Largura, Desejado: Double;
    Inicio, Cabem, I, Primeira: Integer;
    Posto: Boolean;
  begin
    Largura := ATrecho.Largura / Length(ATrecho.Texto);
    Cabem := Max(1, Floor((FLarguraEmPontos + Folga) / Largura));
    if Length(ATrecho.Texto) > Cabem then
      Avisar(ALinha, 'texto maior que a bobina foi dividido: ' + ATrecho.Texto);
    // A continuação de um texto dividido nunca sai acima do começo dele.
    Primeira := 0;
    Inicio := 1;
    while Inicio <= Length(ATrecho.Texto) do
    begin
      Pedaco := ATrecho;
      Pedaco.Texto := Copy(ATrecho.Texto, Inicio, Cabem);
      Pedaco.Largura := Length(Pedaco.Texto) * Largura;
      Desejado := ATrecho.X;
      Pedaco.X := Max(0.0, Min(Desejado, FLarguraEmPontos - Pedaco.Largura));
      Posto := False;
      for I := Primeira to Saidas.Count - 1 do
      begin
        Posto := Encaixar(Saidas[I], Pedaco);
        if Posto then
        begin
          if I > 0 then
            Avisar(ALinha, 'texto passou para a linha de baixo: ' + Pedaco.Texto)
          else if Abs(Pedaco.X - Desejado) > 1 then
            Avisar(ALinha, 'texto deslocado para não encobrir outro nem sair do papel: ' +
              Pedaco.Texto);
          Primeira := I + 1;
          Break;
        end;
      end;
      if not Posto then
      begin
        Saidas.Add(TList<TTrechoImpresso>.Create);
        Saidas.Last.Add(Pedaco);
        Avisar(ALinha, 'texto passou para a linha de baixo: ' + Pedaco.Texto);
        Primeira := Saidas.Count;
      end;
      Inc(Inicio, Cabem);
    end;
  end;

var
  Trecho: TTrechoImpresso;
  Lista: TList<TTrechoImpresso>;
  Ordenados: TLinhaImpressa;
  I, J, X: Integer;
begin
  Saidas := TObjectList<TList<TTrechoImpresso>>.Create(True);
  try
    Saidas.Add(TList<TTrechoImpresso>.Create);
    // As molduras ficam nas colunas delas; os textos se ajustam.
    for Trecho in ATrechos do
      if Trecho.Moldura then
        Saidas[0].Add(Trecho);
    for Trecho in ATrechos do
      if not Trecho.Moldura then
        Colocar(Trecho);

    for Lista in Saidas do
    begin
      Ordenados := Lista.ToArray;
      for I := 1 to High(Ordenados) do
      begin
        Trecho := Ordenados[I];
        J := I - 1;
        while (J >= 0) and (Ordenados[J].X > Trecho.X + Folga) do
        begin
          Ordenados[J + 1] := Ordenados[J];
          Dec(J);
        end;
        Ordenados[J + 1] := Trecho;
      end;

      for I := 0 to High(Ordenados) do
      begin
        Trecho := Ordenados[I];
        if Trecho.Moldura then
          Atributos(UsaFonteB([]), False, False, False)
        else
          Atributos(UsaFonteB(Trecho.Estilos), esNegrito in Trecho.Estilos,
            esSublinhado in Trecho.Estilos, esExpandido in Trecho.Estilos);
        X := Round(Trecho.X);
        // A linha começa na primeira posição.
        if (I > 0) or (X > 0) then
          Posicionar(X);
        GravarDados(CodificarParaImpressora(Trecho.Texto, FPaginaDeCodigo));
      end;
      Gravar([LF]);
    end;
  finally
    Saidas.Free;
  end;
end;

// GS v 0: imagem de um bit por ponto, em faixas para não estourar a memória da impressora.
procedure TGeradorESCPOS.ImprimirImagem(const ABits: TBytes; ABytesPorLinha, ALinhas: Integer);
var
  Inicio, Quantidade: Integer;
begin
  Inicio := 0;
  while Inicio < ALinhas do
  begin
    Quantidade := Min(LinhasPorImagem, ALinhas - Inicio);
    Gravar([GS, Ord('v'), Ord('0'), 0, Lo(Word(ABytesPorLinha)), Hi(Word(ABytesPorLinha)),
      Lo(Word(Quantidade)), Hi(Word(Quantidade))]);
    FFluxo.WriteBuffer(ABits[Inicio * ABytesPorLinha], Quantidade * ABytesPorLinha);
    Inc(Inicio, Quantidade);
  end;
end;

procedure Escurecer(var ABits: TBytes; APosicao, AX, AQuantidade: Integer);
var
  I: Integer;
begin
  for I := AX to AX + AQuantidade - 1 do
    ABits[APosicao + I div 8] := ABits[APosicao + I div 8] or ($80 shr (I mod 8));
end;

procedure TGeradorESCPOS.ImprimirTextoDasBarras(const ATexto: string;
  AEsquerda, ALargura: Integer);
var
  Largura, Cabem, Inicio, X: Integer;
  Pedaco: string;
begin
  Largura := LarguraA;
  if Length(ATexto) * Largura > FLarguraEmPontos then
    Largura := LarguraB;
  Atributos(Largura = LarguraB, False, False, False);
  Cabem := FLarguraEmPontos div Largura;
  Inicio := 1;
  while Inicio <= Length(ATexto) do
  begin
    Pedaco := Copy(ATexto, Inicio, Cabem);
    X := AEsquerda + (ALargura - Length(Pedaco) * Largura) div 2;
    X := Max(0, Min(X, FLarguraEmPontos - Length(Pedaco) * Largura));
    if X > 0 then
      Posicionar(X);
    GravarDados(CodificarParaImpressora(Pedaco, FPaginaDeCodigo));
    Gravar([LF]);
    Inc(Inicio, Cabem);
  end;
end;

procedure TGeradorESCPOS.ImprimirBarras(AComando: TComandoBarras);
const
  /// Número de cada simbologia no comando GS k.
  Sistema: array[TSimbologia] of Byte = (67, 68, 73, 70, 69);
var
  Modulos, Colunas, Linhas, Largura, Altura, X, M, I, K, BytesPorLinha, Quantidade: Integer;
  AreaX, AreaLargura: Integer;
  Dados, Bits: TBytes;
  Nativo: Boolean;

  /// O maior módulo, até AMaximo, que cabe na área sem passar da bobina.
  function Modulo(AMinimo, AMaximo: Integer): Integer;
  begin
    Result := EnsureRange(AreaLargura div AComando.Codigo.TotalDeModulos, AMinimo, AMaximo);
    while (Result > AMinimo) and (Modulos * Result > FLarguraEmPontos) do
      Dec(Result);
  end;

begin
  Modulos := Length(AComando.Codigo.Modulos);
  Colunas := AComando.Coluna2 - AComando.Coluna1 + 1;
  Linhas := AComando.Linha2 - AComando.Linha1 + 1;
  AreaX := (AComando.Coluna1 - 1) * FColuna;
  AreaLargura := Colunas * FColuna;
  Altura := Max(1, (Linhas - Ord(AComando.MostrarTexto)) * FEspacamento);

  Atributos(False, False, False, False);
  Nativo := FCodigos = mcDaImpressora;
  M := 0;
  if Nativo then
  begin
    if AComando.Simbologia = sbCode128 then
      Dados := DadosCode128ESCPOS(AComando.Dados)
    else
      Dados := CodificarParaImpressora(AComando.Codigo.Texto, FPaginaDeCodigo);
    M := Modulo(2, 6);
    if (Modulos * M > FLarguraEmPontos) or (Length(Dados) > 255) then
    begin
      Avisar(AComando.Linha1, 'código de barras grande demais para o comando da impressora; ' +
        'enviado como imagem.');
      Nativo := False;
    end;
  end;
  if not Nativo then
  begin
    M := Modulo(1, MaxInt);
    if Modulos * M > FLarguraEmPontos then
      raise ERemalina.CreateFmt('O código de barras da linha %d não cabe na bobina de %d ' +
        'pontos.', [AComando.Linha1, FLarguraEmPontos]);
  end;
  if M * 25.4 / FPontosPorPolegada < BarraMinima then
    Avisar(AComando.Linha1, 'código de barras com barras finas demais: a leitura pode falhar.');

  Largura := Modulos * M;
  X := Max(0, Min(Round(AreaX + (AreaLargura - Largura) / 2), FLarguraEmPontos - Largura));

  if Nativo then
  begin
    MargemEsquerda(X);
    Gravar([GS, Ord('h'), Min(Altura, 255)]);
    Gravar([GS, Ord('w'), M]);
    // Texto legível abaixo das barras, na fonte A.
    Gravar([GS, Ord('H'), 2 * Ord(AComando.MostrarTexto)]);
    Gravar([GS, Ord('f'), 0]);
    Gravar([GS, Ord('k'), Sistema[AComando.Simbologia], Length(Dados)]);
    GravarDados(Dados);
    MargemEsquerda(0);
    Exit;
  end;

  BytesPorLinha := (X + Largura + 7) div 8;
  Quantidade := Altura;
  SetLength(Bits, BytesPorLinha * Quantidade);
  for I := 0 to Modulos - 1 do
    if AComando.Codigo.Modulos[I] then
      Escurecer(Bits, 0, X + I * M, M);
  for K := 1 to Quantidade - 1 do
    Move(Bits[0], Bits[K * BytesPorLinha], BytesPorLinha);
  ImprimirImagem(Bits, BytesPorLinha, Quantidade);
  if AComando.MostrarTexto then
    ImprimirTextoDasBarras(AComando.Codigo.Texto, X, Largura);
end;

procedure TGeradorESCPOS.ImprimirQR(AComando: TComandoQR);
var
  Lado, AreaX, AreaLargura, AreaAltura, M, Largura, X, Antes, Linha, Coluna, K: Integer;
  BytesPorLinha: Integer;
  Dados, Bits: TBytes;
begin
  Lado := AComando.Matriz.Tamanho;
  AreaX := (AComando.Coluna1 - 1) * FColuna;
  AreaLargura := (AComando.Coluna2 - AComando.Coluna1 + 1) * FColuna;
  AreaAltura := (AComando.Linha2 - AComando.Linha1 + 1) * FEspacamento;

  M := Max(1, Min(AreaLargura, AreaAltura) div (Lado + 2 * ZonaQR));
  if FCodigos = mcDaImpressora then
    M := Min(M, 16);
  while (M > 1) and (Lado * M > FLarguraEmPontos) do
    Dec(M);
  if Lado * M > FLarguraEmPontos then
    raise ERemalina.CreateFmt('O QR Code da linha %d não cabe na bobina de %d pontos.',
      [AComando.Linha1, FLarguraEmPontos]);
  if M * 25.4 / FPontosPorPolegada < ModuloQRMinimo then
    Avisar(AComando.Linha1, 'QR Code com módulos pequenos demais: a leitura pode falhar.');

  Largura := Lado * M;
  X := Max(0, Min(Round(AreaX + (AreaLargura - Largura) / 2), FLarguraEmPontos - Largura));
  // A margem em branco acima e abaixo.
  Antes := Max(0, (AreaAltura - Largura) div 2);

  Atributos(False, False, False, False);
  Avancar(Antes);
  if FCodigos = mcDaImpressora then
  begin
    Dados := TEncoding.UTF8.GetBytes(AComando.Dados);
    MargemEsquerda(X);
    // Comandos GS ( k do QR Code (49): modelo 2, tamanho do módulo, nível, dados e impressão.
    Gravar([GS, Ord('('), Ord('k'), 4, 0, 49, 65, 50, 0]);
    Gravar([GS, Ord('('), Ord('k'), 3, 0, 49, 67, M]);
    Gravar([GS, Ord('('), Ord('k'), 3, 0, 49, 69, 48 + Ord(AComando.Matriz.Nivel)]);
    Gravar([GS, Ord('('), Ord('k'), Lo(Word(Length(Dados) + 3)), Hi(Word(Length(Dados) + 3)),
      49, 80, 48]);
    GravarDados(Dados);
    Gravar([GS, Ord('('), Ord('k'), 3, 0, 49, 81, 48]);
    MargemEsquerda(0);
  end
  else
  begin
    BytesPorLinha := (X + Largura + 7) div 8;
    SetLength(Bits, BytesPorLinha * Largura);
    for Linha := 0 to Lado - 1 do
    begin
      for Coluna := 0 to Lado - 1 do
        if AComando.Matriz.Escuro(Coluna, Linha) then
          Escurecer(Bits, Linha * M * BytesPorLinha, X + Coluna * M, M);
      for K := 1 to M - 1 do
        Move(Bits[Linha * M * BytesPorLinha], Bits[(Linha * M + K) * BytesPorLinha],
          BytesPorLinha);
    end;
    ImprimirImagem(Bits, BytesPorLinha, Largura);
  end;
  Avancar(Max(0, AreaAltura - Largura - Antes));
end;

procedure TGeradorESCPOS.GerarPagina(ADocumento: TDocumento; AIndice: Integer);
var
  Linhas: TArray<TLinhaImpressa>;
  Codigos: TList<TComandoArea>;
  Comando: TComando;
  Codigo: TComandoArea;
  Linha, Ultima, Coberta, Posicao: Integer;
  Avisado: Boolean;
begin
  FPagina := AIndice + 1;
  Linhas := MontarLinhasImpressas(ADocumento, AIndice, FColuna, LarguraDoCaractere, FMoldura,
    TemCaracteresGraficos(FPaginaDeCodigo), False);

  Codigos := TList<TComandoArea>.Create;
  try
    for Comando in ADocumento.Paginas[AIndice].Comandos do
      if (Comando is TComandoBarras) or (Comando is TComandoQR) then
      begin
        Codigo := TComandoArea(Comando);
        // Na ordem das linhas e, na mesma linha, das colunas.
        Posicao := 0;
        while (Posicao < Codigos.Count) and ((Codigos[Posicao].Linha1 < Codigo.Linha1) or
          ((Codigos[Posicao].Linha1 = Codigo.Linha1) and
          (Codigos[Posicao].Coluna1 <= Codigo.Coluna1))) do
          Inc(Posicao);
        Codigos.Insert(Posicao, Codigo);
      end
      else if Comando is TComandoImagem then
        Avisar(TComandoImagem(Comando).Linha1, 'imagens não são impressas em ESC/POS.');

    // As linhas vazias do fim da página não gastam papel.
    Ultima := 0;
    for Linha := 1 to Length(Linhas) do
      if Length(Linhas[Linha - 1]) > 0 then
        Ultima := Linha;
    for Codigo in Codigos do
      Ultima := Max(Ultima, Codigo.Linha1);

    // Última linha já ocupada por um código.
    Coberta := 0;
    Avisado := False;
    for Linha := 1 to Ultima do
    begin
      for Codigo in Codigos do
        if Codigo.Linha1 = Linha then
        begin
          if Linha <= Coberta then
            Avisar(Linha, 'dois códigos lado a lado são impressos um abaixo do outro.')
          else
            Avisado := False;
          if Codigo is TComandoBarras then
            ImprimirBarras(TComandoBarras(Codigo))
          else
            ImprimirQR(TComandoQR(Codigo));
          Coberta := Max(Coberta, Codigo.Linha2);
        end;

      if Length(Linhas[Linha - 1]) > 0 then
      begin
        if (Linha <= Coberta) and not Avisado then
        begin
          Avisar(Linha, 'o que está ao lado de um código é impresso abaixo dele.');
          Avisado := True;
        end;
        ImprimirLinha(Linhas[Linha - 1], Linha);
      end
      else if Linha > Coberta then
        Gravar([LF]);
    end;
  finally
    Codigos.Free;
  end;
end;

function TGeradorESCPOS.Gerar(ADocumento: TDocumento; const APaginas: TArray<Integer>): TBytes;
var
  I: Integer;
begin
  ADocumento.ExigirPaginas;
  ExigirConfiguracao;
  if Length(APaginas) = 0 then
    raise ERemalina.Create('Nenhuma página foi escolhida.');
  for I in APaginas do
    if (I < 0) or (I >= ADocumento.Paginas.Count) then
      raise ERemalina.CreateFmt('Página %d não existe no relatório.', [I + 1]);

  FAvisos.Clear;
  FFluxo := TMemoryStream.Create;
  try
    Preparar(ADocumento);
    Gravar([ESC, Ord('@')]);
    // Unidades de movimento iguais a um ponto, para as posições serem exatas.
    Gravar([GS, Ord('P'), FPontosPorPolegada, FPontosPorPolegada]);
    Gravar([ESC, Ord('t'), Tabela[FPaginaDeCodigo]]);
    Gravar([ESC, Ord('3'), FEspacamento]);
    for I := 0 to High(APaginas) do
    begin
      GerarPagina(ADocumento, APaginas[I]);
      if FCortarCadaPagina or (I = High(APaginas)) then
        Cortar;
    end;
    // Deixa a impressora como estava.
    Gravar([ESC, Ord('@')]);
    SetLength(Result, FFluxo.Size);
    Move(FFluxo.Memory^, Result[0], FFluxo.Size);
  finally
    FreeAndNil(FFluxo);
  end;
end;

function TGeradorESCPOS.Gerar(ADocumento: TDocumento): TBytes;
var
  Paginas: TArray<Integer>;
  I: Integer;
begin
  ADocumento.ExigirPaginas;
  SetLength(Paginas, ADocumento.Paginas.Count);
  for I := 0 to High(Paginas) do
    Paginas[I] := I;
  Result := Gerar(ADocumento, Paginas);
end;

procedure TGeradorESCPOS.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
var
  Bytes: TBytes;
begin
  Bytes := Gerar(ADocumento);
  GravarArquivo(AArquivo,
    procedure(ADestino: TStream)
    begin
      ADestino.WriteBuffer(Bytes[0], Length(Bytes));
    end);
end;

end.
