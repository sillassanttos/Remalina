/// Gerador de PDF próprio, sem bibliotecas externas.
/// Usa a fonte padrão Courier (não precisa ser incorporada) com codificação WinAnsi.
/// A saída é determinística: o mesmo documento gera sempre os mesmos bytes.
unit Remalina.Saida.PDF;

interface

uses
  System.SysUtils, System.Classes, System.ZLib,
  Remalina.Tipos, Remalina.Documento;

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
    FWinAnsi: TEncoding;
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
    procedure DesenharTexto(ASaida: TStringBuilder; AComando: TComandoTexto;
      ANumero, ATotal: Integer);
    procedure DesenharTraco(ASaida: TStringBuilder; AComando: TComandoTraco);
    procedure DesenharCaixa(ASaida: TStringBuilder; AComando: TComandoCaixa);
    procedure DesenharPreenchimento(ASaida: TStringBuilder; AComando: TComandoPreenchimento);
    function CentroX(AColuna: Integer): Double;
    function CentroY(ALinha: Integer): Double;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Salvar(ADocumento: TDocumento; ADestino: TStream);
    /// Comprime o conteúdo das páginas (ligado por padrão).
    property Comprimir: Boolean read FComprimir write FComprimir;
  end;

implementation

const
  ObjetoCatalogo = 1;
  ObjetoPaginas = 2;
  ObjetoInfo = 3;
  PrimeiraFonte = 4;
  PrimeiroObjetoDePagina = 8;
  Fontes: array[0..3] of string = ('Courier', 'Courier-Bold', 'Courier-Oblique',
    'Courier-BoldOblique');
  EspessuraTraco = 0.6;
  AfastamentoDuplo = 1.0;
  /// Largura de um caractere Courier em relação ao tamanho da fonte.
  ProporcaoCourier = 0.6;

constructor TExportadorPDF.Create;
begin
  inherited Create;
  FComprimir := True;
  FNumeros := TFormatSettings.Create;
  FNumeros.DecimalSeparator := '.';
  FWinAnsi := TEncoding.GetEncoding(1252);
end;

destructor TExportadorPDF.Destroy;
begin
  FWinAnsi.Free;
  inherited;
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
    for B in FWinAnsi.GetBytes(ATexto) do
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

// As coordenadas abaixo são da grade: X cresce para a direita e Y para baixo.
// No arquivo, Y é gravado negativo porque a origem foi levada ao topo da grade.

function TExportadorPDF.CentroX(AColuna: Integer): Double;
begin
  Result := (AColuna - 0.5) * FGeometria.LarguraColuna;
end;

function TExportadorPDF.CentroY(ALinha: Integer): Double;
begin
  Result := (ALinha - 0.5) * FGeometria.AlturaLinha;
end;

procedure TExportadorPDF.DesenharTexto(ASaida: TStringBuilder; AComando: TComandoTexto;
  ANumero, ATotal: Integer);
var
  Conteudo: string;
  Fonte: Integer;
  Tamanho, Avanco, Escala, X, Base: Double;
begin
  Conteudo := ResolverTexto(AComando.Texto, ANumero, ATotal);
  if Conteudo = '' then
    Exit;

  Fonte := Ord(esNegrito in AComando.Estilos) + 2 * Ord(esItalico in AComando.Estilos);
  if FConfig.Entrelinha = lpp8 then
    Tamanho := 8.5
  else
    Tamanho := 11;
  // Largura real de cada caractere, obtida pela escala horizontal da fonte.
  Avanco := LarguraEmColunas(' ', AComando.Estilos, FConfig) * FGeometria.LarguraColuna;
  Escala := Avanco / (ProporcaoCourier * Tamanho) * 100;
  X := (ColunaInicial(AComando, Conteudo, FConfig) - 1) * FGeometria.LarguraColuna;
  Base := (AComando.Linha - 1) * FGeometria.AlturaLinha + 0.75 * FGeometria.AlturaLinha;

  ASaida.Append('BT /F').Append(Fonte + 1).Append(' ').Append(Num(Tamanho)).Append(' Tf ')
    .Append(Num(Escala)).Append(' Tz ').Append(CorPDF(AComando.Cor)).Append(' rg 1 0 0 1 ')
    .Append(Num(X)).Append(' ').Append(Num(-Base)).Append(' Tm ')
    .Append(TextoPDF(Conteudo)).Append(' Tj ET'#10);

  if esSublinhado in AComando.Estilos then
    ASaida.Append(CorPDF(AComando.Cor)).Append(' rg ').Append(Num(X)).Append(' ')
      .Append(Num(-(Base + 1.8))).Append(' ').Append(Num(Avanco * Length(Conteudo)))
      .Append(' 0.6 re f'#10);
end;

procedure TExportadorPDF.DesenharTraco(ASaida: TStringBuilder; AComando: TComandoTraco);

  procedure Segmento(ADeslocX, ADeslocY: Double);
  begin
    ASaida.Append(Num(CentroX(AComando.Coluna1) + ADeslocX)).Append(' ')
      .Append(Num(-(CentroY(AComando.Linha1) + ADeslocY))).Append(' m ')
      .Append(Num(CentroX(AComando.Coluna2) + ADeslocX)).Append(' ')
      .Append(Num(-(CentroY(AComando.Linha2) + ADeslocY))).Append(' l S'#10);
  end;

begin
  ASaida.Append(CorPDF(AComando.Cor)).Append(' RG ').Append(Num(EspessuraTraco)).Append(' w'#10);
  if AComando.Traco = trSimples then
    Segmento(0, 0)
  else if AComando.Linha1 = AComando.Linha2 then
  begin
    Segmento(0, -AfastamentoDuplo);
    Segmento(0, AfastamentoDuplo);
  end
  else
  begin
    Segmento(-AfastamentoDuplo, 0);
    Segmento(AfastamentoDuplo, 0);
  end;
end;

procedure TExportadorPDF.DesenharCaixa(ASaida: TStringBuilder; AComando: TComandoCaixa);

  procedure Retangulo(AFolga: Double);
  var
    Esquerda, Topo, Largura, Altura: Double;
  begin
    Esquerda := CentroX(AComando.Coluna1) - AFolga;
    Topo := CentroY(AComando.Linha1) - AFolga;
    Largura := CentroX(AComando.Coluna2) - CentroX(AComando.Coluna1) + 2 * AFolga;
    Altura := CentroY(AComando.Linha2) - CentroY(AComando.Linha1) + 2 * AFolga;
    ASaida.Append(Num(Esquerda)).Append(' ').Append(Num(-(Topo + Altura))).Append(' ')
      .Append(Num(Largura)).Append(' ').Append(Num(Altura)).Append(' re S'#10);
  end;

begin
  ASaida.Append(CorPDF(AComando.Cor)).Append(' RG ').Append(Num(EspessuraTraco)).Append(' w'#10);
  if AComando.Traco = trSimples then
    Retangulo(0)
  else
  begin
    Retangulo(-AfastamentoDuplo);
    Retangulo(AfastamentoDuplo);
  end;
end;

procedure TExportadorPDF.DesenharPreenchimento(ASaida: TStringBuilder;
  AComando: TComandoPreenchimento);
begin
  ASaida.Append(CorPDF(AComando.Cor)).Append(' rg ')
    .Append(Num((AComando.Coluna1 - 1) * FGeometria.LarguraColuna)).Append(' ')
    .Append(Num(-AComando.Linha2 * FGeometria.AlturaLinha)).Append(' ')
    .Append(Num((AComando.Coluna2 - AComando.Coluna1 + 1) * FGeometria.LarguraColuna)).Append(' ')
    .Append(Num((AComando.Linha2 - AComando.Linha1 + 1) * FGeometria.AlturaLinha))
    .Append(' re f'#10);
end;

function TExportadorPDF.ConteudoDaPagina(APagina: TPagina; ANumero, ATotal: Integer): string;
var
  Saida: TStringBuilder;
  Comando: TComando;
begin
  Saida := TStringBuilder.Create;
  try
    Saida.Append('q ').Append(Num(FGeometria.Escala)).Append(' 0 0 ')
      .Append(Num(FGeometria.Escala)).Append(' ').Append(Num(FGeometria.MargemEsquerda))
      .Append(' ').Append(Num(FGeometria.AlturaPagina - FGeometria.MargemSuperior))
      .Append(' cm'#10);

    // Fundos primeiro, para não encobrirem textos e linhas.
    for Comando in APagina.Comandos do
      if Comando is TComandoPreenchimento then
        DesenharPreenchimento(Saida, TComandoPreenchimento(Comando));

    for Comando in APagina.Comandos do
      if Comando is TComandoTexto then
        DesenharTexto(Saida, TComandoTexto(Comando), ANumero, ATotal)
      else if Comando is TComandoTraco then
        DesenharTraco(Saida, TComandoTraco(Comando))
      else if Comando is TComandoCaixa then
        DesenharCaixa(Saida, TComandoCaixa(Comando));

    Saida.Append('Q'#10);
    Result := Saida.ToString;
  finally
    Saida.Free;
  end;
end;

procedure TExportadorPDF.Salvar(ADocumento: TDocumento; ADestino: TStream);
var
  Total, I, Objetos, ObjetoPagina: Integer;
  Filhas, Recursos, Caixa: string;
  PosicaoXref: Int64;
begin
  Total := ADocumento.Paginas.Count;
  if Total = 0 then
    raise ERemalina.Create('O documento não tem páginas.');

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

end.
