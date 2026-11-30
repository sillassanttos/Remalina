/// Gerador de PDF próprio, sem bibliotecas externas.
/// Usa a fonte padrão Courier (não precisa ser incorporada) com codificação WinAnsi.
/// A saída é determinística: o mesmo documento gera sempre os mesmos bytes.
unit Remalina.Saida.PDF;

interface

uses
  System.SysUtils, System.Classes, System.ZLib,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho, Remalina.Imagem, Remalina.Saida.Arquivo;

type
  TExportadorPDF = class
  private
    FComprimir: Boolean;
    FDestino: TStream;
    FInicio: Int64;
    FPosicoes: TArray<Int64>;
    FDocumento: TDocumento;
    FConfig: TConfiguracaoPagina;
    FGeometria: TGeometria;
    FNumeros: TFormatSettings;
    function Num(AValor: Double): string;
    function CorPDF(ACor: TCor): string;
    function TextoPDF(const ATexto: string): string;
    function TituloPDF(const ATitulo: string): string;
    procedure Escrever(const ATexto: string);
    procedure EscreverBytes(const ABytes: TBytes);
    procedure IniciarObjeto(ANumero: Integer);
    procedure EscreverObjeto(ANumero: Integer; const ACorpo: string);
    procedure EscreverFluxo(ANumero: Integer; const ADicionario: string; const ADados: TBytes;
      const AFiltro: string);
    procedure EscreverComprimivel(ANumero: Integer; const ADicionario: string;
      const ADados: TBytes);
    procedure EscreverImagem(ANumero: Integer; AImagem: TImagem);
    function ConteudoDaPagina(APagina: TPagina; ANumero, ATotal: Integer): string;
  public
    constructor Create;
    procedure Salvar(ADocumento: TDocumento; ADestino: TStream);
    /// Grava em arquivo, criando a pasta se preciso. Gera em memória antes, para não
    /// deixar arquivo pela metade se algo falhar.
    procedure SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
    /// Comprime o conteúdo das páginas (ligado por padrão).
    property Comprimir: Boolean read FComprimir write FComprimir;
  end;

implementation

type
  /// Traduz o desenho da página para os operadores do PDF.
  TPintorPDF = class(TPintor)
  private
    FExportador: TExportadorPDF;
    FSaida: TStringBuilder;
  public
    constructor Create(AExportador: TExportadorPDF; ASaida: TStringBuilder);
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); override;
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); override;
    procedure Segmento(AX1, AY1, AX2, AY2: Double); override;
    procedure Contorno(AX, AY, ALargura, AAltura: Double); override;
    procedure Escrever(const ATexto: TTextoDesenhado); override;
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); override;
    procedure Blocos(const ABlocos: TArray<TBloco>; ACor: TCor); override;
  end;

const
  ObjetoCatalogo = 1;
  ObjetoPaginas = 2;
  ObjetoInfo = 3;
  PrimeiraFonte = 4;
  PrimeiroObjetoDePagina = 8;
  Fontes: array[0..3] of string = ('Courier', 'Courier-Bold', 'Courier-Oblique',
    'Courier-BoldOblique');
  /// Largura de um caractere Courier em relação ao tamanho da fonte.
  ProporcaoCourier = 0.6;

constructor TExportadorPDF.Create;
begin
  inherited Create;
  FComprimir := True;
  FNumeros := TFormatSettings.Create;
  FNumeros.DecimalSeparator := '.';
end;

function TExportadorPDF.Num(AValor: Double): string;
begin
  Result := FormatFloat('0.###', AValor, FNumeros);
end;

function TExportadorPDF.CorPDF(ACor: TCor): string;
begin
  Result := Num(((ACor shr 16) and $FF) / 255) + ' ' + Num(((ACor shr 8) and $FF) / 255) +
    ' ' + Num((ACor and $FF) / 255);
end;

function TExportadorPDF.TextoPDF(const ATexto: string): string;
var
  Saida: TStringBuilder;
  B: Byte;
begin
  Saida := TStringBuilder.Create;
  try
    Saida.Append('(');
    for B in CodificarWinAnsi(ATexto) do
      if (B = Ord('(')) or (B = Ord(')')) or (B = Ord('\')) then
        Saida.Append('\').Append(Char(B))
      else if (B < 32) or (B > 126) then
        // Fora do ASCII vai em octal, para o arquivo ficar só com caracteres simples.
        Saida.Append('\').Append(Char(Ord('0') + (B shr 6)))
          .Append(Char(Ord('0') + ((B shr 3) and 7))).Append(Char(Ord('0') + (B and 7)))
      else
        Saida.Append(Char(B));
    Saida.Append(')');
    Result := Saida.ToString;
  finally
    Saida.Free;
  end;
end;

function TExportadorPDF.TituloPDF(const ATitulo: string): string;
var
  C: Char;
begin
  // UTF-16 com marca de ordem de bytes, em hexadecimal.
  Result := '<FEFF';
  for C in ATitulo do
    Result := Result + IntToHex(Ord(C), 4);
  Result := Result + '>';
end;

procedure TExportadorPDF.EscreverBytes(const ABytes: TBytes);
begin
  if Length(ABytes) > 0 then
    FDestino.WriteBuffer(ABytes[0], Length(ABytes));
end;

procedure TExportadorPDF.Escrever(const ATexto: string);
begin
  EscreverBytes(TEncoding.ASCII.GetBytes(ATexto));
end;

procedure TExportadorPDF.IniciarObjeto(ANumero: Integer);
begin
  FPosicoes[ANumero] := FDestino.Position - FInicio;
  Escrever(IntToStr(ANumero) + ' 0 obj'#10);
end;

procedure TExportadorPDF.EscreverObjeto(ANumero: Integer; const ACorpo: string);
begin
  IniciarObjeto(ANumero);
  Escrever(ACorpo + #10'endobj'#10);
end;

procedure TExportadorPDF.EscreverFluxo(ANumero: Integer; const ADicionario: string;
  const ADados: TBytes; const AFiltro: string);
var
  Filtro: string;
begin
  Filtro := '';
  if AFiltro <> '' then
    Filtro := ' /Filter /' + AFiltro;
  IniciarObjeto(ANumero);
  Escrever('<< ' + ADicionario + '/Length ' + IntToStr(Length(ADados)) + Filtro +
    ' >>'#10'stream'#10);
  EscreverBytes(ADados);
  Escrever(#10'endstream'#10'endobj'#10);
end;

procedure TExportadorPDF.EscreverComprimivel(ANumero: Integer; const ADicionario: string;
  const ADados: TBytes);
var
  Comprimidos: TBytes;
  Memoria: TMemoryStream;
  Compressor: TZCompressionStream;
begin
  if not FComprimir or (Length(ADados) = 0) then
  begin
    EscreverFluxo(ANumero, ADicionario, ADados, '');
    Exit;
  end;

  Memoria := TMemoryStream.Create;
  try
    Compressor := TZCompressionStream.Create(Memoria);
    try
      Compressor.WriteBuffer(ADados[0], Length(ADados));
    finally
      Compressor.Free; // grava o restante dos dados comprimidos
    end;
    SetLength(Comprimidos, Memoria.Size);
    Move(Memoria.Memory^, Comprimidos[0], Memoria.Size);
  finally
    Memoria.Free;
  end;
  EscreverFluxo(ANumero, ADicionario, Comprimidos, 'FlateDecode');
end;

// O JPEG vai como está no arquivo. O PNG vira pixels RGB e, quando há transparência, uma
// segunda imagem em tons de cinza, no objeto seguinte, com a opacidade de cada pixel.
procedure TExportadorPDF.EscreverImagem(ANumero: Integer; AImagem: TImagem);
var
  Cabecalho, Cores, Mascara: string;
  Dados: TBytes;
  I, Total: Integer;
begin
  Cabecalho := Format('/Type /XObject /Subtype /Image /Width %d /Height %d /BitsPerComponent 8 ',
    [AImagem.Largura, AImagem.Altura]);

  if AImagem.Formato = fiJPEG then
  begin
    if AImagem.Componentes = 1 then
      Cores := '/ColorSpace /DeviceGray '
    else
      Cores := '/ColorSpace /DeviceRGB ';
    EscreverFluxo(ANumero, Cabecalho + Cores, AImagem.Dados, 'DCTDecode');
    Exit;
  end;

  Total := AImagem.Largura * AImagem.Altura;
  SetLength(Dados, 3 * Total);
  for I := 0 to Total - 1 do
  begin
    Dados[3 * I] := AImagem.Pixels[4 * I + 2];
    Dados[3 * I + 1] := AImagem.Pixels[4 * I + 1];
    Dados[3 * I + 2] := AImagem.Pixels[4 * I];
  end;
  Mascara := '';
  if AImagem.TemTransparencia then
    Mascara := '/SMask ' + IntToStr(ANumero + 1) + ' 0 R ';
  EscreverComprimivel(ANumero, Cabecalho + '/ColorSpace /DeviceRGB ' + Mascara, Dados);

  if AImagem.TemTransparencia then
  begin
    SetLength(Dados, Total);
    for I := 0 to Total - 1 do
      Dados[I] := AImagem.Pixels[4 * I + 3];
    EscreverComprimivel(ANumero + 1, Cabecalho + '/ColorSpace /DeviceGray ', Dados);
  end;
end;

// O desenho chega em coordenadas da grade: X cresce para a direita e Y para baixo.
// No arquivo, Y é gravado negativo porque a origem foi levada ao topo da grade.

constructor TPintorPDF.Create(AExportador: TExportadorPDF; ASaida: TStringBuilder);
begin
  inherited Create;
  FExportador := AExportador;
  FSaida := ASaida;
end;

procedure TPintorPDF.Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor);
begin
  FSaida.Append(FExportador.CorPDF(ACor)).Append(' rg ')
    .Append(FExportador.Num(AX)).Append(' ')
    .Append(FExportador.Num(-(AY + AAltura))).Append(' ')
    .Append(FExportador.Num(ALargura)).Append(' ')
    .Append(FExportador.Num(AAltura))
    .Append(' re f'#10);
end;

procedure TPintorPDF.PrepararTraco(AEspessura: Double; ACor: TCor);
begin
  FSaida.Append(FExportador.CorPDF(ACor)).Append(' RG ')
    .Append(FExportador.Num(AEspessura)).Append(' w'#10);
end;

procedure TPintorPDF.Segmento(AX1, AY1, AX2, AY2: Double);
begin
  FSaida.Append(FExportador.Num(AX1)).Append(' ').Append(FExportador.Num(-AY1)).Append(' m ')
    .Append(FExportador.Num(AX2)).Append(' ').Append(FExportador.Num(-AY2)).Append(' l S'#10);
end;

procedure TPintorPDF.Contorno(AX, AY, ALargura, AAltura: Double);
begin
  FSaida.Append(FExportador.Num(AX)).Append(' ').Append(FExportador.Num(-(AY + AAltura)))
    .Append(' ').Append(FExportador.Num(ALargura)).Append(' ')
    .Append(FExportador.Num(AAltura)).Append(' re S'#10);
end;

procedure TPintorPDF.Escrever(const ATexto: TTextoDesenhado);
var
  Fonte: Integer;
  Escala: Double;
begin
  Fonte := Ord(esNegrito in ATexto.Estilos) + 2 * Ord(esItalico in ATexto.Estilos);
  // Largura real de cada caractere, obtida pela escala horizontal da fonte.
  Escala := ATexto.Avanco / (ProporcaoCourier * ATexto.Tamanho) * 100;

  FSaida.Append('BT /F').Append(Fonte + 1).Append(' ').Append(FExportador.Num(ATexto.Tamanho))
    .Append(' Tf ').Append(FExportador.Num(Escala)).Append(' Tz ')
    .Append(FExportador.CorPDF(ATexto.Cor)).Append(' rg 1 0 0 1 ')
    .Append(FExportador.Num(ATexto.X)).Append(' ')
    .Append(FExportador.Num(-ATexto.LinhaBase)).Append(' Tm ')
    .Append(FExportador.TextoPDF(ATexto.Texto)).Append(' Tj ET'#10);
end;

// Um único preenchimento para todos: o leitor não deixa frestas entre blocos encostados.
procedure TPintorPDF.Blocos(const ABlocos: TArray<TBloco>; ACor: TCor);
var
  Bloco: TBloco;
  Esquerda, Topo, Direita, Base: Double;
begin
  FSaida.Append(FExportador.CorPDF(ACor)).Append(' rg'#10);
  for Bloco in ABlocos do
  begin
    // As bordas são arredondadas antes das medidas, para vizinhos coincidirem.
    Esquerda := Milesimos(Bloco.Esquerda);
    Topo := Milesimos(Bloco.Topo);
    Direita := Milesimos(Bloco.Direita);
    Base := Milesimos(Bloco.Base);
    FSaida.Append(FExportador.Num(Esquerda)).Append(' ').Append(FExportador.Num(-Base))
      .Append(' ').Append(FExportador.Num(Direita - Esquerda)).Append(' ')
      .Append(FExportador.Num(Base - Topo)).Append(' re'#10);
  end;
  FSaida.Append('f'#10);
end;

procedure TPintorPDF.Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double);
begin
  // A imagem ocupa um quadrado de lado 1, esticado e levado ao lugar pela matriz.
  FSaida.Append('q ').Append(FExportador.Num(ALargura)).Append(' 0 0 ')
    .Append(FExportador.Num(AAltura)).Append(' ').Append(FExportador.Num(AX)).Append(' ')
    .Append(FExportador.Num(-(AY + AAltura))).Append(' cm /Im')
    .Append(FExportador.FDocumento.Imagens.IndexOf(AImagem) + 1).Append(' Do Q'#10);
end;

function TExportadorPDF.ConteudoDaPagina(APagina: TPagina; ANumero, ATotal: Integer): string;
var
  Saida: TStringBuilder;
  Pintor: TPintorPDF;
begin
  Pintor := nil;
  Saida := TStringBuilder.Create;
  try
    Saida.Append('q ').Append(Num(FGeometria.Escala)).Append(' 0 0 ')
      .Append(Num(FGeometria.Escala)).Append(' ').Append(Num(FGeometria.MargemEsquerda))
      .Append(' ').Append(Num(FGeometria.AlturaPagina - FGeometria.MargemSuperior))
      .Append(' cm'#10);

    Pintor := TPintorPDF.Create(Self, Saida);
    DesenharPagina(APagina, FConfig, FGeometria, ANumero, ATotal, Pintor);

    Saida.Append('Q'#10);
    Result := Saida.ToString;
  finally
    Pintor.Free;
    Saida.Free;
  end;
end;

procedure TExportadorPDF.Salvar(ADocumento: TDocumento; ADestino: TStream);
var
  Total, I, Objetos, ObjetoPagina: Integer;
  Filhas, Recursos, Imagens, Caixa: string;
  ObjetosDasImagens: TArray<Integer>;
  PosicaoXref: Int64;
begin
  ADocumento.ExigirPaginas;
  Total := ADocumento.Paginas.Count;

  FDocumento := ADocumento;
  FDestino := ADestino;
  FInicio := ADestino.Position;
  FConfig := ADocumento.Configuracao;
  FGeometria := CalcularGeometria(FConfig);

  // As imagens vêm depois das páginas; as transparentes ocupam dois objetos.
  Objetos := PrimeiroObjetoDePagina + 2 * Total;
  SetLength(ObjetosDasImagens, ADocumento.Imagens.Count);
  Imagens := '';
  for I := 0 to ADocumento.Imagens.Count - 1 do
  begin
    ObjetosDasImagens[I] := Objetos;
    Imagens := Imagens + '/Im' + IntToStr(I + 1) + ' ' + IntToStr(Objetos) + ' 0 R ';
    Inc(Objetos, 1 + Ord(ADocumento.Imagens[I].TemTransparencia));
  end;
  if Imagens <> '' then
    Imagens := '/XObject << ' + Imagens + '>> ';
  SetLength(FPosicoes, Objetos);

  Escrever('%PDF-1.4'#10);
  // Comentário binário: avisa programas de transferência de que o arquivo não é texto.
  EscreverBytes(TBytes.Create($25, $E2, $E3, $CF, $D3, $0A));

  EscreverObjeto(ObjetoCatalogo, '<< /Type /Catalog /Pages 2 0 R >>');

  Filhas := '';
  for I := 0 to Total - 1 do
    Filhas := Filhas + IntToStr(PrimeiroObjetoDePagina + 2 * I) + ' 0 R ';
  EscreverObjeto(ObjetoPaginas, '<< /Type /Pages /Count ' + IntToStr(Total) +
    ' /Kids [ ' + Filhas + '] >>');

  EscreverObjeto(ObjetoInfo, '<< /Producer (Remalina) /Title ' +
    TituloPDF(ADocumento.Titulo) + ' >>');

  Recursos := '';
  for I := Low(Fontes) to High(Fontes) do
  begin
    EscreverObjeto(PrimeiraFonte + I, '<< /Type /Font /Subtype /Type1 /BaseFont /' +
      Fontes[I] + ' /Encoding /WinAnsiEncoding >>');
    Recursos := Recursos + '/F' + IntToStr(I + 1) + ' ' + IntToStr(PrimeiraFonte + I) + ' 0 R ';
  end;

  Caixa := '[ 0 0 ' + Num(FGeometria.LarguraPagina) + ' ' + Num(FGeometria.AlturaPagina) + ' ]';
  for I := 0 to Total - 1 do
  begin
    ObjetoPagina := PrimeiroObjetoDePagina + 2 * I;
    EscreverObjeto(ObjetoPagina, '<< /Type /Page /Parent 2 0 R /MediaBox ' + Caixa +
      ' /Resources << /Font << ' + Recursos + '>> ' + Imagens + '>> /Contents ' +
      IntToStr(ObjetoPagina + 1) + ' 0 R >>');
    EscreverComprimivel(ObjetoPagina + 1, '',
      TEncoding.ASCII.GetBytes(ConteudoDaPagina(ADocumento.Paginas[I], I + 1, Total)));
  end;

  for I := 0 to ADocumento.Imagens.Count - 1 do
    EscreverImagem(ObjetosDasImagens[I], ADocumento.Imagens[I]);

  // Tabela de referências: cada entrada tem exatamente 20 bytes.
  PosicaoXref := FDestino.Position - FInicio;
  Escrever('xref'#10'0 ' + IntToStr(Objetos) + #10'0000000000 65535 f '#10);
  for I := 1 to Objetos - 1 do
    Escrever(Format('%.10d 00000 n '#10, [FPosicoes[I]]));
  Escrever('trailer'#10'<< /Size ' + IntToStr(Objetos) + ' /Root 1 0 R /Info 3 0 R >>'#10 +
    'startxref'#10 + IntToStr(PosicaoXref) + #10'%%EOF'#10);
end;

procedure TExportadorPDF.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
begin
  GravarArquivo(AArquivo,
    procedure(ADestino: TStream)
    begin
      Salvar(ADocumento, ADestino);
    end);
end;

end.
