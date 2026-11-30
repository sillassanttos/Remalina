/// Leitura de PNG e JPEG e as imagens no documento, no PDF, no HTML e na tela.
unit Testes.Imagem;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, System.ZLib,
  Vcl.Graphics, Vcl.Imaging.pngimage, Vcl.Imaging.jpeg,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Imagem, Remalina.Documento, Remalina.Desenho, Remalina.Relatorio,
  Remalina.Saida.PDF, Remalina.Saida.HTML, Remalina.Saida.GDI;

type
  [TestFixture]
  TTestesImagem = class
  private
    procedure ConferirRGB(AFiltro: TFilter; AEntrelacada: Boolean);
    procedure Recusa(const ADados: TBytes);
  public
    [Test] procedure PNGColoridoComCadaFiltro;
    [Test] procedure PNGEntrelacado;
    [Test] procedure PNGComTransparencia;
    [Test] procedure PNGComPaleta;
    [Test] procedure PNGEmTonsDeCinzaComCadaProfundidade;
    [Test] procedure PNGCorTransparente;
    [Test] procedure JPEGColoridoECinza;
    [Test] procedure ArquivosInvalidosGeramErro;
  end;

  [TestFixture]
  TTestesImagemNoRelatorio = class
  private
    FRel: TRemalina;
    function PDF: RawByteString;
    function Vezes(const ATrecho: AnsiString; const ATexto: RawByteString): Integer;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure MesmaImagemEGuardadaUmaVez;
    [Test] procedure ArquivoQueNaoExisteGeraErro;
    [Test] procedure ImagemInvalidaNaoCriaComando;
    [Test] procedure ProporcaoCentralizaNaArea;
    [Test] procedure EsticarOcupaAAreaInteira;
    [Test] procedure PDFGravaAImagemUmaVezEUsaEmCadaPagina;
    [Test] procedure PDFGravaATransparenciaSeparada;
    [Test] procedure PDFGravaOJPEGComoEsta;
    [Test] procedure PDFComImagensTemReferenciasCertas;
    [Test] procedure HTMLGravaAImagemUmaVez;
    [Test] procedure TelaDesenhaAImagemComTransparencia;
    [Test] procedure TelaDesenhaJPEG;
  end;

/// PNG de uma cor só, com a opacidade informada.
function PNGLiso(ALargura, AAltura: Integer; ACor: TColor; AOpacidade: Byte = 255): TBytes;
function JPEGLiso(ALargura, AAltura: Integer; ACor: TColor; ACinza: Boolean = False): TBytes;

implementation

function Salvar(AImagem: TGraphic): TBytes;
var
  Fluxo: TBytesStream;
begin
  Fluxo := TBytesStream.Create;
  try
    AImagem.SaveToStream(Fluxo);
    Result := Copy(Fluxo.Bytes, 0, Fluxo.Size);
  finally
    Fluxo.Free;
  end;
end;

function PNGLiso(ALargura, AAltura: Integer; ACor: TColor; AOpacidade: Byte): TBytes;
var
  PNG: TPngImage;
  X, Y: Integer;
begin
  PNG := TPngImage.CreateBlank(COLOR_RGBALPHA, 8, ALargura, AAltura);
  try
    for Y := 0 to AAltura - 1 do
      for X := 0 to ALargura - 1 do
      begin
        PNG.Pixels[X, Y] := ACor;
        PNG.AlphaScanline[Y]^[X] := AOpacidade;
      end;
    Result := Salvar(PNG);
  finally
    PNG.Free;
  end;
end;

function JPEGLiso(ALargura, AAltura: Integer; ACor: TColor; ACinza: Boolean): TBytes;
var
  Bitmap: Vcl.Graphics.TBitmap;
  JPEG: TJPEGImage;
begin
  JPEG := nil;
  Bitmap := Vcl.Graphics.TBitmap.Create;
  try
    Bitmap.PixelFormat := pf24bit;
    Bitmap.SetSize(ALargura, AAltura);
    Bitmap.Canvas.Brush.Color := ACor;
    Bitmap.Canvas.FillRect(Rect(0, 0, ALargura, AAltura));
    JPEG := TJPEGImage.Create;
    JPEG.Grayscale := ACinza;
    JPEG.CompressionQuality := 95;
    JPEG.Assign(Bitmap);
    JPEG.Compress;
    Result := Salvar(JPEG);
  finally
    JPEG.Free;
    Bitmap.Free;
  end;
end;

/// Monta um PNG simples (sem filtro e sem verificação), para os formatos que a VCL não grava.
function PNGMontado(ALargura, AAltura, AProfundidade, ATipo: Integer; const ALinhas: array of Byte;
  const ATransparencia: array of Byte; AEntrelacamento: Integer = 0): TBytes;
var
  Saida, Comprimido: TBytesStream;
  Compressor: TZCompressionStream;
  Cabecalho, Dados: TBytes;

  procedure Numero(AValor: Cardinal; var ADestino: array of Byte; APosicao: Integer);
  begin
    ADestino[APosicao] := AValor shr 24;
    ADestino[APosicao + 1] := (AValor shr 16) and $FF;
    ADestino[APosicao + 2] := (AValor shr 8) and $FF;
    ADestino[APosicao + 3] := AValor and $FF;
  end;

  procedure Bloco(const ATipoDoBloco: AnsiString; const AConteudo: TBytes);
  var
    Quatro: array[0..3] of Byte;
  begin
    Numero(Length(AConteudo), Quatro, 0);
    Saida.WriteBuffer(Quatro, 4);
    Saida.WriteBuffer(ATipoDoBloco[1], 4);
    if Length(AConteudo) > 0 then
      Saida.WriteBuffer(AConteudo[0], Length(AConteudo));
    Numero(0, Quatro, 0);
    Saida.WriteBuffer(Quatro, 4);
  end;

  function Vetor(const AOrigem: array of Byte): TBytes;
  var
    I: Integer;
  begin
    SetLength(Result, Length(AOrigem));
    for I := 0 to High(AOrigem) do
      Result[I] := AOrigem[I];
  end;

const
  Assinatura: array[0..7] of Byte = ($89, $50, $4E, $47, $0D, $0A, $1A, $0A);
begin
  Comprimido := nil;
  Saida := TBytesStream.Create;
  try
    Saida.WriteBuffer(Assinatura, 8);
    SetLength(Cabecalho, 13);
    Numero(ALargura, Cabecalho, 0);
    Numero(AAltura, Cabecalho, 4);
    Cabecalho[8] := AProfundidade;
    Cabecalho[9] := ATipo;
    Cabecalho[12] := AEntrelacamento;
    Bloco('IHDR', Cabecalho);
    if Length(ATransparencia) > 0 then
      Bloco('tRNS', Vetor(ATransparencia));

    Comprimido := TBytesStream.Create;
    Dados := Vetor(ALinhas);
    Compressor := TZCompressionStream.Create(Comprimido);
    try
      Compressor.WriteBuffer(Dados[0], Length(Dados));
    finally
      Compressor.Free;
    end;
    Bloco('IDAT', Copy(Comprimido.Bytes, 0, Comprimido.Size));
    Bloco('IEND', nil);
    Result := Copy(Saida.Bytes, 0, Saida.Size);
  finally
    Comprimido.Free;
    Saida.Free;
  end;
end;

/// Pixel decodificado como 'AARRGGBB'.
function Pixel(AImagem: TImagem; AX, AY: Integer): string;
var
  I: Integer;
begin
  I := 4 * (AY * AImagem.Largura + AX);
  Result := IntToHex(AImagem.Pixels[I + 3], 2) + IntToHex(AImagem.Pixels[I + 2], 2) +
    IntToHex(AImagem.Pixels[I + 1], 2) + IntToHex(AImagem.Pixels[I], 2);
end;

{ TTestesImagem }

procedure TTestesImagem.ConferirRGB(AFiltro: TFilter; AEntrelacada: Boolean);
const
  Largura = 13;
  Altura = 11;
var
  PNG: TPngImage;
  Imagem: TImagem;
  X, Y: Integer;
begin
  Imagem := nil;
  PNG := TPngImage.CreateBlank(COLOR_RGB, 8, Largura, Altura);
  try
    for Y := 0 to Altura - 1 do
      for X := 0 to Largura - 1 do
        PNG.Pixels[X, Y] := RGB((X * 19) and $FF, (Y * 23) and $FF, (X * Y * 11) and $FF);
    PNG.Filters := [AFiltro];
    if AEntrelacada then
      PNG.InterlaceMethod := imAdam7;
    Imagem := TImagem.Create(Salvar(PNG));

    Assert.AreEqual<Integer>(Largura, Imagem.Largura);
    Assert.AreEqual<Integer>(Altura, Imagem.Altura);
    Assert.IsFalse(Imagem.TemTransparencia);
    for Y := 0 to Altura - 1 do
      for X := 0 to Largura - 1 do
        Assert.AreEqual('FF' + IntToHex((X * 19) and $FF, 2) + IntToHex((Y * 23) and $FF, 2) +
          IntToHex((X * Y * 11) and $FF, 2), Pixel(Imagem, X, Y),
          Format('filtro %d, pixel %d,%d', [Ord(AFiltro), X, Y]));
  finally
    Imagem.Free;
    PNG.Free;
  end;
end;

procedure TTestesImagem.PNGColoridoComCadaFiltro;
var
  Filtro: TFilter;
begin
  for Filtro := Low(TFilter) to High(TFilter) do
    ConferirRGB(Filtro, False);
end;

procedure TTestesImagem.PNGEntrelacado;
begin
  ConferirRGB(pfNone, True);
end;

procedure TTestesImagem.PNGComTransparencia;
var
  Imagem: TImagem;
begin
  Imagem := TImagem.Create(PNGLiso(4, 3, clRed, 128));
  try
    Assert.IsTrue(Imagem.Formato = fiPNG);
    Assert.IsTrue(Imagem.TemTransparencia);
    Assert.AreEqual('80FF0000', Pixel(Imagem, 3, 2));
  finally
    Imagem.Free;
  end;
end;

procedure TTestesImagem.PNGComPaleta;
var
  Bitmap: Vcl.Graphics.TBitmap;
  PNG: TPngImage;
  Imagem: TImagem;
begin
  PNG := nil;
  Imagem := nil;
  Bitmap := Vcl.Graphics.TBitmap.Create;
  try
    Bitmap.PixelFormat := pf8bit;
    Bitmap.SetSize(5, 4);
    Bitmap.Canvas.Brush.Color := clBlue;
    Bitmap.Canvas.FillRect(Rect(0, 0, 5, 4));
    Bitmap.Canvas.Pixels[2, 1] := clRed;
    PNG := TPngImage.Create;
    PNG.Assign(Bitmap);
    Assert.AreEqual<Integer>(COLOR_PALETTE, PNG.Header.ColorType);
    Imagem := TImagem.Create(Salvar(PNG));
    Assert.AreEqual('FF0000FF', Pixel(Imagem, 0, 0));
    Assert.AreEqual('FFFF0000', Pixel(Imagem, 2, 1));
  finally
    Imagem.Free;
    PNG.Free;
    Bitmap.Free;
  end;
end;

procedure TTestesImagem.PNGEmTonsDeCinzaComCadaProfundidade;

  procedure Conferir(AProfundidade: Integer; const ALinha: array of Byte;
    const APrimeiro, ASegundo: string);
  var
    Imagem: TImagem;
  begin
    Imagem := TImagem.Create(PNGMontado(2, 1, AProfundidade, 0, ALinha, []));
    try
      Assert.AreEqual(APrimeiro, Pixel(Imagem, 0, 0), IntToStr(AProfundidade) + ' bits');
      Assert.AreEqual(ASegundo, Pixel(Imagem, 1, 0), IntToStr(AProfundidade) + ' bits');
    finally
      Imagem.Free;
    end;
  end;

begin
  // Cada linha começa pelo tipo do filtro (zero).
  Conferir(1, [0, $80], 'FFFFFFFF', 'FF000000');
  Conferir(2, [0, $60], 'FF555555', 'FFAAAAAA');
  Conferir(4, [0, $3C], 'FF333333', 'FFCCCCCC');
  Conferir(8, [0, $10, $F0], 'FF101010', 'FFF0F0F0');
  Conferir(16, [0, $12, $34, $AB, $CD], 'FF121212', 'FFABABAB');
end;

procedure TTestesImagem.PNGCorTransparente;
var
  Imagem: TImagem;
begin
  // O cinza de valor $10 é declarado transparente.
  Imagem := TImagem.Create(PNGMontado(2, 1, 8, 0, [0, $10, $F0], [0, $10]));
  try
    Assert.IsTrue(Imagem.TemTransparencia);
    Assert.AreEqual('00101010', Pixel(Imagem, 0, 0));
    Assert.AreEqual('FFF0F0F0', Pixel(Imagem, 1, 0));
  finally
    Imagem.Free;
  end;
end;

procedure TTestesImagem.JPEGColoridoECinza;
var
  Imagem: TImagem;
begin
  Imagem := TImagem.Create(JPEGLiso(20, 10, clBlue));
  try
    Assert.IsTrue(Imagem.Formato = fiJPEG);
    Assert.AreEqual<Integer>(20, Imagem.Largura);
    Assert.AreEqual<Integer>(10, Imagem.Altura);
    Assert.AreEqual<Integer>(3, Imagem.Componentes);
    Assert.IsFalse(Imagem.TemTransparencia);
  finally
    Imagem.Free;
  end;

  Imagem := TImagem.Create(JPEGLiso(7, 9, clGray, True));
  try
    Assert.AreEqual<Integer>(1, Imagem.Componentes);
    Assert.AreEqual<Integer>(9, Imagem.Altura);
  finally
    Imagem.Free;
  end;
end;

procedure TTestesImagem.Recusa(const ADados: TBytes);
begin
  Assert.WillRaise(
    procedure
    begin
      TImagem.Create(ADados).Free;
    end, ERemalina);
end;

procedure TTestesImagem.ArquivosInvalidosGeramErro;
var
  Inteiro: TBytes;
begin
  Recusa(nil);
  Recusa(TEncoding.ASCII.GetBytes('isto nao e uma imagem'));
  Inteiro := PNGLiso(4, 4, clRed);
  Recusa(Copy(Inteiro, 0, Length(Inteiro) div 2));
  // Método de entrelaçamento que não existe.
  Recusa(PNGMontado(2, 1, 8, 0, [0, 1, 2], [], 2));
  // Menos dados do que o tamanho pede.
  Recusa(PNGMontado(2, 2, 8, 0, [0, 1, 2], []));
  // Filtro inexistente.
  Recusa(PNGMontado(2, 1, 8, 0, [9, 1, 2], []));
  // Profundidade inválida para colorido.
  Recusa(PNGMontado(1, 1, 4, 2, [0, 0, 0], []));
  // Grande demais.
  Recusa(PNGMontado(100000, 100000, 8, 0, [0], []));
  // JPEG sem quadro e JPEG em CMYK (quatro componentes).
  Recusa(TBytes.Create($FF, $D8, $FF, $D9));
  Recusa(TBytes.Create($FF, $D8, $FF, $C0, $00, $08, $08, $00, $01, $00, $01, $04, $FF, $D9));
end;

{ TTestesImagemNoRelatorio }

procedure TTestesImagemNoRelatorio.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(20, 40);
  FRel.Iniciar;
end;

procedure TTestesImagemNoRelatorio.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesImagemNoRelatorio.PDF: RawByteString;
var
  Memoria: TMemoryStream;
begin
  Memoria := TMemoryStream.Create;
  try
    FRel.SalvarPDF(Memoria);
    SetString(Result, PAnsiChar(Memoria.Memory), Memoria.Size);
  finally
    Memoria.Free;
  end;
end;

function TTestesImagemNoRelatorio.Vezes(const ATrecho: AnsiString;
  const ATexto: RawByteString): Integer;
var
  Posicao: Integer;
begin
  Result := 0;
  Posicao := Pos(RawByteString(ATrecho), ATexto);
  while Posicao > 0 do
  begin
    Inc(Result);
    Posicao := Pos(RawByteString(ATrecho), ATexto, Posicao + 1);
  end;
end;

procedure TTestesImagemNoRelatorio.MesmaImagemEGuardadaUmaVez;
var
  Vermelha, Azul: TBytes;
begin
  Vermelha := PNGLiso(2, 2, clRed);
  Azul := PNGLiso(2, 2, clBlue);
  FRel.Imagem(1, 1, 2, 4, Vermelha);
  FRel.Imagem(4, 1, 5, 4, Azul);
  FRel.NovaPagina;
  FRel.Imagem(1, 1, 2, 4, Vermelha);
  Assert.AreEqual<Integer>(2, FRel.Documento.Imagens.Count);
  Assert.IsTrue(TComandoImagem(FRel.Documento.Paginas[1].Comandos[0]).Imagem =
    FRel.Documento.Imagens[0]);
  FRel.Iniciar;
  Assert.AreEqual<Integer>(0, FRel.Documento.Imagens.Count);
end;

procedure TTestesImagemNoRelatorio.ArquivoQueNaoExisteGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      FRel.Imagem(1, 1, 2, 4, 'nao-existe.png');
    end, ERemalina);
end;

procedure TTestesImagemNoRelatorio.ImagemInvalidaNaoCriaComando;
begin
  Assert.WillRaise(
    procedure
    begin
      FRel.Imagem(1, 1, 2, 4, TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8, 9));
    end, ERemalina);
  Assert.AreEqual<Integer>(0, FRel.Documento.Paginas[0].Comandos.Count);
  Assert.AreEqual<Integer>(0, FRel.Documento.Imagens.Count);
end;

procedure TTestesImagemNoRelatorio.ProporcaoCentralizaNaArea;
var
  Comando: TComandoImagem;
  X, Y, Largura, Altura: Double;
begin
  // 10 colunas de 7,2 pt por 6 linhas de 12 pt: área de 72 x 72 pontos.
  FRel.Imagem(3, 11, 8, 20, PNGLiso(40, 20, clRed));
  Comando := FRel.Documento.Paginas[0].Comandos[0] as TComandoImagem;
  AreaDaImagem(Comando, CalcularGeometria(FRel.Documento.Configuracao), X, Y, Largura, Altura);
  Assert.AreEqual(Double(72), X, 0.001);
  Assert.AreEqual(Double(72), Largura, 0.001);
  Assert.AreEqual(Double(36), Altura, 0.001);
  // Começa na linha 3 (24 pt) e desce metade da sobra (18 pt).
  Assert.AreEqual(Double(42), Y, 0.001);
end;

procedure TTestesImagemNoRelatorio.EsticarOcupaAAreaInteira;
var
  Comando: TComandoImagem;
  X, Y, Largura, Altura: Double;
begin
  FRel.Imagem(3, 11, 8, 20, PNGLiso(40, 20, clRed), aiEsticar);
  Comando := FRel.Documento.Paginas[0].Comandos[0] as TComandoImagem;
  AreaDaImagem(Comando, CalcularGeometria(FRel.Documento.Configuracao), X, Y, Largura, Altura);
  Assert.AreEqual(Double(24), Y, 0.001);
  Assert.AreEqual(Double(72), Largura, 0.001);
  Assert.AreEqual(Double(72), Altura, 0.001);
end;

procedure TTestesImagemNoRelatorio.PDFGravaAImagemUmaVezEUsaEmCadaPagina;
var
  Figura: TBytes;
  Arquivo: RawByteString;
begin
  Figura := PNGLiso(2, 2, clRed);
  FRel.Imagem(1, 1, 2, 4, Figura);
  FRel.NovaPagina;
  FRel.Imagem(1, 1, 2, 4, Figura);
  Arquivo := PDF;
  Assert.AreEqual<Integer>(1, Vezes('/Subtype /Image', Arquivo));
  Assert.AreEqual<Integer>(2, Vezes('/XObject << /Im1 12 0 R >>', Arquivo));
  Assert.AreEqual<Integer>(0, Vezes('/SMask', Arquivo));
end;

procedure TTestesImagemNoRelatorio.PDFGravaATransparenciaSeparada;
var
  Arquivo: RawByteString;
begin
  FRel.Imagem(1, 1, 2, 4, PNGLiso(2, 2, clRed, 100));
  Arquivo := PDF;
  Assert.AreEqual<Integer>(2, Vezes('/Subtype /Image', Arquivo));
  Assert.AreEqual<Integer>(1, Vezes('/SMask 11 0 R', Arquivo));
  Assert.AreEqual<Integer>(1, Vezes('/DeviceGray', Arquivo));
end;

procedure TTestesImagemNoRelatorio.PDFGravaOJPEGComoEsta;
var
  Figura: TBytes;
  Original: RawByteString;
  Arquivo: RawByteString;
begin
  Figura := JPEGLiso(8, 8, clBlue);
  FRel.Imagem(1, 1, 2, 4, Figura);
  Arquivo := PDF;
  Assert.AreEqual<Integer>(1, Vezes('/Filter /DCTDecode', Arquivo));
  SetString(Original, PAnsiChar(@Figura[0]), Length(Figura));
  Assert.IsTrue(Pos(Original, Arquivo) > 0);
end;

procedure TTestesImagemNoRelatorio.PDFComImagensTemReferenciasCertas;
var
  Arquivo, Resto: RawByteString;
  Xref, Total, I, Inicio, Posicao: Integer;
begin
  FRel.Imagem(1, 1, 2, 4, PNGLiso(2, 2, clRed, 100));
  FRel.Imagem(4, 1, 5, 4, JPEGLiso(8, 8, clBlue));
  Arquivo := PDF;
  Inicio := Pos(RawByteString('startxref'#10), Arquivo);
  Resto := Copy(Arquivo, Inicio + 10, 20);
  Xref := StrToInt(string(Copy(Resto, 1, Pos(RawByteString(#10), Resto) - 1)));
  Resto := Copy(Arquivo, Xref + 6, 20);
  Total := StrToInt(string(Copy(Resto, 3, Pos(RawByteString(#10), Resto) - 3)));
  // 0, catálogo, páginas, informações, 4 fontes, 1 página (2), PNG (2) e JPEG.
  Assert.AreEqual<Integer>(13, Total);
  Posicao := Xref + 6 + Pos(RawByteString(#10), Resto);
  for I := 1 to Total - 1 do
  begin
    Inicio := StrToInt(string(Copy(Arquivo, Posicao + I * 20, 10)));
    Assert.IsTrue(Copy(Arquivo, Inicio + 1, Length(IntToStr(I)) + 6) =
      RawByteString(AnsiString(IntToStr(I) + ' 0 obj')), 'objeto ' + IntToStr(I));
  end;
end;

procedure TTestesImagemNoRelatorio.HTMLGravaAImagemUmaVez;
var
  Figura: TBytes;
  Memoria: TBytesStream;
  Texto: RawByteString;
begin
  Figura := PNGLiso(2, 2, clRed);
  FRel.Imagem(1, 1, 2, 4, Figura);
  FRel.NovaPagina;
  FRel.Imagem(1, 1, 2, 4, Figura);
  Memoria := TBytesStream.Create;
  try
    FRel.SalvarHTML(Memoria);
    SetString(Texto, PAnsiChar(Memoria.Memory), Memoria.Size);
  finally
    Memoria.Free;
  end;
  Assert.AreEqual<Integer>(1, Vezes('data:image/png;base64,iVBOR', Texto));
  Assert.AreEqual<Integer>(2, Vezes('<use href="#img1"', Texto));
end;

procedure TTestesImagemNoRelatorio.TelaDesenhaAImagemComTransparencia;
var
  Tela: Vcl.Graphics.TBitmap;
begin
  // Em 10 cpp e escala 96/72, a coluna tem 9,6 px, a linha 16 px e a margem 24 px.
  FRel.Preencher(1, 1, 4, 20, corCinzaClaro);
  FRel.Imagem(1, 1, 4, 10, PNGLiso(30, 20, clRed), aiEsticar);
  FRel.Imagem(1, 11, 4, 20, PNGLiso(30, 20, clBlack, 0), aiEsticar);
  Tela := Vcl.Graphics.TBitmap.Create;
  try
    Tela.PixelFormat := pf32bit;
    Tela.SetSize(500, 400);
    DesenharPaginaGDI(Tela.Canvas.Handle, FRel.Documento, 0, 0, 0, 96 / 72);
    // Centro e bordas da imagem opaca.
    Assert.AreEqual<Integer>(clRed, Tela.Canvas.Pixels[72, 56]);
    Assert.AreEqual<Integer>(clRed, Tela.Canvas.Pixels[26, 26]);
    Assert.AreEqual<Integer>(clRed, Tela.Canvas.Pixels[117, 85]);
    // Fora dela, o papel.
    Assert.AreEqual<Integer>(clWhite, Tela.Canvas.Pixels[72, 95]);
    // A imagem transparente deixa ver o fundo.
    Assert.AreEqual<Integer>($E8E8E8, Tela.Canvas.Pixels[168, 56]);
  finally
    Tela.Free;
  end;
end;

procedure TTestesImagemNoRelatorio.TelaDesenhaJPEG;
var
  Tela: Vcl.Graphics.TBitmap;
  Cor: TColor;
begin
  FRel.Imagem(1, 1, 4, 10, JPEGLiso(16, 16, clBlue), aiEsticar);
  Tela := Vcl.Graphics.TBitmap.Create;
  try
    Tela.PixelFormat := pf32bit;
    Tela.SetSize(500, 400);
    DesenharPaginaGDI(Tela.Canvas.Handle, FRel.Documento, 0, 0, 0, 96 / 72);
    Cor := Tela.Canvas.Pixels[72, 56];
    // O JPEG perde um pouco da cor.
    Assert.IsTrue((GetBValue(Cor) > 240) and (GetRValue(Cor) < 15) and (GetGValue(Cor) < 15),
      IntToHex(Cor, 6));
  finally
    Tela.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesImagem);
  TDUnitX.RegisterTestFixture(TTestesImagemNoRelatorio);

end.
