/// Quebra de texto por palavra e as saídas em HTML e TXT.
unit Testes.Saidas;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Texto, Remalina.Relatorio, Remalina.Faixas,
  Remalina.Saida.HTML, Remalina.Saida.TXT;

type
  [TestFixture]
  TTestesParagrafo = class
  private
    FRel: TRemalina;
    function Quebrar(const ATexto: string; ALargura: Integer): string;
    function Escritos: string;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure NaoParteAsPalavras;
    [Test] procedure PalavraMaiorQueALinhaEPartida;
    [Test] procedure MantemAsQuebrasDeLinha;
    [Test] procedure DescartaEspacosSobrando;
    [Test] procedure TextoVazioNaoTemLinhas;
    [Test] procedure LarguraZeroGeraErro;
    [Test] procedure ParagrafoEscreveUmaLinhaPorVez;
    [Test] procedure CondensadoEExpandidoMudamAQuantidadePorLinha;
    [Test] procedure ParagrafoAlinhaADireitaEAoCentro;
    [Test] procedure ParagrafoCortaNoFimDaPaginaEAvisa;
    [Test] procedure ParagrafoRespeitaOMaximoDeLinhas;
    [Test] procedure ColunasInvalidasGeramErro;
  end;

  [TestFixture]
  TTestesTXT = class
  private
    FRel: TRemalina;
    FExportador: TExportadorTXT;
    /// As linhas geradas, sem os fins de linha.
    function Linhas: TArray<string>;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure TextosFicamNasColunas;
    [Test] procedure CaixaSimplesUsaSinais;
    [Test] procedure TracoDuploUsaSinalDeIgual;
    [Test] procedure EncontrosViramCruz;
    [Test] procedure MolduraGraficaUsaCaracteresDeCaixa;
    [Test] procedure SemMolduraSoSaemOsTextos;
    [Test] procedure TracoDeUmaColunaNaoAparece;
    [Test] procedure EspacoNaoApagaALinha;
    [Test] procedure TextoQueSeSobrepoeVaiParaADireitaEAvisa;
    [Test] procedure TextoMaiorQueAGradeNaoECortado;
    [Test] procedure PaginasSaoSeparadasPorFormFeed;
    [Test] procedure SemSeparadorCadaPaginaTemTodasAsLinhas;
    [Test] procedure GravaEmUTF8ComMarcaOuEmWindows1252;
    [Test] procedure ExportarCriaAPastaEOArquivo;
    [Test] procedure DocumentoSemPaginasGeraErro;
  end;

  [TestFixture]
  TTestesMemoria = class
  public
    /// As faixas guardam procedimentos anônimos: nada pode ficar preso depois de liberado.
    [Test] procedure GerarVariasVezesNaoAcumulaMemoria;
  end;

  [TestFixture]
  TTestesHTML = class
  private
    FRel: TRemalina;
    function Gerar: string;
    function Vezes(const ATrecho, ATexto: string): Integer;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure TemUmDesenhoPorPaginaNoTamanhoDoPapel;
    [Test] procedure TituloETextosSaoEscapados;
    [Test] procedure TextoTemPosicaoELarguraFixas;
    [Test] procedure EspacosDasPontasViramPosicao;
    [Test] procedure EstilosECoresAparecem;
    [Test] procedure LinhasCaixasEFundosViramElementos;
    [Test] procedure MarcasDePaginaSaoSubstituidas;
    [Test] procedure NaoTemScriptsNemEnderecosExternos;
    [Test] procedure SaidaEDeterministica;
    [Test] procedure ExportarCriaAPastaEOArquivo;
  end;

implementation

function ArquivoTemporario(const AExtensao: string): string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.GetTempPath,
    'remalina-' + TPath.GetGUIDFileName), 'saida' + AExtensao);
end;

{ TTestesParagrafo }

procedure TTestesParagrafo.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(5, 20);
  FRel.Iniciar;
end;

procedure TTestesParagrafo.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesParagrafo.Quebrar(const ATexto: string; ALargura: Integer): string;
begin
  Result := string.Join('|', QuebrarPorPalavra(ATexto, ALargura));
end;

function TTestesParagrafo.Escritos: string;
var
  Comando: TComando;
begin
  Result := '';
  for Comando in FRel.Documento.Paginas[0].Comandos do
    Result := Result + Format('[%d %g %s]', [TComandoTexto(Comando).Linha,
      TComandoTexto(Comando).Ancora, TComandoTexto(Comando).Texto]);
end;

procedure TTestesParagrafo.NaoParteAsPalavras;
begin
  Assert.AreEqual('um texto|curto de|teste', Quebrar('um texto curto de teste', 8));
  Assert.AreEqual('abcd efgh', Quebrar('abcd efgh', 9));
  Assert.AreEqual('abcd|efgh', Quebrar('abcd efgh', 8));
end;

procedure TTestesParagrafo.PalavraMaiorQueALinhaEPartida;
begin
  // A palavra longa começa em linha própria.
  Assert.AreEqual('a|bcdef|ghij|k', Quebrar('a bcdefghij k', 5));
  // O resto dela divide a linha com a palavra seguinte, se couber.
  Assert.AreEqual('abc|def|g h', Quebrar('abcdefg h', 3));
  Assert.AreEqual('abc|def', Quebrar('abcdef', 3));
end;

procedure TTestesParagrafo.MantemAsQuebrasDeLinha;
begin
  Assert.AreEqual('um|dois||três', Quebrar('um'#13#10'dois'#10#10'três'#13#10#13#10, 20));
end;

procedure TTestesParagrafo.DescartaEspacosSobrando;
begin
  Assert.AreEqual('a b|c', Quebrar('  a    b '#9' c  ', 3));
end;

procedure TTestesParagrafo.TextoVazioNaoTemLinhas;
begin
  Assert.AreEqual<Integer>(0, Length(QuebrarPorPalavra('', 10)));
  Assert.AreEqual<Integer>(0, Length(QuebrarPorPalavra('   '#13#10, 10)));
  Assert.AreEqual<Integer>(0, FRel.Paragrafo(1, 1, 10, ''));
end;

procedure TTestesParagrafo.LarguraZeroGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      QuebrarPorPalavra('a', 0);
    end, ERemalina);
end;

procedure TTestesParagrafo.ParagrafoEscreveUmaLinhaPorVez;
begin
  Assert.AreEqual<Integer>(3, FRel.Paragrafo(2, 3, 10, 'um texto curto de teste'));
  Assert.AreEqual('[2 3 um texto][3 3 curto de][4 3 teste]', Escritos);
  Assert.AreEqual<Integer>(0, FRel.Avisos.Count);
end;

procedure TTestesParagrafo.CondensadoEExpandidoMudamAQuantidadePorLinha;
begin
  // Em 20 colunas de 10 cpp cabem 40 caracteres de 20 cpp, ou 10 expandidos.
  Assert.AreEqual<Integer>(1, Length(FRel.QuebrarParagrafo(1, 20, StringOfChar('a', 40),
    [es20cpp])));
  Assert.AreEqual<Integer>(2, Length(FRel.QuebrarParagrafo(1, 20, StringOfChar('a', 41),
    [es20cpp])));
  Assert.AreEqual<Integer>(2, Length(FRel.QuebrarParagrafo(1, 20, StringOfChar('a', 11),
    [esExpandido])));
  FRel.Paragrafo(1, 1, 20, StringOfChar('a', 80), [es20cpp]);
  Assert.AreEqual<Integer>(0, FRel.Avisos.Count);
end;

procedure TTestesParagrafo.ParagrafoAlinhaADireitaEAoCentro;
begin
  FRel.Paragrafo(1, 3, 10, 'abc', [], corPreto, alinDireita);
  FRel.Paragrafo(2, 3, 10, 'abc', [], corPreto, alinCentro);
  Assert.AreEqual('[1 10 abc][2 7 abc]', Escritos);
end;

procedure TTestesParagrafo.ParagrafoCortaNoFimDaPaginaEAvisa;
begin
  Assert.AreEqual<Integer>(2, FRel.Paragrafo(4, 1, 3, 'um dois seis dez'));
  Assert.AreEqual<Integer>(2, FRel.Documento.Paginas[0].Comandos.Count);
  Assert.AreEqual<Integer>(1, FRel.Avisos.Count);
  Assert.Contains(FRel.Avisos[0], 'cortado em 2 de');
end;

procedure TTestesParagrafo.ParagrafoRespeitaOMaximoDeLinhas;
begin
  Assert.AreEqual<Integer>(1, FRel.Paragrafo(1, 1, 8, 'um texto curto de teste', [], corPreto,
    alinEsquerda, 1));
  Assert.AreEqual<Integer>(1, FRel.Avisos.Count);
end;

procedure TTestesParagrafo.ColunasInvalidasGeramErro;
begin
  Assert.WillRaise(
    procedure
    begin
      FRel.Paragrafo(1, 10, 5, 'a');
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      FRel.QuebrarParagrafo(1, 21, 'a');
    end, ERemalina);
  // Uma coluna não comporta um caractere expandido.
  Assert.WillRaise(
    procedure
    begin
      FRel.Paragrafo(1, 1, 1, 'a', [esExpandido]);
    end, ERemalina);
end;

{ TTestesTXT }

procedure TTestesTXT.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(4, 12);
  FRel.Iniciar;
  FExportador := TExportadorTXT.Create;
end;

procedure TTestesTXT.Limpar;
begin
  FreeAndNil(FExportador);
  FreeAndNil(FRel);
end;

function TTestesTXT.Linhas: TArray<string>;
var
  Texto: string;
begin
  Texto := FExportador.Gerar(FRel.Documento);
  Assert.IsTrue(Texto.EndsWith(#13#10) or (Texto = ''));
  Result := Copy(Texto, 1, Length(Texto) - 2).Replace(#13#10, #10).Split([#10]);
end;

procedure TTestesTXT.TextosFicamNasColunas;
begin
  FRel.Texto(1, 3, 'abc');
  FRel.TextoDireita(1, 12, '9,50');
  FRel.TextoCentralizado(3, 1, 12, 'meio', [esNegrito]);
  Assert.AreEqual('  abc   9,50'#13#10#13#10'    meio'#13#10, FExportador.Gerar(FRel.Documento));
  Assert.AreEqual<Integer>(0, FExportador.Avisos.Count);
end;

procedure TTestesTXT.CaixaSimplesUsaSinais;
begin
  FRel.Caixa(1, 1, 3, 5);
  Assert.AreEqual('+---+'#13#10'|   |'#13#10'+---+'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.TracoDuploUsaSinalDeIgual;
begin
  FRel.LinhaHorizontal(1, 2, 6, trDuplo);
  FRel.LinhaVertical(8, 1, 2, trDuplo);
  Assert.AreEqual(' ===== |'#13#10'       |'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.EncontrosViramCruz;
begin
  FRel.LinhaHorizontal(2, 1, 5);
  FRel.LinhaVertical(3, 1, 3);
  Assert.AreEqual('  |'#13#10'--+--'#13#10'  |'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.MolduraGraficaUsaCaracteresDeCaixa;
begin
  FExportador.Moldura := mtGrafica;
  FRel.Caixa(1, 1, 3, 5);
  FRel.LinhaHorizontal(2, 1, 5);
  FRel.LinhaVertical(3, 1, 3);
  FRel.Caixa(1, 7, 3, 11, trDuplo);
  Assert.AreEqual(
    #$250C#$2500#$252C#$2500#$2510' '#$2554#$2550#$2550#$2550#$2557#13#10 +
    #$251C#$2500#$253C#$2500#$2524' '#$2551'   '#$2551#13#10 +
    #$2514#$2500#$2534#$2500#$2518' '#$255A#$2550#$2550#$2550#$255D#13#10,
    FExportador.Gerar(FRel.Documento));
  // Sem os caracteres na codificação, voltam os sinais simples.
  FExportador.Codificacao := ctWindows1252;
  Assert.AreEqual('+-+-+ +===+', Linhas[0]);
end;

procedure TTestesTXT.SemMolduraSoSaemOsTextos;
begin
  FExportador.Moldura := mtNenhuma;
  FRel.Caixa(1, 1, 3, 5);
  FRel.Preencher(1, 1, 4, 12, corCinza);
  FRel.Texto(2, 2, 'ok');
  Assert.AreEqual(#13#10' ok'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.TracoDeUmaColunaNaoAparece;
begin
  FRel.LinhaHorizontal(1, 4, 4);
  FRel.Texto(1, 1, 'a');
  Assert.AreEqual('a'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.EspacoNaoApagaALinha;
begin
  FRel.LinhaVertical(3, 1, 2);
  FRel.Texto(1, 1, 'ab  e');
  FRel.Texto(2, 2, 'xyz');
  Assert.AreEqual('ab| e'#13#10' xyz'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.TextoQueSeSobrepoeVaiParaADireitaEAvisa;
begin
  // Em 20 cpp os oito caracteres ocupam quatro colunas no PDF.
  FRel.Texto(1, 1, 'abcdefgh', [es20cpp]);
  FRel.Texto(1, 6, 'XY');
  Assert.AreEqual('abcdefgh XY'#13#10, FExportador.Gerar(FRel.Documento));
  Assert.AreEqual<Integer>(1, FExportador.Avisos.Count);
  Assert.Contains(FExportador.Avisos[0], 'da coluna 6 para a 10');
  // Os avisos são da última geração.
  FExportador.Gerar(FRel.Documento);
  Assert.AreEqual<Integer>(1, FExportador.Avisos.Count);
end;

procedure TTestesTXT.TextoMaiorQueAGradeNaoECortado;
begin
  FRel.Texto(1, 1, StringOfChar('a', 24), [es20cpp]);
  Assert.AreEqual(StringOfChar('a', 24), Linhas[0]);
end;

procedure TTestesTXT.PaginasSaoSeparadasPorFormFeed;
begin
  FRel.Texto(1, 1, 'p{pagina}/{paginas}');
  FRel.NovaPagina;
  FRel.Texto(2, 1, 'p{pagina}/{paginas}');
  Assert.AreEqual('p1/2'#13#10#12#13#10'p2/2'#13#10, FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.SemSeparadorCadaPaginaTemTodasAsLinhas;
begin
  FExportador.SepararPaginas := False;
  FRel.Texto(1, 1, 'um');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'dois');
  Assert.AreEqual('um'#13#10#13#10#13#10#13#10'dois'#13#10#13#10#13#10#13#10,
    FExportador.Gerar(FRel.Documento));
end;

procedure TTestesTXT.GravaEmUTF8ComMarcaOuEmWindows1252;
var
  Memoria: TBytesStream;

  function Gravar: string;
  var
    I: Integer;
  begin
    Memoria := TBytesStream.Create;
    try
      FExportador.Salvar(FRel.Documento, Memoria);
      Result := '';
      for I := 0 to Memoria.Size - 1 do
        Result := Result + IntToHex(Memoria.Bytes[I], 2);
    finally
      Memoria.Free;
    end;
  end;

begin
  FRel.Texto(1, 1, 'ç');
  Assert.AreEqual('EFBBBFC3A70D0A', Gravar);
  FExportador.Codificacao := ctWindows1252;
  Assert.AreEqual('E70D0A', Gravar);
end;

procedure TTestesTXT.ExportarCriaAPastaEOArquivo;
var
  Arquivo: string;
begin
  Arquivo := ArquivoTemporario('.txt');
  FRel.Texto(1, 1, 'arquivo');
  try
    FRel.ExportarTXT(Arquivo);
    Assert.AreEqual('arquivo'#13#10, TFile.ReadAllText(Arquivo, TEncoding.UTF8));
  finally
    TDirectory.Delete(ExtractFileDir(Arquivo), True);
  end;
end;

procedure TTestesTXT.DocumentoSemPaginasGeraErro;
begin
  FRel.Documento.Limpar;
  Assert.WillRaise(
    procedure
    begin
      FExportador.Gerar(FRel.Documento);
    end, ERemalina);
end;

{ TTestesMemoria }

// O estado do gerenciador de memória só existe no Windows, onde os testes rodam.
{$WARN SYMBOL_PLATFORM OFF}
function MemoriaEmUso: Int64;
var
  Estado: TMemoryManagerState;
  I: Integer;
begin
  GetMemoryManagerState(Estado);
  Result := Int64(Estado.TotalAllocatedMediumBlockSize) +
    Int64(Estado.TotalAllocatedLargeBlockSize);
  for I := Low(Estado.SmallBlockTypeStates) to High(Estado.SmallBlockTypeStates) do
    Inc(Result, Int64(Estado.SmallBlockTypeStates[I].UseableBlockSize) *
      Int64(Estado.SmallBlockTypeStates[I].AllocatedBlockCount));
end;
{$WARN SYMBOL_PLATFORM ON}

/// Um relatório com faixas, grupos, imagem inválida e as três saídas.
procedure GerarEDescartar;
var
  Rel: TRemalina;
  Faixas: TFaixas;
  Memoria: TMemoryStream;
  I: Integer;

  function Linha(const ATexto: string): TDesenhoFaixa;
  begin
    Result :=
      procedure(const AFaixa: TFaixa)
      begin
        AFaixa.Relatorio.Texto(AFaixa.Linha, 1, ATexto);
      end;
  end;

begin
  Faixas := nil;
  Memoria := nil;
  Rel := TRemalina.Create;
  try
    Rel.ConfigurarPagina(10, 40);
    Faixas := TFaixas.Create(Rel);
    Faixas.CabecalhoDePagina(1, Linha('cabeçalho'));
    Faixas.RodapeDePagina(1, Linha('rodapé'));
    Faixas.Sumario(1, Linha('sumário'));
    Faixas.Iniciar;
    Faixas.AbrirGrupo(1, Linha('grupo'), 1, Linha('total'));
    for I := 1 to 20 do
    begin
      Faixas.Detalhe(1, Linha('detalhe'));
      Faixas.Somar('valor', I);
    end;
    try
      Rel.Imagem(1, 1, 2, 2, TBytes.Create($89, $50, $4E, $47, $0D, $0A, $1A, $0A, 0, 0));
    except
      on ERemalina do
        ; // esperado
    end;
    Faixas.Finalizar;
    Memoria := TMemoryStream.Create;
    Rel.SalvarPDF(Memoria);
    Rel.SalvarHTML(Memoria);
    Rel.SalvarTXT(Memoria);
  finally
    Memoria.Free;
    Faixas.Free;
    Rel.Free;
  end;
end;

procedure TTestesMemoria.GerarVariasVezesNaoAcumulaMemoria;
var
  Antes: Int64;
  I: Integer;
begin
  // As primeiras rodadas preparam o que é alocado uma vez só.
  GerarEDescartar;
  GerarEDescartar;
  Antes := MemoriaEmUso;
  for I := 1 to 50 do
    GerarEDescartar;
  Assert.AreEqual<Int64>(0, MemoriaEmUso - Antes);
end;

{ TTestesHTML }

procedure TTestesHTML.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(10, 40);
  FRel.Iniciar;
end;

procedure TTestesHTML.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesHTML.Gerar: string;
var
  Memoria: TBytesStream;
begin
  Memoria := TBytesStream.Create;
  try
    FRel.SalvarHTML(Memoria);
    Result := TEncoding.UTF8.GetString(Memoria.Bytes, 0, Memoria.Size);
  finally
    Memoria.Free;
  end;
end;

function TTestesHTML.Vezes(const ATrecho, ATexto: string): Integer;
begin
  Result := (Length(ATexto) - Length(ATexto.Replace(ATrecho, ''))) div Length(ATrecho);
end;

procedure TTestesHTML.TemUmDesenhoPorPaginaNoTamanhoDoPapel;
var
  HTML: string;
begin
  FRel.NovaPagina;
  HTML := Gerar;
  Assert.IsTrue(HTML.StartsWith('<!DOCTYPE html>'));
  Assert.Contains(HTML, '<meta charset="utf-8">');
  Assert.AreEqual<Integer>(2, Vezes('<svg class="pagina"', HTML));
  // 40 colunas de 7,2 pt e 10 linhas de 12 pt, mais 18 pt de margem.
  Assert.Contains(HTML, 'width="324pt" height="156pt" viewBox="0 0 324 156"');
  Assert.Contains(HTML, '@page { size: 324pt 156pt; margin: 0; }');
  Assert.Contains(HTML, '<g transform="translate(18 18) scale(1)">');
  // Sem imagens, não há o bloco de definições.
  Assert.AreEqual<Integer>(0, Vezes('<defs>', HTML));
end;

procedure TTestesHTML.TituloETextosSaoEscapados;
var
  HTML: string;
begin
  FRel.Titulo := 'A <b> & "c"';
  FRel.Texto(1, 1, '1<2 & 3>2 ação');
  HTML := Gerar;
  Assert.Contains(HTML, '<title>A &lt;b&gt; &amp; &quot;c&quot;</title>');
  Assert.Contains(HTML, '>1&lt;2 &amp; 3&gt;2 ação</text>');
end;

procedure TTestesHTML.TextoTemPosicaoELarguraFixas;
begin
  FRel.Texto(2, 3, 'abcde');
  Assert.Contains(Gerar, '<text x="14.4" y="21" font-size="11" fill="#000000" ' +
    'textLength="36" lengthAdjust="spacingAndGlyphs">abcde</text>');
end;

procedure TTestesHTML.EspacosDasPontasViramPosicao;
var
  HTML: string;
begin
  FRel.Texto(1, 1, '  a  b  ');
  FRel.Texto(2, 1, '    ');
  HTML := Gerar;
  Assert.Contains(HTML, '<text x="14.4" ');
  Assert.Contains(HTML, 'textLength="28.8" lengthAdjust="spacingAndGlyphs">a  b</text>');
  Assert.AreEqual<Integer>(1, Vezes('<text ', HTML));
end;

procedure TTestesHTML.EstilosECoresAparecem;
var
  HTML: string;
begin
  FRel.Texto(1, 1, 'x', [esNegrito, esItalico, esSublinhado], corVermelho);
  HTML := Gerar;
  Assert.Contains(HTML, 'fill="#C00000" font-weight="bold" font-style="italic"');
  // O sublinhado é um retângulo da mesma cor.
  Assert.Contains(HTML, 'width="7.2" height="0.6" fill="#C00000"/>');
end;

procedure TTestesHTML.LinhasCaixasEFundosViramElementos;
var
  HTML: string;
begin
  FRel.Preencher(1, 1, 1, 10, corCinzaClaro);
  FRel.LinhaHorizontal(2, 1, 10, trSimples, corAzul);
  FRel.Caixa(3, 1, 5, 10);
  HTML := Gerar;
  Assert.Contains(HTML, '<rect x="0" y="0" width="72" height="12" fill="#E8E8E8"/>');
  Assert.Contains(HTML, '<line x1="3.6" y1="18" x2="68.4" y2="18" stroke="#0033A0" ' +
    'stroke-width="0.6"/>');
  Assert.Contains(HTML, '<rect x="3.6" y="30" width="64.8" height="24" fill="none" ' +
    'stroke="#000000" stroke-width="0.6"/>');
end;

procedure TTestesHTML.MarcasDePaginaSaoSubstituidas;
var
  HTML: string;
begin
  FRel.Texto(1, 1, '{pagina}/{paginas}');
  FRel.NovaPagina;
  FRel.Texto(1, 1, '{pagina}/{paginas}');
  HTML := Gerar;
  Assert.Contains(HTML, '>1/2</text>');
  Assert.Contains(HTML, '>2/2</text>');
end;

procedure TTestesHTML.NaoTemScriptsNemEnderecosExternos;
var
  HTML: string;
begin
  FRel.Texto(1, 1, 'a');
  HTML := Gerar;
  Assert.AreEqual<Integer>(0, Vezes('<script', HTML));
  Assert.AreEqual<Integer>(0, Vezes('<link', HTML));
  // O único endereço é o nome do padrão SVG.
  Assert.AreEqual<Integer>(Vezes('xmlns="http://www.w3.org/2000/svg"', HTML), Vezes('http', HTML));
end;

procedure TTestesHTML.SaidaEDeterministica;
begin
  FRel.Texto(1, 1, 'a');
  Assert.AreEqual(Gerar, Gerar);
end;

procedure TTestesHTML.ExportarCriaAPastaEOArquivo;
var
  Arquivo: string;
begin
  Arquivo := ArquivoTemporario('.html');
  try
    FRel.ExportarHTML(Arquivo);
    Assert.Contains(TFile.ReadAllText(Arquivo, TEncoding.UTF8), '</html>');
  finally
    TDirectory.Delete(ExtractFileDir(Arquivo), True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesParagrafo);
  TDUnitX.RegisterTestFixture(TTestesTXT);
  TDUnitX.RegisterTestFixture(TTestesHTML);
  TDUnitX.RegisterTestFixture(TTestesMemoria);

end.
