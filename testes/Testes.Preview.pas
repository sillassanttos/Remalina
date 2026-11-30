unit Testes.Preview;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Preview.Calculos;

type
  /// Contas da pré-visualização, sem janela.
  [TestFixture]
  TTestesPreview = class
  private
    FGeometria: TGeometria;
    procedure Perto(AEsperado, AObtido: Double);
  public
    [Setup]
    procedure Preparar;

    [Test] procedure NavegacaoComecaNaPrimeiraPagina;
    [Test] procedure NavegacaoNaoPassaDasPontas;
    [Test] procedure IrParaLimitaAoIntervalo;
    [Test] procedure NumeroDigitadoTrocaDePagina;
    [Test] procedure TextoQueNaoENumeroNaoMudaAPagina;
    [Test] procedure UmaPaginaSoNaoNavega;
    [Test] procedure CemPorCentoUsaOTamanhoReal;
    [Test] procedure ZoomSobeEDescePelosNiveis;
    [Test] procedure ZoomEntreNiveisVaiAoVizinho;
    [Test] procedure ZoomParaNasPontas;
    [Test] procedure ZoomAbaixoDoMinimoNaoSobeAoDiminuir;
    [Test] procedure LarguraOcupaAAreaSemBarra;
    [Test] procedure LarguraDescontaABarraQuandoPrecisaRolar;
    [Test] procedure PaginaInteiraCabeNasDuasDirecoes;
    [Test] procedure AjusteNaoPassaDoZoomMaximo;
    [Test] procedure AjusteEmJanelaMinusculaContinuaPositivo;
    [Test] procedure ModoPercentualNaoDependeDaArea;
    [Test] procedure SemExcessoNaoHaRolagem;
    [Test] procedure UmaBarraPodeExigirAOutra;
    [Test] procedure RolagemFicaDentroDoConteudo;
    [Test] procedure ZoomMantemOCentroDaTela;
    [Test] procedure PaginaECentralizadaQuandoSobraEspaco;
    [Test] procedure PaginaMaiorQueAAreaSegueARolagem;
    [Test] procedure NomeDeArquivoVemDoTitulo;
  end;

implementation

procedure TTestesPreview.Preparar;
var
  Config: TConfiguracaoPagina;
begin
  Config := TConfiguracaoPagina.Padrao;
  Config.Papel := paA4;
  FGeometria := CalcularGeometria(Config);
end;

procedure TTestesPreview.Perto(AEsperado, AObtido: Double);
begin
  Assert.IsTrue(Abs(AEsperado - AObtido) < 0.001,
    Format('esperado %g, obtido %g', [AEsperado, AObtido]));
end;

procedure TTestesPreview.NavegacaoComecaNaPrimeiraPagina;
var
  Navegacao: TNavegacao;
begin
  Navegacao := TNavegacao.Criar(3);
  Assert.AreEqual<Integer>(1, Navegacao.Pagina);
  Assert.AreEqual<Integer>(3, Navegacao.Total);
  Assert.IsFalse(Navegacao.PodeVoltar);
  Assert.IsTrue(Navegacao.PodeAvancar);
end;

procedure TTestesPreview.NavegacaoNaoPassaDasPontas;
var
  Navegacao: TNavegacao;
begin
  Navegacao := TNavegacao.Criar(3);
  Assert.IsFalse(Navegacao.Anterior);
  Assert.IsTrue(Navegacao.Proxima);
  Assert.AreEqual<Integer>(2, Navegacao.Pagina);
  Assert.IsTrue(Navegacao.Ultima);
  Assert.IsFalse(Navegacao.Proxima);
  Assert.AreEqual<Integer>(3, Navegacao.Pagina);
  Assert.IsFalse(Navegacao.PodeAvancar);
  Assert.IsTrue(Navegacao.Anterior);
  Assert.IsTrue(Navegacao.Primeira);
  Assert.AreEqual<Integer>(1, Navegacao.Pagina);
end;

procedure TTestesPreview.IrParaLimitaAoIntervalo;
var
  Navegacao: TNavegacao;
begin
  Navegacao := TNavegacao.Criar(5);
  Navegacao.IrPara(99);
  Assert.AreEqual<Integer>(5, Navegacao.Pagina);
  Navegacao.IrPara(-2);
  Assert.AreEqual<Integer>(1, Navegacao.Pagina);
end;

procedure TTestesPreview.NumeroDigitadoTrocaDePagina;
var
  Navegacao: TNavegacao;
begin
  Navegacao := TNavegacao.Criar(5);
  Assert.IsTrue(Navegacao.IrParaTexto(' 4 '));
  Assert.AreEqual<Integer>(4, Navegacao.Pagina);
  Assert.IsTrue(Navegacao.IrParaTexto('0'));
  Assert.AreEqual<Integer>(1, Navegacao.Pagina);
  Assert.IsTrue(Navegacao.IrParaTexto('99999999999999999999'));
  Assert.AreEqual<Integer>(5, Navegacao.Pagina);
end;

procedure TTestesPreview.TextoQueNaoENumeroNaoMudaAPagina;
var
  Navegacao: TNavegacao;
  Texto: string;
begin
  Navegacao := TNavegacao.Criar(5);
  Navegacao.IrPara(2);
  for Texto in TArray<string>.Create('', '  ', 'abc', '3a', '-1', '1,5', '$3') do
  begin
    Assert.IsFalse(Navegacao.IrParaTexto(Texto), Texto);
    Assert.AreEqual<Integer>(2, Navegacao.Pagina, Texto);
  end;
end;

procedure TTestesPreview.UmaPaginaSoNaoNavega;
var
  Navegacao: TNavegacao;
begin
  Navegacao := TNavegacao.Criar(1);
  Assert.IsFalse(Navegacao.PodeVoltar);
  Assert.IsFalse(Navegacao.PodeAvancar);
  Assert.IsFalse(Navegacao.Proxima);
end;

procedure TTestesPreview.CemPorCentoUsaOTamanhoReal;
begin
  // 72 pontos ocupam uma polegada da tela.
  Perto(96, 72 * PixelsPorPonto(1, 96));
  Perto(288, 72 * PixelsPorPonto(2, 144));
end;

procedure TTestesPreview.ZoomSobeEDescePelosNiveis;
begin
  Perto(1.1, ZoomAcima(1));
  Perto(0.9, ZoomAbaixo(1));
  Perto(1.5, ZoomAcima(1.25));
end;

procedure TTestesPreview.ZoomEntreNiveisVaiAoVizinho;
begin
  Perto(0.9, ZoomAcima(0.78));
  Perto(0.75, ZoomAbaixo(0.78));
end;

procedure TTestesPreview.ZoomParaNasPontas;
begin
  Perto(ZoomMaximo, ZoomAcima(ZoomMaximo));
  Perto(ZoomMinimo, ZoomAbaixo(ZoomMinimo));
  Perto(ZoomMaximo, LimitarZoom(50));
  Perto(ZoomMinimo, LimitarZoom(0));
end;

procedure TTestesPreview.ZoomAbaixoDoMinimoNaoSobeAoDiminuir;
begin
  // Pode acontecer com "página inteira" em um formulário muito comprido.
  Perto(0.04, ZoomAbaixo(0.04));
  Perto(ZoomMinimo, ZoomAcima(0.04));
end;

procedure TTestesPreview.LarguraOcupaAAreaSemBarra;
var
  Zoom: Double;
begin
  // Área alta o bastante para a página inteira.
  Zoom := ZoomAjustado(zmLarguraPagina, FGeometria, 96, 800, 2000, 12, 17);
  Assert.AreEqual<Integer>(800 - 24,
    Round(FGeometria.LarguraPagina * PixelsPorPonto(Zoom, 96)));
end;

procedure TTestesPreview.LarguraDescontaABarraQuandoPrecisaRolar;
var
  Zoom: Double;
begin
  Zoom := ZoomAjustado(zmLarguraPagina, FGeometria, 96, 800, 500, 12, 17);
  Assert.AreEqual<Integer>(800 - 17 - 24,
    Round(FGeometria.LarguraPagina * PixelsPorPonto(Zoom, 96)));
end;

procedure TTestesPreview.PaginaInteiraCabeNasDuasDirecoes;
const
  Areas: array[0..2, 0..1] of Integer = ((1000, 700), (400, 900), (300, 300));
var
  I, Largura, Altura: Integer;
  Pontos: Double;
begin
  for I := 0 to High(Areas) do
  begin
    Pontos := PixelsPorPonto(ZoomAjustado(zmPaginaInteira, FGeometria, 96, Areas[I, 0],
      Areas[I, 1], 12, 17), 96);
    Largura := Round(FGeometria.LarguraPagina * Pontos);
    Altura := Round(FGeometria.AlturaPagina * Pontos);
    Assert.IsTrue((Largura <= Areas[I, 0] - 24) and (Altura <= Areas[I, 1] - 24), 'sobrou');
    // Em uma das direções a página encosta na margem.
    Assert.IsTrue((Largura = Areas[I, 0] - 24) or (Altura = Areas[I, 1] - 24), 'pequena');
  end;
end;

procedure TTestesPreview.AjusteNaoPassaDoZoomMaximo;
begin
  Perto(ZoomMaximo, ZoomAjustado(zmPaginaInteira, FGeometria, 96, 20000, 20000, 12, 17));
  Perto(ZoomMaximo, ZoomAjustado(zmLarguraPagina, FGeometria, 96, 20000, 100, 12, 17));
end;

procedure TTestesPreview.AjusteEmJanelaMinusculaContinuaPositivo;
begin
  Assert.IsTrue(ZoomAjustado(zmPaginaInteira, FGeometria, 96, 0, 0, 12, 17) > 0);
  Assert.IsTrue(ZoomAjustado(zmLarguraPagina, FGeometria, 96, 10, 10, 12, 17) > 0);
end;

procedure TTestesPreview.ModoPercentualNaoDependeDaArea;
begin
  Assert.WillRaise(
    procedure
    begin
      ZoomAjustado(zmPercentual, TGeometria(Default(TGeometria)), 96, 100, 100, 0, 0);
    end, EArgumentException);
end;

procedure TTestesPreview.SemExcessoNaoHaRolagem;
var
  Rolagem: TRolagem;
begin
  Rolagem := CalcularRolagem(500, 400, 500, 400, 17, 17);
  Assert.IsFalse(Rolagem.Horizontal);
  Assert.IsFalse(Rolagem.Vertical);
  Assert.AreEqual<Integer>(500, Rolagem.LarguraArea);
  Assert.AreEqual<Integer>(400, Rolagem.AlturaArea);
end;

procedure TTestesPreview.UmaBarraPodeExigirAOutra;
var
  Rolagem: TRolagem;
begin
  // Só a altura não cabe, mas a barra vertical estreita a área.
  Rolagem := CalcularRolagem(490, 900, 500, 400, 17, 17);
  Assert.IsTrue(Rolagem.Vertical);
  Assert.IsTrue(Rolagem.Horizontal);
  // Só a largura não cabe, mas a barra horizontal rouba altura.
  Rolagem := CalcularRolagem(900, 390, 500, 400, 17, 17);
  Assert.IsTrue(Rolagem.Horizontal);
  Assert.IsTrue(Rolagem.Vertical);
  Assert.AreEqual<Integer>(483, Rolagem.LarguraArea);
  Assert.AreEqual<Integer>(383, Rolagem.AlturaArea);
  // Aqui as barras não atrapalham a outra direção.
  Rolagem := CalcularRolagem(400, 900, 500, 400, 17, 17);
  Assert.IsTrue(Rolagem.Vertical);
  Assert.IsFalse(Rolagem.Horizontal);
end;

procedure TTestesPreview.RolagemFicaDentroDoConteudo;
begin
  Assert.AreEqual<Integer>(0, LimitarRolagem(-10, 100, 300));
  Assert.AreEqual<Integer>(200, LimitarRolagem(999, 100, 300));
  Assert.AreEqual<Integer>(150, LimitarRolagem(150, 100, 300));
  Assert.AreEqual<Integer>(0, LimitarRolagem(50, 400, 300));
end;

procedure TTestesPreview.ZoomMantemOCentroDaTela;
begin
  // Centro em 500 de 1000; dobrando o conteúdo, passa para 1000 de 2000.
  Assert.AreEqual<Integer>(900, RolagemMantendoCentro(400, 200, 1000, 200, 2000));
  // Quando tudo cabia, amplia a partir do meio.
  Assert.AreEqual<Integer>(400, RolagemMantendoCentro(0, 200, 150, 200, 1000));
  // Na vertical, quem via tudo começa pelo topo.
  Assert.AreEqual<Integer>(0, RolagemMantendoCentro(0, 200, 150, 200, 1000, True));
  Assert.AreEqual<Integer>(900, RolagemMantendoCentro(400, 200, 1000, 200, 2000, True));
  // Ao voltar a caber, não sobra rolagem.
  Assert.AreEqual<Integer>(0, RolagemMantendoCentro(900, 200, 2000, 200, 100));
end;

procedure TTestesPreview.PaginaECentralizadaQuandoSobraEspaco;
begin
  Assert.AreEqual<Integer>(150, PosicaoDaPagina(100, 400, 12, 0));
end;

procedure TTestesPreview.PaginaMaiorQueAAreaSegueARolagem;
begin
  Assert.AreEqual<Integer>(12, PosicaoDaPagina(900, 400, 12, 0));
  Assert.AreEqual<Integer>(-88, PosicaoDaPagina(900, 400, 12, 100));
  // No fim da rolagem sobra exatamente a margem.
  Assert.AreEqual<Integer>(400 - 12, PosicaoDaPagina(900, 400, 12, 900 + 24 - 400) + 900);
end;

procedure TTestesPreview.NomeDeArquivoVemDoTitulo;
begin
  Assert.AreEqual('Relatório de clientes.pdf', NomeDeArquivoSugerido('Relatório de clientes'));
  Assert.AreEqual('Vendas 01 2026.pdf', NomeDeArquivoSugerido('Vendas 01/2026...'));
  Assert.AreEqual('relatorio.pdf', NomeDeArquivoSugerido(''));
  Assert.AreEqual('relatorio.pdf', NomeDeArquivoSugerido(' .. '));
  Assert.AreEqual<Integer>(104, Length(NomeDeArquivoSugerido(StringOfChar('a', 300))));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesPreview);

end.
