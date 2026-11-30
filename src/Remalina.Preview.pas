/// Pré-visualização do relatório na tela, com zoom, navegação e gravação em PDF.
/// É a única parte da biblioteca que usa a VCL: só quem coloca esta unit no uses a liga
/// ao programa. A janela é criada por código; não há pacote nem componente para instalar.
/// Nada é impresso.
unit Remalina.Preview;

interface

uses
  Winapi.Windows, Winapi.Messages,
  System.SysUtils, System.Classes, System.Types, System.Math,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Dialogs,
  Remalina.Documento, Remalina.Relatorio, Remalina.Preview.Calculos, Remalina.Preview.Imagens;

/// Finaliza o relatório, abre a pré-visualização e espera a janela ser fechada.
procedure PreVisualizar(ARelatorio: TRemalina); overload;
/// O mesmo para um documento já montado.
procedure PreVisualizar(ADocumento: TDocumento); overload;

type
  /// Área que mostra uma página, com barras de rolagem.
  TVisorPagina = class(TCustomControl)
  private
    FDocumento: TDocumento;
    FGeometria: TGeometria;
    FNavegacao: TNavegacao;
    FModo: TModoZoom;
    FZoom: Double;
    FRolagem: TRolagem;
    FRolagemX: Integer;
    FRolagemY: Integer;
    FTamanhoPagina: TSize;
    FPontosPorPolegada: Integer;
    FImagem: TBitmap;
    FReorganizando: Boolean;
    FAoMudar: TNotifyEvent;
    function Pixels(AValor: Integer): Integer;
    function Margem: Integer;
    function Passo: Integer;
    function LarguraConteudo: Integer;
    function AlturaConteudo: Integer;
    procedure Reorganizar(AManterCentro: Boolean);
    procedure AtualizarBarra(ABarra, APosicao, AArea, AConteudo: Integer);
    procedure TratarBarra(ABarra: Integer; var AMensagem: TWMScroll);
    procedure PaginaMudou;
    procedure Mudou;
    procedure WMGetDlgCode(var AMensagem: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure WMEraseBkgnd(var AMensagem: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMHScroll(var AMensagem: TWMHScroll); message WM_HSCROLL;
    procedure WMVScroll(var AMensagem: TWMVScroll); message WM_VSCROLL;
  protected
    procedure CreateWnd; override;
    procedure Resize; override;
    procedure Paint; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    /// O documento precisa ter ao menos uma página e existir enquanto o visor existir.
    constructor CreateParaDocumento(AOwner: TComponent; ADocumento: TDocumento);
    destructor Destroy; override;
    procedure IrParaPagina(APagina: Integer);
    procedure PrimeiraPagina;
    procedure PaginaAnterior;
    procedure ProximaPagina;
    procedure UltimaPagina;
    procedure AumentarZoom;
    procedure DiminuirZoom;
    /// 1 é o tamanho real (100%).
    procedure DefinirZoom(AZoom: Double);
    procedure AjustarLargura;
    procedure AjustarPagina;
    /// Desloca a página em pixels. Indica se havia para onde rolar.
    function Rolar(AHorizontal, AVertical: Integer): Boolean;
    property Navegacao: TNavegacao read FNavegacao;
    property Zoom: Double read FZoom;
    property ModoZoom: TModoZoom read FModo;
    /// Chamado quando a página ou o zoom mudam.
    property AoMudar: TNotifyEvent read FAoMudar write FAoMudar;
  end;

  /// A janela completa. Para o uso comum, chame PreVisualizar.
  TJanelaPreVisualizacao = class(TForm)
  private
    FDocumento: TDocumento;
    FBarra: TPanel;
    FVisor: TVisorPagina;
    FPrimeira: TButton;
    FAnterior: TButton;
    FProxima: TButton;
    FUltima: TButton;
    FNumero: TEdit;
    FTotal: TLabel;
    FMenos: TButton;
    FMais: TButton;
    FPercentual: TLabel;
    FSalvar: TButton;
    FIcones: TImageList;
    FProximaPosicao: Integer;
    FGiroAcumulado: Integer;
    function Pixels(AValor: Integer): Integer;
    /// Sem ATitulo, o botão mostra só o ícone, centralizado.
    function NovoBotao(const ATitulo, ADica: string; ALargura: Integer;
      AIcone: TImagemDoBotao; AAoClicar: TNotifyEvent): TButton;
    function NovoRotulo(const ATitulo: string; ALargura: Integer): TLabel;
    procedure Separar;
    procedure CriarBarra;
    procedure Atualizar(Sender: TObject);
    procedure FocarVisor;
    procedure AplicarNumero;
    procedure NumeroTecla(Sender: TObject; var Key: Char);
    procedure NumeroSaiu(Sender: TObject);
    procedure ClicarPrimeira(Sender: TObject);
    procedure ClicarAnterior(Sender: TObject);
    procedure ClicarProxima(Sender: TObject);
    procedure ClicarUltima(Sender: TObject);
    procedure ClicarMenos(Sender: TObject);
    procedure ClicarMais(Sender: TObject);
    procedure ClicarTamanhoReal(Sender: TObject);
    procedure ClicarLargura(Sender: TObject);
    procedure ClicarPaginaInteira(Sender: TObject);
    procedure ClicarSalvar(Sender: TObject);
  protected
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
  public
    /// O documento precisa ter ao menos uma página e existir enquanto a janela existir.
    constructor CreateParaDocumento(AOwner: TComponent; ADocumento: TDocumento);
    /// Abre o diálogo para escolher o arquivo e grava o PDF.
    procedure SalvarComo;
    property Visor: TVisorPagina read FVisor;
  end;

implementation

uses
  Remalina.Desenho, Remalina.Saida.GDI, Remalina.Saida.PDF;

const
  CorDeFundo = TColor($00989898);
  CorDaSombra = TColor($00606060);

procedure PreVisualizar(ADocumento: TDocumento);
var
  Janela: TJanelaPreVisualizacao;
begin
  Janela := TJanelaPreVisualizacao.CreateParaDocumento(nil, ADocumento);
  try
    Janela.ShowModal;
  finally
    Janela.Free;
  end;
end;

procedure PreVisualizar(ARelatorio: TRemalina);
begin
  // Como na exportação: o rodapé da última página precisa ser desenhado.
  ARelatorio.Finalizar;
  PreVisualizar(ARelatorio.Documento);
end;

{ TVisorPagina }

constructor TVisorPagina.CreateParaDocumento(AOwner: TComponent; ADocumento: TDocumento);
begin
  ADocumento.ExigirPaginas;
  inherited Create(AOwner);
  FDocumento := ADocumento;
  FGeometria := CalcularGeometria(ADocumento.Configuracao);
  FNavegacao := TNavegacao.Criar(ADocumento.Paginas.Count);
  FModo := zmPaginaInteira;
  FZoom := 1;
  FPontosPorPolegada := Screen.PixelsPerInch;
  FImagem := TBitmap.Create;
  ControlStyle := ControlStyle + [csOpaque];
  TabStop := True;
end;

destructor TVisorPagina.Destroy;
begin
  FImagem.Free;
  inherited;
end;

function TVisorPagina.Pixels(AValor: Integer): Integer;
begin
  Result := MulDiv(AValor, FPontosPorPolegada, 96);
end;

function TVisorPagina.Margem: Integer;
begin
  Result := Pixels(12);
end;

function TVisorPagina.Passo: Integer;
begin
  Result := Pixels(40);
end;

function TVisorPagina.LarguraConteudo: Integer;
begin
  Result := FTamanhoPagina.cx + 2 * Margem;
end;

function TVisorPagina.AlturaConteudo: Integer;
begin
  Result := FTamanhoPagina.cy + 2 * Margem;
end;

procedure TVisorPagina.CreateWnd;
begin
  inherited;
  Reorganizar(False);
end;

procedure TVisorPagina.Resize;
begin
  inherited;
  Reorganizar(False);
end;

procedure TVisorPagina.Reorganizar(AManterCentro: Boolean);
var
  Anterior: TRolagem;
  LarguraAnterior, AlturaAnterior, BarraVertical, BarraHorizontal: Integer;
begin
  // Mostrar ou esconder barras dispara Resize de novo.
  if FReorganizando or not HandleAllocated then
    Exit;
  FReorganizando := True;
  try
    BarraVertical := GetSystemMetrics(SM_CXVSCROLL);
    BarraHorizontal := GetSystemMetrics(SM_CYHSCROLL);
    Anterior := FRolagem;
    LarguraAnterior := LarguraConteudo;
    AlturaAnterior := AlturaConteudo;

    // As contas usam Width e Height, que não mudam com as barras de rolagem.
    if FModo <> zmPercentual then
      FZoom := ZoomAjustado(FModo, FGeometria, FPontosPorPolegada, Width, Height, Margem,
        BarraVertical);
    FTamanhoPagina := PaginaEmPixels(FGeometria, PixelsPorPonto(FZoom, FPontosPorPolegada));
    FRolagem := CalcularRolagem(LarguraConteudo, AlturaConteudo, Width, Height, BarraVertical,
      BarraHorizontal);

    if AManterCentro then
    begin
      FRolagemX := RolagemMantendoCentro(FRolagemX, Anterior.LarguraArea, LarguraAnterior,
        FRolagem.LarguraArea, LarguraConteudo);
      // Quem via a página inteira e amplia começa a leitura pelo topo.
      FRolagemY := RolagemMantendoCentro(FRolagemY, Anterior.AlturaArea, AlturaAnterior,
        FRolagem.AlturaArea, AlturaConteudo, True);
    end
    else
    begin
      FRolagemX := LimitarRolagem(FRolagemX, FRolagem.LarguraArea, LarguraConteudo);
      FRolagemY := LimitarRolagem(FRolagemY, FRolagem.AlturaArea, AlturaConteudo);
    end;

    ShowScrollBar(Handle, SB_HORZ, FRolagem.Horizontal);
    ShowScrollBar(Handle, SB_VERT, FRolagem.Vertical);
    if FRolagem.Horizontal then
      AtualizarBarra(SB_HORZ, FRolagemX, FRolagem.LarguraArea, LarguraConteudo);
    if FRolagem.Vertical then
      AtualizarBarra(SB_VERT, FRolagemY, FRolagem.AlturaArea, AlturaConteudo);
  finally
    FReorganizando := False;
  end;
  Invalidate;
  Mudou;
end;

procedure TVisorPagina.AtualizarBarra(ABarra, APosicao, AArea, AConteudo: Integer);
var
  Dados: TScrollInfo;
begin
  FillChar(Dados, SizeOf(Dados), 0);
  Dados.cbSize := SizeOf(Dados);
  Dados.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
  Dados.nMax := AConteudo - 1;
  Dados.nPage := AArea;
  Dados.nPos := APosicao;
  SetScrollInfo(Handle, ABarra, Dados, True);
end;

function TVisorPagina.Rolar(AHorizontal, AVertical: Integer): Boolean;
var
  NovoX, NovoY: Integer;
begin
  NovoX := LimitarRolagem(FRolagemX + AHorizontal, FRolagem.LarguraArea, LarguraConteudo);
  NovoY := LimitarRolagem(FRolagemY + AVertical, FRolagem.AlturaArea, AlturaConteudo);
  Result := (NovoX <> FRolagemX) or (NovoY <> FRolagemY);
  if not Result then
    Exit;
  FRolagemX := NovoX;
  FRolagemY := NovoY;
  if HandleAllocated then
  begin
    if FRolagem.Horizontal then
      AtualizarBarra(SB_HORZ, FRolagemX, FRolagem.LarguraArea, LarguraConteudo);
    if FRolagem.Vertical then
      AtualizarBarra(SB_VERT, FRolagemY, FRolagem.AlturaArea, AlturaConteudo);
    Invalidate;
  end;
end;

procedure TVisorPagina.TratarBarra(ABarra: Integer; var AMensagem: TWMScroll);
var
  Posicao, Area, Destino: Integer;
  Dados: TScrollInfo;
begin
  if ABarra = SB_HORZ then
  begin
    Posicao := FRolagemX;
    Area := FRolagem.LarguraArea;
  end
  else
  begin
    Posicao := FRolagemY;
    Area := FRolagem.AlturaArea;
  end;

  case AMensagem.ScrollCode of
    SB_LINEUP: Destino := Posicao - Passo;
    SB_LINEDOWN: Destino := Posicao + Passo;
    SB_PAGEUP: Destino := Posicao - Area;
    SB_PAGEDOWN: Destino := Posicao + Area;
    SB_TOP: Destino := 0;
    SB_BOTTOM: Destino := MaxInt div 2;
    SB_THUMBPOSITION, SB_THUMBTRACK:
      begin
        // A posição da mensagem tem só 16 bits; esta tem 32.
        FillChar(Dados, SizeOf(Dados), 0);
        Dados.cbSize := SizeOf(Dados);
        Dados.fMask := SIF_TRACKPOS;
        GetScrollInfo(Handle, ABarra, Dados);
        Destino := Dados.nTrackPos;
      end;
  else
    Exit;
  end;

  if ABarra = SB_HORZ then
    Rolar(Destino - Posicao, 0)
  else
    Rolar(0, Destino - Posicao);
end;

procedure TVisorPagina.WMHScroll(var AMensagem: TWMHScroll);
begin
  TratarBarra(SB_HORZ, AMensagem);
end;

procedure TVisorPagina.WMVScroll(var AMensagem: TWMVScroll);
begin
  TratarBarra(SB_VERT, AMensagem);
end;

procedure TVisorPagina.WMGetDlgCode(var AMensagem: TWMGetDlgCode);
begin
  // As setas rolam a página em vez de trocar o foco.
  AMensagem.Result := DLGC_WANTARROWS;
end;

procedure TVisorPagina.WMEraseBkgnd(var AMensagem: TWMEraseBkgnd);
begin
  // O fundo é pintado junto com a página, sem piscar.
  AMensagem.Result := 1;
end;

procedure TVisorPagina.Paint;
var
  Tela: TCanvas;
  X, Y, Sombra: Integer;
begin
  if (ClientWidth <= 0) or (ClientHeight <= 0) then
    Exit;
  FImagem.SetSize(ClientWidth, ClientHeight);
  Tela := FImagem.Canvas;
  Tela.Brush.Color := CorDeFundo;
  Tela.FillRect(ClientRect);

  X := PosicaoDaPagina(FTamanhoPagina.cx, FRolagem.LarguraArea, Margem, FRolagemX);
  Y := PosicaoDaPagina(FTamanhoPagina.cy, FRolagem.AlturaArea, Margem, FRolagemY);
  Sombra := Pixels(3);
  Tela.Brush.Color := CorDaSombra;
  Tela.FillRect(Rect(X + Sombra, Y + Sombra, X + FTamanhoPagina.cx + Sombra,
    Y + FTamanhoPagina.cy + Sombra));
  DesenharPaginaGDI(Tela.Handle, FDocumento, FNavegacao.Pagina - 1, X, Y,
    PixelsPorPonto(FZoom, FPontosPorPolegada));

  Canvas.Draw(0, 0, FImagem);
end;

procedure TVisorPagina.KeyDown(var Key: Word; Shift: TShiftState);
var
  Tela: Integer;
begin
  inherited;
  // Sobra uma faixa da tela anterior para o leitor não se perder.
  Tela := Max(Passo, FRolagem.AlturaArea - Passo);
  case Key of
    VK_UP: Rolar(0, -Passo);
    VK_DOWN: Rolar(0, Passo);
    VK_LEFT: Rolar(-Passo, 0);
    VK_RIGHT: Rolar(Passo, 0);
    VK_PRIOR:
      if not Rolar(0, -Tela) and FNavegacao.PodeVoltar then
      begin
        PaginaAnterior;
        // Quem está voltando continua pelo fim da página anterior.
        Rolar(0, AlturaConteudo);
      end;
    VK_NEXT:
      if not Rolar(0, Tela) then
        ProximaPagina;
    VK_HOME: PrimeiraPagina;
    VK_END: UltimaPagina;
  else
    Exit;
  end;
  Key := 0;
end;

procedure TVisorPagina.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if CanFocus then
    SetFocus;
  inherited;
end;

procedure TVisorPagina.PaginaMudou;
begin
  // A página nova começa pelo topo.
  FRolagemY := 0;
  if HandleAllocated and FRolagem.Vertical then
    AtualizarBarra(SB_VERT, FRolagemY, FRolagem.AlturaArea, AlturaConteudo);
  Invalidate;
  Mudou;
end;

procedure TVisorPagina.Mudou;
begin
  if Assigned(FAoMudar) then
    FAoMudar(Self);
end;

procedure TVisorPagina.IrParaPagina(APagina: Integer);
begin
  if FNavegacao.IrPara(APagina) then
    PaginaMudou;
end;

procedure TVisorPagina.PrimeiraPagina;
begin
  IrParaPagina(1);
end;

procedure TVisorPagina.PaginaAnterior;
begin
  IrParaPagina(FNavegacao.Pagina - 1);
end;

procedure TVisorPagina.ProximaPagina;
begin
  IrParaPagina(FNavegacao.Pagina + 1);
end;

procedure TVisorPagina.UltimaPagina;
begin
  IrParaPagina(FNavegacao.Total);
end;

procedure TVisorPagina.DefinirZoom(AZoom: Double);
begin
  FModo := zmPercentual;
  FZoom := LimitarZoom(AZoom);
  Reorganizar(True);
end;

procedure TVisorPagina.AumentarZoom;
begin
  if ZoomAcima(FZoom) > FZoom then
    DefinirZoom(ZoomAcima(FZoom));
end;

procedure TVisorPagina.DiminuirZoom;
begin
  if ZoomAbaixo(FZoom) < FZoom then
    DefinirZoom(ZoomAbaixo(FZoom));
end;

procedure TVisorPagina.AjustarLargura;
begin
  FModo := zmLarguraPagina;
  Reorganizar(True);
end;

procedure TVisorPagina.AjustarPagina;
begin
  FModo := zmPaginaInteira;
  Reorganizar(True);
end;

{ TJanelaPreVisualizacao }

constructor TJanelaPreVisualizacao.CreateParaDocumento(AOwner: TComponent;
  ADocumento: TDocumento);
begin
  ADocumento.ExigirPaginas;
  // CreateNew: a janela não tem arquivo .dfm.
  inherited CreateNew(AOwner);
  FDocumento := ADocumento;

  Caption := 'Pré-visualização';
  if ADocumento.Titulo <> '' then
    Caption := Caption + ' - ' + ADocumento.Titulo;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  KeyPreview := True;
  Position := poScreenCenter;

  CriarBarra;

  FVisor := TVisorPagina.CreateParaDocumento(Self, ADocumento);
  FVisor.Parent := Self;
  FVisor.Align := alClient;
  FVisor.AoMudar := Atualizar;

  // A barra de botões precisa caber inteira.
  Constraints.MinWidth := FProximaPosicao + (Width - ClientWidth);
  Constraints.MinHeight := Pixels(320);
  Width := Max(Constraints.MinWidth, Min(Pixels(1000), Screen.WorkAreaWidth));
  Height := Max(Constraints.MinHeight, Min(Pixels(760), Screen.WorkAreaHeight));

  ActiveControl := FVisor;
  Atualizar(nil);
end;

function TJanelaPreVisualizacao.Pixels(AValor: Integer): Integer;
begin
  Result := MulDiv(AValor, Screen.PixelsPerInch, 96);
end;

function TJanelaPreVisualizacao.NovoBotao(const ATitulo, ADica: string; ALargura: Integer;
  AIcone: TImagemDoBotao; AAoClicar: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := FBarra;
  Result.SetBounds(FProximaPosicao, Pixels(6), Pixels(ALargura), Pixels(27));
  Result.Caption := ATitulo;
  Result.Images := FIcones;
  Result.ImageIndex := Ord(AIcone);
  if ATitulo = '' then
    Result.ImageAlignment := iaCenter
  else
    Result.ImageAlignment := iaLeft;
  Result.Hint := ADica;
  Result.ShowHint := True;
  Result.OnClick := AAoClicar;
  Inc(FProximaPosicao, Result.Width + Pixels(2));
end;

function TJanelaPreVisualizacao.NovoRotulo(const ATitulo: string; ALargura: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := FBarra;
  Result.AutoSize := False;
  Result.Alignment := taCenter;
  Result.Layout := tlCenter;
  Result.SetBounds(FProximaPosicao, Pixels(6), Pixels(ALargura), Pixels(27));
  Result.Caption := ATitulo;
  Inc(FProximaPosicao, Result.Width + Pixels(2));
end;

procedure TJanelaPreVisualizacao.Separar;
begin
  Inc(FProximaPosicao, Pixels(14));
end;

procedure TJanelaPreVisualizacao.CriarBarra;
begin
  FBarra := TPanel.Create(Self);
  FBarra.Parent := Self;
  FBarra.Align := alTop;
  FBarra.Height := Pixels(39);
  FBarra.BevelOuter := bvNone;
  FIcones := CriarIconesDosBotoes(Self);

  FProximaPosicao := Pixels(8);
  FPrimeira := NovoBotao('', 'Primeira página (Home)', 32, imPrimeira, ClicarPrimeira);
  FAnterior := NovoBotao('', 'Página anterior (Ctrl+Page Up)', 32, imAnterior, ClicarAnterior);
  NovoRotulo('Página', 48);
  FNumero := TEdit.Create(Self);
  FNumero.Parent := FBarra;
  FNumero.SetBounds(FProximaPosicao, Pixels(8), Pixels(48), Pixels(23));
  FNumero.Alignment := taCenter;
  FNumero.NumbersOnly := True;
  FNumero.Hint := 'Ir para a página: digite o número e tecle Enter';
  FNumero.ShowHint := True;
  FNumero.OnKeyPress := NumeroTecla;
  FNumero.OnExit := NumeroSaiu;
  Inc(FProximaPosicao, FNumero.Width + Pixels(2));
  FTotal := NovoRotulo('', 52);
  FProxima := NovoBotao('', 'Próxima página (Ctrl+Page Down)', 32, imProxima, ClicarProxima);
  FUltima := NovoBotao('', 'Última página (End)', 32, imUltima, ClicarUltima);

  Separar;
  FMenos := NovoBotao('', 'Diminuir o zoom (Ctrl+menos)', 32, imMenos, ClicarMenos);
  FPercentual := NovoRotulo('', 48);
  FMais := NovoBotao('', 'Aumentar o zoom (Ctrl+mais)', 32, imMais, ClicarMais);
  NovoBotao('100%', 'Tamanho real (Ctrl+1)', 66, imTamanhoReal, ClicarTamanhoReal);
  NovoBotao('Largura', 'Ajustar à largura da página (Ctrl+2)', 86, imLargura, ClicarLargura);
  NovoBotao('Página inteira', 'Mostrar a página inteira (Ctrl+0)', 116, imPaginaInteira,
    ClicarPaginaInteira);

  Separar;
  FSalvar := NovoBotao('Salvar PDF...', 'Salvar em PDF (Ctrl+S)', 118, imSalvar, ClicarSalvar);
  Inc(FProximaPosicao, Pixels(6));
end;

procedure TJanelaPreVisualizacao.Atualizar(Sender: TObject);
var
  Navegacao: TNavegacao;
begin
  if FVisor = nil then
    Exit;
  Navegacao := FVisor.Navegacao;
  FNumero.Text := IntToStr(Navegacao.Pagina);
  FTotal.Caption := 'de ' + IntToStr(Navegacao.Total);
  FPrimeira.Enabled := Navegacao.PodeVoltar;
  FAnterior.Enabled := Navegacao.PodeVoltar;
  FProxima.Enabled := Navegacao.PodeAvancar;
  FUltima.Enabled := Navegacao.PodeAvancar;
  FPercentual.Caption := IntToStr(Round(FVisor.Zoom * 100)) + '%';
  FMenos.Enabled := ZoomAbaixo(FVisor.Zoom) < FVisor.Zoom;
  FMais.Enabled := ZoomAcima(FVisor.Zoom) > FVisor.Zoom;
end;

procedure TJanelaPreVisualizacao.FocarVisor;
begin
  if FVisor.CanFocus then
    FVisor.SetFocus;
end;

procedure TJanelaPreVisualizacao.AplicarNumero;
var
  Navegacao: TNavegacao;
begin
  // A cópia só interpreta o texto; quem muda de página é o visor.
  Navegacao := FVisor.Navegacao;
  if Navegacao.IrParaTexto(FNumero.Text) then
    FVisor.IrParaPagina(Navegacao.Pagina);
  // Mostra o número que valeu, mesmo se o digitado estava fora do intervalo.
  FNumero.Text := IntToStr(FVisor.Navegacao.Pagina);
end;

procedure TJanelaPreVisualizacao.NumeroTecla(Sender: TObject; var Key: Char);
begin
  if Key = #13 then
  begin
    Key := #0;
    AplicarNumero;
    FNumero.SelectAll;
  end;
end;

procedure TJanelaPreVisualizacao.NumeroSaiu(Sender: TObject);
begin
  AplicarNumero;
end;

procedure TJanelaPreVisualizacao.ClicarPrimeira(Sender: TObject);
begin
  FVisor.PrimeiraPagina;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarAnterior(Sender: TObject);
begin
  FVisor.PaginaAnterior;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarProxima(Sender: TObject);
begin
  FVisor.ProximaPagina;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarUltima(Sender: TObject);
begin
  FVisor.UltimaPagina;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarMenos(Sender: TObject);
begin
  FVisor.DiminuirZoom;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarMais(Sender: TObject);
begin
  FVisor.AumentarZoom;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarTamanhoReal(Sender: TObject);
begin
  FVisor.DefinirZoom(1);
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarLargura(Sender: TObject);
begin
  FVisor.AjustarLargura;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarPaginaInteira(Sender: TObject);
begin
  FVisor.AjustarPagina;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.ClicarSalvar(Sender: TObject);
begin
  SalvarComo;
  FocarVisor;
end;

procedure TJanelaPreVisualizacao.SalvarComo;
var
  Dialogo: TSaveDialog;
  Exportador: TExportadorPDF;
begin
  Dialogo := TSaveDialog.Create(nil);
  try
    Dialogo.Title := 'Salvar em PDF';
    Dialogo.Filter := 'Arquivo PDF (*.pdf)|*.pdf';
    Dialogo.DefaultExt := 'pdf';
    Dialogo.FileName := NomeDeArquivoSugerido(FDocumento.Titulo);
    Dialogo.Options := Dialogo.Options + [ofOverwritePrompt, ofPathMustExist];
    if not Dialogo.Execute(Handle) then
      Exit;
    Exportador := TExportadorPDF.Create;
    try
      Exportador.SalvarEmArquivo(FDocumento, Dialogo.FileName);
    finally
      Exportador.Free;
    end;
  finally
    Dialogo.Free;
  end;
end;

procedure TJanelaPreVisualizacao.KeyDown(var Key: Word; Shift: TShiftState);
const
  // Teclas "mais" e "menos" do teclado principal.
  TeclaMais = $BB;
  TeclaMenos = $BD;
begin
  inherited;
  if (Key = VK_ESCAPE) and (Shift = []) then
  begin
    Key := 0;
    Close;
    Exit;
  end;
  // Alt Gr chega como Ctrl+Alt e não é atalho.
  if not (ssCtrl in Shift) or (ssAlt in Shift) then
    Exit;
  case Key of
    VK_ADD, TeclaMais: FVisor.AumentarZoom;
    VK_SUBTRACT, TeclaMenos: FVisor.DiminuirZoom;
    Ord('0'), VK_NUMPAD0: FVisor.AjustarPagina;
    Ord('1'), VK_NUMPAD1: FVisor.DefinirZoom(1);
    Ord('2'), VK_NUMPAD2: FVisor.AjustarLargura;
    Ord('S'): SalvarComo;
    VK_PRIOR: FVisor.PaginaAnterior;
    VK_NEXT: FVisor.ProximaPagina;
  else
    Exit;
  end;
  Key := 0;
end;

function TJanelaPreVisualizacao.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  Distancia: Integer;
begin
  Result := True;
  if ssCtrl in Shift then
  begin
    // Alguns dispositivos mandam o giro em pedaços.
    Inc(FGiroAcumulado, WheelDelta);
    if Abs(FGiroAcumulado) < WHEEL_DELTA then
      Exit;
    if FGiroAcumulado > 0 then
      FVisor.AumentarZoom
    else
      FVisor.DiminuirZoom;
    FGiroAcumulado := 0;
    Exit;
  end;
  // Um clique da roda anda 120 pixels (a 96 pontos por polegada).
  Distancia := -MulDiv(WheelDelta, Pixels(120), WHEEL_DELTA);
  if ssShift in Shift then
    FVisor.Rolar(Distancia, 0)
  else
    FVisor.Rolar(0, Distancia);
end;

end.
