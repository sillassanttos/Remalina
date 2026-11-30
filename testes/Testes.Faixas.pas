/// Faixas: quebra de página, grupos, totais, cabeçalho, rodapé e sumário.
unit Testes.Faixas;

interface

uses
  System.SysUtils, System.Classes,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Faixas;

type
  [TestFixture]
  TTestesFaixas = class
  private
    FRel: TRemalina;
    FFaixas: TFaixas;
    FAnotacoes: TStringList;
    /// Faixa que escreve o texto na primeira linha dela; no cabeçalho repetido, acrescenta '+'.
    function Marca(const ATexto: string): TDesenhoFaixa;
    /// Faixa que anota o total do grupo e o geral.
    function Anota(const ATitulo: string): TDesenhoFaixa;
    /// Os textos da página, na ordem em que foram escritos: 'linha:texto'.
    function Pagina(ANumero: Integer): string;
    procedure Paginas(AQuantidade: Integer);
    /// Página de 10 linhas: cabeçalho na 1, rodapé na 10 e 8 linhas livres.
    procedure Preparar10;
    procedure Detalhes(AQuantidade: Integer; AComecarEm: Integer = 1);
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure DetalhesPassamDePaginaSozinhos;
    [Test] procedure SemCabecalhoNemRodapeUsaAPaginaToda;
    [Test] procedure CabecalhoDoGrupoNaoFicaSozinhoNoPe;
    [Test] procedure CabecalhoDoGrupoERepetidoNaPaginaSeguinte;
    [Test] procedure GrupoSemRepeticao;
    [Test] procedure CincoNiveisRepetemNaOrdem;
    [Test] procedure RodapeQueNaoCabeLevaOCabecalhoJunto;
    [Test] procedure TotaisSaoAcumuladosEmCadaNivel;
    [Test] procedure GrupoSemDetalheMostraCabecalhoERodape;
    [Test] procedure GrupoSemRodapeESemDetalheMostraOCabecalho;
    [Test] procedure FinalizarFechaOsGruposEEscreveOSumario;
    [Test] procedure SumarioQueNaoCabeVaiParaOutraPagina;
    [Test] procedure EspacoNoFimDaPaginaNaoCriaPagina;
    [Test] procedure DetalheDepoisDeEspacoGrandePassaDePagina;
    [Test] procedure NovaPaginaPedidaAoRelatorioTambemRepete;
    [Test] procedure LinhasLivresDiminuem;
    [Test] procedure FaixaMaiorQueAPaginaGeraErro;
    [Test] procedure UsarAntesDeIniciarGeraErro;
    [Test] procedure EventosJaDefinidosGeramErro;
    [Test] procedure FaixaDentroDeFaixaGeraErro;
    [Test] procedure FecharSemGrupoGeraErro;
    [Test] procedure CabecalhoDePaginaDepoisDeIniciarGeraErro;
    [Test] procedure LiberarSemFinalizarSoltaOsEventos;
  end;

implementation

procedure TTestesFaixas.Preparar;
begin
  FRel := TRemalina.Create;
  FFaixas := TFaixas.Create(FRel);
  FAnotacoes := TStringList.Create;
end;

procedure TTestesFaixas.Limpar;
begin
  FreeAndNil(FFaixas);
  FreeAndNil(FRel);
  FreeAndNil(FAnotacoes);
end;

function TTestesFaixas.Marca(const ATexto: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Texto: string;
    begin
      Texto := ATexto;
      if AFaixa.Continuacao then
        Texto := Texto + '+';
      AFaixa.Relatorio.Texto(AFaixa.Linha, 1, Texto);
    end;
end;

function TTestesFaixas.Anota(const ATitulo: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      FAnotacoes.Add(Format('%s %d/%d', [ATitulo, Trunc(FFaixas.Total('valor')),
        Trunc(FFaixas.TotalGeral('VALOR'))]));
    end;
end;

function TTestesFaixas.Pagina(ANumero: Integer): string;
var
  Comando: TComando;
begin
  Result := '';
  for Comando in FRel.Documento.Paginas[ANumero - 1].Comandos do
    if Comando is TComandoTexto then
    begin
      if Result <> '' then
        Result := Result + ' ';
      Result := Result + Format('%d:%s', [TComandoTexto(Comando).Linha,
        TComandoTexto(Comando).Texto]);
    end;
end;

procedure TTestesFaixas.Paginas(AQuantidade: Integer);
begin
  Assert.AreEqual<Integer>(AQuantidade, FRel.Documento.Paginas.Count);
end;

procedure TTestesFaixas.Preparar10;
begin
  FRel.ConfigurarPagina(10, 40);
  FFaixas.CabecalhoDePagina(1, Marca('C'));
  FFaixas.RodapeDePagina(1, Marca('R'));
  FFaixas.Iniciar;
end;

procedure TTestesFaixas.Detalhes(AQuantidade, AComecarEm: Integer);
var
  I: Integer;
begin
  for I := AComecarEm to AComecarEm + AQuantidade - 1 do
    FFaixas.Detalhe(1, Marca('d' + IntToStr(I)));
end;

procedure TTestesFaixas.DetalhesPassamDePaginaSozinhos;
begin
  Preparar10;
  Detalhes(17);
  FFaixas.Finalizar;
  Paginas(3);
  Assert.AreEqual('1:C 2:d1 3:d2 4:d3 5:d4 6:d5 7:d6 8:d7 9:d8 10:R', Pagina(1));
  Assert.AreEqual('1:C 2:d17 10:R', Pagina(3));
end;

procedure TTestesFaixas.SemCabecalhoNemRodapeUsaAPaginaToda;
begin
  FRel.ConfigurarPagina(3, 40);
  FFaixas.Iniciar;
  Detalhes(4);
  FFaixas.Finalizar;
  Assert.AreEqual('1:d1 2:d2 3:d3', Pagina(1));
  Assert.AreEqual('1:d4', Pagina(2));
end;

procedure TTestesFaixas.CabecalhoDoGrupoNaoFicaSozinhoNoPe;
begin
  Preparar10;
  Detalhes(7);
  // Sobra uma linha: o cabeçalho caberia, mas ficaria sozinho.
  FFaixas.AbrirGrupo(1, Marca('G'));
  Detalhes(1, 8);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:d1 3:d2 4:d3 5:d4 6:d5 7:d6 8:d7 10:R', Pagina(1));
  Assert.AreEqual('1:C 2:G 3:d8 10:R', Pagina(2));
end;

procedure TTestesFaixas.CabecalhoDoGrupoERepetidoNaPaginaSeguinte;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'));
  Detalhes(9);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G 3:d1 4:d2 5:d3 6:d4 7:d5 8:d6 9:d7 10:R', Pagina(1));
  Assert.AreEqual('1:C 2:G+ 3:d8 4:d9 10:R', Pagina(2));
end;

procedure TTestesFaixas.GrupoSemRepeticao;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'), 0, nil, False);
  Detalhes(8);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:d8 10:R', Pagina(2));
end;

procedure TTestesFaixas.CincoNiveisRepetemNaOrdem;
var
  Nivel: Integer;
begin
  Preparar10;
  for Nivel := 1 to 5 do
    FFaixas.AbrirGrupo(1, Marca('G' + IntToStr(Nivel)));
  Assert.AreEqual<Integer>(5, FFaixas.Nivel);
  Detalhes(4);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G1 3:G2 4:G3 5:G4 6:G5 7:d1 8:d2 9:d3 10:R', Pagina(1));
  Assert.AreEqual('1:C 2:G1+ 3:G2+ 4:G3+ 5:G4+ 6:G5+ 7:d4 10:R', Pagina(2));
end;

procedure TTestesFaixas.RodapeQueNaoCabeLevaOCabecalhoJunto;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'), 2, Marca('T'));
  Detalhes(6);
  FFaixas.FecharGrupo;
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G 3:d1 4:d2 5:d3 6:d4 7:d5 8:d6 10:R', Pagina(1));
  Assert.AreEqual('1:C 2:G+ 3:T 10:R', Pagina(2));
end;

procedure TTestesFaixas.TotaisSaoAcumuladosEmCadaNivel;
var
  Pai, Filho, Item: Integer;
begin
  FRel.ConfigurarPagina(60, 40);
  FFaixas.Iniciar;
  for Pai := 1 to 2 do
  begin
    FFaixas.AbrirGrupo(0, nil, 1, Anota('pai'));
    for Filho := 1 to 2 do
    begin
      FFaixas.AbrirGrupo(0, nil, 1, Anota('filho'));
      for Item := 1 to 2 do
      begin
        FFaixas.Detalhe(1, Marca('d'));
        FFaixas.Somar('Valor', Pai * 100 + Filho * 10 + Item);
      end;
      FFaixas.FecharGrupo;
    end;
    FFaixas.FecharGrupo;
  end;
  Assert.AreEqual<Integer>(0, FFaixas.Nivel);
  // Sem grupo aberto, Total é o geral; um nome nunca somado vale zero.
  Assert.AreEqual<Currency>(1332, FFaixas.Total('valor'));
  Assert.AreEqual<Currency>(0, FFaixas.TotalGeral('outro'));
  FFaixas.Sumario(1, Anota('geral'));
  FFaixas.Finalizar;
  Assert.AreEqual('filho 223/223|filho 243/466|pai 466/466|filho 423/889|filho 443/1332|' +
    'pai 866/1332|geral 1332/1332', string.Join('|', FAnotacoes.ToStringArray));
end;

procedure TTestesFaixas.GrupoSemDetalheMostraCabecalhoERodape;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'), 1, Marca('T'));
  FFaixas.FecharGrupo;
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G 3:T 10:R', Pagina(1));
end;

procedure TTestesFaixas.GrupoSemRodapeESemDetalheMostraOCabecalho;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'));
  FFaixas.FecharGrupo;
  Detalhes(1);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G 3:d1 10:R', Pagina(1));
end;

procedure TTestesFaixas.FinalizarFechaOsGruposEEscreveOSumario;
begin
  Preparar10;
  FFaixas.Sumario(2, Marca('S'));
  FFaixas.AbrirGrupo(1, Marca('A'), 1, Marca('fimA'));
  FFaixas.AbrirGrupo(1, Marca('B'), 1, Marca('fimB'));
  Detalhes(1);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:A 3:B 4:d1 5:fimB 6:fimA 7:S 10:R', Pagina(1));
  Paginas(1);
end;

procedure TTestesFaixas.SumarioQueNaoCabeVaiParaOutraPagina;
begin
  Preparar10;
  FFaixas.Sumario(3, Marca('S'));
  Detalhes(6);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:S 10:R', Pagina(2));
end;

procedure TTestesFaixas.EspacoNoFimDaPaginaNaoCriaPagina;
begin
  Preparar10;
  Detalhes(7);
  FFaixas.Espaco(5);
  Assert.AreEqual<Integer>(0, FFaixas.LinhasLivres);
  FFaixas.Finalizar;
  Paginas(1);
end;

procedure TTestesFaixas.DetalheDepoisDeEspacoGrandePassaDePagina;
begin
  Preparar10;
  FFaixas.Espaco(20);
  Detalhes(1);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:d1 10:R', Pagina(2));
end;

procedure TTestesFaixas.NovaPaginaPedidaAoRelatorioTambemRepete;
begin
  Preparar10;
  FFaixas.AbrirGrupo(1, Marca('G'));
  Detalhes(1);
  FRel.NovaPagina;
  Detalhes(1, 2);
  FFaixas.NovaPagina;
  Detalhes(1, 3);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:G+ 3:d2 10:R', Pagina(2));
  Assert.AreEqual('1:C 2:G+ 3:d3 10:R', Pagina(3));
end;

procedure TTestesFaixas.LinhasLivresDiminuem;
begin
  Preparar10;
  Assert.AreEqual<Integer>(8, FFaixas.LinhasLivres);
  Assert.AreEqual<Integer>(2, FFaixas.Linha);
  FFaixas.Detalhe(3, Marca('d'));
  Assert.AreEqual<Integer>(5, FFaixas.LinhasLivres);
  Assert.AreEqual<Integer>(5, FFaixas.Linha);
end;

procedure TTestesFaixas.FaixaMaiorQueAPaginaGeraErro;
begin
  Preparar10;
  Assert.WillRaise(
    procedure
    begin
      FFaixas.Detalhe(9, Marca('d'));
    end, ERemalina);
  // Não ficou uma página em branco para trás.
  Paginas(1);
end;

procedure TTestesFaixas.UsarAntesDeIniciarGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      FFaixas.Detalhe(1, Marca('d'));
    end, ERemalina);
end;

procedure TTestesFaixas.EventosJaDefinidosGeramErro;
var
  Outras: TFaixas;
begin
  Preparar10;
  Outras := TFaixas.Create(FRel);
  try
    Assert.WillRaise(
      procedure
      begin
        Outras.Iniciar;
      end, ERemalina);
  finally
    Outras.Free;
  end;
  // O primeiro continua funcionando.
  Detalhes(1);
  FFaixas.Finalizar;
  Assert.AreEqual('1:C 2:d1 10:R', Pagina(1));
end;

procedure TTestesFaixas.FaixaDentroDeFaixaGeraErro;
begin
  Preparar10;
  Assert.WillRaise(
    procedure
    begin
      FFaixas.Detalhe(1,
        procedure(const AFaixa: TFaixa)
        begin
          FFaixas.Detalhe(1, Marca('d'));
        end);
    end, ERemalina);
end;

procedure TTestesFaixas.FecharSemGrupoGeraErro;
begin
  Preparar10;
  Assert.WillRaise(
    procedure
    begin
      FFaixas.FecharGrupo;
    end, ERemalina);
end;

procedure TTestesFaixas.CabecalhoDePaginaDepoisDeIniciarGeraErro;
begin
  Preparar10;
  Assert.WillRaise(
    procedure
    begin
      FFaixas.CabecalhoDePagina(2, Marca('X'));
    end, ERemalina);
end;

procedure TTestesFaixas.LiberarSemFinalizarSoltaOsEventos;
begin
  Preparar10;
  FreeAndNil(FFaixas);
  Assert.IsFalse(Assigned(FRel.AoIniciarPagina));
  Assert.IsFalse(Assigned(FRel.AoEncerrarPagina));
  FRel.Finalizar;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesFaixas);

end.
