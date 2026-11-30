/// Comandos ESC/P para impressoras matriciais (padrão Epson). Só monta os bytes: quem envia é
/// o programa (ou Remalina.Impressao.Windows). Não depende de VCL nem de Windows.
///
/// A impressão é em modo texto, com as densidades da própria impressora, então cada texto fica
/// nas mesmas colunas do PDF. Cores, fundos e imagens não existem aqui. Códigos de barras viram
/// o texto legível, como no TXT; QR Codes e códigos sem texto são anotados em Avisos.
unit Remalina.Saida.ESCP;

interface

uses
  System.SysUtils, System.Classes, System.Math,
  Remalina.Tipos, Remalina.Documento, Remalina.Saida.Grade, Remalina.Saida.Arquivo;

type
  TGeradorESCP = class
  private
    FLarguraEmPolegadas: Double;
    FPaginaDeCodigo: TPaginaDeCodigo;
    FMoldura: TMolduraImpressa;
    FPosicionarComEspacos: Boolean;
    FDefinirAlturaDaPagina: Boolean;
    FAvisos: TStringList;

    // Estado durante a geração. As medidas são em 1/360 de polegada.
    FFluxo: TMemoryStream;
    FConfiguracao: TConfiguracaoPagina;
    FColuna: Integer;
    FLargura: Integer;
    FPosicao: Integer;
    FDensidade: TDensidade;
    FNegrito: Boolean;
    FItalico: Boolean;
    FSublinhado: Boolean;
    FExpandido: Boolean;

    procedure Gravar(const ABytes: array of Byte);
    function LarguraDoCaractere(AEstilos: TEstilos): Double;
    procedure Densidade(ADensidade: TDensidade);
    procedure Atributos(AEstilos: TEstilos);
    procedure Posicionar(AX: Integer; APrimeiro: Boolean);
    procedure ImprimirLinha(const ATrechos: TLinhaImpressa; ALinha, APagina: Integer);
    procedure DefinirAltura;
    procedure AnotarOQueFicaDeFora(ADocumento: TDocumento; AIndice: Integer);
  public
    constructor Create;
    destructor Destroy; override;

    /// Os bytes do relatório inteiro.
    function Gerar(ADocumento: TDocumento): TBytes; overload;
    /// Só as páginas informadas, começando em 0, na ordem dada.
    function Gerar(ADocumento: TDocumento; const APaginas: TArray<Integer>): TBytes; overload;
    /// Grava os bytes em arquivo, criando a pasta se preciso.
    procedure SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);

    /// Largura de impressão: 8 polegadas no carro de 80 colunas; 13,6 no de 132.
    property LarguraEmPolegadas: Double read FLarguraEmPolegadas write FLarguraEmPolegadas;
    /// pcPC850 (padrão) ou pcPC860.
    property PaginaDeCodigo: TPaginaDeCodigo read FPaginaDeCodigo write FPaginaDeCodigo;
    property Moldura: TMolduraImpressa read FMoldura write FMoldura;
    /// Avança com espaços em vez do comando ESC $, para impressoras antigas que não o têm.
    /// Textos depois de um condensado podem ficar até meia coluna fora do lugar.
    property PosicionarComEspacos: Boolean read FPosicionarComEspacos
      write FPosicionarComEspacos;
    /// Informa à impressora a altura da folha (ligado por padrão). Desligue para usar a
    /// configurada no aparelho.
    property DefinirAlturaDaPagina: Boolean read FDefinirAlturaDaPagina
      write FDefinirAlturaDaPagina;
    /// O que não pôde ser impresso como no relatório, na última geração.
    property Avisos: TStringList read FAvisos;
  end;

implementation

const
  ESC = 27;
  LF = 10;
  CR = 13;
  FF = 12;
  /// Liga e desliga a letra condensada.
  SI = 15;
  DC2 = 18;

  UnidadesPorPolegada = 360;
  /// Largura de um caractere em cada densidade, em 1/360 de polegada.
  Passo: array[TDensidade] of Integer = (36, 30, 24, 21, 18);
  /// Comando que escolhe a densidade de base: ESC P (10), ESC M (12) ou ESC g (15).
  Base: array[TDensidade] of Char = ('P', 'M', 'g', 'P', 'M');
  Condensada: array[TDensidade] of Boolean = (False, False, False, True, True);

constructor TGeradorESCP.Create;
begin
  inherited Create;
  FLarguraEmPolegadas := 8;
  FPaginaDeCodigo := pcPC850;
  FMoldura := miGrafica;
  FDefinirAlturaDaPagina := True;
  FAvisos := TStringList.Create;
end;

destructor TGeradorESCP.Destroy;
begin
  FAvisos.Free;
  inherited;
end;

procedure TGeradorESCP.Gravar(const ABytes: array of Byte);
begin
  FFluxo.WriteBuffer(ABytes[0], Length(ABytes));
end;

function TGeradorESCP.LarguraDoCaractere(AEstilos: TEstilos): Double;
begin
  Result := Passo[DensidadeDoTexto(AEstilos, FConfiguracao.Densidade)];
  if esExpandido in AEstilos then
    Result := Result * 2;
end;

procedure TGeradorESCP.Densidade(ADensidade: TDensidade);
begin
  if ADensidade = FDensidade then
    Exit;
  // A condensada não combina com 15 por polegada, então é desligada antes da troca.
  if Condensada[FDensidade] and not Condensada[ADensidade] then
    Gravar([DC2]);
  if Base[ADensidade] <> Base[FDensidade] then
    Gravar([ESC, Ord(Base[ADensidade])]);
  if Condensada[ADensidade] and not Condensada[FDensidade] then
    Gravar([SI]);
  FDensidade := ADensidade;
end;

// Envia só o que mudou.
procedure TGeradorESCP.Atributos(AEstilos: TEstilos);
begin
  Densidade(DensidadeDoTexto(AEstilos, FConfiguracao.Densidade));
  if (esNegrito in AEstilos) <> FNegrito then
  begin
    FNegrito := not FNegrito;
    if FNegrito then
      Gravar([ESC, Ord('E')])
    else
      Gravar([ESC, Ord('F')]);
  end;
  if (esItalico in AEstilos) <> FItalico then
  begin
    FItalico := not FItalico;
    if FItalico then
      Gravar([ESC, Ord('4')])
    else
      Gravar([ESC, Ord('5')]);
  end;
  if (esSublinhado in AEstilos) <> FSublinhado then
  begin
    FSublinhado := not FSublinhado;
    Gravar([ESC, Ord('-'), Ord(FSublinhado)]);
  end;
  if (esExpandido in AEstilos) <> FExpandido then
  begin
    FExpandido := not FExpandido;
    Gravar([ESC, Ord('W'), Ord(FExpandido)]);
  end;
end;

procedure TGeradorESCP.Posicionar(AX: Integer; APrimeiro: Boolean);
var
  Sessenta, Espacos, I: Integer;
begin
  if not FPosicionarComEspacos then
  begin
    // ESC $ mede em 1/60 de polegada. A linha começa na primeira posição.
    Sessenta := Round(AX / 6);
    if not APrimeiro or (Sessenta > 0) then
      Gravar([ESC, Ord('$'), Lo(Word(Sessenta)), Hi(Word(Sessenta))]);
    Exit;
  end;

  // Para voltar, retorna o carro e avança de novo, sem passar de linha.
  if AX < FPosicao - Passo[FConfiguracao.Densidade] div 2 then
  begin
    Gravar([CR]);
    FPosicao := 0;
  end;
  Espacos := Max(0, Round((AX - FPosicao) / Passo[FConfiguracao.Densidade]));
  if Espacos > 0 then
  begin
    Atributos([]);
    for I := 1 to Espacos do
      Gravar([Ord(' ')]);
    Inc(FPosicao, Espacos * Passo[FConfiguracao.Densidade]);
  end;
end;

procedure TGeradorESCP.ImprimirLinha(const ATrechos: TLinhaImpressa; ALinha, APagina: Integer);
var
  Trecho: TTrechoImpresso;
  X, Largura, I: Integer;
  Bytes: TBytes;
begin
  FPosicao := 0;
  for I := 0 to High(ATrechos) do
  begin
    Trecho := ATrechos[I];
    Largura := Round(Trecho.Largura);
    if Largura > FLargura then
      raise ERemalina.CreateFmt('Página %d, linha %d: o texto é mais largo que a impressora: %s',
        [APagina, ALinha, Trecho.Texto]);
    X := Round(Trecho.X);
    // Depois da margem direita a impressora ignoraria a posição ou trocaria de linha.
    if X + Largura > FLargura then
    begin
      X := FLargura - Largura;
      FAvisos.Add(Format('Página %d, linha %d: texto deslocado para caber no papel: %s',
        [APagina, ALinha, Trecho.Texto]));
    end;
    Posicionar(X, I = 0);
    if Trecho.Moldura then
      Atributos([])
    else
      Atributos(Trecho.Estilos);
    Bytes := CodificarParaImpressora(Trecho.Texto, FPaginaDeCodigo);
    FFluxo.WriteBuffer(Bytes[0], Length(Bytes));
    // Um caractere fora do plano básico vira um byte só.
    FPosicao := X + Largura -
      (Length(Trecho.Texto) - Length(Bytes)) * (Largura div Length(Trecho.Texto));
  end;
end;

procedure TGeradorESCP.DefinirAltura;
var
  Polegadas, Linhas: Double;
  PorPolegada: Integer;
begin
  PorPolegada := Round(LinhasPorPolegada(FConfiguracao.Entrelinha));
  if FConfiguracao.Papel = paFormulario then
    // No formulário, a folha tem as linhas da grade.
    Linhas := FConfiguracao.Linhas
  else
  begin
    Polegadas := CalcularGeometria(FConfiguracao).AlturaPagina / 72;
    Linhas := Floor(Polegadas * PorPolegada + 0.001);
    if FConfiguracao.Linhas > Linhas then
      raise ERemalina.CreateFmt('A grade tem %d linhas e a folha comporta %g na matricial.',
        [FConfiguracao.Linhas, Linhas]);
  end;
  if not FDefinirAlturaDaPagina then
    Exit;

  // A carta tem medida exata em polegadas.
  if (FConfiguracao.Papel = paCarta) and (FConfiguracao.Orientacao = orRetrato) then
    Gravar([ESC, Ord('C'), 0, 11])
  else if Linhas <= 127 then
    Gravar([ESC, Ord('C'), Round(Linhas)])
  else
  begin
    Polegadas := Linhas / PorPolegada;
    if (Frac(Polegadas) > 0.001) or (Polegadas > 22) then
      raise ERemalina.CreateFmt('Uma folha de %g linhas não pode ser informada à impressora: ' +
        'use até 127 linhas, ou um número inteiro de polegadas até 22.', [Linhas]);
    Gravar([ESC, Ord('C'), 0, Round(Polegadas)]);
  end;
end;

procedure TGeradorESCP.AnotarOQueFicaDeFora(ADocumento: TDocumento; AIndice: Integer);
var
  Comando: TComando;

  procedure Anotar(AArea: TComandoArea; const ATexto: string);
  begin
    FAvisos.Add(Format('Página %d, linha %d: %s', [AIndice + 1, AArea.Linha1, ATexto]));
  end;

begin
  for Comando in ADocumento.Paginas[AIndice].Comandos do
    if Comando is TComandoQR then
      Anotar(TComandoArea(Comando), 'QR Code não é impresso em ESC/P.')
    else if Comando is TComandoImagem then
      Anotar(TComandoArea(Comando), 'imagens não são impressas em ESC/P.')
    else if Comando is TComandoBarras then
      if TComandoBarras(Comando).MostrarTexto then
        Anotar(TComandoArea(Comando), 'do código de barras, só o texto é impresso em ESC/P.')
      else
        Anotar(TComandoArea(Comando), 'código de barras sem texto não é impresso em ESC/P.');
end;

function TGeradorESCP.Gerar(ADocumento: TDocumento; const APaginas: TArray<Integer>): TBytes;
const
  /// Número de cada página de código no comando ESC ( t.
  Registrada: array[pcPC850..pcPC860] of Byte = (3, 7);
var
  Linhas: TArray<TLinhaImpressa>;
  I, Linha, Ultima, Indice: Integer;
begin
  ADocumento.ExigirPaginas;
  if Length(APaginas) = 0 then
    raise ERemalina.Create('Nenhuma página foi escolhida.');
  for I in APaginas do
    if (I < 0) or (I >= ADocumento.Paginas.Count) then
      raise ERemalina.CreateFmt('Página %d não existe no relatório.', [I + 1]);
  if not (FPaginaDeCodigo in [pcPC850, pcPC860]) then
    raise ERemalina.Create('Em ESC/P, use a página de código PC850 ou PC860.');

  FConfiguracao := ADocumento.Configuracao;
  if FConfiguracao.Entrelinha = lpp12 then
    raise ERemalina.Create('Em ESC/P, use 6 ou 8 linhas por polegada.');
  FColuna := Passo[FConfiguracao.Densidade];
  FLargura := Round(FLarguraEmPolegadas * UnidadesPorPolegada);
  if FConfiguracao.Colunas * FColuna > FLargura then
    raise ERemalina.CreateFmt('A grade tem %d colunas e a impressora de %g polegadas comporta ' +
      '%d nesta densidade.', [FConfiguracao.Colunas, FLarguraEmPolegadas, FLargura div FColuna]);

  FAvisos.Clear;
  FDensidade := cpp10;
  FNegrito := False;
  FItalico := False;
  FSublinhado := False;
  FExpandido := False;
  FFluxo := TMemoryStream.Create;
  try
    Gravar([ESC, Ord('@')]);
    // Põe a página de código na tabela 1, seleciona essa tabela e libera os códigos 128 a 159.
    Gravar([ESC, Ord('('), Ord('t'), 3, 0, 1, Registrada[FPaginaDeCodigo], 0]);
    Gravar([ESC, Ord('t'), 1]);
    Gravar([ESC, Ord('6')]);
    if FConfiguracao.Entrelinha = lpp8 then
      Gravar([ESC, Ord('0')])
    else
      Gravar([ESC, Ord('2')]);
    DefinirAltura;

    for Indice in APaginas do
    begin
      Linhas := MontarLinhasImpressas(ADocumento, Indice, FColuna, LarguraDoCaractere, FMoldura,
        True, True);
      AnotarOQueFicaDeFora(ADocumento, Indice);
      Ultima := -1;
      for Linha := 0 to High(Linhas) do
        if Length(Linhas[Linha]) > 0 then
          Ultima := Linha;
      for Linha := 0 to Ultima do
      begin
        ImprimirLinha(Linhas[Linha], Linha + 1, Indice + 1);
        Gravar([CR, LF]);
      end;
      // O avanço de folha leva ao começo da próxima.
      Gravar([FF]);
    end;
    Gravar([ESC, Ord('@')]);
    SetLength(Result, FFluxo.Size);
    Move(FFluxo.Memory^, Result[0], FFluxo.Size);
  finally
    FreeAndNil(FFluxo);
  end;
end;

function TGeradorESCP.Gerar(ADocumento: TDocumento): TBytes;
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

procedure TGeradorESCP.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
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
