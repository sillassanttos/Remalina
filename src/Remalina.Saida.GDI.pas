/// Desenha uma página do documento em um contexto de dispositivo (HDC) do Windows.
/// Usada pela pré-visualização e pela impressão do Windows. Não depende de VCL e não imprime
/// nada por conta própria.
unit Remalina.Saida.GDI;

interface

uses
  Winapi.Windows, Winapi.ActiveX, Winapi.GDIPAPI, Winapi.GDIPOBJ,
  System.SysUtils, System.Classes, System.Types, System.Math,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho, Remalina.Imagem;

/// Pinta o papel em branco e o conteúdo da página, com o canto superior esquerdo em
/// (AEsquerda, ATopo). Nada é desenhado fora da página. AIndice começa em 0.
/// O contexto precisa estar sem transformações: uma unidade igual a um pixel.
procedure DesenharPaginaGDI(ADC: HDC; ADocumento: TDocumento; AIndice, AEsquerda, ATopo: Integer;
  APixelsPorPonto: Double);

/// Como DesenharPaginaGDI, para o contexto de uma impressora: aceita resoluções diferentes na
/// horizontal e na vertical e não pinta o papel. Não inicia trabalho nem página.
procedure DesenharPaginaNaImpressora(ADC: HDC; ADocumento: TDocumento;
  AIndice, AEsquerda, ATopo: Integer; APixelsPorPontoX, APixelsPorPontoY: Double);

implementation

const
  /// Fonte do Windows com as mesmas larguras da Courier do PDF.
  NomeDaFonte = 'Courier New';
  /// Subdivisões do ponto usadas para posicionar o texto com precisão.
  Subdivisoes = 100;

type
  TPintorGDI = class(TPintor)
  private
    FDC: HDC;
    /// Pixel onde começa a grade.
    FOrigemX: Double;
    FOrigemY: Double;
    /// Pixels por ponto da grade, já com a redução do papel.
    FEscalaX: Double;
    FEscalaY: Double;
    /// Largura das linhas verticais e altura das horizontais, em pixels.
    FEspessuraX: Integer;
    FEspessuraY: Integer;
    FCorTraco: TCor;
    /// Qualidade pedida para a fonte: na impressora, sem o ClearType da tela.
    FQualidade: Byte;
    function PixelX(AX: Double): Double;
    function PixelY(AY: Double): Double;
    procedure Retangulo(AEsquerda, ATopo, ADireita, ABase: Integer; ACor: TCor);
  public
    constructor Create(ADC: HDC; AOrigemX, AOrigemY, AEscalaX, AEscalaY: Double;
      AQualidade: Byte);
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); override;
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); override;
    procedure Segmento(AX1, AY1, AX2, AY2: Double); override;
    procedure Contorno(AX, AY, ALargura, AAltura: Double); override;
    procedure Escrever(const ATexto: TTextoDesenhado); override;
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); override;
    procedure Blocos(const ABlocos: TArray<TBloco>; ACor: TCor); override;
    function MenorAfastamento: Double; override;
  end;

function CorGDI(ACor: TCor): COLORREF;
begin
  // $RRGGBB para $BBGGRR.
  Result := RGB((ACor shr 16) and $FF, (ACor shr 8) and $FF, ACor and $FF);
end;

constructor TPintorGDI.Create(ADC: HDC; AOrigemX, AOrigemY, AEscalaX, AEscalaY: Double;
  AQualidade: Byte);
begin
  inherited Create;
  FDC := ADC;
  FOrigemX := AOrigemX;
  FOrigemY := AOrigemY;
  FEscalaX := AEscalaX;
  FEscalaY := AEscalaY;
  FQualidade := AQualidade;
  FEspessuraX := 1;
  FEspessuraY := 1;
end;

function TPintorGDI.PixelX(AX: Double): Double;
begin
  Result := FOrigemX + AX * FEscalaX;
end;

function TPintorGDI.PixelY(AY: Double): Double;
begin
  Result := FOrigemY + AY * FEscalaY;
end;

procedure TPintorGDI.Retangulo(AEsquerda, ATopo, ADireita, ABase: Integer; ACor: TCor);
var
  Area: TRect;
begin
  Area := Rect(AEsquerda, ATopo, ADireita, ABase);
  SetDCBrushColor(FDC, CorGDI(ACor));
  FillRect(FDC, Area, GetStockObject(DC_BRUSH));
end;

procedure TPintorGDI.Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor);
var
  Esquerda, Topo: Integer;
begin
  Esquerda := Round(PixelX(AX));
  Topo := Round(PixelY(AY));
  // Pelo menos um pixel: o sublinhado não pode sumir com o zoom pequeno.
  Retangulo(Esquerda, Topo, Max(Esquerda + 1, Round(PixelX(AX + ALargura))),
    Max(Topo + 1, Round(PixelY(AY + AAltura))), ACor);
end;

// Cada borda vai ao pixel mais próximo, então blocos encostados continuam encostados.
procedure TPintorGDI.Blocos(const ABlocos: TArray<TBloco>; ACor: TCor);
var
  Bloco: TBloco;
  Esquerda, Topo: Integer;
begin
  for Bloco in ABlocos do
  begin
    Esquerda := Round(PixelX(Bloco.Esquerda));
    Topo := Round(PixelY(Bloco.Topo));
    Retangulo(Esquerda, Topo, Max(Esquerda + 1, Round(PixelX(Bloco.Direita))),
      Max(Topo + 1, Round(PixelY(Bloco.Base))), ACor);
  end;
end;

procedure TPintorGDI.PrepararTraco(AEspessura: Double; ACor: TCor);
begin
  FEspessuraX := Max(1, Round(AEspessura * FEscalaX));
  FEspessuraY := Max(1, Round(AEspessura * FEscalaY));
  FCorTraco := ACor;
end;

function TPintorGDI.MenorAfastamento: Double;
const
  /// Abaixo disto a página é uma miniatura, e separar as linhas distorceria o desenho.
  EscalaMinima = 0.5;
begin
  // Um pixel para cada lado do centro deixa um pixel de papel entre as duas linhas.
  if Min(FEscalaX, FEscalaY) >= EscalaMinima then
    Result := 1 / Min(FEscalaX, FEscalaY)
  else
    Result := 0;
end;

// As linhas retas são faixas de alguns pixels centradas na coordenada. Assim elas
// ficam nítidas e se encontram sem falhas em qualquer zoom.

procedure TPintorGDI.Segmento(AX1, AY1, AX2, AY2: Double);
var
  Esquerda, Topo, Direita, Base: Integer;
  Caneta, Anterior: HGDIOBJ;
begin
  // Como no PDF, uma linha sem comprimento não aparece.
  if SameValue(AX1, AX2) and SameValue(AY1, AY2) then
    Exit;

  if SameValue(AX1, AX2) or SameValue(AY1, AY2) then
  begin
    Esquerda := Round(PixelX(Min(AX1, AX2)) - FEspessuraX / 2);
    Topo := Round(PixelY(Min(AY1, AY2)) - FEspessuraY / 2);
    Direita := Round(PixelX(Max(AX1, AX2)) - FEspessuraX / 2) + FEspessuraX;
    Base := Round(PixelY(Max(AY1, AY2)) - FEspessuraY / 2) + FEspessuraY;
    Retangulo(Esquerda, Topo, Direita, Base, FCorTraco);
  end
  else
  begin
    Caneta := CreatePen(PS_SOLID, FEspessuraX, CorGDI(FCorTraco));
    Anterior := SelectObject(FDC, Caneta);
    try
      MoveToEx(FDC, Round(PixelX(AX1)), Round(PixelY(AY1)), nil);
      LineTo(FDC, Round(PixelX(AX2)), Round(PixelY(AY2)));
    finally
      SelectObject(FDC, Anterior);
      DeleteObject(Caneta);
    end;
  end;
end;

procedure TPintorGDI.Contorno(AX, AY, ALargura, AAltura: Double);
var
  Esquerda, Topo, Direita, Base: Integer;
begin
  Esquerda := Round(PixelX(Min(AX, AX + ALargura)) - FEspessuraX / 2);
  Topo := Round(PixelY(Min(AY, AY + AAltura)) - FEspessuraY / 2);
  Direita := Round(PixelX(Max(AX, AX + ALargura)) - FEspessuraX / 2);
  Base := Round(PixelY(Max(AY, AY + AAltura)) - FEspessuraY / 2);

  Retangulo(Esquerda, Topo, Direita + FEspessuraX, Topo + FEspessuraY, FCorTraco);
  Retangulo(Esquerda, Base, Direita + FEspessuraX, Base + FEspessuraY, FCorTraco);
  Retangulo(Esquerda, Topo, Esquerda + FEspessuraX, Base + FEspessuraY, FCorTraco);
  Retangulo(Direita, Topo, Direita + FEspessuraX, Base + FEspessuraY, FCorTraco);
end;

procedure TPintorGDI.Escrever(const ATexto: TTextoDesenhado);
var
  Conteudo: string;
  Fonte: TLogFont;
  Alca, Anterior: HGDIOBJ;
  Transformacao: TXForm;
  Avancos: TArray<Integer>;
  Estado, I: Integer;
begin
  Conteudo := TextoVisivel(ATexto.Texto);
  if Conteudo = '' then
    Exit;

  // Posição exata de cada caractere, sem acumular arredondamentos.
  SetLength(Avancos, Length(Conteudo));
  for I := 0 to High(Avancos) do
    Avancos[I] := Round((I + 1) * ATexto.Avanco * Subdivisoes) -
      Round(I * ATexto.Avanco * Subdivisoes);

  FillChar(Fonte, SizeOf(Fonte), 0);
  // Altura negativa: é o tamanho da fonte, como no PDF.
  Fonte.lfHeight := -Round(ATexto.Tamanho * Subdivisoes);
  // Na fonte de largura fixa, a largura média é a de cada caractere.
  Fonte.lfWidth := Max(1, Round(ATexto.Avanco * Subdivisoes));
  if esNegrito in ATexto.Estilos then
    Fonte.lfWeight := FW_BOLD
  else
    Fonte.lfWeight := FW_NORMAL;
  Fonte.lfItalic := Ord(esItalico in ATexto.Estilos);
  Fonte.lfCharSet := DEFAULT_CHARSET;
  Fonte.lfOutPrecision := OUT_TT_ONLY_PRECIS;
  Fonte.lfQuality := FQualidade;
  Fonte.lfPitchAndFamily := FIXED_PITCH or FF_MODERN;
  StrPLCopy(Fonte.lfFaceName, NomeDaFonte, High(Fonte.lfFaceName));

  Transformacao.eM11 := FEscalaX / Subdivisoes;
  Transformacao.eM12 := 0;
  Transformacao.eM21 := 0;
  Transformacao.eM22 := FEscalaY / Subdivisoes;
  Transformacao.eDx := FOrigemX;
  Transformacao.eDy := FOrigemY;

  Alca := CreateFontIndirect(Fonte);
  if Alca = 0 then
    RaiseLastOSError;
  try
    Estado := SaveDC(FDC);
    try
      SetGraphicsMode(FDC, GM_ADVANCED);
      SetWorldTransform(FDC, Transformacao);
      Anterior := SelectObject(FDC, Alca);
      try
        SetTextAlign(FDC, TA_LEFT or TA_BASELINE or TA_NOUPDATECP);
        SetBkMode(FDC, TRANSPARENT);
        SetTextColor(FDC, CorGDI(ATexto.Cor));
        ExtTextOut(FDC, Round(ATexto.X * Subdivisoes), Round(ATexto.LinhaBase * Subdivisoes), 0,
          nil, PChar(Conteudo), Length(Conteudo), @Avancos[0]);
      finally
        SelectObject(FDC, Anterior);
        // Volta ao normal antes de restaurar o contexto.
        Transformacao.eM11 := 1;
        Transformacao.eM22 := 1;
        Transformacao.eDx := 0;
        Transformacao.eDy := 0;
        SetWorldTransform(FDC, Transformacao);
        SetGraphicsMode(FDC, GM_COMPATIBLE);
      end;
    finally
      RestoreDC(FDC, Estado);
    end;
  finally
    DeleteObject(Alca);
  end;
end;

// As imagens são desenhadas pelo GDI+, que trata a transparência e reduz com boa qualidade.
procedure TPintorGDI.Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double);
var
  Graficos: TGPGraphics;
  Figura: TGPBitmap;
  Atributos: TGPImageAttributes;
  Fluxo: IStream;
begin
  Figura := nil;
  Graficos := nil;
  Atributos := nil;
  try
    if AImagem.Formato = fiPNG then
      // Os pixels já decodificados são usados direto, sem cópia.
      Figura := TGPBitmap.Create(AImagem.Largura, AImagem.Altura, 4 * AImagem.Largura,
        PixelFormat32bppARGB, PByte(@AImagem.Pixels[0]))
    else
    begin
      Fluxo := TStreamAdapter.Create(TBytesStream.Create(AImagem.Dados), soOwned);
      Figura := TGPBitmap.Create(Fluxo);
    end;

    Graficos := TGPGraphics.Create(FDC);
    // Sem isto, numa impressora a unidade seria o centésimo de polegada.
    Graficos.SetPageUnit(UnitPixel);
    Graficos.SetInterpolationMode(InterpolationModeHighQualityBicubic);
    Graficos.SetPixelOffsetMode(PixelOffsetModeHalf);
    // Sem isto, a suavização clareia as bordas da imagem.
    Atributos := TGPImageAttributes.Create;
    Atributos.SetWrapMode(WrapModeTileFlipXY);
    if Graficos.DrawImage(Figura, MakeRect(Single(PixelX(AX)), Single(PixelY(AY)),
      Single(ALargura * FEscalaX), Single(AAltura * FEscalaY)), 0, 0, AImagem.Largura,
      AImagem.Altura, UnitPixel, Atributos) <> Ok then
      raise ERemalina.Create('Não foi possível desenhar a imagem.');
  finally
    Atributos.Free;
    Graficos.Free;
    Figura.Free;
  end;
end;

/// O desenho comum à tela e à impressora, recortado na página.
procedure Desenhar(ADC: HDC; ADocumento: TDocumento; AIndice, AEsquerda, ATopo: Integer;
  APontoX, APontoY: Double; ANaTela: Boolean);
var
  Geometria: TGeometria;
  Largura, Altura, Estado: Integer;
  Pintor: TPintorGDI;
  Qualidade: Byte;
begin
  Geometria := CalcularGeometria(ADocumento.Configuracao);
  Largura := Max(1, Round(Geometria.LarguraPagina * APontoX));
  Altura := Max(1, Round(Geometria.AlturaPagina * APontoY));
  if ANaTela then
    Qualidade := CLEARTYPE_QUALITY
  else
    Qualidade := DEFAULT_QUALITY;

  Pintor := nil;
  Estado := SaveDC(ADC);
  try
    IntersectClipRect(ADC, AEsquerda, ATopo, AEsquerda + Largura, ATopo + Altura);
    Pintor := TPintorGDI.Create(ADC, AEsquerda + Geometria.MargemEsquerda * APontoX,
      ATopo + Geometria.MargemSuperior * APontoY, Geometria.Escala * APontoX,
      Geometria.Escala * APontoY, Qualidade);
    if ANaTela then
      Pintor.Retangulo(AEsquerda, ATopo, AEsquerda + Largura, ATopo + Altura, corBranco);
    DesenharPagina(ADocumento.Paginas[AIndice], ADocumento.Configuracao, Geometria, AIndice + 1,
      ADocumento.Paginas.Count, Pintor);
  finally
    Pintor.Free;
    RestoreDC(ADC, Estado);
  end;
end;

procedure DesenharPaginaGDI(ADC: HDC; ADocumento: TDocumento; AIndice, AEsquerda, ATopo: Integer;
  APixelsPorPonto: Double);
begin
  Desenhar(ADC, ADocumento, AIndice, AEsquerda, ATopo, APixelsPorPonto, APixelsPorPonto, True);
end;

procedure DesenharPaginaNaImpressora(ADC: HDC; ADocumento: TDocumento;
  AIndice, AEsquerda, ATopo: Integer; APixelsPorPontoX, APixelsPorPontoY: Double);
begin
  Desenhar(ADC, ADocumento, AIndice, AEsquerda, ATopo, APixelsPorPontoX, APixelsPorPontoY, False);
end;

end.
