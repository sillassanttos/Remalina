/// DANFE da NF-e: alturas de letra e entrelinha novas, leitura do XML, quadros da NT 2026.010,
/// contingência, paginação e geometria. Todos os dados são fictícios; nada é enviado a
/// impressoras.
unit Testes.DANFE.NFe;

interface

uses
  System.SysUtils, System.Classes, System.Math, System.Generics.Collections,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Desenho,
  Remalina.DFe, Remalina.NFe, Remalina.DANFE.NFe, Remalina.DANFE.Simplificado,
  Remalina.Saida.ESCP, Remalina.Saida.ESCPOS,
  Exemplos.NFe;

type
  [TestFixture]
  TTestesLetraEEntrelinha = class
  public
    [Test] procedure AlturaPeloEstiloOuPelaEntrelinha;
    [Test] procedure DozeLinhasPorPolegada;
    [Test] procedure MatricialETermicaRecusamDozeLinhas;
  end;

  [TestFixture]
  TTestesLeituraDaNFe = class
  private
    procedure Recusa(const AXML, ATrechoDaMensagem: string);
  public
    [Test] procedure LeONormalAutorizado;
    [Test] procedure LeOsImpostosDosItens;
    [Test] procedure LeOsTotaisTransporteECobranca;
    [Test] procedure ContingenciasSemProtocoloSaoAceitas;
    [Test] procedure DemaisEmissoesExigemProtocolo;
    [Test] procedure SituacaoNaoAutorizadaNaoEImpressa;
    [Test] procedure ModeloETipoDeEmissaoNaoAtendidos;
    [Test] procedure OutroDocumentoGeraErro;
    [Test] procedure DigitoVerificadorCalculadoAMao;
  end;

  [TestFixture]
  TTestesDANFENFe = class
  private
    FRel: TRemalina;
    FDanfe: TDanfeNFe;
    procedure Montar(const AXML: string);
    /// Os textos de uma página (ou de todas, com -1), na ordem em que foram escritos.
    function Textos(APagina: Integer = -1): string;
    function Tem(const ATexto: string): Boolean;
    function Quantos(const ATexto: string): Integer;
    function Barras(APagina: Integer): TArray<TComandoBarras>;
    /// Dois textos da mesma linha não ocupam as mesmas colunas.
    procedure ConferirSemSobreposicao;
    /// Nenhum texto atravessa uma borda vertical dos quadros.
    procedure ConferirDentroDosQuadros;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure QuadrosNaOrdemDaNotaTecnica;
    [Test] procedure CabeNaFolhaA4ComAsMargensDoManual;
    [Test] procedure LetrasNoTamanhoMinimo;
    [Test] procedure TextosDentroDosQuadrosESemSobreposicao;
    [Test] procedure ExemplosSemAvisos;
    [Test] procedure ChaveEmBlocosECodigoDeBarras;
    [Test] procedure ChaveComLetrasNoCodigoDeBarras;
    [Test] procedure ProtocoloComDataNoFusoDoEmitente;
    [Test] procedure HomologacaoSemValorFiscal;
    [Test] procedure TotaisDaReforma;
    [Test] procedure SemOsGruposDaReformaOQuadroFicaVazio;
    [Test] procedure MonofasiaSoQuandoVemNoXML;
    [Test] procedure FundoDeCombateAPobrezaSoComValor;
    [Test] procedure ISSQNSoQuandoVemNoXML;
    [Test] procedure SemCobrancaNaoHaQuadroDeFatura;
    [Test] procedure MuitasDuplicatasContinuamNasInformacoes;
    [Test] procedure ItensComAsColunasObrigatorias;
    [Test] procedure SimplesNacionalMostraOCSOSN;
    [Test] procedure UnidadeTributavelSoQuandoDifere;
    [Test] procedure FormularioDeSegurancaTemOSegundoCodigo;
    [Test] procedure DadosDaContingenciaNoExterior;
    [Test] procedure DadosDaContingenciaSoNoFormularioDeSeguranca;
    [Test] procedure FormularioDeSegurancaJaAutorizado;
    [Test] procedure EPECExigeOProtocoloDoEvento;
    [Test] procedure SefazVirtualImprimeComoNormal;
    [Test] procedure VariasFolhasRepetemOCabecalho;
    [Test] procedure ItemMaiorQueUmaFolhaEDivididoSemPerderTexto;
    [Test] procedure MuitosVolumesContinuamNasInformacoes;
    [Test] procedure QRCodeSoQuandoVemNoXML;
    [Test] procedure SemCanhoto;
    [Test] procedure LinhaDeCorteDesenhadaComTracos;
    [Test] procedure OutroFormatoEOutroTotalSaoAvisados;
    [Test] procedure CampoLongoDemaisEAvisado;
    [Test] procedure MarcasDePaginaDoXMLNaoSaoTrocadas;
    [Test] procedure MontarDeNovoSubstituiOConteudo;
    [Test] procedure SaiEmPDFEHTML;
    [Test] procedure NotaVaziaGeraErro;
    [Test] procedure LeOsPagamentosETroco;
    [Test] procedure SimplificadoTemAsDivisoesEOQRAEsquerda;
    [Test] procedure SimplificadoSemSobreposicao;
    [Test] procedure CupomTemAs48ColunasEAlturaDoConteudo;
    [Test] procedure PaisagemCabeNaFolhaESemSobreposicao;
    [Test] procedure PaisagemTemAsMesmasInformacoes;
  end;

implementation

const
  Normal = False;
  Contingencia = True;

function Exemplo(AContingencia: Boolean): string;
begin
  Result := XMLDaNFeDeExemplo(AContingencia);
end;

// O trecho precisa existir, para um teste não passar por acaso.
function Trocar(const AXML, AAntigo, ANovo: string): string;
begin
  Assert.IsTrue(Pos(AAntigo, AXML) > 0, 'Trecho ausente no XML de teste: ' + AAntigo);
  Result := StringReplace(AXML, AAntigo, ANovo, [rfReplaceAll]);
end;

function SemTrecho(const AXML, AInicio, AFim: string): string;
var
  Inicio, Fim: Integer;
begin
  Inicio := Pos(AInicio, AXML);
  Fim := Pos(AFim, AXML);
  Assert.IsTrue((Inicio > 0) and (Fim > Inicio), 'Trecho ausente no XML de teste: ' + AInicio);
  Result := Copy(AXML, 1, Inicio - 1) + Copy(AXML, Fim + Length(AFim), MaxInt);
end;

{ TTestesLetraEEntrelinha }

procedure TTestesLetraEEntrelinha.AlturaPeloEstiloOuPelaEntrelinha;
begin
  // Sem estilo de altura, nada muda em relação às versões anteriores.
  Assert.AreEqual(Double(11), TamanhoDaFonte([], lpp6));
  Assert.AreEqual(Double(8.5), TamanhoDaFonte([esNegrito, es17cpp], lpp8));
  Assert.AreEqual(Double(6), TamanhoDaFonte([], lpp12));
  Assert.AreEqual(Double(5), TamanhoDaFonte([es5pt], lpp6));
  Assert.AreEqual(Double(6), TamanhoDaFonte([es6pt], lpp8));
  Assert.AreEqual(Double(7), TamanhoDaFonte([es7pt], lpp12));
  Assert.AreEqual(Double(8), TamanhoDaFonte([es8pt], lpp12));
  Assert.AreEqual(Double(10), TamanhoDaFonte([es10pt], lpp12));
  Assert.AreEqual(Double(12), TamanhoDaFonte([es12pt, es10cpp], lpp12));
  // Com várias, vale a menor.
  Assert.AreEqual(Double(6), TamanhoDaFonte([es12pt, es6pt], lpp6));
end;

procedure TTestesLetraEEntrelinha.DozeLinhasPorPolegada;
var
  Configuracao: TConfiguracaoPagina;
begin
  Assert.AreEqual(Double(12), LinhasPorPolegada(lpp12));
  Configuracao := TConfiguracaoPagina.Padrao;
  Configuracao.Entrelinha := lpp12;
  Assert.AreEqual(Double(6), CalcularGeometria(Configuracao).AlturaLinha, 0.0001);
end;

procedure TTestesLetraEEntrelinha.MatricialETermicaRecusamDozeLinhas;
var
  Rel: TRemalina;
  Matricial: TGeradorESCP;
  Termica: TGeradorESCPOS;
begin
  Rel := nil;
  Matricial := nil;
  Termica := TGeradorESCPOS.Create;
  try
    Rel := TRemalina.Create;
    Matricial := TGeradorESCP.Create;
    Rel.ConfigurarPagina(10, 40, cpp17, lpp12);
    Rel.Iniciar;
    Rel.Texto(1, 1, 'Exemplo');
    Rel.Finalizar;
    Assert.WillRaise(
      procedure
      begin
        Matricial.Gerar(Rel.Documento);
      end, ERemalina);
    Assert.WillRaise(
      procedure
      begin
        Termica.Gerar(Rel.Documento);
      end, ERemalina);
  finally
    Matricial.Free;
    Rel.Free;
    Termica.Free;
  end;
end;

{ TTestesLeituraDaNFe }

procedure TTestesLeituraDaNFe.Recusa(const AXML, ATrechoDaMensagem: string);
begin
  try
    LerNFe(AXML);
    Assert.Fail('Deveria recusar: ' + ATrechoDaMensagem);
  except
    on E: ERemalina do
      Assert.IsTrue(Pos(ATrechoDaMensagem, E.Message) > 0,
        'Mensagem inesperada: ' + E.Message);
  end;
end;

procedure TTestesLeituraDaNFe.LeONormalAutorizado;
var
  Nota: TNFe;
begin
  Nota := LerNFe(Exemplo(Normal));
  Assert.AreEqual(44, Length(Nota.Chave));
  Assert.AreEqual('55', Copy(Nota.Chave, 21, 2));
  Assert.AreEqual('1', Nota.Numero);
  Assert.AreEqual('VENDA DE MERCADORIA', Nota.NaturezaDaOperacao);
  Assert.AreEqual('1', Nota.TipoDeOperacao);
  Assert.IsTrue(Nota.Homologacao);
  Assert.AreEqual(Ord(emNormal), Ord(Nota.TipoDeEmissao));
  Assert.IsTrue(Nota.TemSaida);
  Assert.AreEqual('3', Nota.RegimeTributario);
  Assert.AreEqual('EMPRESA DEMO', Nota.Emitente.Nome);
  Assert.AreEqual(Ord(tiCNPJ), Ord(Nota.Emitente.Tipo));
  Assert.IsTrue(Nota.TemDestinatario);
  Assert.AreEqual('Cliente Exemplo', Nota.Destinatario.Nome);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Nota.Itens)));
  Assert.IsTrue(Nota.Autorizada);
  Assert.AreEqual('000000000000000', Nota.Protocolo);
  Assert.AreEqual('', Nota.QRCode);
end;

procedure TTestesLeituraDaNFe.LeOsImpostosDosItens;
var
  Nota: TNFe;
begin
  Nota := LerNFe(Exemplo(Normal));
  Assert.AreEqual('0', Nota.Itens[0].Origem);
  Assert.AreEqual('00', Nota.Itens[0].CST);
  Assert.AreEqual('', Nota.Itens[0].CSOSN);
  Assert.AreEqual('250.00', Nota.Itens[0].BaseDoICMS);
  Assert.AreEqual('18.00', Nota.Itens[0].AliquotaDoICMS);
  Assert.AreEqual('45.00', Nota.Itens[0].ValorDoICMS);
  Assert.AreEqual('12.50', Nota.Itens[0].ValorDoIPI);
  Assert.AreEqual('000001', Nota.Itens[0].ClassificacaoTributaria);
  Assert.AreEqual('0.1000', Nota.Itens[0].AliquotaDoIBSUF);
  Assert.AreEqual('0.9000', Nota.Itens[0].AliquotaDaCBS);
  Assert.AreEqual('2.25', Nota.Itens[0].ValorDaCBS);
  Assert.AreEqual('', Nota.Itens[0].ValorDoIS);
  // Com redução, vale a alíquota efetiva.
  Assert.AreEqual('0.0400', Nota.Itens[1].AliquotaDoIBSUF);
  Assert.AreEqual('0.0000', Nota.Itens[1].AliquotaDoIBSMunicipio);
  Assert.AreEqual('0.3600', Nota.Itens[1].AliquotaDaCBS);
  Assert.AreEqual('', Nota.Itens[1].ValorDoIPI);
  Assert.AreEqual('UN', Nota.Itens[1].UnidadeTributavel);
  Assert.AreEqual('100.00', Nota.Itens[2].BaseDoIS);
  Assert.AreEqual('1.0000', Nota.Itens[2].AliquotaDoIS);
  Assert.AreEqual('1.00', Nota.Itens[2].ValorDoIS);
end;

procedure TTestesLeituraDaNFe.LeOsTotaisTransporteECobranca;
var
  Nota: TNFe;
begin
  Nota := LerNFe(Exemplo(Normal));
  Assert.AreEqual('430.00', Nota.Totais.ValorDosProdutos);
  Assert.AreEqual('462.50', Nota.Totais.ValorDaNota);
  Assert.AreEqual('3.44', Nota.Totais.ValorDaCBS);
  Assert.AreEqual('0.38', Nota.Totais.ValorDoIBSUF);
  Assert.AreEqual('1.00', Nota.Totais.ValorDoIS);
  Assert.AreEqual('', Nota.Totais.ValorDoIBSMonofasico);
  Assert.IsFalse(Nota.Totais.TemISSQN);
  Assert.AreEqual('0', Nota.Transporte.Modalidade);
  Assert.IsTrue(Nota.Transporte.TemTransportador);
  Assert.AreEqual('AAA0A00', Nota.Transporte.Placa);
  Assert.AreEqual(NativeInt(1), NativeInt(Length(Nota.Transporte.Volumes)));
  Assert.AreEqual('13.200', Nota.Transporte.Volumes[0].PesoBruto);
  Assert.IsTrue(Nota.Cobranca.TemFatura);
  Assert.AreEqual(NativeInt(3), NativeInt(Length(Nota.Cobranca.Duplicatas)));
  Assert.AreEqual('2027-01-10', Nota.Cobranca.Duplicatas[0].Vencimento);
end;

procedure TTestesLeituraDaNFe.ContingenciasSemProtocoloSaoAceitas;
var
  Nota: TNFe;
  Forma: string;
begin
  for Forma in TArray<string>.Create('2', '4', '5') do
  begin
    Nota := LerNFe(Trocar(Exemplo(Contingencia), '<tpEmis>5</tpEmis>',
      '<tpEmis>' + Forma + '</tpEmis>'));
    Assert.IsFalse(Nota.Autorizada, Forma);
    Assert.IsTrue(Nota.TemEntradaEmContingencia, Forma);
  end;
end;

procedure TTestesLeituraDaNFe.DemaisEmissoesExigemProtocolo;
var
  Forma: string;
begin
  for Forma in TArray<string>.Create('1', '6', '7') do
    Recusa(Trocar(Exemplo(Contingencia), '<tpEmis>5</tpEmis>', '<tpEmis>' + Forma + '</tpEmis>'),
      'protocolo de autorização');
end;

procedure TTestesLeituraDaNFe.SituacaoNaoAutorizadaNaoEImpressa;
begin
  Recusa(Trocar(Exemplo(Normal), '<cStat>100</cStat>', '<cStat>302</cStat>'),
    'A NF-e não está autorizada');
  Recusa(Trocar(Exemplo(Normal), '<tpAmb>2</tpAmb><verAplic>',
    '<tpAmb>1</tpAmb><verAplic>'), 'outro ambiente');
end;

procedure TTestesLeituraDaNFe.ModeloETipoDeEmissaoNaoAtendidos;
begin
  Recusa(Trocar(Exemplo(Normal), '<mod>55</mod>', '<mod>65</mod>'), 'modelo 65');
  Recusa(Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>9</tpEmis>'), 'tpEmis');
  Recusa(Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>3</tpEmis>'), 'tpEmis');
  Recusa(Trocar(Exemplo(Normal), '<tpNF>1</tpNF>', '<tpNF>5</tpNF>'), 'tpNF');
  Recusa(Trocar(Exemplo(Normal), 'versao="4.00" Id=', 'versao="3.10" Id='), '4.00');
end;

procedure TTestesLeituraDaNFe.OutroDocumentoGeraErro;
begin
  Recusa('<a/>', 'não é de uma NF-e');
  Recusa(SemTrecho(Exemplo(Normal), '<emit>', '</emit>'), 'emitente');
  Recusa(SemTrecho(Exemplo(Normal), '<total>', '</total>'), 'total/ICMSTot');
end;

procedure TTestesLeituraDaNFe.DigitoVerificadorCalculadoAMao;
begin
  // Regra do MOC 7.0, Visão Geral, item 2.2.6.2, em uma chave fictícia: soma 423, resto 5,
  // dígito 6.
  Assert.AreEqual('6',
    string(DigitoVerificadorDFe('0026120000000000000055001000000123187654321')));
  // Resto 0 ou 1: dígito 0.
  Assert.AreEqual('0', string(DigitoVerificadorDFe('0000000000')));
  Assert.AreEqual('0', string(DigitoVerificadorDFe('6')));
  // Letra vale o ASCII menos 48: "A" é 17; 17 x 2 = 34, resto 1.
  Assert.AreEqual('0', string(DigitoVerificadorDFe('A')));
  // "B" é 18; 18 x 2 = 36, resto 3, dígito 8.
  Assert.AreEqual('8', string(DigitoVerificadorDFe('B')));
  Assert.WillRaise(
    procedure
    begin
      DigitoVerificadorDFe('12.3');
    end, ERemalina);
end;

{ TTestesDANFENFe }

procedure TTestesDANFENFe.Preparar;
begin
  FRel := TRemalina.Create;
  FDanfe := TDanfeNFe.Create;
end;

procedure TTestesDANFENFe.Limpar;
begin
  FreeAndNil(FDanfe);
  FreeAndNil(FRel);
end;

procedure TTestesDANFENFe.Montar(const AXML: string);
begin
  FDanfe.Montar(LerNFe(AXML), FRel);
end;

function TTestesDANFENFe.Textos(APagina: Integer): string;
var
  Linhas: TStringBuilder;
  Comando: TComando;
  I: Integer;
begin
  Linhas := TStringBuilder.Create;
  try
    for I := 0 to FRel.Documento.Paginas.Count - 1 do
      if (APagina < 0) or (APagina = I) then
        for Comando in FRel.Documento.Paginas[I].Comandos do
          if Comando is TComandoTexto then
            Linhas.Append(TComandoTexto(Comando).Texto).Append(#10);
    Result := Linhas.ToString;
  finally
    Linhas.Free;
  end;
end;

function TTestesDANFENFe.Tem(const ATexto: string): Boolean;
begin
  Result := Pos(ATexto, Textos) > 0;
end;

function TTestesDANFENFe.Quantos(const ATexto: string): Integer;
var
  Todos: string;
  Posicao: Integer;
begin
  Todos := Textos;
  Result := 0;
  Posicao := Pos(ATexto, Todos);
  while Posicao > 0 do
  begin
    Inc(Result);
    Posicao := Pos(ATexto, Todos, Posicao + Length(ATexto));
  end;
end;

function TTestesDANFENFe.Barras(APagina: Integer): TArray<TComandoBarras>;
var
  Lista: TList<TComandoBarras>;
  Comando: TComando;
begin
  Lista := TList<TComandoBarras>.Create;
  try
    for Comando in FRel.Documento.Paginas[APagina].Comandos do
      if Comando is TComandoBarras then
        Lista.Add(TComandoBarras(Comando));
    Result := Lista.ToArray;
  finally
    Lista.Free;
  end;
end;

procedure TTestesDANFENFe.ConferirSemSobreposicao;
var
  Pagina: TPagina;
  Comando, Outro: TComando;
  A, B: TComandoTexto;
  InicioA, InicioB, FimA, FimB: Double;
begin
  for Pagina in FRel.Documento.Paginas do
    for Comando in Pagina.Comandos do
      if Comando is TComandoTexto then
        for Outro in Pagina.Comandos do
          if (Outro <> Comando) and (Outro is TComandoTexto) and
            (TComandoTexto(Outro).Linha = TComandoTexto(Comando).Linha) then
          begin
            A := TComandoTexto(Comando);
            B := TComandoTexto(Outro);
            InicioA := ColunaInicial(A, ResolverTexto(A.Texto, 1, 1), FRel.Documento.Configuracao);
            InicioB := ColunaInicial(B, ResolverTexto(B.Texto, 1, 1), FRel.Documento.Configuracao);
            FimA := InicioA + LarguraEmColunas(ResolverTexto(A.Texto, 1, 1), A.Estilos,
              FRel.Documento.Configuracao);
            FimB := InicioB + LarguraEmColunas(ResolverTexto(B.Texto, 1, 1), B.Estilos,
              FRel.Documento.Configuracao);
            Assert.IsTrue((FimA <= InicioB + 0.001) or (FimB <= InicioA + 0.001),
              Format('Linha %d: "%s" encosta em "%s"', [A.Linha, A.Texto, B.Texto]));
          end;
end;

procedure TTestesDANFENFe.ConferirDentroDosQuadros;
var
  Pagina: TPagina;
  Comando, Outro: TComando;
  Texto: TComandoTexto;
  Area: TComandoArea;
  Inicio, Fim: Double;

  procedure Borda(AColuna, ALinha1, ALinha2: Integer);
  begin
    // A borda passa no meio da coluna e vale para as linhas entre as pontas dela.
    if (Texto.Linha > ALinha1) and (Texto.Linha < ALinha2) then
      Assert.IsFalse((Inicio < AColuna + 0.5 - 0.001) and (Fim > AColuna + 0.5 + 0.001),
        Format('Linha %d: "%s" atravessa a borda da coluna %d', [Texto.Linha, Texto.Texto,
        AColuna]));
  end;

begin
  for Pagina in FRel.Documento.Paginas do
    for Comando in Pagina.Comandos do
      if Comando is TComandoTexto then
      begin
        Texto := TComandoTexto(Comando);
        Inicio := ColunaInicial(Texto, ResolverTexto(Texto.Texto, 1, 1),
          FRel.Documento.Configuracao);
        Fim := Inicio + LarguraEmColunas(ResolverTexto(Texto.Texto, 1, 1), Texto.Estilos,
          FRel.Documento.Configuracao);
        for Outro in Pagina.Comandos do
          if Outro is TComandoCaixa then
          begin
            Area := TComandoArea(Outro);
            Borda(Area.Coluna1, Area.Linha1, Area.Linha2);
            Borda(Area.Coluna2, Area.Linha1, Area.Linha2);
          end
          else if (Outro is TComandoTraco) and
            (TComandoArea(Outro).Coluna1 = TComandoArea(Outro).Coluna2) then
          begin
            Area := TComandoArea(Outro);
            Borda(Area.Coluna1, Area.Linha1, Area.Linha2);
          end;
      end;
end;

procedure TTestesDANFENFe.QuadrosNaOrdemDaNotaTecnica;
var
  Todos: string;
  Trecho: string;
  Posicao, Anterior: Integer;
begin
  Montar(Exemplo(Normal));
  Todos := Textos(0);
  Anterior := 0;
  for Trecho in TArray<string>.Create('DATA DE RECEBIMENTO', 'DANFE', 'CHAVE DE ACESSO',
    'NATUREZA DA OPERAÇÃO', 'PROTOCOLO DE AUTORIZAÇÃO DE USO', 'CÓDIGO DO REGIME TRIBUTÁRIO',
    'TIPO DE REGIME DE APURAÇÃO DO IBS E DA CBS', 'DESTINATÁRIO / REMETENTE',
    'FATURA / DUPLICATAS', 'TOTAL DOS PRODUTOS E TOTAL DA NOTA', 'TOTAL DO ICMS / IPI',
    'TOTAL DO IBS / CBS / IS', 'TRANSPORTADOR / VOLUMES TRANSPORTADOS', 'DADOS ADICIONAIS',
    'DADOS DOS PRODUTOS / SERVIÇOS') do
  begin
    Posicao := Pos(Trecho, Todos);
    Assert.IsTrue(Posicao > Anterior, 'Fora de ordem ou ausente: ' + Trecho);
    Anterior := Posicao;
  end;
  Assert.IsTrue(Tem('3 - REGIME NORMAL'));
end;

procedure TTestesDANFENFe.CabeNaFolhaA4ComAsMargensDoManual;
const
  // 0,2 cm e 0,8 cm, em pontos.
  Minima = 5.66;
  Maxima = 22.68;
var
  Geometria: TGeometria;
  Direita, Base: Double;
begin
  Montar(Exemplo(Normal));
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  Assert.AreEqual(Double(595.28), Geometria.LarguraPagina, 0.01);
  Assert.AreEqual(Double(841.89), Geometria.AlturaPagina, 0.01);
  Assert.AreEqual(Double(1), Geometria.Escala, 0.0001, 'A grade não pode ser reduzida');
  Direita := Geometria.LarguraPagina - Geometria.MargemEsquerda -
    FRel.Documento.Configuracao.Colunas * Geometria.LarguraColuna;
  Base := Geometria.AlturaPagina - Geometria.MargemSuperior -
    FRel.Documento.Configuracao.Linhas * Geometria.AlturaLinha;
  Assert.IsTrue(InRange(Geometria.MargemEsquerda, Minima, Maxima), 'esquerda');
  Assert.IsTrue(InRange(Direita, Minima, Maxima), 'direita');
  Assert.IsTrue(InRange(Geometria.MargemSuperior, Minima, Maxima), 'superior');
  Assert.IsTrue(InRange(Base, Minima, Maxima), 'inferior');
end;

procedure TTestesDANFENFe.LetrasNoTamanhoMinimo;
var
  Pagina: TPagina;
  Comando: TComando;
  Texto: TComandoTexto;
  Altura: Double;
begin
  Montar(Exemplo(Contingencia));
  for Pagina in FRel.Documento.Paginas do
    for Comando in Pagina.Comandos do
      if Comando is TComandoTexto then
      begin
        Texto := TComandoTexto(Comando);
        Altura := TamanhoDaFonte(Texto.Estilos, FRel.Documento.Configuracao.Entrelinha);
        // Só os títulos das colunas dos itens usam 5 pontos.
        Assert.IsTrue(Altura >= 5, Texto.Texto);
        if Altura < 6 then
          Assert.IsTrue(esNegrito in Texto.Estilos, Texto.Texto);
        // Nome do emitente e "DANFE" têm 12 pontos; número, série e folha, 10.
        if (Texto.Texto = 'EMPRESA DEMO') or (Texto.Texto = 'DANFE') then
          Assert.AreEqual(Double(12), Altura, Texto.Texto);
        if Texto.Texto.Contains('FOLHA {') then
          Assert.AreEqual(Double(10), Altura);
      end;
end;

procedure TTestesDANFENFe.TextosDentroDosQuadrosESemSobreposicao;
begin
  Montar(Exemplo(Normal));
  ConferirSemSobreposicao;
  ConferirDentroDosQuadros;
  Montar(Exemplo(Contingencia));
  ConferirSemSobreposicao;
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.ExemplosSemAvisos;
begin
  Montar(Exemplo(Normal));
  Assert.AreEqual('', Trim(FRel.Avisos.Text));
  Assert.AreEqual(1, FRel.Documento.Paginas.Count);
  Montar(Exemplo(Contingencia));
  Assert.AreEqual('', Trim(FRel.Avisos.Text));
end;

procedure TTestesDANFENFe.ChaveEmBlocosECodigoDeBarras;
var
  Nota: TNFe;
  Codigos: TArray<TComandoBarras>;
  Geometria: TGeometria;
  Modulo, Largura, Altura: Double;
begin
  Nota := LerNFe(Exemplo(Normal));
  FDanfe.Montar(Nota, FRel);
  Assert.IsTrue(Tem(FormatarChaveDeAcesso(Nota.Chave)));
  Codigos := Barras(0);
  Assert.AreEqual(NativeInt(1), NativeInt(Length(Codigos)));
  Assert.AreEqual(Ord(sbCode128), Ord(Codigos[0].Simbologia));
  Assert.AreEqual(Nota.Chave, Codigos[0].Dados);
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  Modulo := ModuloDasBarras(Codigos[0], Geometria);
  Largura := (Codigos[0].Coluna2 - Codigos[0].Coluna1 + 1) * Geometria.LarguraColuna;
  Altura := (Codigos[0].Linha2 - Codigos[0].Linha1 + 1) * Geometria.AlturaLinha;
  // Mínimos do manual: 6 cm de largura, 0,8 cm de altura e 0,02 cm por barra.
  Assert.IsTrue(Largura >= 60 * 72 / 25.4, 'largura');
  Assert.IsTrue(Altura >= 8 * 72 / 25.4, 'altura');
  Assert.IsTrue(Modulo >= 0.25 * 72 / 25.4, 'barra');
  Assert.IsTrue(Tem('www.nfe.fazenda.gov.br/portal ou no site da Sefaz Autorizadora'));
end;

procedure TTestesDANFENFe.ChaveComLetrasNoCodigoDeBarras;
var
  Antiga, Nova: string;
  Codigos: TArray<TComandoBarras>;
  Geometria: TGeometria;
begin
  Antiga := LerNFe(Exemplo(Normal)).Chave;
  // As doze primeiras posições do CNPJ podem ter letras.
  Nova := Copy(Antiga, 1, 6) + 'ABCDEFGHJKLM' + Copy(Antiga, 19, MaxInt);
  Montar(Trocar(Exemplo(Normal), Antiga, Nova));
  Assert.IsTrue(Tem(FormatarChaveDeAcesso(Nova)));
  Codigos := Barras(0);
  Assert.AreEqual(Nova, Codigos[0].Dados);
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  // O mínimo do manual para a barra mais fina é 0,02 cm.
  Assert.IsTrue(ModuloDasBarras(Codigos[0], Geometria) >= 0.2 * 72 / 25.4);
end;

procedure TTestesDANFENFe.ProtocoloComDataNoFusoDoEmitente;
begin
  Montar(Trocar(Exemplo(Normal), '<dhRecbto>2026-12-01T10:00:03-03:00</dhRecbto>',
    '<dhRecbto>2026-12-01T13:00:03+00:00</dhRecbto>'));
  Assert.IsTrue(Tem('000000000000000 - 01/12/2026 10:00:03'));
  Assert.IsTrue(Tem('14:30:00'), 'hora da saída');
end;

procedure TTestesDANFENFe.HomologacaoSemValorFiscal;
begin
  Montar(Exemplo(Normal));
  Assert.IsTrue(Tem('SEM VALOR FISCAL'));
  Montar(Trocar(Exemplo(Normal), '<tpAmb>2</tpAmb>', '<tpAmb>1</tpAmb>'));
  Assert.IsFalse(Tem('SEM VALOR FISCAL'));
end;

procedure TTestesDANFENFe.TotaisDaReforma;
var
  Trecho: string;
begin
  Montar(Exemplo(Normal));
  for Trecho in TArray<string>.Create('VALOR DA CBS'#10'3,44', 'VALOR DO IBS UF'#10'0,38',
    'VALOR DO IBS MUNICÍPIO'#10'0,00', 'VALOR DO IMPOSTO SELETIVO'#10'1,00',
    'VALOR TOTAL DA NOTA'#10'462,50') do
    Assert.IsTrue(Tem(Trecho), Trecho);
end;

procedure TTestesDANFENFe.SemOsGruposDaReformaOQuadroFicaVazio;
var
  XML: string;
begin
  XML := SemTrecho(Exemplo(Normal), '<ISTot>', '</IBSCBSTot>');
  Montar(XML);
  Assert.IsTrue(Tem('TOTAL DO IBS / CBS / IS'));
  Assert.IsTrue(Tem('VALOR DA CBS'#10'VALOR DO IBS UF'), 'nenhum valor entre os rótulos');
  Assert.IsFalse(Tem('MONOFÁSICO'));
end;

procedure TTestesDANFENFe.MonofasiaSoQuandoVemNoXML;
begin
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('MONOFÁSIC'));
  Montar(Trocar(Exemplo(Normal), '</gCBS></IBSCBSTot>',
    '</gCBS><gMono><vIBSMono>1.11</vIBSMono><vCBSMono>2.22</vCBSMono>' +
    '<vIBSMonoReten>3.33</vIBSMonoReten><vCBSMonoReten>4.44</vCBSMonoReten>' +
    '</gMono></IBSCBSTot>'));
  Assert.IsTrue(Tem('VALOR DO IBS MONOFÁSICO'#10'1,11'));
  Assert.IsTrue(Tem('VALOR DA CBS MONOFÁSICA POR RETENÇÃO'#10'4,44'));
  Montar(Trocar(Exemplo(Normal), '<vNF>',
    '<qBCMono>10.00</qBCMono><vICMSMono>5.55</vICMSMono><vNF>'));
  Assert.IsTrue(Tem('VALOR DO ICMS MONOFÁSICO'#10'5,55'));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.FundoDeCombateAPobrezaSoComValor;
begin
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('VALOR DO FCP'));
  Montar(Trocar(Exemplo(Normal), '<vFCP>0.00</vFCP>', '<vFCP>7.77</vFCP>'));
  Assert.IsTrue(Tem('VALOR DO FCP'#10'7,77'));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.ISSQNSoQuandoVemNoXML;
begin
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('ISSQN'));
  Montar(Trocar(Trocar(Exemplo(Normal), '</ICMSTot>',
    '</ICMSTot><ISSQNtot><vServ>80.00</vServ><vBC>80.00</vBC><vISS>4.00</vISS></ISSQNtot>'),
    '<CRT>3</CRT>', '<IM>12345</IM><CRT>3</CRT>'));
  Assert.IsTrue(Tem('CÁLCULO DO ISSQN'));
  Assert.IsTrue(Tem('INSCRIÇÃO MUNICIPAL'#10'12345'));
  Assert.IsTrue(Tem('VALOR DO ISSQN'#10'4,00'));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.SemCobrancaNaoHaQuadroDeFatura;
begin
  Montar(SemTrecho(Exemplo(Normal), '<cobr>', '</cobr>'));
  Assert.IsFalse(Tem('FATURA'));
  Assert.IsFalse(Tem('DUPLICATA'));
end;

procedure TTestesDANFENFe.MuitasDuplicatasContinuamNasInformacoes;
var
  Duplicatas: string;
  I: Integer;
begin
  Duplicatas := '';
  for I := 1 to 120 do
    Duplicatas := Duplicatas + Format('<dup><nDup>P%.3d</nDup><dVenc>2027-01-10</dVenc>' +
      '<vDup>1.00</vDup></dup>', [I]);
  Montar(Trocar(Exemplo(Normal), '</fat>', '</fat>' + Duplicatas));
  // As três do exemplo e as 120 acrescentadas: nenhuma se perde.
  for I := 1 to 120 do
    Assert.AreEqual(1, Quantos(Format('P%.3d', [I])), Format('P%.3d', [I]));
  Assert.IsTrue(Tem('Duplicata P120'), 'a última vai para as informações');
  Assert.IsTrue(Tem('Duplicata 003, vencimento 10/03/2027'));
  Assert.IsTrue(Pos('duplicatas', FRel.Avisos.Text) > 0);
  ConferirSemSobreposicao;
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.ItensComAsColunasObrigatorias;
var
  Trecho: string;
begin
  Montar(Exemplo(Normal));
  for Trecho in TArray<string>.Create('Cód. 000001', 'NCM 00000000', 'CST 000', 'CFOP 5102',
    '10,00'#10'UN', '25,00', '250,00', 'ICMS'#10'250,00', 'ICMS'#10'18,00%', 'ICMS'#10'45,00',
    'cClassTrib 000001', 'IBS/CBS'#10'250,00', 'IS'#10'100,00',
    'Informação adicional do') do
    Assert.IsTrue(Tem(Trecho), Trecho);
end;

procedure TTestesDANFENFe.SimplesNacionalMostraOCSOSN;
begin
  Montar(Trocar(Exemplo(Normal), '<orig>0</orig><CST>00</CST>',
    '<orig>0</orig><CSOSN>102</CSOSN>'));
  Assert.IsTrue(Tem('CSOSN 0102'));
  Assert.IsFalse(Tem('CST 000'));
end;

procedure TTestesDANFENFe.UnidadeTributavelSoQuandoDifere;
begin
  Montar(Exemplo(Normal));
  Assert.AreEqual(1, Quantos('Unid. tributável'));
  Assert.IsTrue(Tem('200,00'));
end;

procedure TTestesDANFENFe.FormularioDeSegurancaTemOSegundoCodigo;
var
  Nota: TNFe;
  Dados: string;
  Codigos: TArray<TComandoBarras>;
  I: Integer;
begin
  Nota := LerNFe(Exemplo(Contingencia));
  Dados := DadosAdicionaisDaNFe(Nota);
  // Estado, forma, CNPJ, valor, ICMS próprio, ICMS ST, dia e dígito (módulo 11).
  Assert.AreEqual('00' + '5' + '00000000000000' + '00000000356000' + '1' + '2' + '01' + '1',
    Dados);
  FDanfe.Montar(Nota, FRel);
  for I := 0 to FRel.Documento.Paginas.Count - 1 do
  begin
    Codigos := Barras(I);
    Assert.AreEqual(NativeInt(2), NativeInt(Length(Codigos)));
    Assert.AreEqual(Dados, Codigos[1].Dados);
  end;
  Assert.IsTrue(Tem('DADOS DA NF-e'));
  Assert.IsTrue(Tem(FormatarChaveDeAcesso(Dados)));
  Assert.IsTrue(Tem('DANFE em Contingência - impresso em decorrência de problemas técnicos'));
  Assert.IsTrue(Tem('Entrada em contingência: 01/12/2026 09:50:00'));
  Assert.IsFalse(Tem('PROTOCOLO DE AUTORIZAÇÃO'));
  Assert.IsFalse(Tem('Consulta de autenticidade'));
  // No FS, a forma é 2.
  Nota := LerNFe(Trocar(Exemplo(Contingencia), '<tpEmis>5</tpEmis>', '<tpEmis>2</tpEmis>'));
  Assert.AreEqual('002', Copy(DadosAdicionaisDaNFe(Nota), 1, 3));
end;

procedure TTestesDANFENFe.DadosDaContingenciaNoExterior;
var
  Dados: string;
begin
  Dados := DadosAdicionaisDaNFe(LerNFe(Trocar(Exemplo(Contingencia),
    '<dest><CNPJ>00000000000000</CNPJ>', '<dest><idEstrangeiro>AB123</idEstrangeiro>')));
  Assert.AreEqual(36, Length(Dados));
  Assert.AreEqual('99' + '5' + '00000000000000', Copy(Dados, 1, 17));
end;

procedure TTestesDANFENFe.DadosDaContingenciaSoNoFormularioDeSeguranca;
begin
  Assert.WillRaise(
    procedure
    begin
      DadosAdicionaisDaNFe(LerNFe(Exemplo(Normal)));
    end, ERemalina);
end;

procedure TTestesDANFENFe.FormularioDeSegurancaJaAutorizado;
var
  XML, Chave: string;
begin
  Chave := LerNFe(Exemplo(Contingencia)).Chave;
  XML := Trocar(Exemplo(Contingencia), '<NFe xmlns="http://www.portalfiscal.inf.br/nfe">',
    '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="4.00"><NFe>');
  XML := Trocar(XML, '</NFe>', '</NFe><protNFe><infProt><tpAmb>2</tpAmb><chNFe>' + Chave +
    '</chNFe><dhRecbto>2026-12-02T08:00:00-03:00</dhRecbto><nProt>111111111111111</nProt>' +
    '<cStat>100</cStat></infProt></protNFe></nfeProc>');
  Montar(XML);
  Assert.IsTrue(Tem('DADOS DA NF-e'));
  Assert.IsTrue(Tem('Protocolo de autorização de uso: 111111111111111'));
end;

procedure TTestesDANFENFe.EPECExigeOProtocoloDoEvento;
var
  XML: string;
begin
  XML := Trocar(Exemplo(Contingencia), '<tpEmis>5</tpEmis>', '<tpEmis>4</tpEmis>');
  Assert.WillRaise(
    procedure
    begin
      Montar(XML);
    end, ERemalina);
  FDanfe.ProtocoloEPEC := '891000000000000 - 01/12/2026 09:55:00';
  Montar(XML);
  Assert.IsTrue(Tem('PROTOCOLO DE AUTORIZAÇÃO DO EPEC'#10'891000000000000'));
  Assert.IsTrue(Tem('DANFE impresso em contingência - EPEC'));
  Assert.IsFalse(Tem('DADOS DA NF-e'));
  Assert.AreEqual(NativeInt(1), NativeInt(Length(Barras(0))));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.SefazVirtualImprimeComoNormal;
var
  Forma: string;
begin
  for Forma in TArray<string>.Create('6', '7') do
  begin
    Montar(Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>' + Forma + '</tpEmis>'));
    Assert.IsTrue(Tem('PROTOCOLO DE AUTORIZAÇÃO DE USO'), Forma);
    Assert.IsFalse(Tem('Contingência'), Forma);
  end;
end;

procedure TTestesDANFENFe.VariasFolhasRepetemOCabecalho;
var
  I, Pagina: Integer;
  Trecho: string;
begin
  Montar(Exemplo(Contingencia));
  Assert.AreEqual(3, FRel.Documento.Paginas.Count);
  for Pagina := 0 to FRel.Documento.Paginas.Count - 1 do
    for Trecho in TArray<string>.Create('EMPRESA DEMO', 'DANFE', 'SÉRIE 001  FOLHA {pagina}/{paginas}',
      'CHAVE DE ACESSO', 'NATUREZA DA OPERAÇÃO', 'INSCRIÇÃO ESTADUAL', 'CNPJ / CPF') do
      Assert.IsTrue(Pos(Trecho, Textos(Pagina)) > 0, Format('%d: %s', [Pagina, Trecho]));
  // Canhoto, destinatário, totais e dados adicionais só na primeira.
  Assert.AreEqual(1, Quantos('DATA DE RECEBIMENTO'));
  Assert.AreEqual(1, Quantos('DESTINATÁRIO / REMETENTE'));
  Assert.AreEqual(1, Quantos('TOTAL DO IBS / CBS / IS'));
  Assert.AreEqual(1, Quantos('CÓDIGO DO REGIME TRIBUTÁRIO'));
  for I := 1 to 24 do
    Assert.AreEqual(1, Quantos(Format('Cód. %.6d', [I])), IntToStr(I));
  Assert.IsTrue(Tem('CONTINUA NA PRÓXIMA FOLHA'));
  Assert.IsTrue(Tem('INFORMAÇÕES COMPLEMENTARES (CONTINUAÇÃO)'));
  Assert.IsTrue(Tem('número 14,'), 'o fim das informações é impresso');
end;

procedure TTestesDANFENFe.ItemMaiorQueUmaFolhaEDivididoSemPerderTexto;
var
  Longo: string;
  I: Integer;
begin
  Longo := '';
  for I := 1 to 600 do
    Longo := Longo + Format('palavra%.4d ', [I]);
  Montar(Trocar(Exemplo(Normal), 'Informação adicional do item de exemplo.', Longo));
  Assert.IsTrue(FRel.Documento.Paginas.Count >= 3);
  for I := 1 to 600 do
    Assert.AreEqual(1, Quantos(Format('palavra%.4d', [I])), IntToStr(I));
  Assert.AreEqual(1, Quantos('Cód. 000003'));
  ConferirSemSobreposicao;
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.MuitosVolumesContinuamNasInformacoes;
var
  Volumes: string;
  I: Integer;
begin
  Volumes := '';
  for I := 2 to 5 do
    Volumes := Volumes + Format('<vol><qVol>1</qVol><nVol>V%d</nVol></vol>', [I]);
  Montar(Trocar(Exemplo(Normal), '</vol>', '</vol>' + Volumes));
  Assert.IsTrue(Tem('Volume 4: quantidade 1'));
  Assert.IsTrue(Tem('V5'));
  Assert.IsTrue(Pos('volumes', FRel.Avisos.Text) > 0);
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.QRCodeSoQuandoVemNoXML;
var
  Comando: TComando;
  Achados: Integer;
begin
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('QR CODE'));
  Montar(Trocar(Exemplo(Normal), '</infNFe></NFe>',
    '</infNFe><infNFeSupl><qrCode>https://exemplo.invalid/nfe/consulta?p=' +
    StringOfChar('0', 44) + '</qrCode></infNFeSupl></NFe>'));
  Assert.IsTrue(Tem('QR CODE'));
  Achados := 0;
  for Comando in FRel.Documento.Paginas[0].Comandos do
    if Comando is TComandoQR then
      Inc(Achados);
  Assert.AreEqual(1, Achados);
  Assert.AreEqual('', Trim(FRel.Avisos.Text));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.SemCanhoto;
begin
  FDanfe.ImprimirCanhoto := False;
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('DATA DE RECEBIMENTO'));
  Assert.IsFalse(Tem('RECEBEMOS DE'));
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.LinhaDeCorteDesenhadaComTracos;
const
  // O canhoto ocupa as primeiras linhas; o corte vem logo abaixo dele.
  LinhaDoCorte = 8;

  // Os traços horizontais curtos e cinza da linha de corte, na primeira folha.
  function Tracos: TArray<TComandoTraco>;
  var
    Comando: TComando;
    Traco: TComandoTraco;
  begin
    Result := nil;
    for Comando in FRel.Documento.Paginas[0].Comandos do
      if Comando is TComandoTraco then
      begin
        Traco := TComandoTraco(Comando);
        if (Traco.Linha1 = LinhaDoCorte) and (Traco.Linha2 = LinhaDoCorte) and
          (Traco.Cor = corCinza) then
          Result := Result + [Traco];
      end;
  end;

var
  Achados: TArray<TComandoTraco>;
  I: Integer;
begin
  Montar(Exemplo(Normal));
  // Em texto miúdo a linha quase sumia na tela: agora são segmentos desenhados.
  Assert.IsFalse(Tem('- -'));
  Achados := Tracos;
  Assert.IsTrue(Length(Achados) > 20, 'poucos traços');
  Assert.AreEqual(1, Achados[0].Coluna1);
  Assert.AreEqual(FRel.Documento.Configuracao.Colunas, Achados[High(Achados)].Coluna2);
  for I := 0 to High(Achados) do
  begin
    Assert.IsTrue(Achados[I].Coluna2 > Achados[I].Coluna1, 'traço sem comprimento');
    if I > 0 then
      Assert.IsTrue(Achados[I].Coluna1 > Achados[I - 1].Coluna2, 'sem vão entre os traços');
  end;

  FDanfe.ImprimirCanhoto := False;
  Montar(Exemplo(Normal));
  Assert.AreEqual<Integer>(0, Length(Tracos));
end;

procedure TTestesDANFENFe.OutroFormatoEOutroTotalSaoAvisados;
begin
  Montar(Trocar(Trocar(Exemplo(Normal), '<tpImp>1</tpImp>', '<tpImp>2</tpImp>'),
    '</IBSCBSTot>', '</IBSCBSTot><vNFTot>470.00</vNFTot>'));
  Assert.IsTrue(Pos('tpImp 2', FRel.Avisos.Text) > 0);
  Assert.IsTrue(Pos('vNFTot', FRel.Avisos.Text) > 0);
  Assert.IsFalse(Tem('470,00'));
end;

procedure TTestesDANFENFe.CampoLongoDemaisEAvisado;
begin
  Montar(Trocar(Exemplo(Normal), '<natOp>VENDA DE MERCADORIA</natOp>',
    '<natOp>' + StringOfChar('N', 200) + '</natOp>'));
  Assert.IsTrue(Pos('NATUREZA DA OPERAÇÃO', FRel.Avisos.Text) > 0);
  ConferirDentroDosQuadros;
end;

procedure TTestesDANFENFe.MarcasDePaginaDoXMLNaoSaoTrocadas;
begin
  Montar(Trocar(Exemplo(Normal), 'Cliente Exemplo<', 'Cliente {pagina}<'));
  Assert.IsTrue(Tem('Cliente (pagina)'));
end;

procedure TTestesDANFENFe.MontarDeNovoSubstituiOConteudo;
begin
  Montar(Exemplo(Contingencia));
  Montar(Exemplo(Normal));
  Assert.AreEqual(1, FRel.Documento.Paginas.Count);
  Assert.IsFalse(Tem('Contingência'));
end;

procedure TTestesDANFENFe.SaiEmPDFEHTML;
var
  Fluxo: TMemoryStream;
begin
  Montar(Exemplo(Contingencia));
  Fluxo := TMemoryStream.Create;
  try
    FRel.SalvarPDF(Fluxo);
    Assert.IsTrue(Fluxo.Size > 1000);
    Fluxo.Clear;
    FRel.SalvarHTML(Fluxo);
    Assert.IsTrue(Fluxo.Size > 1000);
  finally
    Fluxo.Free;
  end;
end;

procedure TTestesDANFENFe.NotaVaziaGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      FDanfe.Montar(Default(TNFe), FRel);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      FDanfe.Montar(LerNFe(Exemplo(Normal)), nil);
    end, ERemalina);
end;

procedure TTestesDANFENFe.SimplificadoTemAsDivisoesEOQRAEsquerda;
var
  Danfe: TDanfeSimplificado;
begin
  Danfe := TDanfeSimplificado.Create;
  try
    Danfe.Montar(LerNFe(Exemplo(Normal)), FRel);
  finally
    Danfe.Free;
  end;
  Assert.IsTrue(Tem('DANFE Simplificado Tipo 2'), 'divisão I');
  Assert.IsTrue(Tem('DETALHE DA VENDA'), 'divisão II');
  Assert.IsTrue(Tem('Troco R$'), 'divisão III: troco sempre impresso');
  Assert.IsTrue(Tem('TRIBUTOS DA REFORMA'), 'divisão III-A');
  // Sem urlChave no XML de teste, sai o texto alternativo: as duas formas começam igual.
  Assert.IsTrue(Tem('Consulte pela Chave de Acesso'), 'divisão IV');
  Assert.IsTrue(Tem('CONSUMIDOR CNPJ:'), 'divisão VI');
  Assert.IsTrue(Tem('SÉRIE 001'), 'divisão VII');
  Assert.IsTrue(Tem('EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO - SEM VALOR FISCAL'), 'divisão VIII');
  Assert.IsTrue(Tem('Exemplo do Remalina com dados fictícios.'), 'divisão IX');
end;

procedure TTestesDANFENFe.CupomTemAs48ColunasEAlturaDoConteudo;
var
  Danfe: TDanfeSimplificado;
begin
  Danfe := TDanfeSimplificado.Create;
  try
    Danfe.Cupom := True;
    Danfe.Montar(LerNFe(Exemplo(Normal)), FRel);
  finally
    Danfe.Free;
  end;
  Assert.AreEqual(48, FRel.Documento.Configuracao.Colunas);
  Assert.IsTrue(FRel.Documento.Configuracao.Linhas < 200, 'a bobina tem a altura do conteúdo');
  Assert.IsTrue(Tem('CONSUMIDOR CNPJ:'));
  Assert.IsTrue(Tem('Troco R$'));
  Assert.IsTrue(Tem('EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO'));
  ConferirSemSobreposicao;
end;

procedure TTestesDANFENFe.SimplificadoSemSobreposicao;
var
  Danfe: TDanfeSimplificado;
begin
  Danfe := TDanfeSimplificado.Create;
  try
    Danfe.Montar(LerNFe(Exemplo(Normal)), FRel);
  finally
    Danfe.Free;
  end;
  ConferirSemSobreposicao;
end;

procedure TTestesDANFENFe.LeOsPagamentosETroco;
var
  Nota: TNFe;
begin
  Nota := LerNFe(Exemplo(Normal));
  Assert.AreEqual(Integer(1), Integer(Length(Nota.Pagamentos)));
  Assert.AreEqual('15', Nota.Pagamentos[0].Codigo);
  Assert.IsTrue(Nota.Troco = '', 'sem vTroco no XML');
  Nota := LerNFe(Trocar(Exemplo(Normal), '</detPag></pag>',
    '</detPag><vTroco>1.00</vTroco></pag>'));
  Assert.AreEqual('1.00', Nota.Troco);
end;

procedure TTestesDANFENFe.PaisagemCabeNaFolhaESemSobreposicao;
const
  // 0,2 cm e 0,8 cm, em pontos.
  Minima = 5.66;
  Maxima = 22.68;
var
  Geometria: TGeometria;
  Direita, Base: Double;
begin
  FDanfe.Paisagem := True;
  Montar(Exemplo(Normal));
  Assert.AreEqual(223, FRel.Documento.Configuracao.Colunas);
  Assert.AreEqual(93, FRel.Documento.Configuracao.Linhas);
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  Assert.AreEqual(Double(841.89), Geometria.LarguraPagina, 0.01);
  Assert.AreEqual(Double(595.28), Geometria.AlturaPagina, 0.01);
  Assert.AreEqual(Double(1), Geometria.Escala, 0.0001, 'A grade não pode ser reduzida');
  Direita := Geometria.LarguraPagina - Geometria.MargemEsquerda -
    FRel.Documento.Configuracao.Colunas * Geometria.LarguraColuna;
  Base := Geometria.AlturaPagina - Geometria.MargemSuperior -
    FRel.Documento.Configuracao.Linhas * Geometria.AlturaLinha;
  Assert.IsTrue(InRange(Geometria.MargemEsquerda, Minima, Maxima), 'esquerda');
  Assert.IsTrue(InRange(Direita, Minima, Maxima), 'direita');
  Assert.IsTrue(InRange(Geometria.MargemSuperior, Minima, Maxima), 'superior');
  Assert.IsTrue(InRange(Base, Minima, Maxima), 'inferior');
  ConferirSemSobreposicao;
  ConferirDentroDosQuadros;
  Assert.IsTrue(FRel.Documento.Paginas.Count >= 2, 'a paisagem leva os itens à segunda folha');
end;

procedure TTestesDANFENFe.PaisagemTemAsMesmasInformacoes;
var
  I: Integer;
begin
  FDanfe.Paisagem := True;
  Montar(Exemplo(Normal));
  // Cabeçalho em todas as folhas; canhoto, destinatário e totais só na primeira.
  Assert.AreEqual(1, Quantos('DATA DE RECEBIMENTO'));
  Assert.AreEqual(1, Quantos('DESTINATÁRIO / REMETENTE'));
  Assert.AreEqual(1, Quantos('TOTAL DO IBS / CBS / IS'));
  for I := 1 to 3 do
    Assert.AreEqual(1, Quantos(Format('Cód. %.6d', [I])), IntToStr(I));
  Assert.IsTrue(Tem('EMPRESA DEMO'));
  Assert.IsTrue(Tem('SÉRIE 001  FOLHA {pagina}/{paginas}'));
  Assert.IsTrue(Tem('INFORMAÇÕES COMPLEMENTARES') or Tem('CONTINUA NA PRÓXIMA FOLHA') or
    Tem('CONTINUAÇÃO'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesLetraEEntrelinha);
  TDUnitX.RegisterTestFixture(TTestesLeituraDaNFe);
  TDUnitX.RegisterTestFixture(TTestesDANFENFe);

end.
