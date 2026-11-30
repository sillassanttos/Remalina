/// Impressão pelo Windows: pelo driver, com o desenho igual ao da tela, ou enviando comandos
/// ESC/POS e ESC/P direto à fila da impressora. Usa a API do Windows, sem VCL.
///
/// Nada é impresso sozinho: só as chamadas de Imprimir e EnviarParaImpressora criam
/// trabalhos de impressão.
unit Remalina.Impressao.Windows;

interface

uses
  Winapi.Windows, Winapi.WinSpool,
  System.SysUtils, System.Classes,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Impressao,
  Remalina.Saida.GDI;

type
  /// Onde as páginas do modo Windows são desenhadas. A implementação normal é
  /// TImpressoraWindows; outra pode, por exemplo, desenhar na memória.
  TDispositivoDeImpressao = class abstract
  public
    function Medidas: TMedidasDaImpressora; virtual; abstract;
    procedure IniciarTrabalho(const ANome: string); virtual; abstract;
    /// Devolve o contexto onde desenhar a página.
    function IniciarPagina: HDC; virtual; abstract;
    procedure EncerrarPagina; virtual; abstract;
    procedure EncerrarTrabalho; virtual; abstract;
    /// Abandona o trabalho começado.
    procedure Cancelar; virtual; abstract;
  end;

  /// Uma impressora instalada no Windows. Criar o objeto não imprime nada.
  TImpressoraWindows = class(TDispositivoDeImpressao)
  private
    FContexto: HDC;
    FEmTrabalho: Boolean;
  public
    /// AConfiguracao define o papel e a orientação em relatórios A4 e carta; em formulários,
    /// vale o papel configurado no driver.
    constructor Create(const AImpressora: string; const AConfiguracao: TConfiguracaoPagina);
    destructor Destroy; override;
    function Medidas: TMedidasDaImpressora; override;
    procedure IniciarTrabalho(const ANome: string); override;
    function IniciarPagina: HDC; override;
    procedure EncerrarPagina; override;
    procedure EncerrarTrabalho; override;
    procedure Cancelar; override;
  end;

/// Nomes das impressoras instaladas, locais e de rede.
function ListarImpressoras: TArray<string>;
/// Nome da impressora padrão do Windows, ou vazio se não houver.
function ImpressoraPadrao: string;

/// Envia os bytes à fila da impressora sem passar pelo driver (modo RAW).
procedure EnviarParaImpressora(const AImpressora: string; const ADados: TBytes;
  const ANomeDoTrabalho: string = 'Remalina');

/// Imprime o relatório conforme a configuração. AAvisos, se informado, recebe o que não pôde
/// ser impresso como no relatório.
procedure Imprimir(ADocumento: TDocumento; AConfiguracao: TConfiguracaoDeImpressao;
  AAvisos: TStrings = nil); overload;
/// Idem, finalizando o relatório antes.
procedure Imprimir(ARelatorio: TRemalina; AConfiguracao: TConfiguracaoDeImpressao;
  AAvisos: TStrings = nil); overload;

/// O trabalho do modo Windows em um dispositivo qualquer: páginas escolhidas, cópias em
/// ordem e cancelamento em caso de erro.
procedure ImprimirNoDispositivo(ADocumento: TDocumento; AConfiguracao: TConfiguracaoDeImpressao;
  ADispositivo: TDispositivoDeImpressao; AAvisos: TStrings = nil);

implementation

procedure ExigirNome(const AImpressora: string);
begin
  if Trim(AImpressora) = '' then
    raise ERemalina.Create('Informe o nome da impressora.');
end;

procedure Falhar(const AAcao: string);
var
  Codigo: DWORD;
begin
  Codigo := GetLastError;
  raise ERemalina.CreateFmt('Não foi possível %s: %s (código %d).',
    [AAcao, SysErrorMessage(Codigo), Codigo]);
end;

function AbrirImpressora(const AImpressora: string): THandle;
begin
  ExigirNome(AImpressora);
  if not OpenPrinter(PChar(AImpressora), Result, nil) then
    Falhar(Format('abrir a impressora "%s"', [AImpressora]));
end;

function ListarImpressoras: TArray<string>;
const
  Quais = PRINTER_ENUM_LOCAL or PRINTER_ENUM_CONNECTIONS;
var
  Necessario, Quantidade: DWORD;
  Area: TBytes;
  Informacao: PPrinterInfo4;
  I: Integer;
begin
  Result := nil;
  Necessario := 0;
  Quantidade := 0;
  EnumPrinters(Quais, nil, 4, nil, 0, Necessario, Quantidade);
  if Necessario = 0 then
    Exit;
  SetLength(Area, Necessario);
  if not EnumPrinters(Quais, nil, 4, @Area[0], Necessario, Necessario, Quantidade) then
    Falhar('listar as impressoras');
  SetLength(Result, Quantidade);
  Informacao := PPrinterInfo4(@Area[0]);
  for I := 0 to Integer(Quantidade) - 1 do
  begin
    Result[I] := Informacao^.pPrinterName;
    Informacao := PPrinterInfo4(PByte(Informacao) + SizeOf(TPrinterInfo4));
  end;
end;

function ImpressoraPadrao: string;
var
  Tamanho: DWORD;
begin
  Tamanho := 0;
  GetDefaultPrinter(nil, @Tamanho);
  if Tamanho = 0 then
    Exit('');
  SetLength(Result, Tamanho);
  if not GetDefaultPrinter(PChar(Result), @Tamanho) then
    Exit('');
  Result := PChar(Result);
end;

procedure EnviarParaImpressora(const AImpressora: string; const ADados: TBytes;
  const ANomeDoTrabalho: string);
var
  Impressora: THandle;
  Trabalho: TDocInfo1;
  Enviados, Escritos: DWORD;
  Concluido: Boolean;
begin
  ExigirNome(AImpressora);
  if Length(ADados) = 0 then
    raise ERemalina.Create('Não há dados para enviar à impressora.');

  Impressora := AbrirImpressora(AImpressora);
  try
    Trabalho.pDocName := PChar(ANomeDoTrabalho);
    Trabalho.pOutputFile := nil;
    // Os bytes vão como estão, sem o driver interpretar.
    Trabalho.pDatatype := 'RAW';
    if StartDocPrinter(Impressora, 1, @Trabalho) = 0 then
      Falhar('iniciar o trabalho de impressão');
    Concluido := False;
    try
      if not StartPagePrinter(Impressora) then
        Falhar('iniciar a página');
      Enviados := 0;
      while Enviados < DWORD(Length(ADados)) do
      begin
        Escritos := 0;
        if not WritePrinter(Impressora, @ADados[Enviados], DWORD(Length(ADados)) - Enviados,
          Escritos) then
          Falhar('enviar os dados à impressora');
        if Escritos = 0 then
          raise ERemalina.Create('A impressora parou de aceitar os dados.');
        Inc(Enviados, Escritos);
      end;
      if not EndPagePrinter(Impressora) then
        Falhar('encerrar a página');
      if not EndDocPrinter(Impressora) then
        Falhar('encerrar o trabalho de impressão');
      Concluido := True;
    finally
      // Um trabalho pela metade é apagado da fila.
      if not Concluido then
        AbortPrinter(Impressora);
    end;
  finally
    ClosePrinter(Impressora);
  end;
end;

/// As opções do driver para a impressora, ajustadas ao papel do relatório.
function OpcoesDoDriver(const AImpressora: string;
  const AConfiguracao: TConfiguracaoPagina): TBytes;
var
  Impressora: THandle;
  Tamanho: Integer;
  Opcoes: PDeviceMode;
begin
  Impressora := AbrirImpressora(AImpressora);
  try
    Tamanho := DocumentProperties(0, Impressora, PChar(AImpressora), PDeviceMode(nil),
      PDeviceMode(nil), 0);
    if Tamanho <= 0 then
      Falhar('ler as opções do driver');
    SetLength(Result, Tamanho);
    Opcoes := PDeviceMode(@Result[0]);
    if DocumentProperties(0, Impressora, PChar(AImpressora), Opcoes, PDeviceMode(nil),
      DM_OUT_BUFFER) < 0 then
      Falhar('ler as opções do driver');

    // As cópias são feitas pelo programa, na ordem das páginas.
    Opcoes^.dmFields := Opcoes^.dmFields or DM_COPIES;
    Opcoes^.dmCopies := 1;
    if AConfiguracao.Papel <> paFormulario then
    begin
      Opcoes^.dmFields := Opcoes^.dmFields or DM_PAPERSIZE or DM_ORIENTATION;
      if AConfiguracao.Papel = paA4 then
        Opcoes^.dmPaperSize := DMPAPER_A4
      else
        Opcoes^.dmPaperSize := DMPAPER_LETTER;
      if AConfiguracao.Orientacao = orPaisagem then
        Opcoes^.dmOrientation := DMORIENT_LANDSCAPE
      else
        Opcoes^.dmOrientation := DMORIENT_PORTRAIT;
    end;
    // O driver confere e completa o que foi mudado.
    if DocumentProperties(0, Impressora, PChar(AImpressora), Opcoes, Opcoes,
      DM_IN_BUFFER or DM_OUT_BUFFER) < 0 then
      Falhar('aplicar as opções do driver');
  finally
    ClosePrinter(Impressora);
  end;
end;

constructor TImpressoraWindows.Create(const AImpressora: string;
  const AConfiguracao: TConfiguracaoPagina);
var
  Opcoes: TBytes;
begin
  inherited Create;
  Opcoes := OpcoesDoDriver(AImpressora, AConfiguracao);
  FContexto := CreateDC('WINSPOOL', PChar(AImpressora), nil, PDeviceMode(@Opcoes[0]));
  if FContexto = 0 then
    Falhar(Format('preparar a impressora "%s"', [AImpressora]));
end;

destructor TImpressoraWindows.Destroy;
begin
  Cancelar;
  if FContexto <> 0 then
    DeleteDC(FContexto);
  inherited;
end;

function TImpressoraWindows.Medidas: TMedidasDaImpressora;
begin
  Result.PontosPorPolegadaX := GetDeviceCaps(FContexto, LOGPIXELSX);
  Result.PontosPorPolegadaY := GetDeviceCaps(FContexto, LOGPIXELSY);
  Result.LarguraFisica := GetDeviceCaps(FContexto, PHYSICALWIDTH);
  Result.AlturaFisica := GetDeviceCaps(FContexto, PHYSICALHEIGHT);
  Result.MargemEsquerda := GetDeviceCaps(FContexto, PHYSICALOFFSETX);
  Result.MargemSuperior := GetDeviceCaps(FContexto, PHYSICALOFFSETY);
  Result.LarguraUtil := GetDeviceCaps(FContexto, HORZRES);
  Result.AlturaUtil := GetDeviceCaps(FContexto, VERTRES);
end;

procedure TImpressoraWindows.IniciarTrabalho(const ANome: string);
var
  Informacao: TDocInfo;
begin
  FillChar(Informacao, SizeOf(Informacao), 0);
  Informacao.cbSize := SizeOf(Informacao);
  Informacao.lpszDocName := PChar(ANome);
  if StartDoc(FContexto, Informacao) <= 0 then
    Falhar('iniciar o trabalho de impressão');
  FEmTrabalho := True;
end;

function TImpressoraWindows.IniciarPagina: HDC;
begin
  if StartPage(FContexto) <= 0 then
    Falhar('iniciar a página');
  Result := FContexto;
end;

procedure TImpressoraWindows.EncerrarPagina;
begin
  if EndPage(FContexto) <= 0 then
    Falhar('encerrar a página');
end;

procedure TImpressoraWindows.EncerrarTrabalho;
begin
  if EndDoc(FContexto) <= 0 then
    Falhar('encerrar o trabalho de impressão');
  FEmTrabalho := False;
end;

procedure TImpressoraWindows.Cancelar;
begin
  if FEmTrabalho then
  begin
    FEmTrabalho := False;
    AbortDoc(FContexto);
  end;
end;

function NomeDoTrabalho(ADocumento: TDocumento;
  AConfiguracao: TConfiguracaoDeImpressao): string;
begin
  Result := AConfiguracao.NomeDoTrabalho;
  if Result = '' then
    Result := ADocumento.Titulo;
  if Result = '' then
    Result := 'Remalina';
end;

procedure ImprimirNoDispositivo(ADocumento: TDocumento; AConfiguracao: TConfiguracaoDeImpressao;
  ADispositivo: TDispositivoDeImpressao; AAvisos: TStrings);
var
  Paginas: TArray<Integer>;
  Posicao: TPosicaoNaFolha;
  Copia, Pagina: Integer;
  Contexto: HDC;
  Concluido: Boolean;
begin
  ADocumento.ExigirPaginas;
  // As páginas e a posição são conferidas antes de o trabalho começar.
  Paginas := AConfiguracao.PaginasSelecionadas(ADocumento.Paginas.Count);
  Posicao := PosicionarNaFolha(ADispositivo.Medidas, ADocumento.Configuracao,
    AConfiguracao.Ajuste);
  if Assigned(AAvisos) and (Posicao.Escala < 0.999) then
    AAvisos.Add(Format('O relatório foi reduzido a %d%% para caber no papel.',
      [Round(Posicao.Escala * 100)]));

  ADispositivo.IniciarTrabalho(NomeDoTrabalho(ADocumento, AConfiguracao));
  Concluido := False;
  try
    for Copia := 1 to AConfiguracao.Copias do
      for Pagina in Paginas do
      begin
        Contexto := ADispositivo.IniciarPagina;
        DesenharPaginaNaImpressora(Contexto, ADocumento, Pagina, Posicao.Esquerda, Posicao.Topo,
          Posicao.PixelsPorPontoX, Posicao.PixelsPorPontoY);
        ADispositivo.EncerrarPagina;
      end;
    ADispositivo.EncerrarTrabalho;
    Concluido := True;
  finally
    if not Concluido then
      ADispositivo.Cancelar;
  end;
end;

procedure Imprimir(ADocumento: TDocumento; AConfiguracao: TConfiguracaoDeImpressao;
  AAvisos: TStrings);
var
  Nome: string;
  Impressora: TImpressoraWindows;
begin
  ADocumento.ExigirPaginas;
  AConfiguracao.Validar;
  if AConfiguracao.Modo <> imWindows then
  begin
    // Comandos mandados a uma impressora qualquer sairiam como lixo: o nome é obrigatório.
    ExigirNome(AConfiguracao.Impressora);
    EnviarParaImpressora(AConfiguracao.Impressora,
      AConfiguracao.GerarBytes(ADocumento, AAvisos),
      NomeDoTrabalho(ADocumento, AConfiguracao));
    Exit;
  end;

  Nome := AConfiguracao.Impressora;
  if Nome = '' then
    Nome := ImpressoraPadrao;
  if Nome = '' then
    raise ERemalina.Create('Não há impressora padrão: informe o nome da impressora.');
  Impressora := TImpressoraWindows.Create(Nome, ADocumento.Configuracao);
  try
    ImprimirNoDispositivo(ADocumento, AConfiguracao, Impressora, AAvisos);
  finally
    Impressora.Free;
  end;
end;

procedure Imprimir(ARelatorio: TRemalina; AConfiguracao: TConfiguracaoDeImpressao;
  AAvisos: TStrings);
begin
  ARelatorio.Finalizar;
  Imprimir(ARelatorio.Documento, AConfiguracao, AAvisos);
end;

end.
