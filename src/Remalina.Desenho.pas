/// Regras de desenho de uma página, comuns a todas as saídas gráficas (PDF e tela).
/// Não depende de VCL nem de Windows. Cada saída implementa um TPintor.
///
/// Coordenadas em pontos (72 por polegada), medidas a partir do canto superior esquerdo da
/// grade, com X para a direita e Y para baixo, antes da escala e das margens da página.
unit Remalina.Desenho;

interface

uses
  System.SysUtils, System.Types, System.Math,
  Remalina.Tipos, Remalina.Documento, Remalina.Imagem, Remalina.QRCode;

const
  /// Espessura das linhas e das molduras.
  EspessuraTraco = 0.6;
  /// Distância de cada linha do traço duplo até o centro da célula.
  AfastamentoDuplo = 1.0;

type
  /// Retângulo cheio dado pelas bordas, para blocos vizinhos terem exatamente a mesma borda.
  TBloco = record
    Esquerda: Double;
    Topo: Double;
    Direita: Double;
    Base: Double;
  end;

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
    /// Vários retângulos de uma cor só, como as barras e os módulos de um código. Quem pintar
    /// todos de uma vez evita frestas entre blocos encostados. Por padrão, chama Preencher.
    procedure Blocos(const ABlocos: TArray<TBloco>; ACor: TCor); virtual;
    /// Menor distância, em pontos, de cada linha do traço duplo até o centro para as duas
    /// continuarem separadas nesta saída. Zero quando a saída não tem essa limitação.
    function MenorAfastamento: Double; virtual;
  end;

/// Altura da letra, em pontos: a do estilo "es..pt" ou, sem ele, a da entrelinha da página.
function TamanhoDaFonte(AEstilos: TEstilos; AEntrelinha: TEntrelinha): Double;

/// Desenha uma página no pintor: primeiro os fundos, depois os demais comandos na ordem
/// em que foram criados. ANumero começa em 1.
procedure DesenharPagina(APagina: TPagina; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; ANumero, ATotal: Integer; APintor: TPintor);

/// Retângulo onde a imagem é desenhada. Na proporção, ela fica centralizada nas células.
procedure AreaDaImagem(AComando: TComandoImagem; const AGeometria: TGeometria;
  out AX, AY, ALargura, AAltura: Double);

/// Largura, em pontos antes da escala, da barra mais fina de um código nestas células.
function ModuloDasBarras(AComando: TComandoBarras; const AGeometria: TGeometria): Double;
/// Lado, em pontos antes da escala, de cada módulo de um QR Code nestas células.
function ModuloDoQR(AComando: TComandoQR; const AGeometria: TGeometria): Double;
/// As barras de um código, já nas posições finais.
function BlocosDasBarras(AComando: TComandoBarras; const AGeometria: TGeometria): TArray<TBloco>;
/// Os módulos escuros de um QR Code; os vizinhos na mesma linha vêm em um bloco só.
function BlocosDoQR(AComando: TComandoQR; const AGeometria: TGeometria): TArray<TBloco>;

/// O valor com três casas, a precisão das saídas em arquivo.
function Milesimos(AValor: Double): Double;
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

procedure TPintor.Blocos(const ABlocos: TArray<TBloco>; ACor: TCor);
var
  Bloco: TBloco;
begin
  for Bloco in ABlocos do
    Preencher(Bloco.Esquerda, Bloco.Topo, Bloco.Direita - Bloco.Esquerda,
      Bloco.Base - Bloco.Topo, ACor);
end;

function Milesimos(AValor: Double): Double;
begin
  Result := Round(AValor * 1000) / 1000;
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

function TamanhoDaFonte(AEstilos: TEstilos; AEntrelinha: TEntrelinha): Double;
begin
  // Se vierem várias, vale a menor.
  if es5pt in AEstilos then
    Result := 5
  else if es6pt in AEstilos then
    Result := 6
  else if es7pt in AEstilos then
    Result := 7
  else if es8pt in AEstilos then
    Result := 8
  else if es10pt in AEstilos then
    Result := 10
  else if es12pt in AEstilos then
    Result := 12
  else
    case AEntrelinha of
      lpp8: Result := 8.5;
      lpp12: Result := 6;
    else
      Result := 11;
    end;
end;

function LinhaDeBase(const AGeometria: TGeometria; ALinha: Integer): Double;
begin
  Result := (ALinha - 1) * AGeometria.AlturaLinha + 0.75 * AGeometria.AlturaLinha;
end;

procedure DesenharTexto(AComando: TComandoTexto; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; ANumero, ATotal: Integer; APintor: TPintor);
var
  Texto: TTextoDesenhado;
begin
  Texto.Texto := ResolverTexto(AComando.Texto, ANumero, ATotal);
  if Texto.Texto = '' then
    Exit;

  Texto.Tamanho := TamanhoDaFonte(AComando.Estilos, AConfiguracao.Entrelinha);
  // A fonte é esticada ou comprimida para cada caractere ter esta largura.
  Texto.Avanco := LarguraEmColunas(' ', AComando.Estilos, AConfiguracao) *
    AGeometria.LarguraColuna;
  Texto.X := (ColunaInicial(AComando, Texto.Texto, AConfiguracao) - 1) * AGeometria.LarguraColuna;
  Texto.LinhaBase := LinhaDeBase(AGeometria, AComando.Linha);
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

/// Largura e altura, em pontos, das células de um comando de área.
procedure MedirCelulas(AComando: TComandoArea; const AGeometria: TGeometria;
  out ALargura, AAltura: Double);
begin
  ALargura := (AComando.Coluna2 - AComando.Coluna1 + 1) * AGeometria.LarguraColuna;
  AAltura := (AComando.Linha2 - AComando.Linha1 + 1) * AGeometria.AlturaLinha;
end;

function ModuloDasBarras(AComando: TComandoBarras; const AGeometria: TGeometria): Double;
var
  Largura, Altura: Double;
begin
  MedirCelulas(AComando, AGeometria, Largura, Altura);
  // As margens em branco ficam dentro da área.
  Result := Largura / AComando.Codigo.TotalDeModulos;
end;

function ModuloDoQR(AComando: TComandoQR; const AGeometria: TGeometria): Double;
var
  Largura, Altura: Double;
begin
  MedirCelulas(AComando, AGeometria, Largura, Altura);
  Result := Min(Largura, Altura) / (AComando.Matriz.Tamanho + 2 * ZonaQR);
end;

function BlocosDasBarras(AComando: TComandoBarras; const AGeometria: TGeometria): TArray<TBloco>;
var
  Modulo, Inicio, Topo, Base: Double;
  I, Primeiro, Quantidade: Integer;
begin
  Modulo := ModuloDasBarras(AComando, AGeometria);
  Inicio := (AComando.Coluna1 - 1) * AGeometria.LarguraColuna +
    AComando.Codigo.ZonaEsquerda * Modulo;
  Topo := (AComando.Linha1 - 1) * AGeometria.AlturaLinha;
  // Com o texto legível, as barras param antes da última linha.
  Base := (AComando.Linha2 - Ord(AComando.MostrarTexto)) * AGeometria.AlturaLinha;

  SetLength(Result, Length(AComando.Codigo.Modulos));
  Quantidade := 0;
  I := 0;
  while I <= High(AComando.Codigo.Modulos) do
    if AComando.Codigo.Modulos[I] then
    begin
      Primeiro := I;
      while (I <= High(AComando.Codigo.Modulos)) and AComando.Codigo.Modulos[I] do
        Inc(I);
      Result[Quantidade].Esquerda := Inicio + Primeiro * Modulo;
      Result[Quantidade].Direita := Inicio + I * Modulo;
      Result[Quantidade].Topo := Topo;
      Result[Quantidade].Base := Base;
      Inc(Quantidade);
    end
    else
      Inc(I);
  SetLength(Result, Quantidade);
end;

function BlocosDoQR(AComando: TComandoQR; const AGeometria: TGeometria): TArray<TBloco>;
var
  Modulo, Lado, Largura, Altura, Esquerda, Topo: Double;
  X, Y, Primeiro, Quantidade, Tamanho: Integer;
begin
  MedirCelulas(AComando, AGeometria, Largura, Altura);
  Modulo := ModuloDoQR(AComando, AGeometria);
  Tamanho := AComando.Matriz.Tamanho;
  Lado := Tamanho * Modulo;
  // Centralizado: o que sobra em volta se soma à margem em branco.
  Esquerda := (AComando.Coluna1 - 1) * AGeometria.LarguraColuna + (Largura - Lado) / 2;
  Topo := (AComando.Linha1 - 1) * AGeometria.AlturaLinha + (Altura - Lado) / 2;

  SetLength(Result, Tamanho * Tamanho);
  Quantidade := 0;
  for Y := 0 to Tamanho - 1 do
  begin
    X := 0;
    while X < Tamanho do
      if AComando.Matriz.Escuro(X, Y) then
      begin
        Primeiro := X;
        while (X < Tamanho) and AComando.Matriz.Escuro(X, Y) do
          Inc(X);
        Result[Quantidade].Esquerda := Esquerda + Primeiro * Modulo;
        Result[Quantidade].Direita := Esquerda + X * Modulo;
        Result[Quantidade].Topo := Topo + Y * Modulo;
        Result[Quantidade].Base := Topo + (Y + 1) * Modulo;
        Inc(Quantidade);
      end
      else
        Inc(X);
  end;
  SetLength(Result, Quantidade);
end;

procedure DesenharBarras(AComando: TComandoBarras; const AConfiguracao: TConfiguracaoPagina;
  const AGeometria: TGeometria; APintor: TPintor);
var
  Texto: TTextoDesenhado;
  Largura, Altura: Double;
begin
  APintor.Blocos(BlocosDasBarras(AComando, AGeometria), AComando.Cor);
  if not AComando.MostrarTexto then
    Exit;

  MedirCelulas(AComando, AGeometria, Largura, Altura);
  Texto.Texto := AComando.Codigo.Texto;
  Texto.Tamanho := TamanhoDaFonte([], AConfiguracao.Entrelinha);
  // Um texto mais largo que o código é condensado para caber embaixo dele.
  Texto.Avanco := Min(AGeometria.LarguraColuna, Largura / Length(Texto.Texto));
  Texto.X := (AComando.Coluna1 - 1) * AGeometria.LarguraColuna +
    (Largura - Texto.Avanco * Length(Texto.Texto)) / 2;
  Texto.LinhaBase := LinhaDeBase(AGeometria, AComando.Linha2);
  Texto.Estilos := [];
  Texto.Cor := AComando.Cor;
  APintor.Escrever(Texto);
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
      DesenharImagem(TComandoImagem(Comando), AGeometria, APintor)
    else if Comando is TComandoBarras then
      DesenharBarras(TComandoBarras(Comando), AConfiguracao, AGeometria, APintor)
    else if Comando is TComandoQR then
      APintor.Blocos(BlocosDoQR(TComandoQR(Comando), AGeometria), Comando.Cor);
end;

initialization
  WinAnsi := TEncoding.GetEncoding(1252);

finalization
  WinAnsi.Free;

end.
