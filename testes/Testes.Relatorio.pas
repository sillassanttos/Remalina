unit Testes.Relatorio;

interface

uses
  System.SysUtils, System.Classes,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio;

type
  [TestFixture]
  TTestesRelatorio = class
  private
    FRel: TRemalina;
    FEventos: TStringList;
    procedure Inicio(ARelatorio: TRemalina; ANumeroPagina: Integer);
    procedure Fim(ARelatorio: TRemalina; ANumeroPagina: Integer);
    procedure PulaPagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
    function UltimoTexto: TComandoTexto;
    function Comandos: Integer;
    procedure Perto(AEsperado, AObtido: Double);
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure IniciarCriaPrimeiraPagina;
    [Test] procedure EscreverAntesDeIniciarGeraErro;
    [Test] procedure EscreverDepoisDeFinalizarGeraErro;
    [Test] procedure PosicaoForaDaPaginaGeraErro;
    [Test] procedure ConfigurarDepoisDeIniciarGeraErro;
    [Test] procedure CaixaInvertidaGeraErro;
    [Test] procedure TextoLongoECortadoEAvisa;
    [Test] procedure TextoQueCabeJustoNaoECortado;
    [Test] procedure TextoVazioNaoCriaComando;
    [Test] procedure ValorUsaFormatoBrasileiro;
    [Test] procedure ValorQueNaoCabeGeraErro;
    [Test] procedure EventosDisparamPorPagina;
    [Test] procedure FinalizarDuasVezesDisparaUmaVez;
    [Test] procedure NovaPaginaDentroDeEventoGeraErro;
    [Test] procedure IniciarDeNovoDescartaOAnterior;
    [Test] procedure ColunaDoTextoADireita;
    [Test] procedure ColunaDoTextoCentralizado;
    [Test] procedure CondensadoEExpandidoMudamALargura;
    [Test] procedure MarcasDePaginaSaoSubstituidas;
    [Test] procedure FormularioTemOTamanhoDaGradeMaisAsMargens;
    [Test] procedure A4ReduzSemNuncaAmpliar;
    [Test] procedure PaisagemTrocaLarguraEAltura;
  end;

implementation

procedure TTestesRelatorio.Preparar;
begin
  FRel := TRemalina.Create;
  FEventos := TStringList.Create;
end;

procedure TTestesRelatorio.Limpar;
begin
  FreeAndNil(FEventos);
  FreeAndNil(FRel);
end;

procedure TTestesRelatorio.Inicio(ARelatorio: TRemalina; ANumeroPagina: Integer);
begin
  FEventos.Add('inicio ' + IntToStr(ANumeroPagina));
end;

procedure TTestesRelatorio.Fim(ARelatorio: TRemalina; ANumeroPagina: Integer);
begin
  FEventos.Add('fim ' + IntToStr(ANumeroPagina));
end;

procedure TTestesRelatorio.PulaPagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
begin
  ARelatorio.NovaPagina;
end;

function TTestesRelatorio.UltimoTexto: TComandoTexto;
begin
  Result := FRel.Documento.Paginas.Last.Comandos.Last as TComandoTexto;
end;

function TTestesRelatorio.Comandos: Integer;
begin
  Result := FRel.Documento.Paginas.Last.Comandos.Count;
end;

procedure TTestesRelatorio.Perto(AEsperado, AObtido: Double);
begin
  Assert.IsTrue(Abs(AEsperado - AObtido) < 0.01,
    Format('esperado %g, obtido %g', [AEsperado, AObtido]));
end;

procedure TTestesRelatorio.IniciarCriaPrimeiraPagina;
begin
  Assert.AreEqual<Integer>(0, FRel.PaginaAtual);
  FRel.Iniciar;
  Assert.AreEqual<Integer>(1, FRel.PaginaAtual);
end;

procedure TTestesRelatorio.EscreverAntesDeIniciarGeraErro;
begin
  Assert.WillRaise(procedure begin FRel.Texto(1, 1, 'x'); end, ERemalina);
end;

procedure TTestesRelatorio.EscreverDepoisDeFinalizarGeraErro;
begin
  FRel.Iniciar;
  FRel.Finalizar;
  Assert.WillRaise(procedure begin FRel.Texto(1, 1, 'x'); end, ERemalina);
end;

procedure TTestesRelatorio.PosicaoForaDaPaginaGeraErro;
begin
  FRel.ConfigurarPagina(10, 20);
  FRel.Iniciar;
  Assert.WillRaise(procedure begin FRel.Texto(0, 1, 'x'); end, ERemalina);
  Assert.WillRaise(procedure begin FRel.Texto(11, 1, 'x'); end, ERemalina);
  Assert.WillRaise(procedure begin FRel.Texto(1, 0, 'x'); end, ERemalina);
  Assert.WillRaise(procedure begin FRel.Texto(1, 21, 'x'); end, ERemalina);
end;

procedure TTestesRelatorio.ConfigurarDepoisDeIniciarGeraErro;
begin
  FRel.Iniciar;
  Assert.WillRaise(procedure begin FRel.ConfigurarPagina(10, 10); end, ERemalina);
end;

procedure TTestesRelatorio.CaixaInvertidaGeraErro;
begin
  FRel.Iniciar;
  Assert.WillRaise(procedure begin FRel.Caixa(5, 5, 4, 10); end, ERemalina);
end;

procedure TTestesRelatorio.TextoLongoECortadoEAvisa;
begin
  FRel.ConfigurarPagina(10, 20);
  FRel.Iniciar;
  FRel.Texto(1, 16, 'ABCDEFGHIJ');
  Assert.AreEqual('ABCDE', UltimoTexto.Texto);
  Assert.AreEqual<Integer>(1, FRel.Avisos.Count);
end;

procedure TTestesRelatorio.TextoQueCabeJustoNaoECortado;
begin
  FRel.ConfigurarPagina(10, 20);
  FRel.Iniciar;
  FRel.Texto(1, 16, 'ABCDE');
  FRel.TextoDireita(2, 20, '12345678901234567890');
  Assert.AreEqual<Integer>(0, FRel.Avisos.Count);
end;

procedure TTestesRelatorio.TextoVazioNaoCriaComando;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, '');
  Assert.AreEqual<Integer>(0, Comandos);
end;

procedure TTestesRelatorio.ValorUsaFormatoBrasileiro;
begin
  FRel.Iniciar;
  FRel.Valor(1, 40, 1234567.5);
  Assert.AreEqual('1.234.567,50', UltimoTexto.Texto);
end;

procedure TTestesRelatorio.ValorQueNaoCabeGeraErro;
begin
  FRel.Iniciar;
  Assert.WillRaise(procedure begin FRel.Valor(1, 5, 1234567.5); end, ERemalina);
  Assert.AreEqual<Integer>(0, Comandos);
end;

procedure TTestesRelatorio.EventosDisparamPorPagina;
begin
  FRel.AoIniciarPagina := Inicio;
  FRel.AoEncerrarPagina := Fim;
  FRel.Iniciar;
  FRel.NovaPagina;
  FRel.Finalizar;
  Assert.AreEqual('inicio 1,fim 1,inicio 2,fim 2', string.Join(',', FEventos.ToStringArray));
end;

procedure TTestesRelatorio.FinalizarDuasVezesDisparaUmaVez;
begin
  FRel.AoEncerrarPagina := Fim;
  FRel.Iniciar;
  FRel.Finalizar;
  FRel.Finalizar;
  Assert.AreEqual<Integer>(1, FEventos.Count);
end;

procedure TTestesRelatorio.NovaPaginaDentroDeEventoGeraErro;
begin
  FRel.AoIniciarPagina := PulaPagina;
  Assert.WillRaise(procedure begin FRel.Iniciar; end, ERemalina);
end;

procedure TTestesRelatorio.IniciarDeNovoDescartaOAnterior;
begin
  FRel.Iniciar;
  FRel.NovaPagina;
  FRel.Finalizar;
  FRel.Iniciar;
  Assert.AreEqual<Integer>(1, FRel.PaginaAtual);
  Assert.AreEqual<Integer>(0, Comandos);
end;

procedure TTestesRelatorio.ColunaDoTextoADireita;
begin
  FRel.Iniciar;
  FRel.TextoDireita(1, 80, 'ABCDE');
  // Ocupa as colunas 76 a 80.
  Perto(76, ColunaInicial(UltimoTexto, 'ABCDE', FRel.Documento.Configuracao));
end;

procedure TTestesRelatorio.ColunaDoTextoCentralizado;
begin
  FRel.Iniciar;
  FRel.TextoCentralizado(1, 1, 80, 'ABCD');
  Perto(39, ColunaInicial(UltimoTexto, 'ABCD', FRel.Documento.Configuracao));
end;

procedure TTestesRelatorio.CondensadoEExpandidoMudamALargura;
var
  Config: TConfiguracaoPagina;
begin
  Config := TConfiguracaoPagina.Padrao;
  Perto(12, LarguraEmColunas('123456789012', [], Config));
  Perto(7, LarguraEmColunas('123456789012', [es17cpp], Config));
  Perto(6, LarguraEmColunas('123456789012', [es20cpp], Config));
  Perto(24, LarguraEmColunas('123456789012', [esExpandido], Config));
end;

procedure TTestesRelatorio.MarcasDePaginaSaoSubstituidas;
begin
  Assert.AreEqual('Página 2 de 7', ResolverTexto('Página {pagina} de {paginas}', 2, 7));
end;

procedure TTestesRelatorio.FormularioTemOTamanhoDaGradeMaisAsMargens;
var
  Geometria: TGeometria;
begin
  Geometria := CalcularGeometria(TConfiguracaoPagina.Padrao);
  Perto(80 * 7.2 + 36, Geometria.LarguraPagina);
  Perto(66 * 12 + 36, Geometria.AlturaPagina);
  Perto(1, Geometria.Escala);
end;

procedure TTestesRelatorio.A4ReduzSemNuncaAmpliar;
var
  Config: TConfiguracaoPagina;
begin
  Config := TConfiguracaoPagina.Padrao;
  Config.Papel := paA4;
  Perto((595.28 - 36) / 576, CalcularGeometria(Config).Escala);
  Config.Colunas := 40;
  Config.Linhas := 20;
  Perto(1, CalcularGeometria(Config).Escala);
end;

procedure TTestesRelatorio.PaisagemTrocaLarguraEAltura;
var
  Config: TConfiguracaoPagina;
begin
  Config := TConfiguracaoPagina.Padrao;
  Config.Papel := paA4;
  Config.Orientacao := orPaisagem;
  Perto(841.89, CalcularGeometria(Config).LarguraPagina);
  Perto(595.28, CalcularGeometria(Config).AlturaPagina);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesRelatorio);

end.
