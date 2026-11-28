/// Gerador de PDF próprio, sem bibliotecas externas.
/// Usa a fonte padrão Courier (não precisa ser incorporada) com codificação WinAnsi.
/// A saída é determinística: o mesmo documento gera sempre os mesmos bytes.
unit Remalina.Saida.PDF;

interface

uses
  System.SysUtils, System.Classes, System.ZLib,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho;

type
  TExportadorPDF = class
  private
    FComprimir: Boolean;
    FDestino: TStream;
    FInicio: Int64;
    FPosicoes: TArray<Int64>;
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
    procedure EscreverConteudo(ANumero: Integer; const AConteudo: string);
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

procedure TExportadorPDF.EscreverConteudo(ANumero: Integer; const AConteudo: string);
var
  Dados: TBytes;
  Memoria: TMemoryStream;
  Compressor: TZCompressionStream;
  Filtro: string;
begin
  Dados := TEncoding.ASCII.GetBytes(AConteudo);
  Filtro := '';
  if FComprimir and (Length(Dados) > 0) then
  begin
    Memoria := TMemoryStream.Create;
    try
      Compressor := TZCompressionStream.Create(Memoria);
      try
        Compressor.WriteBuffer(Dados[0], Length(Dados));
      finally
        Compressor.Free; // grava o restante dos dados comprimidos
      end;
      SetLength(Dados, Memoria.Size);
      Move(Memoria.Memory^, Dados[0], Memoria.Size);
      Filtro := ' /Filter /FlateDecode';
    finally
      Memoria.Free;
    end;
  end;
  IniciarObjeto(ANumero);
  Escrever('<< /Length ' + IntToStr(Length(Dados)) + Filtro + ' >>'#10'stream'#10);
  EscreverBytes(Dados);
  Escrever(#10'endstream'#10'endobj'#10);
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
  Filhas, Recursos, Caixa: string;
  PosicaoXref: Int64;
begin
  ADocumento.ExigirPaginas;
  Total := ADocumento.Paginas.Count;

  FDestino := ADestino;
  FInicio := ADestino.Position;
  FConfig := ADocumento.Configuracao;
  FGeometria := CalcularGeometria(FConfig);
  Objetos := PrimeiroObjetoDePagina + 2 * Total;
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
      ' /Resources << /Font << ' + Recursos + '>> >> /Contents ' +
      IntToStr(ObjetoPagina + 1) + ' 0 R >>');
    EscreverConteudo(ObjetoPagina + 1, ConteudoDaPagina(ADocumento.Paginas[I], I + 1, Total));
  end;

  // Tabela de referências: cada entrada tem exatamente 20 bytes.
  PosicaoXref := FDestino.Position - FInicio;
  Escrever('xref'#10'0 ' + IntToStr(Objetos) + #10'0000000000 65535 f '#10);
  for I := 1 to Objetos - 1 do
    Escrever(Format('%.10d 00000 n '#10, [FPosicoes[I]]));
  Escrever('trailer'#10'<< /Size ' + IntToStr(Objetos) + ' /Root 1 0 R /Info 3 0 R >>'#10 +
    'startxref'#10 + IntToStr(PosicaoXref) + #10'%%EOF'#10);
end;

procedure TExportadorPDF.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
var
  Memoria: TMemoryStream;
  Pasta: string;
begin
  Memoria := TMemoryStream.Create;
  try
    Salvar(ADocumento, Memoria);
    Pasta := ExtractFilePath(ExpandFileName(AArquivo));
    if not ForceDirectories(Pasta) then
      raise ERemalina.CreateFmt('Não foi possível criar a pasta "%s".', [Pasta]);
    Memoria.SaveToFile(AArquivo);
  finally
    Memoria.Free;
  end;
end;

end.
