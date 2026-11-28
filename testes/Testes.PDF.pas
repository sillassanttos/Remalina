unit Testes.PDF;

interface

uses
  System.SysUtils, System.Classes, System.ZLib,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Saida.PDF;

type
  [TestFixture]
  TTestesPDF = class
  private
    FRel: TRemalina;
    function Gerar(AComprimir: Boolean): RawByteString;
    function Contem(const APDF: RawByteString; const ATrecho: AnsiString): Boolean;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure ComecaETerminaComoPDF;
    [Test] procedure InformaAQuantidadeDePaginas;
    [Test] procedure ReferenciasApontamParaOsObjetos;
    [Test] procedure EscapaParentesesBarraEAcentos;
    [Test] procedure ConteudoComprimidoPodeSerLido;
    [Test] procedure TotalDePaginasApareceNoTexto;
    [Test] procedure EstilosEscolhemAFonte;
    [Test] procedure FundoEDesenhadoAntesDoTexto;
    [Test] procedure SaidaEDeterministica;
    [Test] procedure SalvarPDFFinalizaORelatorio;
    [Test] procedure ExportarCriaAPastaEOArquivo;
    [Test] procedure DocumentoSemPaginasGeraErro;
  end;

implementation

uses
  System.IOUtils;

procedure TTestesPDF.Preparar;
begin
  FRel := TRemalina.Create;
end;

procedure TTestesPDF.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesPDF.Gerar(AComprimir: Boolean): RawByteString;
var
  Exportador: TExportadorPDF;
  Memoria: TMemoryStream;
begin
  Exportador := TExportadorPDF.Create;
  Memoria := TMemoryStream.Create;
  try
    Exportador.Comprimir := AComprimir;
    Exportador.Salvar(FRel.Documento, Memoria);
    SetString(Result, PAnsiChar(Memoria.Memory), Memoria.Size);
  finally
    Memoria.Free;
    Exportador.Free;
  end;
end;

function TTestesPDF.Contem(const APDF: RawByteString; const ATrecho: AnsiString): Boolean;
begin
  Result := Pos(RawByteString(ATrecho), APDF) > 0;
end;

procedure TTestesPDF.ComecaETerminaComoPDF;
var
  PDF: RawByteString;
begin
  FRel.Iniciar;
  PDF := Gerar(True);
  Assert.IsTrue(Copy(PDF, 1, 8) = RawByteString('%PDF-1.4'));
  Assert.IsTrue(Copy(PDF, Length(PDF) - 5, 6) = RawByteString('%%EOF'#10));
end;

procedure TTestesPDF.InformaAQuantidadeDePaginas;
begin
  FRel.Iniciar;
  FRel.NovaPagina;
  FRel.NovaPagina;
  Assert.IsTrue(Contem(Gerar(False), '/Type /Pages /Count 3 '));
end;

procedure TTestesPDF.ReferenciasApontamParaOsObjetos;
var
  PDF, Resto: RawByteString;
  Inicio, Xref, Total, I, Posicao: Integer;
  Entrada: string;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'Primeira');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'Segunda');
  PDF := Gerar(True);

  Inicio := Pos(RawByteString('startxref'#10), PDF);
  Assert.IsTrue(Inicio > 0);
  Resto := Copy(PDF, Inicio + 10, 20);
  Xref := StrToInt(string(Copy(Resto, 1, Pos(RawByteString(#10), Resto) - 1)));
  Assert.IsTrue(Copy(PDF, Xref + 1, 5) = RawByteString('xref'#10));

  // Cabeçalho "0 N" e, depois, uma entrada de 20 bytes por objeto.
  Resto := Copy(PDF, Xref + 6, 20);
  Total := StrToInt(string(Copy(Resto, 3, Pos(RawByteString(#10), Resto) - 3)));
  Assert.AreEqual<Integer>(12, Total);
  Posicao := Xref + 6 + Pos(RawByteString(#10), Resto);
  for I := 1 to Total - 1 do
  begin
    Entrada := string(Copy(PDF, Posicao + I * 20, 20));
    Inicio := StrToInt(Copy(Entrada, 1, 10));
    Assert.IsTrue(Copy(PDF, Inicio + 1, Length(IntToStr(I)) + 6) =
      RawByteString(AnsiString(IntToStr(I) + ' 0 obj')), 'objeto ' + IntToStr(I));
  end;
end;

procedure TTestesPDF.EscapaParentesesBarraEAcentos;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'Ação (1) \');
  Assert.IsTrue(Contem(Gerar(False), '(A\347\343o \(1\) \\) Tj'));
end;

procedure TTestesPDF.ConteudoComprimidoPodeSerLido;
var
  PDF, Dados: RawByteString;
  Inicio, Fim: Integer;
  Entrada: TMemoryStream;
  Descompressor: TZDecompressionStream;
  Saida: TBytesStream;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'Texto comprimido');
  PDF := Gerar(True);
  Assert.IsTrue(Contem(PDF, '/Filter /FlateDecode'));
  Inicio := Pos(RawByteString('stream'#10), PDF) + 7;
  Fim := Pos(RawByteString(#10'endstream'), PDF);
  Dados := Copy(PDF, Inicio, Fim - Inicio);

  Entrada := TMemoryStream.Create;
  Saida := TBytesStream.Create;
  try
    Entrada.WriteBuffer(Dados[1], Length(Dados));
    Entrada.Position := 0;
    Descompressor := TZDecompressionStream.Create(Entrada);
    try
      Saida.CopyFrom(Descompressor, 0);
    finally
      Descompressor.Free;
    end;
    Assert.Contains(TEncoding.ASCII.GetString(Saida.Bytes, 0, Saida.Size),
      '(Texto comprimido) Tj');
  finally
    Saida.Free;
    Entrada.Free;
  end;
end;

procedure TTestesPDF.TotalDePaginasApareceNoTexto;
var
  PDF: RawByteString;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, '{pagina}/{paginas}');
  FRel.NovaPagina;
  FRel.Texto(1, 1, '{pagina}/{paginas}');
  PDF := Gerar(False);
  Assert.IsTrue(Contem(PDF, '(1/2) Tj'));
  Assert.IsTrue(Contem(PDF, '(2/2) Tj'));
end;

procedure TTestesPDF.EstilosEscolhemAFonte;
var
  PDF: RawByteString;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'normal');
  FRel.Texto(2, 1, 'negrito', [esNegrito]);
  FRel.Texto(3, 1, 'italico', [esItalico]);
  FRel.Texto(4, 1, 'ambos', [esNegrito, esItalico]);
  PDF := Gerar(False);
  // Em 10 cpp cada coluna tem 7,2 pt; a Courier 11 tem 6,6 pt, daí a escala de 109,091%.
  Assert.IsTrue(Contem(PDF, 'BT /F1 11 Tf 109.091 Tz'));
  Assert.IsTrue(Contem(PDF, 'BT /F2 '));
  Assert.IsTrue(Contem(PDF, 'BT /F3 '));
  Assert.IsTrue(Contem(PDF, 'BT /F4 '));
end;

procedure TTestesPDF.FundoEDesenhadoAntesDoTexto;
var
  PDF: RawByteString;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'sobre o fundo');
  FRel.Preencher(1, 1, 1, 80, corCinzaClaro);
  PDF := Gerar(False);
  Assert.IsTrue(Pos(RawByteString(' re f'), PDF) < Pos(RawByteString('(sobre o fundo)'), PDF));
end;

procedure TTestesPDF.SaidaEDeterministica;
begin
  FRel.Titulo := 'Relatório';
  FRel.Iniciar;
  FRel.Caixa(1, 1, 5, 20, trDuplo);
  Assert.IsTrue(Gerar(True) = Gerar(True));
end;

procedure TTestesPDF.SalvarPDFFinalizaORelatorio;
var
  Memoria: TMemoryStream;
begin
  FRel.Iniciar;
  Memoria := TMemoryStream.Create;
  try
    FRel.SalvarPDF(Memoria);
    Assert.IsTrue(Memoria.Size > 0);
  finally
    Memoria.Free;
  end;
  Assert.WillRaise(procedure begin FRel.NovaPagina; end, ERemalina);
end;

procedure TTestesPDF.ExportarCriaAPastaEOArquivo;
var
  Pasta, Arquivo: string;
begin
  Pasta := TPath.Combine(TPath.GetTempPath, 'remalina-' + TPath.GetGUIDFileName);
  Arquivo := TPath.Combine(Pasta, 'saida.pdf');
  try
    FRel.Iniciar;
    FRel.ExportarPDF(Arquivo);
    Assert.IsTrue(TFile.Exists(Arquivo));
  finally
    if TDirectory.Exists(Pasta) then
      TDirectory.Delete(Pasta, True);
  end;
end;

procedure TTestesPDF.DocumentoSemPaginasGeraErro;
begin
  Assert.WillRaise(procedure begin Gerar(True); end, ERemalina);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesPDF);

end.
