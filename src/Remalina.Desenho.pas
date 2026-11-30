/// Regras de desenho de uma página, comuns a todas as saídas gráficas (PDF e tela).
/// Não depende de VCL nem de Windows. Cada saída implementa um TPintor.
///
/// Coordenadas em pontos (72 por polegada), medidas a partir do canto superior esquerdo da
/// grade, com X para a direita e Y para baixo, antes da escala e das margens da página.
unit Remalina.Desenho;

interface

uses
  System.SysUtils, System.Types, System.Math,
  Remalina.Tipos, Remalina.Documento, Remalina.Imagem;

const
  /// Espessura das linhas e das molduras.
  EspessuraTraco = 0.6;
  /// Distância de cada linha do traço duplo até o centro da célula.
  AfastamentoDuplo = 1.0;

type
  /// Um texto já resolvido e posicionado, em fonte de largura fixa (Courier).
  TTextoDesenhado = record
    /// Texto com as marcas de página já trocadas.
    Texto: string;
    /// Início do primeiro caractere.
    X: Double;
    LinhaBase: Double;
    /// Tamanho da fonte.
    Tamanho: Double;
    /// Largura de cada caractere (inclui a densidade e o expandido).
    Avanco: Double;
    Estilos: TEstilos;
    Cor: TCor;
  end;

  /// Superfície onde uma saída desenha a página.
  TPintor = class abstract
  public
    /// Retângulo cheio.
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); virtual; abstract;
    /// Define a espessura e a cor dos próximos segmentos e contornos.
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); virtual; abstract;
    /// Linha centrada nas coordenadas, sem prolongar as pontas.
    procedure Segmento(AX1, AY1, AX2, AY2: Double); virtual; abstract;
    /// Contorno de retângulo, com a linha centrada na borda.
    procedure Contorno(AX, AY, ALargura, AAltura: Double); virtual; abstract;
    /// O sublinhado não faz parte do texto: chega depois, como um preenchimento.
    procedure Escrever(const ATexto: TTextoDesenhado); virtual; abstract;
    /// Imagem ocupando exatamente o retângulo informado.
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); virtual; abstract;
    /// Menor distância, em pontos, de cada linha do traço duplo até o centro para as duas
    /// continuarem separadas nesta saída. Zero quando a saída não tem essa limitação.
    function MenorAfastamento: Double; virtual;
  end;

/// Desenha uma página no pintor: primeiro os fundos, depois os demais comandos na ordem
/// em que foram criados. ANumero começa em 1.
procedure DesenharPagina(APagina: TPagina; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; ANumero, ATotal: Integer; APintor: TPintor);

/// Retângulo onde a imagem é desenhada. Na proporção, ela fica centralizada nas células.
procedure AreaDaImagem(AComando: TComandoImagem; const AGeometria: TGeometria;
  out AX, AY, ALargura, AAltura: Double);

/// Tamanho da página inteira em pixels, para as saídas desenhadas em pixels.
function PaginaEmPixels(const AGeometria: TGeometria; APixelsPorPonto: Double): TSize;
/// Bytes do texto em Windows-1252 (a codificação WinAnsi do PDF).
function CodificarWinAnsi(const ATexto: string): TBytes;
/// O texto como a fonte do PDF o mostra: serve para as outras saídas ficarem iguais a ele.
function TextoVisivel(const ATexto: string): string;

implementation

var
  WinAnsi: TEncoding;

function TPintor.MenorAfastamento: Double;
begin
  Result := 0;
end;

function PaginaEmPixels(const AGeometria: TGeometria; APixelsPorPonto: Double): TSize;
begin
  Result.cx := Max(1, Round(AGeometria.LarguraPagina * APixelsPorPonto));
  Result.cy := Max(1, Round(AGeometria.AlturaPagina * APixelsPorPonto));
end;

function CodificarWinAnsi(const ATexto: string): TBytes;
begin
  Result := WinAnsi.GetBytes(ATexto);
end;

function TextoVisivel(const ATexto: string): string;
var
  Bytes: TBytes;
  I: Integer;
begin
  Bytes := CodificarWinAnsi(ATexto);
  Result := WinAnsi.GetString(Bytes);
  // Um byte vira sempre um caractere, então os índices coincidem.
  for I := 0 to High(Bytes) do
    case Bytes[I] of
      // Caracteres de controle ficam em branco.
      0..31: Result[I + 1] := ' ';
      // Códigos sem desenho na WinAnsi aparecem no PDF como marcador.
      127, 129, 141, 143, 144, 157: Result[I + 1] := #$2022;
    end;
end;

function CentroX(const AGeometria: TGeometria; AColuna: Integer): Double;
begin
  Result := (AColuna - 0.5) * AGeometria.LarguraColuna;
end;

function CentroY(const AGeometria: TGeometria; ALinha: Integer): Double;
begin
  Result := (ALinha - 0.5) * AGeometria.AlturaLinha;
end;

procedure DesenharTexto(AComando: TComandoTexto; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; ANumero, ATotal: Integer; APintor: TPintor);
var
  Texto: TTextoDesenhado;
begin
  Texto.Texto := ResolverTexto(AComando.Texto, ANumero, ATotal);
  if Texto.Texto = '' then
    Exit;

  if AConfiguracao.Entrelinha = lpp8 then
    Texto.Tamanho := 8.5
  else
    Texto.Tamanho := 11;
  // A fonte é esticada ou comprimida para cada caractere ter esta largura.
  Texto.Avanco := LarguraEmColunas(' ', AComando.Estilos, AConfiguracao) *
    AGeometria.LarguraColuna;
  Texto.X := (ColunaInicial(AComando, Texto.Texto, AConfiguracao) - 1) * AGeometria.LarguraColuna;
  Texto.LinhaBase := (AComando.Linha - 1) * AGeometria.AlturaLinha +
    0.75 * AGeometria.AlturaLinha;
  Texto.Estilos := AComando.Estilos;
  Texto.Cor := AComando.Cor;
  APintor.Escrever(Texto);

  if esSublinhado in AComando.Estilos then
    APintor.Preencher(Texto.X, Texto.LinhaBase + 1.2, Texto.Avanco * Length(Texto.Texto), 0.6,
      AComando.Cor);
end;

procedure DesenharTraco(AComando: TComandoTraco; const AGeometria: TGeometria; APintor: TPintor);
var
  Afastamento: Double;

  procedure Segmento(ADeslocX, ADeslocY: Double);
  begin
    APintor.Segmento(CentroX(AGeometria, AComando.Coluna1) + ADeslocX,
      CentroY(AGeometria, AComando.Linha1) + ADeslocY,
      CentroX(AGeometria, AComando.Coluna2) + ADeslocX,
      CentroY(AGeometria, AComando.Linha2) + ADeslocY);
  end;

begin
  APintor.PrepararTraco(EspessuraTraco, AComando.Cor);
  Afastamento := Max(AfastamentoDuplo, APintor.MenorAfastamento);
  if AComando.Traco = trSimples then
    Segmento(0, 0)
  else if AComando.Linha1 = AComando.Linha2 then
  begin
    Segmento(0, -Afastamento);
    Segmento(0, Afastamento);
  end
  else
  begin
    Segmento(-Afastamento, 0);
    Segmento(Afastamento, 0);
  end;
end;

procedure DesenharCaixa(AComando: TComandoCaixa; const AGeometria: TGeometria; APintor: TPintor);
var
  Afastamento: Double;

  procedure Retangulo(AFolga: Double);
  begin
    APintor.Contorno(CentroX(AGeometria, AComando.Coluna1) - AFolga,
      CentroY(AGeometria, AComando.Linha1) - AFolga,
      CentroX(AGeometria, AComando.Coluna2) - CentroX(AGeometria, AComando.Coluna1) + 2 * AFolga,
      CentroY(AGeometria, AComando.Linha2) - CentroY(AGeometria, AComando.Linha1) + 2 * AFolga);
  end;

begin
  APintor.PrepararTraco(EspessuraTraco, AComando.Cor);
  Afastamento := Max(AfastamentoDuplo, APintor.MenorAfastamento);
  if AComando.Traco = trSimples then
    Retangulo(0)
  else
  begin
    Retangulo(-Afastamento);
    Retangulo(Afastamento);
  end;
end;

procedure DesenharPreenchimento(AComando: TComandoPreenchimento; const AGeometria: TGeometria;
  APintor: TPintor);
begin
  // O fundo cobre as células inteiras.
  APintor.Preencher((AComando.Coluna1 - 1) * AGeometria.LarguraColuna,
    (AComando.Linha1 - 1) * AGeometria.AlturaLinha,
    (AComando.Coluna2 - AComando.Coluna1 + 1) * AGeometria.LarguraColuna,
    (AComando.Linha2 - AComando.Linha1 + 1) * AGeometria.AlturaLinha, AComando.Cor);
end;

procedure AreaDaImagem(AComando: TComandoImagem; const AGeometria: TGeometria;
  out AX, AY, ALargura, AAltura: Double);
var
  Escala, Largura, Altura: Double;
begin
  AX := (AComando.Coluna1 - 1) * AGeometria.LarguraColuna;
  AY := (AComando.Linha1 - 1) * AGeometria.AlturaLinha;
  ALargura := (AComando.Coluna2 - AComando.Coluna1 + 1) * AGeometria.LarguraColuna;
  AAltura := (AComando.Linha2 - AComando.Linha1 + 1) * AGeometria.AlturaLinha;
  if AComando.Ajuste = aiEsticar then
    Exit;

  Escala := Min(ALargura / AComando.Imagem.Largura, AAltura / AComando.Imagem.Altura);
  Largura := AComando.Imagem.Largura * Escala;
  Altura := AComando.Imagem.Altura * Escala;
  AX := AX + (ALargura - Largura) / 2;
  AY := AY + (AAltura - Altura) / 2;
  ALargura := Largura;
  AAltura := Altura;
end;

procedure DesenharImagem(AComando: TComandoImagem; const AGeometria: TGeometria;
  APintor: TPintor);
var
  X, Y, Largura, Altura: Double;
begin
  AreaDaImagem(AComando, AGeometria, X, Y, Largura, Altura);
  APintor.Imagem(AComando.Imagem, X, Y, Largura, Altura);
end;

procedure DesenharPagina(APagina: TPagina; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; ANumero, ATotal: Integer; APintor: TPintor);
var
  Comando: TComando;
begin
  // Fundos primeiro, para não encobrirem textos e linhas.
  for Comando in APagina.Comandos do
    if Comando is TComandoPreenchimento then
      DesenharPreenchimento(TComandoPreenchimento(Comando), AGeometria, APintor);

  for Comando in APagina.Comandos do
    if Comando is TComandoTexto then
      DesenharTexto(TComandoTexto(Comando), AConfiguracao, AGeometria, ANumero, ATotal, APintor)
    else if Comando is TComandoTraco then
      DesenharTraco(TComandoTraco(Comando), AGeometria, APintor)
    else if Comando is TComandoCaixa then
      DesenharCaixa(TComandoCaixa(Comando), AGeometria, APintor)
    else if Comando is TComandoImagem then
      DesenharImagem(TComandoImagem(Comando), AGeometria, APintor);
end;

initialization
  WinAnsi := TEncoding.GetEncoding(1252);

finalization
  WinAnsi.Free;

end.
