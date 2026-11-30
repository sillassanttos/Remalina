/// Configuração de impressão: o que imprimir, onde e como. Pode ser gravada em arquivo para o
/// programa lembrar a escolha do usuário. Nada é impresso aqui e não há dependência de VCL nem
/// de Windows: para enviar à impressora, veja Remalina.Impressao.Windows.
unit Remalina.Impressao;

interface

uses
  System.SysUtils, System.Classes, System.Math, System.IniFiles, System.TypInfo,
  Remalina.Tipos, Remalina.Documento, Remalina.Saida.Grade, Remalina.Saida.ESCPOS,
  Remalina.Saida.ESCP;

type
  /// Pelo driver do Windows (gráfico), ou por comandos de impressora térmica ou matricial.
  TModoDeImpressao = (imWindows, imESCPOS, imESCP);

  /// Só no modo Windows. apReduzirSePreciso imprime em tamanho real quando o relatório cabe na
  /// área imprimível; senão o move para dentro dela e, se ainda for maior, o reduz.
  /// apTamanhoReal nunca reduz nem move: o que cair fora da área imprimível é perdido.
  TAjusteDeImpressao = (apReduzirSePreciso, apTamanhoReal);

  TConfiguracaoDeImpressao = class
  private
    FModo: TModoDeImpressao;
    FImpressora: string;
    FNomeDoTrabalho: string;
    FCopias: Integer;
    FPaginaInicial: Integer;
    FPaginaFinal: Integer;
    FAjuste: TAjusteDeImpressao;
    FPaginaDeCodigo: TPaginaDeCodigo;
    FMoldura: TMolduraImpressa;
    FLarguraEmPontos: Integer;
    FPontosPorPolegada: Integer;
    FCorte: TCorte;
    FCortarCadaPagina: Boolean;
    FCodigos: TModoDosCodigos;
    FEspacamentoDeLinha: Integer;
    FAvancoFinal: Integer;
    FLarguraEmPolegadas: Double;
    FPosicionarComEspacos: Boolean;
    FDefinirAlturaDaPagina: Boolean;
  public
    constructor Create;
    /// Volta aos valores padrão.
    procedure Padrao;
    /// Gera ERemalina se algum valor não fizer sentido.
    procedure Validar;
    /// As páginas a imprimir, começando em 0, para um relatório com ATotal páginas.
    function PaginasSelecionadas(ATotal: Integer): TArray<Integer>;
    /// Os comandos para a impressora, nos modos ESC/POS e ESC/P, com todas as cópias. Serve
    /// também para quem envia os bytes por outro meio. AAvisos, se informado, recebe o que não
    /// pôde ser impresso como no relatório.
    function GerarBytes(ADocumento: TDocumento; AAvisos: TStrings = nil): TBytes;
    /// Grava na seção [Impressao] de um arquivo INI em UTF-8, criando a pasta se preciso. As
    /// outras seções são mantidas.
    procedure Salvar(const AArquivo: string);
    /// Lê o arquivo gravado por Salvar. O que não estiver nele fica com o valor padrão; um
    /// valor inválido gera ERemalina e nada é alterado.
    procedure Carregar(const AArquivo: string);
    procedure Atribuir(AOrigem: TConfiguracaoDeImpressao);

    property Modo: TModoDeImpressao read FModo write FModo;
    /// Nome da impressora no Windows. Obrigatório nos modos ESC/POS e ESC/P; vazio no modo
    /// Windows usa a impressora padrão.
    property Impressora: string read FImpressora write FImpressora;
    /// Nome que aparece na fila da impressora. Vazio usa o título do relatório.
    property NomeDoTrabalho: string read FNomeDoTrabalho write FNomeDoTrabalho;
    property Copias: Integer read FCopias write FCopias;
    /// Primeira e última página a imprimir, começando em 1. Zero é o começo e o fim.
    property PaginaInicial: Integer read FPaginaInicial write FPaginaInicial;
    property PaginaFinal: Integer read FPaginaFinal write FPaginaFinal;
    property Ajuste: TAjusteDeImpressao read FAjuste write FAjuste;

    // ESC/POS e ESC/P
    property PaginaDeCodigo: TPaginaDeCodigo read FPaginaDeCodigo write FPaginaDeCodigo;
    property Moldura: TMolduraImpressa read FMoldura write FMoldura;

    // ESC/POS (veja TGeradorESCPOS)
    property LarguraEmPontos: Integer read FLarguraEmPontos write FLarguraEmPontos;
    property PontosPorPolegada: Integer read FPontosPorPolegada write FPontosPorPolegada;
    property Corte: TCorte read FCorte write FCorte;
    property CortarCadaPagina: Boolean read FCortarCadaPagina write FCortarCadaPagina;
    property Codigos: TModoDosCodigos read FCodigos write FCodigos;
    property EspacamentoDeLinha: Integer read FEspacamentoDeLinha write FEspacamentoDeLinha;
    property AvancoFinal: Integer read FAvancoFinal write FAvancoFinal;

    // ESC/P (veja TGeradorESCP)
    property LarguraEmPolegadas: Double read FLarguraEmPolegadas write FLarguraEmPolegadas;
    property PosicionarComEspacos: Boolean read FPosicionarComEspacos
      write FPosicionarComEspacos;
    property DefinirAlturaDaPagina: Boolean read FDefinirAlturaDaPagina
      write FDefinirAlturaDaPagina;
  end;

  /// O que o driver informa sobre a folha, em pixels da impressora.
  TMedidasDaImpressora = record
    PontosPorPolegadaX: Integer;
    PontosPorPolegadaY: Integer;
    /// A folha inteira.
    LarguraFisica: Integer;
    AlturaFisica: Integer;
    /// Faixa que a impressora não alcança, à esquerda e acima.
    MargemEsquerda: Integer;
    MargemSuperior: Integer;
    /// A área imprimível.
    LarguraUtil: Integer;
    AlturaUtil: Integer;
  end;

  /// Onde desenhar a página do documento, em coordenadas da área imprimível.
  TPosicaoNaFolha = record
    /// Canto superior esquerdo da página do documento (pode ser negativo).
    Esquerda: Integer;
    Topo: Integer;
    PixelsPorPontoX: Double;
    PixelsPorPontoY: Double;
    /// 1 é o tamanho real.
    Escala: Double;
  end;

function PosicionarNaFolha(const AMedidas: TMedidasDaImpressora;
  const AConfiguracao: TConfiguracaoPagina; AAjuste: TAjusteDeImpressao): TPosicaoNaFolha;

implementation

const
  Secao = 'Impressao';
  MaximoDeCopias = 999;

constructor TConfiguracaoDeImpressao.Create;
begin
  inherited Create;
  Padrao;
end;

procedure TConfiguracaoDeImpressao.Padrao;
begin
  FModo := imWindows;
  FImpressora := '';
  FNomeDoTrabalho := '';
  FCopias := 1;
  FPaginaInicial := 0;
  FPaginaFinal := 0;
  FAjuste := apReduzirSePreciso;
  FPaginaDeCodigo := pcPC850;
  FMoldura := miGrafica;
  FLarguraEmPontos := PontosBobina80mm;
  FPontosPorPolegada := 203;
  FCorte := crParcial;
  FCortarCadaPagina := False;
  FCodigos := mcDaImpressora;
  FEspacamentoDeLinha := 0;
  FAvancoFinal := 0;
  FLarguraEmPolegadas := 8;
  FPosicionarComEspacos := False;
  FDefinirAlturaDaPagina := True;
end;

procedure TConfiguracaoDeImpressao.Atribuir(AOrigem: TConfiguracaoDeImpressao);
begin
  FModo := AOrigem.FModo;
  FImpressora := AOrigem.FImpressora;
  FNomeDoTrabalho := AOrigem.FNomeDoTrabalho;
  FCopias := AOrigem.FCopias;
  FPaginaInicial := AOrigem.FPaginaInicial;
  FPaginaFinal := AOrigem.FPaginaFinal;
  FAjuste := AOrigem.FAjuste;
  FPaginaDeCodigo := AOrigem.FPaginaDeCodigo;
  FMoldura := AOrigem.FMoldura;
  FLarguraEmPontos := AOrigem.FLarguraEmPontos;
  FPontosPorPolegada := AOrigem.FPontosPorPolegada;
  FCorte := AOrigem.FCorte;
  FCortarCadaPagina := AOrigem.FCortarCadaPagina;
  FCodigos := AOrigem.FCodigos;
  FEspacamentoDeLinha := AOrigem.FEspacamentoDeLinha;
  FAvancoFinal := AOrigem.FAvancoFinal;
  FLarguraEmPolegadas := AOrigem.FLarguraEmPolegadas;
  FPosicionarComEspacos := AOrigem.FPosicionarComEspacos;
  FDefinirAlturaDaPagina := AOrigem.FDefinirAlturaDaPagina;
end;

procedure TConfiguracaoDeImpressao.Validar;
begin
  if (FCopias < 1) or (FCopias > MaximoDeCopias) then
    raise ERemalina.CreateFmt('Quantidade de cópias inválida: %d (1 a %d).',
      [FCopias, MaximoDeCopias]);
  if (FPaginaInicial < 0) or (FPaginaFinal < 0) or
    ((FPaginaFinal > 0) and (FPaginaFinal < FPaginaInicial)) then
    raise ERemalina.CreateFmt('Intervalo de páginas inválido: %d a %d.',
      [FPaginaInicial, FPaginaFinal]);
end;

function TConfiguracaoDeImpressao.PaginasSelecionadas(ATotal: Integer): TArray<Integer>;
var
  Primeira, Ultima, I: Integer;
begin
  Validar;
  Primeira := Max(1, FPaginaInicial);
  Ultima := FPaginaFinal;
  if Ultima = 0 then
    Ultima := ATotal;
  if (Primeira > ATotal) or (Ultima > ATotal) or (Ultima < Primeira) then
    raise ERemalina.CreateFmt('O relatório tem %d páginas; não dá para imprimir de %d a %d.',
      [ATotal, Primeira, Ultima]);
  SetLength(Result, Ultima - Primeira + 1);
  for I := 0 to High(Result) do
    Result[I] := Primeira - 1 + I;
end;

function TConfiguracaoDeImpressao.GerarBytes(ADocumento: TDocumento;
  AAvisos: TStrings): TBytes;
var
  Termica: TGeradorESCPOS;
  Matricial: TGeradorESCP;
  Paginas: TArray<Integer>;
  Copia: TBytes;
  I: Integer;
begin
  if FModo = imWindows then
    raise ERemalina.Create('No modo Windows não há comandos para gerar: use ' +
      'Remalina.Impressao.Windows.');
  ADocumento.ExigirPaginas;
  Paginas := PaginasSelecionadas(ADocumento.Paginas.Count);

  if FModo = imESCPOS then
  begin
    Termica := TGeradorESCPOS.Create;
    try
      Termica.LarguraEmPontos := FLarguraEmPontos;
      Termica.PontosPorPolegada := FPontosPorPolegada;
      Termica.PaginaDeCodigo := FPaginaDeCodigo;
      Termica.Moldura := FMoldura;
      Termica.Corte := FCorte;
      Termica.CortarCadaPagina := FCortarCadaPagina;
      Termica.Codigos := FCodigos;
      Termica.EspacamentoDeLinha := FEspacamentoDeLinha;
      Termica.AvancoFinal := FAvancoFinal;
      Copia := Termica.Gerar(ADocumento, Paginas);
      if Assigned(AAvisos) then
        AAvisos.AddStrings(Termica.Avisos);
    finally
      Termica.Free;
    end;
  end
  else
  begin
    Matricial := TGeradorESCP.Create;
    try
      Matricial.LarguraEmPolegadas := FLarguraEmPolegadas;
      Matricial.PaginaDeCodigo := FPaginaDeCodigo;
      Matricial.Moldura := FMoldura;
      Matricial.PosicionarComEspacos := FPosicionarComEspacos;
      Matricial.DefinirAlturaDaPagina := FDefinirAlturaDaPagina;
      Copia := Matricial.Gerar(ADocumento, Paginas);
      if Assigned(AAvisos) then
        AAvisos.AddStrings(Matricial.Avisos);
    finally
      Matricial.Free;
    end;
  end;

  // Cada cópia é um relatório completo, na ordem das páginas.
  SetLength(Result, Length(Copia) * FCopias);
  for I := 0 to FCopias - 1 do
    Move(Copia[0], Result[I * Length(Copia)], Length(Copia));
end;

function FormatoDoArquivo: TFormatSettings;
begin
  Result := TFormatSettings.Create;
  Result.DecimalSeparator := '.';
end;

procedure TConfiguracaoDeImpressao.Salvar(const AArquivo: string);
var
  Arquivo: TMemIniFile;
  Pasta: string;

  procedure Enumerado(const AChave: string; ATipo: PTypeInfo; AValor: Integer);
  begin
    Arquivo.WriteString(Secao, AChave, GetEnumName(ATipo, AValor));
  end;

  procedure Logico(const AChave: string; AValor: Boolean);
  begin
    Arquivo.WriteString(Secao, AChave, IntToStr(Ord(AValor)));
  end;

begin
  Validar;
  Pasta := ExtractFilePath(ExpandFileName(AArquivo));
  if not ForceDirectories(Pasta) then
    raise ERemalina.CreateFmt('Não foi possível criar a pasta "%s".', [Pasta]);
  Arquivo := TMemIniFile.Create(AArquivo, TEncoding.UTF8);
  try
    // Só a nossa seção é reescrita: o arquivo pode guardar outras coisas do programa.
    Arquivo.EraseSection(Secao);
    Enumerado('Modo', TypeInfo(TModoDeImpressao), Ord(FModo));
    Arquivo.WriteString(Secao, 'Impressora', FImpressora);
    Arquivo.WriteString(Secao, 'NomeDoTrabalho', FNomeDoTrabalho);
    Arquivo.WriteInteger(Secao, 'Copias', FCopias);
    Arquivo.WriteInteger(Secao, 'PaginaInicial', FPaginaInicial);
    Arquivo.WriteInteger(Secao, 'PaginaFinal', FPaginaFinal);
    Enumerado('Ajuste', TypeInfo(TAjusteDeImpressao), Ord(FAjuste));
    Enumerado('PaginaDeCodigo', TypeInfo(TPaginaDeCodigo), Ord(FPaginaDeCodigo));
    Enumerado('Moldura', TypeInfo(TMolduraImpressa), Ord(FMoldura));
    Arquivo.WriteInteger(Secao, 'LarguraEmPontos', FLarguraEmPontos);
    Arquivo.WriteInteger(Secao, 'PontosPorPolegada', FPontosPorPolegada);
    Enumerado('Corte', TypeInfo(TCorte), Ord(FCorte));
    Logico('CortarCadaPagina', FCortarCadaPagina);
    Enumerado('Codigos', TypeInfo(TModoDosCodigos), Ord(FCodigos));
    Arquivo.WriteInteger(Secao, 'EspacamentoDeLinha', FEspacamentoDeLinha);
    Arquivo.WriteInteger(Secao, 'AvancoFinal', FAvancoFinal);
    Arquivo.WriteString(Secao, 'LarguraEmPolegadas',
      FloatToStr(FLarguraEmPolegadas, FormatoDoArquivo));
    Logico('PosicionarComEspacos', FPosicionarComEspacos);
    Logico('DefinirAlturaDaPagina', FDefinirAlturaDaPagina);
    Arquivo.UpdateFile;
  finally
    Arquivo.Free;
  end;
end;

procedure TConfiguracaoDeImpressao.Carregar(const AArquivo: string);
var
  Arquivo: TMemIniFile;
  Nova: TConfiguracaoDeImpressao;

  procedure Invalido(const AChave, AValor: string);
  begin
    raise ERemalina.CreateFmt('Configuração de impressão: valor inválido em %s: "%s".',
      [AChave, AValor]);
  end;

  function Enumerado(const AChave: string; ATipo: PTypeInfo; APadrao: Integer): Integer;
  var
    Valor: string;
  begin
    Valor := Arquivo.ReadString(Secao, AChave, GetEnumName(ATipo, APadrao));
    Result := GetEnumValue(ATipo, Valor);
    if (Result < GetTypeData(ATipo)^.MinValue) or (Result > GetTypeData(ATipo)^.MaxValue) then
      Invalido(AChave, Valor);
  end;

  function Inteiro(const AChave: string; APadrao: Integer): Integer;
  var
    Valor: string;
  begin
    Valor := Arquivo.ReadString(Secao, AChave, IntToStr(APadrao));
    if not TryStrToInt(Valor, Result) then
      Invalido(AChave, Valor);
  end;

  function Logico(const AChave: string; APadrao: Boolean): Boolean;
  var
    Valor: string;
  begin
    Valor := Arquivo.ReadString(Secao, AChave, IntToStr(Ord(APadrao)));
    if (Valor <> '0') and (Valor <> '1') then
      Invalido(AChave, Valor);
    Result := Valor = '1';
  end;

  function Decimal(const AChave: string; APadrao: Double): Double;
  var
    Valor: string;
  begin
    Valor := Arquivo.ReadString(Secao, AChave, FloatToStr(APadrao, FormatoDoArquivo));
    if not TryStrToFloat(Valor, Result, FormatoDoArquivo) then
      Invalido(AChave, Valor);
  end;

begin
  if not FileExists(AArquivo) then
    raise ERemalina.CreateFmt('Configuração de impressão não encontrada: "%s".', [AArquivo]);
  Nova := nil;
  Arquivo := TMemIniFile.Create(AArquivo, TEncoding.UTF8);
  try
    Nova := TConfiguracaoDeImpressao.Create;
    Nova.FModo := TModoDeImpressao(Enumerado('Modo', TypeInfo(TModoDeImpressao),
      Ord(Nova.FModo)));
    Nova.FImpressora := Arquivo.ReadString(Secao, 'Impressora', Nova.FImpressora);
    Nova.FNomeDoTrabalho := Arquivo.ReadString(Secao, 'NomeDoTrabalho', Nova.FNomeDoTrabalho);
    Nova.FCopias := Inteiro('Copias', Nova.FCopias);
    Nova.FPaginaInicial := Inteiro('PaginaInicial', Nova.FPaginaInicial);
    Nova.FPaginaFinal := Inteiro('PaginaFinal', Nova.FPaginaFinal);
    Nova.FAjuste := TAjusteDeImpressao(Enumerado('Ajuste', TypeInfo(TAjusteDeImpressao),
      Ord(Nova.FAjuste)));
    Nova.FPaginaDeCodigo := TPaginaDeCodigo(Enumerado('PaginaDeCodigo',
      TypeInfo(TPaginaDeCodigo), Ord(Nova.FPaginaDeCodigo)));
    Nova.FMoldura := TMolduraImpressa(Enumerado('Moldura', TypeInfo(TMolduraImpressa),
      Ord(Nova.FMoldura)));
    Nova.FLarguraEmPontos := Inteiro('LarguraEmPontos', Nova.FLarguraEmPontos);
    Nova.FPontosPorPolegada := Inteiro('PontosPorPolegada', Nova.FPontosPorPolegada);
    Nova.FCorte := TCorte(Enumerado('Corte', TypeInfo(TCorte), Ord(Nova.FCorte)));
    Nova.FCortarCadaPagina := Logico('CortarCadaPagina', Nova.FCortarCadaPagina);
    Nova.FCodigos := TModoDosCodigos(Enumerado('Codigos', TypeInfo(TModoDosCodigos),
      Ord(Nova.FCodigos)));
    Nova.FEspacamentoDeLinha := Inteiro('EspacamentoDeLinha', Nova.FEspacamentoDeLinha);
    Nova.FAvancoFinal := Inteiro('AvancoFinal', Nova.FAvancoFinal);
    Nova.FLarguraEmPolegadas := Decimal('LarguraEmPolegadas', Nova.FLarguraEmPolegadas);
    Nova.FPosicionarComEspacos := Logico('PosicionarComEspacos', Nova.FPosicionarComEspacos);
    Nova.FDefinirAlturaDaPagina := Logico('DefinirAlturaDaPagina',
      Nova.FDefinirAlturaDaPagina);
    Nova.Validar;
    Atribuir(Nova);
  finally
    Nova.Free;
    Arquivo.Free;
  end;
end;

function PosicionarNaFolha(const AMedidas: TMedidasDaImpressora;
  const AConfiguracao: TConfiguracaoPagina; AAjuste: TAjusteDeImpressao): TPosicaoNaFolha;
const
  /// Meio pixel de folga nas comparações.
  Folga = 0.5;
var
  Geometria: TGeometria;
  PontoX, PontoY, GradeX, GradeY, Largura, Altura, Esquerda, Topo: Double;
begin
  if (AMedidas.PontosPorPolegadaX <= 0) or (AMedidas.PontosPorPolegadaY <= 0) or
    (AMedidas.LarguraUtil <= 0) or (AMedidas.AlturaUtil <= 0) then
    raise ERemalina.Create('A impressora não informou medidas válidas.');

  // Pixels por ponto no tamanho real.
  PontoX := AMedidas.PontosPorPolegadaX / 72;
  PontoY := AMedidas.PontosPorPolegadaY / 72;
  Result.Escala := 1;
  // O canto da página do documento coincide com o canto da folha.
  Result.Esquerda := -AMedidas.MargemEsquerda;
  Result.Topo := -AMedidas.MargemSuperior;

  if AAjuste = apReduzirSePreciso then
  begin
    // A grade, que é onde está o conteúdo, em relação à área imprimível.
    Geometria := CalcularGeometria(AConfiguracao);
    GradeX := Geometria.MargemEsquerda * PontoX;
    GradeY := Geometria.MargemSuperior * PontoY;
    Largura := AConfiguracao.Colunas * Geometria.LarguraColuna * Geometria.Escala * PontoX;
    Altura := AConfiguracao.Linhas * Geometria.AlturaLinha * Geometria.Escala * PontoY;
    Esquerda := GradeX - AMedidas.MargemEsquerda;
    Topo := GradeY - AMedidas.MargemSuperior;

    if (Esquerda < -Folga) or (Topo < -Folga) or
      (Esquerda + Largura > AMedidas.LarguraUtil + Folga) or
      (Topo + Altura > AMedidas.AlturaUtil + Folga) then
    begin
      // Reduz só se for maior que a área, e move o mínimo para dentro dela.
      Result.Escala := Min(1.0, Min(AMedidas.LarguraUtil / Largura,
        AMedidas.AlturaUtil / Altura));
      Esquerda := Max(0.0, Min(Esquerda, AMedidas.LarguraUtil - Largura * Result.Escala));
      Topo := Max(0.0, Min(Topo, AMedidas.AlturaUtil - Altura * Result.Escala));
      Result.Esquerda := Round(Esquerda - GradeX * Result.Escala);
      Result.Topo := Round(Topo - GradeY * Result.Escala);
    end;
  end;

  Result.PixelsPorPontoX := PontoX * Result.Escala;
  Result.PixelsPorPontoY := PontoY * Result.Escala;
end;

end.
