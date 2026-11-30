/// Regras de desenho comuns ao PDF e à tela, e o desenho em pixels (sem janela).
unit Testes.Desenho;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types,
  Vcl.Graphics,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho, Remalina.Relatorio,
  Remalina.Saida.GDI, Remalina.Imagem;

type
  [TestFixture]
  TTestesDesenho = class
  private
    FRel: TRemalina;
    function Operacoes(APagina: Integer = 1): string;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure FundosVemAntesDeTudo;
    [Test] procedure LinhaPassaNoCentroDasCelulas;
    [Test] procedure TracoDuploAfastaNaDirecaoCerta;
    [Test] procedure CaixaDuplaSaoDoisContornos;
    [Test] procedure TextoRecebeAvancoTamanhoELinhaDeBase;
    [Test] procedure SublinhadoEUmPreenchimentoDepoisDoTexto;
    [Test] procedure MarcasSaoResolvidasPorPagina;
    [Test] procedure CaracteresSeguemAWinAnsi;
    [Test] procedure PaginaEmPixelsAcompanhaOZoom;
  end;

  /// Desenha em um bitmap na memória, como a pré-visualização faz.
  [TestFixture]
  TTestesGDI = class
  private
    FRel: TRemalina;
    FImagem: Vcl.Graphics.TBitmap;
    procedure Desenhar(APixelsPorPonto: Double; APagina: Integer = 1);
    function Cor(AX, AY: Integer): TColor;
    /// Menor retângulo com pixels diferentes do papel branco.
    function Tinta: TRect;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure PapelEBrancoENadaSaiDaPagina;
    [Test] procedure FundoCobreAsCelulasInteiras;
    [Test] procedure LinhaCaiNoCentroDaCelula;
    [Test] procedure TracoDuploSaoDuasLinhas;
    [Test] procedure TracoDuploContinuaDuploComZoomBaixo;
    [Test] procedure CaixaFechaOsCantos;
    [Test] procedure LinhaDeUmaColunaNaoAparece;
    [Test] procedure TextoFicaNasCelulasDele;
    [Test] procedure TextoExpandidoOcupaODobro;
    [Test] procedure SublinhadoNaoSomeComZoomPequeno;
    [Test] procedure EmA4OConteudoERedimensionadoECentralizado;
    [Test] procedure ContextoVoltaAoQueEra;
  end;

implementation

type
  /// Anota o que foi pedido ao pintor.
  TPintorRegistro = class(TPintor)
  private
    FLinhas: TStringList;
    class function N(AValor: Double): string;
    class function Hex(ACor: TCor): string;
  public
    constructor Create(ALinhas: TStringList);
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); override;
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); override;
    procedure Segmento(AX1, AY1, AX2, AY2: Double); override;
    procedure Contorno(AX, AY, ALargura, AAltura: Double); override;
    procedure Escrever(const ATexto: TTextoDesenhado); override;
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); override;
  end;

constructor TPintorRegistro.Create(ALinhas: TStringList);
begin
  inherited Create;
  FLinhas := ALinhas;
end;

class function TPintorRegistro.N(AValor: Double): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DecimalSeparator := '.';
  Result := FormatFloat('0.###', AValor, Formato);
end;

class function TPintorRegistro.Hex(ACor: TCor): string;
begin
  Result := IntToHex(Cardinal(ACor), 6);
end;

procedure TPintorRegistro.Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor);
begin
  FLinhas.Add(Format('fundo %s %s %s %s %s', [N(AX), N(AY), N(ALargura), N(AAltura), Hex(ACor)]));
end;

procedure TPintorRegistro.PrepararTraco(AEspessura: Double; ACor: TCor);
begin
  FLinhas.Add(Format('traco %s %s', [N(AEspessura), Hex(ACor)]));
end;

procedure TPintorRegistro.Segmento(AX1, AY1, AX2, AY2: Double);
begin
  FLinhas.Add(Format('linha %s %s %s %s', [N(AX1), N(AY1), N(AX2), N(AY2)]));
end;

procedure TPintorRegistro.Contorno(AX, AY, ALargura, AAltura: Double);
begin
  FLinhas.Add(Format('caixa %s %s %s %s', [N(AX), N(AY), N(ALargura), N(AAltura)]));
end;

procedure TPintorRegistro.Escrever(const ATexto: TTextoDesenhado);
begin
  FLinhas.Add(Format('texto "%s" %s %s %s %s', [ATexto.Texto, N(ATexto.X), N(ATexto.LinhaBase),
    N(ATexto.Tamanho), N(ATexto.Avanco)]));
end;

procedure TPintorRegistro.Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double);
begin
  FLinhas.Add(Format('imagem %s %s %s %s', [N(AX), N(AY), N(ALargura), N(AAltura)]));
end;

{ TTestesDesenho }

procedure TTestesDesenho.Preparar;
begin
  FRel := TRemalina.Create;
end;

procedure TTestesDesenho.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesDesenho.Operacoes(APagina: Integer): string;
var
  Linhas: TStringList;
  Pintor: TPintorRegistro;
begin
  Pintor := nil;
  Linhas := TStringList.Create;
  try
    Pintor := TPintorRegistro.Create(Linhas);
    DesenharPagina(FRel.Documento.Paginas[APagina - 1], FRel.Documento.Configuracao,
      CalcularGeometria(FRel.Documento.Configuracao), APagina, FRel.Documento.Paginas.Count,
      Pintor);
    Result := string.Join('|', Linhas.ToStringArray);
  finally
    Pintor.Free;
    Linhas.Free;
  end;
end;

procedure TTestesDesenho.FundosVemAntesDeTudo;
var
  Saida: string;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'x');
  FRel.Preencher(2, 3, 2, 4, corCinzaClaro);
  Saida := Operacoes;
  // Colunas de 7,2 e linhas de 12 pontos.
  Assert.StartsWith('fundo 14.4 12 14.4 12 E8E8E8|texto "x"', Saida);
end;

procedure TTestesDesenho.LinhaPassaNoCentroDasCelulas;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(2, 1, 10, trSimples, corAzul);
  Assert.AreEqual('traco 0.6 0033A0|linha 3.6 18 68.4 18', Operacoes);
end;

procedure TTestesDesenho.TracoDuploAfastaNaDirecaoCerta;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(1, 1, 2, trDuplo);
  FRel.LinhaVertical(1, 1, 2, trDuplo);
  Assert.AreEqual('traco 0.6 000000|linha 3.6 5 10.8 5|linha 3.6 7 10.8 7|' +
    'traco 0.6 000000|linha 2.6 6 2.6 18|linha 4.6 6 4.6 18', Operacoes);
end;

procedure TTestesDesenho.CaixaDuplaSaoDoisContornos;
begin
  FRel.Iniciar;
  FRel.Caixa(1, 1, 3, 3, trDuplo);
  Assert.AreEqual('traco 0.6 000000|caixa 4.6 7 12.4 22|caixa 2.6 5 16.4 26', Operacoes);
end;

procedure TTestesDesenho.TextoRecebeAvancoTamanhoELinhaDeBase;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'a');
  FRel.Texto(2, 3, 'b', [esExpandido]);
  FRel.TextoDireita(3, 80, 'cd', [es20cpp]);
  Assert.AreEqual('texto "a" 0 9 11 7.2|texto "b" 14.4 21 11 14.4|' +
    'texto "cd" 568.8 33 11 3.6', Operacoes);
  // Com 8 linhas por polegada a linha tem 9 pontos e a fonte diminui.
  Limpar;
  Preparar;
  FRel.ConfigurarPagina(10, 20, cpp10, lpp8);
  FRel.Iniciar;
  FRel.Texto(2, 1, 'a');
  Assert.AreEqual('texto "a" 0 15.75 8.5 7.2', Operacoes);
end;

procedure TTestesDesenho.SublinhadoEUmPreenchimentoDepoisDoTexto;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'abc', [esSublinhado], corVermelho);
  Assert.AreEqual('texto "abc" 0 9 11 7.2|fundo 0 10.2 21.6 0.6 C00000', Operacoes);
end;

procedure TTestesDesenho.MarcasSaoResolvidasPorPagina;
begin
  FRel.Iniciar;
  FRel.TextoDireita(1, 10, '{pagina}/{paginas}');
  FRel.NovaPagina;
  FRel.TextoDireita(1, 10, '{pagina}/{paginas}');
  // "2/2" ocupa as colunas 8 a 10.
  Assert.AreEqual('texto "2/2" 50.4 9 11 7.2', Operacoes(2));
end;

procedure TTestesDesenho.CaracteresSeguemAWinAnsi;
var
  Fora: string;
begin
  Assert.AreEqual('Ação €', TextoVisivel('Ação €'));
  Assert.AreEqual('a b', TextoVisivel('a'#9'b'));
  Assert.AreEqual(#$2022, TextoVisivel(#127));
  // Fora da WinAnsi, a tela mostra o mesmo substituto que vai para o PDF.
  Fora := #$4E2D;
  Assert.AreEqual(TEncoding.ANSI.GetString(CodificarWinAnsi(Fora)), TextoVisivel(Fora));
  Assert.AreNotEqual(Fora, TextoVisivel(Fora));
end;

procedure TTestesDesenho.PaginaEmPixelsAcompanhaOZoom;
var
  Config: TConfiguracaoPagina;
  Tamanho: TSize;
begin
  Config := TConfiguracaoPagina.Padrao;
  Config.Papel := paA4;
  // A4 a 100% em uma tela de 96 pontos por polegada.
  Tamanho := PaginaEmPixels(CalcularGeometria(Config), 96 / 72);
  Assert.AreEqual<Integer>(794, Tamanho.cx);
  Assert.AreEqual<Integer>(1123, Tamanho.cy);
  Tamanho := PaginaEmPixels(CalcularGeometria(Config), 2 * 96 / 72);
  Assert.AreEqual<Integer>(1587, Tamanho.cx);
end;

{ TTestesGDI }

const
  /// Cor de fora da página, para flagrar desenho vazando.
  CorSentinela = clFuchsia;
  Borda = 10;

procedure TTestesGDI.Preparar;
begin
  FRel := TRemalina.Create;
  // Formulário pequeno: colunas de 7,2 e linhas de 12 pontos, margem de 18.
  FRel.ConfigurarPagina(5, 20);
  FImagem := Vcl.Graphics.TBitmap.Create;
  FImagem.PixelFormat := pf32bit;
end;

procedure TTestesGDI.Limpar;
begin
  FreeAndNil(FImagem);
  FreeAndNil(FRel);
end;

procedure TTestesGDI.Desenhar(APixelsPorPonto: Double; APagina: Integer);
var
  Tamanho: TSize;
begin
  Tamanho := PaginaEmPixels(CalcularGeometria(FRel.Documento.Configuracao), APixelsPorPonto);
  FImagem.SetSize(Tamanho.cx + 2 * Borda, Tamanho.cy + 2 * Borda);
  FImagem.Canvas.Brush.Color := CorSentinela;
  FImagem.Canvas.FillRect(Rect(0, 0, FImagem.Width, FImagem.Height));
  DesenharPaginaGDI(FImagem.Canvas.Handle, FRel.Documento, APagina - 1, Borda, Borda,
    APixelsPorPonto);
  GdiFlush;
end;

/// Coordenadas relativas ao canto da página.
function TTestesGDI.Cor(AX, AY: Integer): TColor;
begin
  Result := FImagem.Canvas.Pixels[AX + Borda, AY + Borda];
end;

function TTestesGDI.Tinta: TRect;
var
  X, Y: Integer;
  Linha: PCardinal;
begin
  Result := Rect(MaxInt, MaxInt, -1, -1);
  for Y := Borda to FImagem.Height - Borda - 1 do
  begin
    // Cada pixel ocupa 32 bits; o byte mais alto não importa.
    Linha := FImagem.ScanLine[Y];
    Inc(Linha, Borda);
    for X := 0 to FImagem.Width - 2 * Borda - 1 do
    begin
      if Linha^ and $00FFFFFF <> $00FFFFFF then
      begin
        if X < Result.Left then
          Result.Left := X;
        if Y - Borda < Result.Top then
          Result.Top := Y - Borda;
        if X + 1 > Result.Right then
          Result.Right := X + 1;
        Result.Bottom := Y - Borda + 1;
      end;
      Inc(Linha);
    end;
  end;
end;

procedure TTestesGDI.PapelEBrancoENadaSaiDaPagina;
begin
  FRel.Iniciar;
  // O total de páginas só é conhecido na saída: este texto passa da borda.
  FRel.Texto(3, 18, '{paginas} um texto que vai muito além da página', [esExpandido, esNegrito]);
  Desenhar(1);
  Assert.AreEqual<TColor>(clWhite, Cor(0, 0));
  Assert.AreEqual<TColor>(CorSentinela, Cor(-1, 0));
  Assert.AreEqual<TColor>(CorSentinela, Cor(FImagem.Width - 2 * Borda, 48));
  // O texto chegou até a borda direita do papel, e parou nela.
  Assert.IsTrue(Tinta.Right > FImagem.Width - 2 * Borda - 12);
end;

procedure TTestesGDI.FundoCobreAsCelulasInteiras;
var
  Area: TRect;
begin
  FRel.Iniciar;
  FRel.Preencher(2, 3, 3, 6, corAzul);
  // 10 pixels por ponto: coluna de 72 e linha de 120 pixels, margem de 180.
  Desenhar(10);
  Area := Tinta;
  Assert.AreEqual<Integer>(180 + 2 * 72, Area.Left);
  Assert.AreEqual<Integer>(180 + 6 * 72, Area.Right);
  Assert.AreEqual<Integer>(180 + 1 * 120, Area.Top);
  Assert.AreEqual<Integer>(180 + 3 * 120, Area.Bottom);
  // $0033A0 em $BBGGRR.
  Assert.AreEqual<TColor>(TColor($00A03300), Cor(Area.Left, Area.Top));
end;

procedure TTestesGDI.LinhaCaiNoCentroDaCelula;
var
  Area: TRect;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(2, 1, 10);
  Desenhar(10);
  Area := Tinta;
  // Centro da linha 2: 180 + 1,5 * 120. Espessura: 0,6 ponto = 6 pixels.
  Assert.AreEqual<Integer>(360 - 3, Area.Top);
  Assert.AreEqual<Integer>(360 + 3, Area.Bottom);
  Assert.AreEqual<Integer>(180 + 36 - 3, Area.Left);
  Assert.AreEqual<Integer>(180 + 684 + 3, Area.Right);
end;

procedure TTestesGDI.TracoDuploSaoDuasLinhas;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(2, 1, 10, trDuplo, corPreto);
  Desenhar(10);
  // Uma linha 10 pixels acima do centro, outra 10 abaixo, e papel no meio.
  Assert.AreEqual<TColor>(clBlack, Cor(300, 350));
  Assert.AreEqual<TColor>(clWhite, Cor(300, 360));
  Assert.AreEqual<TColor>(clBlack, Cor(300, 370));
end;

procedure TTestesGDI.TracoDuploContinuaDuploComZoomBaixo;
const
  Escalas: array[0..4] of Double = (0.55, 0.65, 0.7867, 0.9, 1.2);
var
  Escala: Double;
  Y, Faixas: Integer;
  Antes, Agora: Boolean;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(2, 1, 10, trDuplo, corPreto);
  for Escala in Escalas do
  begin
    Desenhar(Escala);
    // Descendo por uma coluna no meio da linha, o papel é cortado duas vezes.
    Faixas := 0;
    Antes := False;
    for Y := 0 to FImagem.Height - 2 * Borda - 1 do
    begin
      Agora := Cor(Round((18 + 36) * Escala), Y) <> clWhite;
      if Agora and not Antes then
        Inc(Faixas);
      Antes := Agora;
    end;
    Assert.AreEqual<Integer>(2, Faixas, FloatToStr(Escala));
  end;
end;

procedure TTestesGDI.CaixaFechaOsCantos;
var
  Area: TRect;
begin
  FRel.Iniciar;
  FRel.Caixa(1, 1, 3, 5);
  Desenhar(10);
  Area := Tinta;
  Assert.AreEqual<TColor>(clBlack, Cor(Area.Left, Area.Top));
  Assert.AreEqual<TColor>(clBlack, Cor(Area.Right - 1, Area.Top));
  Assert.AreEqual<TColor>(clBlack, Cor(Area.Left, Area.Bottom - 1));
  Assert.AreEqual<TColor>(clBlack, Cor(Area.Right - 1, Area.Bottom - 1));
  Assert.AreEqual<TColor>(clWhite, Cor((Area.Left + Area.Right) div 2,
    (Area.Top + Area.Bottom) div 2));
end;

procedure TTestesGDI.LinhaDeUmaColunaNaoAparece;
begin
  FRel.Iniciar;
  FRel.LinhaHorizontal(2, 4, 4);
  Desenhar(10);
  Assert.AreEqual<Integer>(-1, Tinta.Right);
end;

procedure TTestesGDI.TextoFicaNasCelulasDele;
var
  Area: TRect;
begin
  FRel.Iniciar;
  FRel.Texto(3, 5, 'HHHHHH');
  Desenhar(10);
  Area := Tinta;
  // Colunas 5 a 10 e linha 3, com folga de um pixel para a suavização.
  Assert.IsTrue((Area.Left >= 180 + 4 * 72 - 1) and (Area.Left < 180 + 5 * 72), 'esquerda');
  Assert.IsTrue((Area.Right <= 180 + 10 * 72 + 1) and (Area.Right > 180 + 9 * 72), 'direita');
  Assert.IsTrue(Area.Top >= 180 + 2 * 120, 'topo');
  // Sem pernas abaixo da linha de base, que fica a 75% da altura da linha.
  Assert.IsTrue(Abs(Area.Bottom - (180 + 2 * 120 + 90)) <= 2, 'linha de base');
end;

procedure TTestesGDI.TextoExpandidoOcupaODobro;
var
  Normal, Expandido: TRect;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'HHHHHHHH');
  Desenhar(10);
  Normal := Tinta;
  FRel.Iniciar;
  FRel.Texto(1, 1, 'HHHHHHHH', [esExpandido]);
  Desenhar(10);
  Expandido := Tinta;
  Assert.IsTrue(Abs(Expandido.Width / Normal.Width - 2) < 0.05,
    Format('%d e %d', [Normal.Width, Expandido.Width]));
  Assert.IsTrue(Abs(Expandido.Height - Normal.Height) <= 2, 'altura');
end;

procedure TTestesGDI.SublinhadoNaoSomeComZoomPequeno;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, '          ', [esSublinhado]);
  Desenhar(0.3);
  Assert.IsTrue(Tinta.Right > 0);
end;

procedure TTestesGDI.EmA4OConteudoERedimensionadoECentralizado;
var
  Geometria: TGeometria;
  Area: TRect;
begin
  FRel.ConfigurarPagina(66, 96, cpp10, lpp6, paA4);
  FRel.Iniciar;
  FRel.Preencher(1, 1, 66, 96, corPreto);
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  Assert.IsTrue(Geometria.Escala < 1);
  Desenhar(2);
  Area := Tinta;
  Assert.AreEqual<Integer>(Round(Geometria.MargemEsquerda * 2), Area.Left);
  Assert.AreEqual<Integer>(Round(Geometria.MargemSuperior * 2), Area.Top);
  Assert.AreEqual<Integer>(Round((Geometria.MargemEsquerda +
    96 * Geometria.LarguraColuna * Geometria.Escala) * 2), Area.Right);
end;

procedure TTestesGDI.ContextoVoltaAoQueEra;
var
  Tela: HDC;
  Transformacao: TXForm;
begin
  FRel.Iniciar;
  FRel.Texto(1, 1, 'x');
  Desenhar(3);
  Tela := FImagem.Canvas.Handle;
  Assert.AreEqual<Integer>(GM_COMPATIBLE, GetGraphicsMode(Tela));
  Assert.IsTrue(GetWorldTransform(Tela, Transformacao));
  Assert.IsTrue((Transformacao.eM11 = 1) and (Transformacao.eDx = 0), 'transformação');
  // Sem o recorte da página, volta a ser possível pintar fora dela.
  FImagem.Canvas.Brush.Color := clBlack;
  FImagem.Canvas.FillRect(Rect(0, 0, 5, 5));
  Assert.AreEqual<TColor>(clBlack, Cor(-Borda, -Borda));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesDesenho);
  TDUnitX.RegisterTestFixture(TTestesGDI);

end.
