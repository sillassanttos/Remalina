/// Configuração de impressão, posição na folha e o trabalho de impressão do Windows. Nada é
/// enviado a impressoras: o desenho vai para um bitmap na memória, e os testes de envio só
/// usam nomes de impressoras que não existem.
unit Testes.Impressao;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, System.IOUtils,
  Vcl.Graphics, Vcl.Imaging.pngimage,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Saida.Grade,
  Remalina.Saida.ESCPOS, Remalina.Impressao, Remalina.Impressao.Windows,
  Testes.Bytes;

type
  [TestFixture]
  TTestesConfiguracaoDeImpressao = class
  private
    FRel: TRemalina;
    FConfig: TConfiguracaoDeImpressao;
    FPasta: string;
    function Paginas(AInicial, AFinal, ATotal: Integer): string;
    procedure EscreverINI(const AConteudo: string);
    function Arquivo: string;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure ValoresPadrao;
    [Test] procedure ValoresInvalidosGeramErro;
    [Test] procedure EscolhaDasPaginas;
    [Test] procedure IntervaloForaDoRelatorioGeraErro;
    [Test] procedure CopiasRepetemORelatorioInteiro;
    [Test] procedure ModoWindowsNaoGeraComandos;
    [Test] procedure OpcoesChegamAoGeradorTermico;
    [Test] procedure OpcoesChegamAoGeradorMatricial;
    [Test] procedure SalvaECarregaTudo;
    [Test] procedure SalvarMantemAsOutrasSecoes;
    [Test] procedure OQueNaoEstaNoArquivoVoltaAoPadrao;
    [Test] procedure ArquivoInvalidoNaoAlteraNada;
    [Test] procedure ArquivoQueNaoExisteGeraErro;
  end;

  [TestFixture]
  TTestesPosicaoNaFolha = class
  private
    function Medidas(ADpiX, ADpiY, AFisicaL, AFisicaA, AMargemX, AMargemY, AUtilL,
      AUtilA: Integer): TMedidasDaImpressora;
    function Configuracao(ALinhas, AColunas: Integer; ADensidade: TDensidade;
      AEntrelinha: TEntrelinha; APapel: TPapel = paFormulario): TConfiguracaoPagina;
  public
    [Test] procedure CupomEmBobinaEMovidoParaDentroSemReduzir;
    [Test] procedure TamanhoRealComecaNoCantoDaFolha;
    [Test] procedure RelatorioQueCabeFicaNoLugar;
    [Test] procedure RelatorioMaiorEReduzido;
    [Test] procedure ResolucoesDiferentes;
    [Test] procedure MedidasInvalidasGeramErro;
  end;

  /// Uma impressora de mentira: bobina a 203 pontos por polegada, desenhada na memória.
  TDispositivoFalso = class(TDispositivoDeImpressao)
  private
    FImagem: Vcl.Graphics.TBitmap;
    FRegistro: TStringList;
    FPagina: Integer;
  public
    /// A página, contando a partir de 1, em que a impressora falha. Zero nunca falha.
    FalharNaPagina: Integer;
    Papel: TColor;
    constructor Create;
    destructor Destroy; override;
    function Medidas: TMedidasDaImpressora; override;
    procedure IniciarTrabalho(const ANome: string); override;
    function IniciarPagina: HDC; override;
    procedure EncerrarPagina; override;
    procedure EncerrarTrabalho; override;
    procedure Cancelar; override;
    /// Menor retângulo com pixels pretos na última página.
    function Tinta: TRect;
    property Imagem: Vcl.Graphics.TBitmap read FImagem;
    property Registro: TStringList read FRegistro;
  end;

  [TestFixture]
  TTestesImpressaoWindows = class
  private
    FRel: TRemalina;
    FConfig: TConfiguracaoDeImpressao;
    FDispositivo: TDispositivoFalso;
    function Registro: string;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure PaginasECopiasNaOrdem;
    [Test] procedure NomeDoTrabalho;
    [Test] procedure ErroCancelaOTrabalho;
    [Test] procedure PaginaInvalidaNaoComecaOTrabalho;
    [Test] procedure CupomUsaALarguraImprimivel;
    [Test] procedure PapelNaoEPintado;
    [Test] procedure ImagemSaiNaPosicao;
    [Test] procedure ReducaoEAvisada;
  end;

  [TestFixture]
  TTestesEnvio = class
  private
    function Inexistente: string;
  public
    [Test] procedure EnviarExigeNomeEDados;
    [Test] procedure ImpressoraInexistenteGeraErro;
    [Test] procedure ComandosExigemONomeDaImpressora;
    [Test] procedure ListarImpressorasNaoImprime;
  end;

implementation

{ TTestesConfiguracaoDeImpressao }

procedure TTestesConfiguracaoDeImpressao.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(2, 20);
  FRel.Iniciar;
  FRel.Texto(1, 1, 'primeira');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'segunda');
  FRel.Finalizar;
  FConfig := TConfiguracaoDeImpressao.Create;
  FPasta := TPath.Combine(TPath.GetTempPath, 'remalina-' + TPath.GetGUIDFileName);
end;

procedure TTestesConfiguracaoDeImpressao.Limpar;
begin
  FreeAndNil(FConfig);
  FreeAndNil(FRel);
  if TDirectory.Exists(FPasta) then
    TDirectory.Delete(FPasta, True);
end;

function TTestesConfiguracaoDeImpressao.Arquivo: string;
begin
  Result := TPath.Combine(FPasta, 'impressao.ini');
end;

procedure TTestesConfiguracaoDeImpressao.EscreverINI(const AConteudo: string);
begin
  ForceDirectories(FPasta);
  TFile.WriteAllText(Arquivo, '[Impressao]' + sLineBreak + AConteudo, TEncoding.UTF8);
end;

function TTestesConfiguracaoDeImpressao.Paginas(AInicial, AFinal, ATotal: Integer): string;
var
  Pagina: Integer;
begin
  FConfig.PaginaInicial := AInicial;
  FConfig.PaginaFinal := AFinal;
  Result := '';
  for Pagina in FConfig.PaginasSelecionadas(ATotal) do
    Result := Result + IntToStr(Pagina);
end;

procedure TTestesConfiguracaoDeImpressao.ValoresPadrao;
begin
  Assert.IsTrue(FConfig.Modo = imWindows);
  Assert.AreEqual('', FConfig.Impressora);
  Assert.AreEqual<Integer>(1, FConfig.Copias);
  Assert.AreEqual<Integer>(0, FConfig.PaginaInicial);
  Assert.AreEqual<Integer>(0, FConfig.PaginaFinal);
  Assert.IsTrue(FConfig.Ajuste = apReduzirSePreciso);
  Assert.IsTrue(FConfig.PaginaDeCodigo = pcPC850);
  Assert.IsTrue(FConfig.Moldura = miGrafica);
  Assert.AreEqual<Integer>(576, FConfig.LarguraEmPontos);
  Assert.AreEqual<Integer>(203, FConfig.PontosPorPolegada);
  Assert.IsTrue(FConfig.Corte = crParcial);
  Assert.IsTrue(FConfig.Codigos = mcDaImpressora);
  Assert.AreEqual<Double>(8, FConfig.LarguraEmPolegadas);
  Assert.IsTrue(FConfig.DefinirAlturaDaPagina);
  FConfig.Validar;
end;

procedure TTestesConfiguracaoDeImpressao.ValoresInvalidosGeramErro;

  procedure Falha(const AMotivo: string);
  begin
    Assert.WillRaise(
      procedure
      begin
        FConfig.Validar;
      end, ERemalina, AMotivo);
    FConfig.Padrao;
  end;

begin
  FConfig.Copias := 0;
  Falha('zero cópias');
  FConfig.Copias := 1000;
  Falha('cópias demais');
  FConfig.PaginaInicial := -1;
  Falha('página negativa');
  FConfig.PaginaInicial := 3;
  FConfig.PaginaFinal := 2;
  Falha('intervalo invertido');
end;

procedure TTestesConfiguracaoDeImpressao.EscolhaDasPaginas;
begin
  Assert.AreEqual('01234', Paginas(0, 0, 5));
  Assert.AreEqual('12', Paginas(2, 3, 5));
  Assert.AreEqual('234', Paginas(3, 0, 5));
  Assert.AreEqual('01', Paginas(0, 2, 5));
  Assert.AreEqual('4', Paginas(5, 5, 5));
end;

procedure TTestesConfiguracaoDeImpressao.IntervaloForaDoRelatorioGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      Paginas(6, 0, 5);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      Paginas(1, 6, 5);
    end, ERemalina);
end;

procedure TTestesConfiguracaoDeImpressao.CopiasRepetemORelatorioInteiro;
var
  Uma, Tres: TBytes;
begin
  FConfig.Modo := imESCPOS;
  Uma := FConfig.GerarBytes(FRel.Documento);
  FConfig.Copias := 3;
  Tres := FConfig.GerarBytes(FRel.Documento);
  Assert.AreEqual(EmHexa(Uma) + ' ' + EmHexa(Uma) + ' ' + EmHexa(Uma), EmHexa(Tres));
end;

procedure TTestesConfiguracaoDeImpressao.ModoWindowsNaoGeraComandos;
begin
  Assert.WillRaise(
    procedure
    begin
      FConfig.GerarBytes(FRel.Documento);
    end, ERemalina);
end;

procedure TTestesConfiguracaoDeImpressao.OpcoesChegamAoGeradorTermico;
var
  Bytes: TBytes;
begin
  FConfig.Modo := imESCPOS;
  FConfig.Corte := crTotal;
  FConfig.PaginaDeCodigo := pcPC860;
  FConfig.AvancoFinal := 2;
  FConfig.EspacamentoDeLinha := 40;
  FConfig.PaginaInicial := 2;
  Bytes := FConfig.GerarBytes(FRel.Documento);
  Assert.IsTrue(Procurar(Bytes, LerHexa('1B 74 03 1B 33 28')) >= 0);
  Assert.IsTrue(Procurar(Bytes, LerHexa('1B 64 02 1D 56 41 00')) >= 0);
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('segunda')) >= 0);
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('primeira')) < 0);
  // Vinte colunas não cabem em 100 pontos.
  FConfig.LarguraEmPontos := 100;
  Assert.WillRaise(
    procedure
    begin
      FConfig.GerarBytes(FRel.Documento);
    end, ERemalina);
end;

procedure TTestesConfiguracaoDeImpressao.OpcoesChegamAoGeradorMatricial;
var
  Avisos: TStringList;
  Bytes: TBytes;
begin
  FRel.Iniciar;
  FRel.QRCode(1, 1, 2, 4, 'AB');
  FRel.Finalizar;
  FConfig.Modo := imESCP;
  FConfig.PaginaDeCodigo := pcPC860;
  FConfig.DefinirAlturaDaPagina := False;
  Avisos := TStringList.Create;
  try
    Bytes := FConfig.GerarBytes(FRel.Documento, Avisos);
    Assert.IsTrue(Procurar(Bytes, LerHexa('1B 28 74 03 00 01 07 00')) >= 0);
    Assert.IsTrue(Procurar(Bytes, LerHexa('1B 43')) < 0);
    Assert.AreEqual<Integer>(1, Avisos.Count);
  finally
    Avisos.Free;
  end;
end;

procedure TTestesConfiguracaoDeImpressao.SalvaECarregaTudo;
var
  Lida: TConfiguracaoDeImpressao;
begin
  FConfig.Modo := imESCP;
  FConfig.Impressora := 'Impressora de Demonstração (balcão)';
  FConfig.NomeDoTrabalho := 'Relação de itens';
  FConfig.Copias := 3;
  FConfig.PaginaInicial := 2;
  FConfig.PaginaFinal := 4;
  FConfig.Ajuste := apTamanhoReal;
  FConfig.PaginaDeCodigo := pcPC860;
  FConfig.Moldura := miSimples;
  FConfig.LarguraEmPontos := 384;
  FConfig.PontosPorPolegada := 180;
  FConfig.Corte := crTotal;
  FConfig.CortarCadaPagina := True;
  FConfig.Codigos := mcImagem;
  FConfig.EspacamentoDeLinha := 24;
  FConfig.AvancoFinal := 5;
  FConfig.LarguraEmPolegadas := 13.6;
  FConfig.PosicionarComEspacos := True;
  FConfig.DefinirAlturaDaPagina := False;
  FConfig.Salvar(Arquivo);

  Lida := TConfiguracaoDeImpressao.Create;
  try
    Lida.Carregar(Arquivo);
    Assert.IsTrue(Lida.Modo = imESCP);
    Assert.AreEqual(FConfig.Impressora, Lida.Impressora);
    Assert.AreEqual(FConfig.NomeDoTrabalho, Lida.NomeDoTrabalho);
    Assert.AreEqual<Integer>(3, Lida.Copias);
    Assert.AreEqual<Integer>(2, Lida.PaginaInicial);
    Assert.AreEqual<Integer>(4, Lida.PaginaFinal);
    Assert.IsTrue(Lida.Ajuste = apTamanhoReal);
    Assert.IsTrue(Lida.PaginaDeCodigo = pcPC860);
    Assert.IsTrue(Lida.Moldura = miSimples);
    Assert.AreEqual<Integer>(384, Lida.LarguraEmPontos);
    Assert.AreEqual<Integer>(180, Lida.PontosPorPolegada);
    Assert.IsTrue(Lida.Corte = crTotal);
    Assert.IsTrue(Lida.CortarCadaPagina);
    Assert.IsTrue(Lida.Codigos = mcImagem);
    Assert.AreEqual<Integer>(24, Lida.EspacamentoDeLinha);
    Assert.AreEqual<Integer>(5, Lida.AvancoFinal);
    Assert.AreEqual<Double>(13.6, Lida.LarguraEmPolegadas);
    Assert.IsTrue(Lida.PosicionarComEspacos);
    Assert.IsFalse(Lida.DefinirAlturaDaPagina);
  finally
    Lida.Free;
  end;
  // O arquivo é legível e o número não depende do idioma do Windows.
  Assert.Contains(TFile.ReadAllText(Arquivo, TEncoding.UTF8), 'Corte=crTotal');
  Assert.Contains(TFile.ReadAllText(Arquivo, TEncoding.UTF8), 'LarguraEmPolegadas=13.6');
end;

procedure TTestesConfiguracaoDeImpressao.SalvarMantemAsOutrasSecoes;
var
  Conteudo: string;
begin
  EscreverINI('Antiga=1' + sLineBreak + '[Outra]' + sLineBreak + 'Chave=valor');
  FConfig.Salvar(Arquivo);
  Conteudo := TFile.ReadAllText(Arquivo, TEncoding.UTF8);
  Assert.Contains(Conteudo, '[Outra]');
  Assert.Contains(Conteudo, 'Chave=valor');
  Assert.IsFalse(Conteudo.Contains('Antiga'));
end;

procedure TTestesConfiguracaoDeImpressao.OQueNaoEstaNoArquivoVoltaAoPadrao;
begin
  EscreverINI('Copias=2');
  FConfig.Modo := imESCPOS;
  FConfig.Carregar(Arquivo);
  Assert.AreEqual<Integer>(2, FConfig.Copias);
  Assert.IsTrue(FConfig.Modo = imWindows);
end;

procedure TTestesConfiguracaoDeImpressao.ArquivoInvalidoNaoAlteraNada;

  procedure Falha(const AConteudo: string);
  begin
    EscreverINI('Impressora=Outra' + sLineBreak + AConteudo);
    Assert.WillRaise(
      procedure
      begin
        FConfig.Carregar(Arquivo);
      end, ERemalina, AConteudo);
    Assert.AreEqual('Minha', FConfig.Impressora, AConteudo);
  end;

begin
  FConfig.Impressora := 'Minha';
  Falha('Modo=imLaser');
  Falha('Corte=7');
  Falha('Copias=duas');
  Falha('Copias=0');
  Falha('CortarCadaPagina=sim');
  Falha('LarguraEmPolegadas=oito');
end;

procedure TTestesConfiguracaoDeImpressao.ArquivoQueNaoExisteGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      FConfig.Carregar(Arquivo);
    end, ERemalina);
end;

{ TTestesPosicaoNaFolha }

function TTestesPosicaoNaFolha.Medidas(ADpiX, ADpiY, AFisicaL, AFisicaA, AMargemX, AMargemY,
  AUtilL, AUtilA: Integer): TMedidasDaImpressora;
begin
  Result.PontosPorPolegadaX := ADpiX;
  Result.PontosPorPolegadaY := ADpiY;
  Result.LarguraFisica := AFisicaL;
  Result.AlturaFisica := AFisicaA;
  Result.MargemEsquerda := AMargemX;
  Result.MargemSuperior := AMargemY;
  Result.LarguraUtil := AUtilL;
  Result.AlturaUtil := AUtilA;
end;

function TTestesPosicaoNaFolha.Configuracao(ALinhas, AColunas: Integer;
  ADensidade: TDensidade; AEntrelinha: TEntrelinha; APapel: TPapel): TConfiguracaoPagina;
begin
  Result := TConfiguracaoPagina.Padrao;
  Result.Linhas := ALinhas;
  Result.Colunas := AColunas;
  Result.Densidade := ADensidade;
  Result.Entrelinha := AEntrelinha;
  Result.Papel := APapel;
end;

procedure TTestesPosicaoNaFolha.CupomEmBobinaEMovidoParaDentroSemReduzir;
var
  Posicao: TPosicaoNaFolha;
begin
  // 48 colunas a 17 por polegada são 568,4 pontos dos 576 imprimíveis; com a margem do
  // relatório passariam da área.
  Posicao := PosicionarNaFolha(Medidas(203, 203, 639, 2400, 24, 0, 576, 2400),
    Configuracao(20, 48, cpp17, lpp8), apReduzirSePreciso);
  Assert.AreEqual<Double>(1, Posicao.Escala);
  // A grade começa em 576 - 568,4 = 7,6; a margem do relatório, 50,75, fica para fora.
  Assert.AreEqual<Integer>(-43, Posicao.Esquerda);
  Assert.AreEqual<Integer>(0, Posicao.Topo);
  Assert.AreEqual(203 / 72, Posicao.PixelsPorPontoX, 0.000001);
end;

procedure TTestesPosicaoNaFolha.TamanhoRealComecaNoCantoDaFolha;
var
  Posicao: TPosicaoNaFolha;
begin
  Posicao := PosicionarNaFolha(Medidas(203, 203, 639, 2400, 24, 8, 576, 2300),
    Configuracao(20, 48, cpp17, lpp8), apTamanhoReal);
  Assert.AreEqual<Double>(1, Posicao.Escala);
  Assert.AreEqual<Integer>(-24, Posicao.Esquerda);
  Assert.AreEqual<Integer>(-8, Posicao.Topo);
end;

procedure TTestesPosicaoNaFolha.RelatorioQueCabeFicaNoLugar;
var
  Posicao: TPosicaoNaFolha;
begin
  Posicao := PosicionarNaFolha(Medidas(600, 600, 4961, 7016, 100, 100, 4761, 6816),
    Configuracao(66, 80, cpp10, lpp6, paA4), apReduzirSePreciso);
  Assert.AreEqual<Double>(1, Posicao.Escala);
  Assert.AreEqual<Integer>(-100, Posicao.Esquerda);
  Assert.AreEqual<Integer>(-100, Posicao.Topo);
end;

procedure TTestesPosicaoNaFolha.RelatorioMaiorEReduzido;
var
  Posicao: TPosicaoNaFolha;
  Medida: TMedidasDaImpressora;
begin
  // Formulário de 8 polegadas (4800 pixels) em uma área de 4760.
  Medida := Medidas(600, 600, 4960, 7016, 100, 100, 4760, 6816);
  Posicao := PosicionarNaFolha(Medida, Configuracao(66, 80, cpp10, lpp6), apReduzirSePreciso);
  Assert.AreEqual(4760 / 4800, Posicao.Escala, 0.000001);
  Assert.AreEqual<Integer>(-149, Posicao.Esquerda);
  Assert.AreEqual<Integer>(-99, Posicao.Topo);
  Assert.AreEqual(600 / 72 * 4760 / 4800, Posicao.PixelsPorPontoX, 0.000001);
  Assert.AreEqual<Double>(1, PosicionarNaFolha(Medida, Configuracao(66, 80, cpp10, lpp6),
    apTamanhoReal).Escala);
end;

procedure TTestesPosicaoNaFolha.ResolucoesDiferentes;
var
  Posicao: TPosicaoNaFolha;
begin
  Posicao := PosicionarNaFolha(Medidas(120, 72, 1020, 792, 30, 18, 960, 756),
    Configuracao(20, 40, cpp10, lpp6), apReduzirSePreciso);
  Assert.AreEqual(120 / 72, Posicao.PixelsPorPontoX, 0.000001);
  Assert.AreEqual<Double>(1, Posicao.PixelsPorPontoY);
end;

procedure TTestesPosicaoNaFolha.MedidasInvalidasGeramErro;
begin
  Assert.WillRaise(
    procedure
    begin
      PosicionarNaFolha(Medidas(0, 0, 0, 0, 0, 0, 0, 0), Configuracao(20, 40, cpp10, lpp6),
        apReduzirSePreciso);
    end, ERemalina);
end;

{ TDispositivoFalso }

constructor TDispositivoFalso.Create;
begin
  inherited Create;
  FImagem := Vcl.Graphics.TBitmap.Create;
  FImagem.PixelFormat := pf32bit;
  FImagem.SetSize(576, 600);
  FRegistro := TStringList.Create;
  Papel := clWhite;
end;

destructor TDispositivoFalso.Destroy;
begin
  FRegistro.Free;
  FImagem.Free;
  inherited;
end;

function TDispositivoFalso.Medidas: TMedidasDaImpressora;
begin
  Result.PontosPorPolegadaX := 203;
  Result.PontosPorPolegadaY := 203;
  Result.LarguraFisica := 639;
  Result.AlturaFisica := 600;
  Result.MargemEsquerda := 24;
  Result.MargemSuperior := 0;
  Result.LarguraUtil := 576;
  Result.AlturaUtil := 600;
end;

procedure TDispositivoFalso.IniciarTrabalho(const ANome: string);
begin
  FRegistro.Add('trabalho ' + ANome);
end;

function TDispositivoFalso.IniciarPagina: HDC;
begin
  Inc(FPagina);
  if FPagina = FalharNaPagina then
    raise ERemalina.Create('falha simulada');
  FImagem.Canvas.Brush.Color := Papel;
  FImagem.Canvas.FillRect(Rect(0, 0, FImagem.Width, FImagem.Height));
  Result := FImagem.Canvas.Handle;
end;

// A "página" anotada é onde a tinta começa.
procedure TDispositivoFalso.EncerrarPagina;
begin
  GdiFlush;
  FRegistro.Add('pagina ' + IntToStr(Tinta.Left));
end;

procedure TDispositivoFalso.EncerrarTrabalho;
begin
  FRegistro.Add('fim');
end;

procedure TDispositivoFalso.Cancelar;
begin
  FRegistro.Add('cancelado');
end;

function TDispositivoFalso.Tinta: TRect;
var
  X, Y: Integer;
  Linha: PCardinal;
begin
  Result := Rect(MaxInt, MaxInt, -1, -1);
  for Y := 0 to FImagem.Height - 1 do
  begin
    Linha := FImagem.ScanLine[Y];
    for X := 0 to FImagem.Width - 1 do
    begin
      if Linha^ and $00FFFFFF = 0 then
      begin
        if X < Result.Left then
          Result.Left := X;
        if Y < Result.Top then
          Result.Top := Y;
        if X + 1 > Result.Right then
          Result.Right := X + 1;
        Result.Bottom := Y + 1;
      end;
      Inc(Linha);
    end;
  end;
end;

{ TTestesImpressaoWindows }

procedure TTestesImpressaoWindows.Preparar;
var
  Pagina: Integer;
begin
  FRel := TRemalina.Create;
  FRel.Titulo := 'Teste';
  FRel.ConfigurarPagina(10, 48, cpp17, lpp8);
  FRel.Iniciar;
  // Cada página tem um fundo preto que começa em uma coluna diferente.
  for Pagina := 1 to 3 do
  begin
    if Pagina > 1 then
      FRel.NovaPagina;
    FRel.Preencher(2, 10 * (Pagina - 1) + 1, 2, 48, corPreto);
  end;
  FRel.Finalizar;
  FConfig := TConfiguracaoDeImpressao.Create;
  FDispositivo := TDispositivoFalso.Create;
end;

procedure TTestesImpressaoWindows.Limpar;
begin
  FreeAndNil(FDispositivo);
  FreeAndNil(FConfig);
  FreeAndNil(FRel);
end;

function TTestesImpressaoWindows.Registro: string;
begin
  Result := string.Join('|', FDispositivo.Registro.ToStringArray);
end;

procedure TTestesImpressaoWindows.PaginasECopiasNaOrdem;
begin
  FConfig.PaginaInicial := 2;
  FConfig.Copias := 2;
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  // Colunas 11 e 21 a 11,84 pixels cada, a partir de 7,6.
  Assert.AreEqual('trabalho Teste|pagina 126|pagina 245|pagina 126|pagina 245|fim', Registro);
end;

procedure TTestesImpressaoWindows.NomeDoTrabalho;
begin
  FConfig.NomeDoTrabalho := 'Outro nome';
  FConfig.PaginaFinal := 1;
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  Assert.AreEqual('trabalho Outro nome', FDispositivo.Registro[0]);
  FDispositivo.Registro.Clear;
  FConfig.NomeDoTrabalho := '';
  FRel.Documento.Titulo := '';
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  Assert.AreEqual('trabalho Remalina', FDispositivo.Registro[0]);
end;

procedure TTestesImpressaoWindows.ErroCancelaOTrabalho;
begin
  FDispositivo.FalharNaPagina := 2;
  Assert.WillRaise(
    procedure
    begin
      ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
    end, ERemalina);
  Assert.AreEqual('trabalho Teste|pagina 8|cancelado', Registro);
end;

procedure TTestesImpressaoWindows.PaginaInvalidaNaoComecaOTrabalho;
begin
  FConfig.PaginaInicial := 4;
  Assert.WillRaise(
    procedure
    begin
      ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
    end, ERemalina);
  Assert.AreEqual('', Registro);
end;

procedure TTestesImpressaoWindows.CupomUsaALarguraImprimivel;
var
  Tinta: TRect;
begin
  FConfig.PaginaFinal := 1;
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  Tinta := FDispositivo.Tinta;
  Assert.AreEqual<Integer>(8, Tinta.Left);
  Assert.AreEqual<Integer>(576, Tinta.Right);
  // A segunda linha, com 9 pontos de altura, depois da margem de 18.
  Assert.AreEqual(27 * 203 / 72, Tinta.Top, 1);
  Assert.AreEqual(36 * 203 / 72, Tinta.Bottom, 1);
end;

procedure TTestesImpressaoWindows.PapelNaoEPintado;
begin
  FDispositivo.Papel := clSilver;
  FConfig.PaginaFinal := 1;
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  Assert.AreEqual<Integer>(clSilver, FDispositivo.Imagem.Canvas.Pixels[300, 200]);
end;

procedure TTestesImpressaoWindows.ImagemSaiNaPosicao;
var
  Figura: Vcl.Graphics.TBitmap;
  PNG: TPngImage;
  Fluxo: TBytesStream;
begin
  // Uma imagem preta de 4 x 4 pixels esticada nas linhas 4 a 6, colunas 1 a 8.
  Figura := nil;
  PNG := nil;
  Fluxo := nil;
  try
    Figura := Vcl.Graphics.TBitmap.Create;
    Figura.SetSize(4, 4);
    Figura.Canvas.Brush.Color := clBlack;
    Figura.Canvas.FillRect(Rect(0, 0, 4, 4));
    PNG := TPngImage.Create;
    PNG.Assign(Figura);
    Fluxo := TBytesStream.Create;
    PNG.SaveToStream(Fluxo);
    FRel.Iniciar;
    FRel.Imagem(4, 1, 6, 8, Copy(Fluxo.Bytes, 0, Fluxo.Size), aiEsticar);
    FRel.Finalizar;
  finally
    Fluxo.Free;
    PNG.Free;
    Figura.Free;
  end;
  ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo);
  // Coluna 1 começa em 7,75; a linha 4, em (18 + 27) pontos; 8 colunas e 3 linhas.
  Assert.AreEqual(8.0, FDispositivo.Tinta.Left, 1);
  Assert.AreEqual(102.0, FDispositivo.Tinta.Right, 1);
  Assert.AreEqual(127.0, FDispositivo.Tinta.Top, 1);
  Assert.AreEqual(203.0, FDispositivo.Tinta.Bottom, 1);
end;

procedure TTestesImpressaoWindows.ReducaoEAvisada;
var
  Avisos: TStringList;
begin
  Avisos := TStringList.Create;
  try
    ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo, Avisos);
    Assert.AreEqual<Integer>(0, Avisos.Count);
    // Um formulário de 8 polegadas na bobina.
    FreeAndNil(FRel);
    FRel := TRemalina.Create;
    FRel.ConfigurarPagina(10, 80);
    FRel.Iniciar;
    FRel.Finalizar;
    ImprimirNoDispositivo(FRel.Documento, FConfig, FDispositivo, Avisos);
    Assert.AreEqual<Integer>(1, Avisos.Count);
    Assert.Contains(Avisos[0], 'reduzido a 35%');
  finally
    Avisos.Free;
  end;
end;

{ TTestesEnvio }

function TTestesEnvio.Inexistente: string;
begin
  Result := 'Remalina impressora inexistente ' + TPath.GetGUIDFileName;
end;

procedure TTestesEnvio.EnviarExigeNomeEDados;
begin
  Assert.WillRaise(
    procedure
    begin
      EnviarParaImpressora('', TBytes.Create(1));
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      EnviarParaImpressora(Inexistente, nil);
    end, ERemalina);
end;

procedure TTestesEnvio.ImpressoraInexistenteGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      EnviarParaImpressora(Inexistente, TBytes.Create(1));
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      TImpressoraWindows.Create(Inexistente, TConfiguracaoPagina.Padrao).Free;
    end, ERemalina);
end;

procedure TTestesEnvio.ComandosExigemONomeDaImpressora;
var
  Rel: TRemalina;
  Config: TConfiguracaoDeImpressao;
  Modo: TModoDeImpressao;
begin
  Rel := nil;
  Config := TConfiguracaoDeImpressao.Create;
  try
    Rel := TRemalina.Create;
    Rel.ConfigurarPagina(2, 20);
    Rel.Iniciar;
    // Sem nome, os comandos nunca vão para a impressora padrão.
    for Modo in [imESCPOS, imESCP] do
    begin
      Config.Modo := Modo;
      Assert.WillRaise(
        procedure
        begin
          Imprimir(Rel, Config);
        end, ERemalina);
    end;
    // Com um nome que não existe, o erro também vem antes de qualquer trabalho.
    Config.Impressora := Inexistente;
    for Modo := Low(TModoDeImpressao) to High(TModoDeImpressao) do
    begin
      Config.Modo := Modo;
      Assert.WillRaise(
        procedure
        begin
          Imprimir(Rel, Config);
        end, ERemalina);
    end;
  finally
    Rel.Free;
    Config.Free;
  end;
end;

procedure TTestesEnvio.ListarImpressorasNaoImprime;
var
  Nome, Padrao: string;
  Achou: Boolean;
begin
  Padrao := ImpressoraPadrao;
  Achou := Padrao = '';
  for Nome in ListarImpressoras do
  begin
    Assert.AreNotEqual('', Nome);
    Achou := Achou or SameText(Nome, Padrao);
  end;
  Assert.IsTrue(Achou, 'a impressora padrão aparece na lista');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesConfiguracaoDeImpressao);
  TDUnitX.RegisterTestFixture(TTestesPosicaoNaFolha);
  TDUnitX.RegisterTestFixture(TTestesImpressaoWindows);
  TDUnitX.RegisterTestFixture(TTestesEnvio);

end.
