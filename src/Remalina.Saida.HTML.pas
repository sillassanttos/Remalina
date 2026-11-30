/// Saída em HTML: um arquivo só, sem scripts e sem arquivos externos. Cada página é um desenho
/// SVG com as mesmas posições do PDF; o navegador pode mostrar, copiar o texto e imprimir.
/// A saída é determinística: o mesmo documento gera sempre os mesmos bytes.
unit Remalina.Saida.HTML;

interface

uses
  System.SysUtils, System.Classes, System.NetEncoding,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho, Remalina.Imagem, Remalina.Saida.Arquivo;

type
  TExportadorHTML = class
  private
    FDocumento: TDocumento;
    FSaida: TStringBuilder;
    FNumeros: TFormatSettings;
    function Num(AValor: Double): string;
    procedure Linha(const ATexto: string);
    procedure EscreverEstilo(const AGeometria: TGeometria);
    procedure EscreverImagens;
    procedure EscreverPagina(AIndice: Integer; const AGeometria: TGeometria);
  public
    constructor Create;
    procedure Salvar(ADocumento: TDocumento; ADestino: TStream);
    /// Grava em arquivo, criando a pasta se preciso.
    procedure SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
  end;

implementation

type
  /// Traduz o desenho da página para elementos SVG.
  TPintorSVG = class(TPintor)
  private
    FExportador: TExportadorHTML;
    FEspessura: Double;
    FCorTraco: TCor;
  public
    constructor Create(AExportador: TExportadorHTML);
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); override;
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); override;
    procedure Segmento(AX1, AY1, AX2, AY2: Double); override;
    procedure Contorno(AX, AY, ALargura, AAltura: Double); override;
    procedure Escrever(const ATexto: TTextoDesenhado); override;
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); override;
    procedure Blocos(const ABlocos: TArray<TBloco>; ACor: TCor); override;
  end;

function CorHTML(ACor: TCor): string;
begin
  Result := '#' + IntToHex(Cardinal(ACor) and $FFFFFF, 6);
end;

function Escapar(const ATexto: string): string;
begin
  Result := ATexto.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
    .Replace('"', '&quot;');
end;

{ TPintorSVG }

constructor TPintorSVG.Create(AExportador: TExportadorHTML);
begin
  inherited Create;
  FExportador := AExportador;
end;

procedure TPintorSVG.Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor);
begin
  FExportador.Linha(Format('<rect x="%s" y="%s" width="%s" height="%s" fill="%s"/>',
    [FExportador.Num(AX), FExportador.Num(AY), FExportador.Num(ALargura),
    FExportador.Num(AAltura), CorHTML(ACor)]));
end;

procedure TPintorSVG.PrepararTraco(AEspessura: Double; ACor: TCor);
begin
  FEspessura := AEspessura;
  FCorTraco := ACor;
end;

procedure TPintorSVG.Segmento(AX1, AY1, AX2, AY2: Double);
begin
  FExportador.Linha(Format('<line x1="%s" y1="%s" x2="%s" y2="%s" stroke="%s" stroke-width="%s"/>',
    [FExportador.Num(AX1), FExportador.Num(AY1), FExportador.Num(AX2), FExportador.Num(AY2),
    CorHTML(FCorTraco), FExportador.Num(FEspessura)]));
end;

procedure TPintorSVG.Contorno(AX, AY, ALargura, AAltura: Double);
begin
  FExportador.Linha(Format('<rect x="%s" y="%s" width="%s" height="%s" fill="none" ' +
    'stroke="%s" stroke-width="%s"/>',
    [FExportador.Num(AX), FExportador.Num(AY), FExportador.Num(ALargura),
    FExportador.Num(AAltura), CorHTML(FCorTraco), FExportador.Num(FEspessura)]));
end;

procedure TPintorSVG.Escrever(const ATexto: TTextoDesenhado);
var
  Conteudo, Atributos: string;
  Primeiro, Ultimo: Integer;
begin
  Conteudo := TextoVisivel(ATexto.Texto);
  // Os espaços das pontas viram posição: alguns navegadores os ignoram ao medir o texto.
  Primeiro := 1;
  while (Primeiro <= Length(Conteudo)) and (Conteudo[Primeiro] = ' ') do
    Inc(Primeiro);
  Ultimo := Length(Conteudo);
  while (Ultimo >= Primeiro) and (Conteudo[Ultimo] = ' ') do
    Dec(Ultimo);
  if Ultimo < Primeiro then
    Exit;

  Atributos := '';
  if esNegrito in ATexto.Estilos then
    Atributos := Atributos + ' font-weight="bold"';
  if esItalico in ATexto.Estilos then
    Atributos := Atributos + ' font-style="italic"';

  // textLength fixa a largura, qualquer que seja a fonte usada pelo navegador.
  FExportador.Linha(Format('<text x="%s" y="%s" font-size="%s" fill="%s"%s textLength="%s" ' +
    'lengthAdjust="spacingAndGlyphs">%s</text>',
    [FExportador.Num(ATexto.X + (Primeiro - 1) * ATexto.Avanco),
    FExportador.Num(ATexto.LinhaBase), FExportador.Num(ATexto.Tamanho), CorHTML(ATexto.Cor),
    Atributos, FExportador.Num((Ultimo - Primeiro + 1) * ATexto.Avanco),
    Escapar(Copy(Conteudo, Primeiro, Ultimo - Primeiro + 1))]));
end;

// Um único caminho para todos: o navegador não deixa frestas entre blocos encostados.
procedure TPintorSVG.Blocos(const ABlocos: TArray<TBloco>; ACor: TCor);
var
  Caminho: TStringBuilder;
  Bloco: TBloco;
  Esquerda: string;
begin
  Caminho := TStringBuilder.Create;
  try
    for Bloco in ABlocos do
    begin
      Esquerda := FExportador.Num(Bloco.Esquerda);
      Caminho.Append('M').Append(Esquerda).Append(' ').Append(FExportador.Num(Bloco.Topo))
        .Append('H').Append(FExportador.Num(Bloco.Direita))
        .Append('V').Append(FExportador.Num(Bloco.Base))
        .Append('H').Append(Esquerda).Append('Z');
    end;
    FExportador.Linha(Format('<path fill="%s" d="%s"/>', [CorHTML(ACor), Caminho.ToString]));
  finally
    Caminho.Free;
  end;
end;

procedure TPintorSVG.Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double);
begin
  FExportador.Linha(Format('<use href="#img%d" transform="translate(%s %s) scale(%s %s)"/>',
    [FExportador.FDocumento.Imagens.IndexOf(AImagem) + 1,
    FExportador.Num(AX), FExportador.Num(AY),
    // A escala precisa de mais casas: é multiplicada pelo tamanho em pixels.
    FormatFloat('0.########', ALargura / AImagem.Largura, FExportador.FNumeros),
    FormatFloat('0.########', AAltura / AImagem.Altura, FExportador.FNumeros)]));
end;

{ TExportadorHTML }

constructor TExportadorHTML.Create;
begin
  inherited Create;
  FNumeros := TFormatSettings.Create;
  FNumeros.DecimalSeparator := '.';
end;

function TExportadorHTML.Num(AValor: Double): string;
begin
  Result := FormatFloat('0.###', AValor, FNumeros);
end;

procedure TExportadorHTML.Linha(const ATexto: string);
begin
  FSaida.Append(ATexto).Append(#10);
end;

procedure TExportadorHTML.EscreverEstilo(const AGeometria: TGeometria);
var
  Largura, Altura: string;
begin
  Largura := Num(AGeometria.LarguraPagina) + 'pt';
  Altura := Num(AGeometria.AlturaPagina) + 'pt';

  Linha('<style>');
  Linha('body { margin: 0; padding: 8px 0; background: #808080; }');
  Linha('.pagina { display: block; margin: 8px auto; max-width: 100%; height: auto; ' +
    'background: #FFFFFF; }');
  Linha('text { font-family: "Courier New", Courier, "Liberation Mono", monospace; ' +
    'white-space: pre; }');
  // Na impressão, cada página do relatório ocupa uma folha, sem margens do navegador.
  Linha('@page { size: ' + Largura + ' ' + Altura + '; margin: 0; }');
  Linha('@media print {');
  Linha('  body { padding: 0; background: none; -webkit-print-color-adjust: exact; ' +
    'print-color-adjust: exact; }');
  Linha('  .pagina { margin: 0; max-width: none; width: ' + Largura + '; height: ' + Altura +
    '; break-after: page; page-break-after: always; }');
  Linha('  .pagina:last-child { break-after: auto; page-break-after: auto; }');
  Linha('}');
  Linha('</style>');
end;

procedure TExportadorHTML.EscreverImagens;
const
  Tipo: array[TFormatoImagem] of string = ('image/png', 'image/jpeg');
var
  I: Integer;
  Figura: TImagem;
begin
  if FDocumento.Imagens.Count = 0 then
    Exit;
  // Cada imagem é gravada uma vez; as páginas apontam para ela.
  Linha('<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0" ' +
    'style="position: absolute" aria-hidden="true">');
  Linha('<defs>');
  for I := 0 to FDocumento.Imagens.Count - 1 do
  begin
    Figura := FDocumento.Imagens[I];
    Linha(Format('<image id="img%d" width="%d" height="%d" preserveAspectRatio="none" ' +
      'href="data:%s;base64,%s"/>', [I + 1, Figura.Largura, Figura.Altura, Tipo[Figura.Formato],
      TNetEncoding.Base64.EncodeBytesToString(Figura.Dados).Replace(#13, '').Replace(#10, '')]));
  end;
  Linha('</defs>');
  Linha('</svg>');
end;

procedure TExportadorHTML.EscreverPagina(AIndice: Integer; const AGeometria: TGeometria);
var
  Pintor: TPintorSVG;
begin
  Linha(Format('<svg class="pagina" xmlns="http://www.w3.org/2000/svg" width="%0:spt" ' +
    'height="%1:spt" viewBox="0 0 %0:s %1:s">',
    [Num(AGeometria.LarguraPagina), Num(AGeometria.AlturaPagina)]));
  Linha('<rect width="100%" height="100%" fill="#FFFFFF"/>');
  Linha(Format('<g transform="translate(%s %s) scale(%s)">',
    [Num(AGeometria.MargemEsquerda), Num(AGeometria.MargemSuperior),
    FormatFloat('0.########', AGeometria.Escala, FNumeros)]));
  Pintor := TPintorSVG.Create(Self);
  try
    DesenharPagina(FDocumento.Paginas[AIndice], FDocumento.Configuracao, AGeometria, AIndice + 1,
      FDocumento.Paginas.Count, Pintor);
  finally
    Pintor.Free;
  end;
  Linha('</g>');
  Linha('</svg>');
end;

procedure TExportadorHTML.Salvar(ADocumento: TDocumento; ADestino: TStream);
var
  Geometria: TGeometria;
  Titulo: string;
  Bytes: TBytes;
  I: Integer;
begin
  ADocumento.ExigirPaginas;
  FDocumento := ADocumento;
  Geometria := CalcularGeometria(ADocumento.Configuracao);
  Titulo := ADocumento.Titulo;
  if Titulo = '' then
    Titulo := 'Relatório';

  FSaida := TStringBuilder.Create;
  try
    Linha('<!DOCTYPE html>');
    Linha('<html lang="pt-BR">');
    Linha('<head>');
    Linha('<meta charset="utf-8">');
    Linha('<meta name="viewport" content="width=device-width, initial-scale=1">');
    Linha('<title>' + Escapar(Titulo) + '</title>');
    EscreverEstilo(Geometria);
    Linha('</head>');
    Linha('<body>');
    EscreverImagens;
    for I := 0 to ADocumento.Paginas.Count - 1 do
      EscreverPagina(I, Geometria);
    Linha('</body>');
    Linha('</html>');
    Bytes := TEncoding.UTF8.GetBytes(FSaida.ToString);
  finally
    FreeAndNil(FSaida);
  end;
  ADestino.WriteBuffer(Bytes[0], Length(Bytes));
end;

procedure TExportadorHTML.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
begin
  GravarArquivo(AArquivo,
    procedure(ADestino: TStream)
    begin
      Salvar(ADocumento, ADestino);
    end);
end;

end.
