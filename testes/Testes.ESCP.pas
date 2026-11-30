/// Comandos ESC/P: bytes de referência, densidades, folha, largura e o que fica de fora. Nada
/// é enviado a impressoras.
unit Testes.ESCP;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Relatorio, Remalina.Saida.Grade, Remalina.Saida.ESCP,
  Testes.Bytes;

type
  [TestFixture]
  TTestesESCP = class
  private
    FRel: TRemalina;
    FGerador: TGeradorESCP;
    procedure Montar(ALinhas, AColunas: Integer; ADensidade: TDensidade = cpp10;
      AEntrelinha: TEntrelinha = lpp6; APapel: TPapel = paFormulario;
      AOrientacao: TOrientacao = orRetrato);
    function Gerar: TBytes;
    function Tem(const AHexa: string): Boolean;
    procedure Falha(const AMotivo: string);
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure TextosEMoldurasConferemComAReferencia;
    [Test] procedure PosicionaComEspacosQuandoPedido;
    [Test] procedure AlturaDaFolhaDoFormulario;
    [Test] procedure AlturaDaFolhaEmA4ECarta;
    [Test] procedure GradeMaiorQueAFolhaGeraErro;
    [Test] procedure AlturaDaFolhaPodeFicarComAImpressora;
    [Test] procedure PaginaDeCodigo;
    [Test] procedure LarguraDaImpressora;
    [Test] procedure TextoQuePassaDaMargemEDeslocado;
    [Test] procedure TextoMaisLargoQueAImpressoraGeraErro;
    [Test] procedure CodigoDeBarrasViraTexto;
    [Test] procedure OQueFicaDeForaEAvisado;
    [Test] procedure SoAsPaginasPedidas;
    [Test] procedure GravaOsMesmosBytesEmArquivo;
  end;

implementation

procedure TTestesESCP.Preparar;
begin
  FRel := TRemalina.Create;
  FGerador := TGeradorESCP.Create;
end;

procedure TTestesESCP.Limpar;
begin
  FreeAndNil(FGerador);
  FreeAndNil(FRel);
end;

procedure TTestesESCP.Montar(ALinhas, AColunas: Integer; ADensidade: TDensidade;
  AEntrelinha: TEntrelinha; APapel: TPapel; AOrientacao: TOrientacao);
begin
  FreeAndNil(FRel);
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(ALinhas, AColunas, ADensidade, AEntrelinha, APapel, AOrientacao);
  FRel.Iniciar;
end;

function TTestesESCP.Gerar: TBytes;
begin
  FRel.Finalizar;
  Result := FGerador.Gerar(FRel.Documento);
end;

function TTestesESCP.Tem(const AHexa: string): Boolean;
begin
  Result := Procurar(Gerar, LerHexa(AHexa)) >= 0;
end;

procedure TTestesESCP.Falha(const AMotivo: string);
begin
  Assert.WillRaise(
    procedure
    begin
      Gerar;
    end, ERemalina, AMotivo);
end;

procedure TTestesESCP.TextosEMoldurasConferemComAReferencia;
begin
  Montar(6, 20);
  FRel.Texto(1, 1, 'ÇÃO', [esNegrito, esItalico]);
  FRel.TextoDireita(1, 20, '1,00', [es17cpp]);
  FRel.LinhaHorizontal(2, 1, 20);
  FRel.Texto(4, 3, 'ab', [esSublinhado, esExpandido]);
  FRel.Texto(4, 10, 'c', [es15cpp]);
  FRel.Texto(5, 1, 'd', [es20cpp]);
  FRel.Texto(5, 5, 'e', [es12cpp]);
  ConferirReferencia('escp-textos.hex', Gerar);
  Assert.AreEqual<Integer>(0, FGerador.Avisos.Count, FGerador.Avisos.Text);
end;

procedure TTestesESCP.PosicionaComEspacosQuandoPedido;
begin
  Montar(3, 20, cpp10, lpp8);
  FRel.Texto(1, 3, 'a');
  FRel.TextoDireita(1, 20, 'b');
  FRel.Texto(2, 1, 'WXYZ');
  FRel.Texto(2, 2, 'k');
  FRel.NovaPagina;
  FRel.Texto(1, 1, '2');
  FGerador.PosicionarComEspacos := True;
  ConferirReferencia('escp-espacos.hex', Gerar);
end;

procedure TTestesESCP.AlturaDaFolhaDoFormulario;
begin
  Montar(127, 20);
  Assert.IsTrue(Tem('1B 32 1B 43 7F'));
  // 132 linhas a 6 por polegada: 22 polegadas.
  Montar(132, 20);
  Assert.IsTrue(Tem('1B 32 1B 43 00 16'));
  // 130 linhas não dão um número inteiro de polegadas.
  Montar(130, 20);
  Falha('130 linhas');
  Montar(138, 20);
  Falha('23 polegadas');
end;

procedure TTestesESCP.AlturaDaFolhaEmA4ECarta;
begin
  // A4 tem 11,69 polegadas: 70 linhas a 6, 93 a 8.
  Montar(40, 20, cpp10, lpp6, paA4);
  Assert.IsTrue(Tem('1B 32 1B 43 46'));
  Montar(40, 20, cpp10, lpp8, paA4);
  Assert.IsTrue(Tem('1B 30 1B 43 5D'));
  Montar(40, 20, cpp10, lpp6, paCarta);
  Assert.IsTrue(Tem('1B 32 1B 43 00 0B'));
  // Deitada, a folha de carta tem 8,5 polegadas: 51 linhas.
  Montar(40, 20, cpp10, lpp6, paCarta, orPaisagem);
  Assert.IsTrue(Tem('1B 32 1B 43 33'));
end;

procedure TTestesESCP.GradeMaiorQueAFolhaGeraErro;
begin
  Montar(71, 20, cpp10, lpp6, paA4);
  Falha('71 linhas em A4');
end;

procedure TTestesESCP.AlturaDaFolhaPodeFicarComAImpressora;
begin
  Montar(130, 20);
  FGerador.DefinirAlturaDaPagina := False;
  Assert.IsTrue(Procurar(Gerar, LerHexa('1B 43')) < 0);
end;

procedure TTestesESCP.PaginaDeCodigo;
begin
  Montar(1, 20);
  FRel.Texto(1, 1, 'ãõ');
  Assert.IsTrue(Tem('C6 E4'));
  FGerador.PaginaDeCodigo := pcPC860;
  Assert.IsTrue(Tem('1B 28 74 03 00 01 07 00'));
  Assert.IsTrue(Tem('84 94'));
  FGerador.PaginaDeCodigo := pcPC858;
  Falha('PC858');
  FGerador.PaginaDeCodigo := pcWPC1252;
  Falha('Windows-1252');
end;

procedure TTestesESCP.LarguraDaImpressora;
begin
  Montar(1, 80);
  FRel.Texto(1, 1, 'a');
  Assert.IsTrue(Length(Gerar) > 0);
  Montar(1, 81);
  Falha('81 colunas a 10 por polegada');
  Montar(1, 137, cpp17);
  Assert.IsTrue(Length(Gerar) > 0);
  Montar(1, 132);
  FGerador.LarguraEmPolegadas := 13.6;
  Assert.IsTrue(Length(Gerar) > 0);
end;

procedure TTestesESCP.TextoQuePassaDaMargemEDeslocado;
begin
  // Com a marca de página o texto não é cortado na montagem.
  Montar(1, 20);
  FRel.Texto(1, 15, '{pagina}XXXXXXXX');
  FGerador.LarguraEmPolegadas := 2;
  // 720 - 9 x 36 = 396, ou 66/60 de polegada.
  Assert.IsTrue(Tem('1B 24 42 00 31 58'));
  Assert.Contains(FGerador.Avisos.Text, 'deslocado');
end;

procedure TTestesESCP.TextoMaisLargoQueAImpressoraGeraErro;
begin
  Montar(1, 20);
  FRel.Texto(1, 1, '{pagina}' + StringOfChar('X', 30));
  FGerador.LarguraEmPolegadas := 2;
  Falha('texto mais largo que o papel');
end;

procedure TTestesESCP.CodigoDeBarrasViraTexto;
begin
  Montar(3, 20);
  FRel.CodigoDeBarras(1, 1, 3, 20, sbEAN8, '2001234');
  // Centralizado na última linha: 360 - 144 = 216, ou 36/60.
  Assert.IsTrue(Tem('0D 0A 0D 0A 1B 24 24 00 32 30 30 31 32 33 34 32 0D 0A 0C'));
  Assert.Contains(FGerador.Avisos.Text, 'só o texto');
end;

procedure TTestesESCP.OQueFicaDeForaEAvisado;
begin
  Montar(12, 40);
  FRel.QRCode(1, 1, 8, 16, 'AB');
  FRel.CodigoDeBarras(1, 20, 3, 40, sbEAN8, '2001234', False);
  Gerar;
  Assert.AreEqual<Integer>(2, FGerador.Avisos.Count);
  Assert.Contains(FGerador.Avisos.Text, 'QR Code');
  Assert.Contains(FGerador.Avisos.Text, 'sem texto');
end;

procedure TTestesESCP.SoAsPaginasPedidas;
var
  Bytes: TBytes;
begin
  Montar(1, 20);
  FRel.Texto(1, 1, 'um');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'dois');
  FRel.Finalizar;
  Bytes := FGerador.Gerar(FRel.Documento, TArray<Integer>.Create(1));
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('um')) < 0);
  Assert.IsTrue(Procurar(Bytes, LerHexa('64 6F 69 73 0D 0A 0C 1B 40')) >= 0);
  Assert.WillRaise(
    procedure
    begin
      FGerador.Gerar(FRel.Documento, TArray<Integer>.Create(2));
    end, ERemalina);
end;

procedure TTestesESCP.GravaOsMesmosBytesEmArquivo;
var
  Pasta, Arquivo: string;
begin
  Montar(1, 20);
  FRel.Texto(1, 1, 'a');
  FRel.Finalizar;
  Pasta := TPath.Combine(TPath.GetTempPath, 'remalina-' + TPath.GetGUIDFileName);
  Arquivo := TPath.Combine(Pasta, 'saida.prn');
  try
    FGerador.SalvarEmArquivo(FRel.Documento, Arquivo);
    Assert.AreEqual(EmHexa(Gerar), EmHexa(TFile.ReadAllBytes(Arquivo)));
  finally
    if TDirectory.Exists(Pasta) then
      TDirectory.Delete(Pasta, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesESCP);

end.
