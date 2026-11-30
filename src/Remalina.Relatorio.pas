/// API pública: monta um relatório por linha e coluna.
unit Remalina.Relatorio;

interface

uses
  System.SysUtils, System.Classes, System.Math,
  Remalina.Tipos, Remalina.Documento, Remalina.Imagem;

type
  TRemalina = class;

  TEventoPagina = procedure(ARelatorio: TRemalina; ANumeroPagina: Integer) of object;

  /// Uso: ConfigurarPagina, Iniciar, comandos de desenho, NovaPagina quando precisar,
  /// Finalizar (ou ExportarPDF, que finaliza sozinho). Linhas e colunas começam em 1.
  TRemalina = class
  private
    FDocumento: TDocumento;
    FAvisos: TStringList;
    FFormato: TFormatSettings;
    FFinalizado: Boolean;
    FEmEvento: Boolean;
    FAoIniciarPagina: TEventoPagina;
    FAoEncerrarPagina: TEventoPagina;
    function GetPaginaAtual: Integer;
    function GetTitulo: string;
    procedure SetTitulo(const AValor: string);
    procedure ExigirAberto;
    procedure ExigirPosicao(ALinha, AColuna: Integer);
    procedure ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2: Integer);
    procedure Disparar(AEvento: TEventoPagina);
    procedure Adicionar(AComando: TComando);
    /// Anota em Avisos um código com módulos menores que o mínimo, em milímetros.
    procedure ConferirModulo(const ANome: string; ALinha: Integer; AModulo, AMinimo: Double);
    procedure AdicionarTexto(ALinha: Integer; AAncora: Double; AAlinhamento: TAlinhamento;
      const ATexto: string; AEstilos: TEstilos; ACor: TCor; APodeCortar: Boolean);
  public
    constructor Create;
    destructor Destroy; override;

    /// Define a grade. Só pode ser chamada antes de Iniciar.
    procedure ConfigurarPagina(ALinhas, AColunas: Integer; ADensidade: TDensidade = cpp10;
      AEntrelinha: TEntrelinha = lpp6; APapel: TPapel = paFormulario;
      AOrientacao: TOrientacao = orRetrato);

    /// Descarta o conteúdo anterior e abre a primeira página.
    procedure Iniciar;
    procedure NovaPagina;
    /// Encerra a última página. Chamar de novo não tem efeito.
    procedure Finalizar;

    procedure Texto(ALinha, AColuna: Integer; const ATexto: string;
      AEstilos: TEstilos = []; ACor: TCor = corPreto);
    /// O texto termina no fim da coluna informada.
    procedure TextoDireita(ALinha, AColunaFinal: Integer; const ATexto: string;
      AEstilos: TEstilos = []; ACor: TCor = corPreto);
    procedure TextoCentralizado(ALinha, AColunaInicial, AColunaFinal: Integer;
      const ATexto: string; AEstilos: TEstilos = []; ACor: TCor = corPreto);
    /// Número no formato brasileiro, alinhado à direita. Se não couber, gera erro:
    /// um valor nunca é cortado.
    procedure Valor(ALinha, AColunaFinal: Integer; const AValor: Extended;
      const AMascara: string = '#,##0.00'; AEstilos: TEstilos = []; ACor: TCor = corPreto);

    procedure LinhaHorizontal(ALinha, AColunaInicial, AColunaFinal: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure LinhaVertical(AColuna, ALinhaInicial, ALinhaFinal: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure Caixa(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure Preencher(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ACor: TCor);

    /// Código de barras ocupando as células informadas, já com as margens em branco que o
    /// leitor exige. Com AMostrarTexto, os dados são escritos na última linha da área. Barras
    /// finas demais para uma leitura segura são anotadas em Avisos.
    procedure CodigoDeBarras(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
      ASimbologia: TSimbologia; const ADados: string; AMostrarTexto: Boolean = True;
      ACor: TCor = corPreto);
    /// QR Code quadrado, o maior que couber nas células informadas, centralizado e com a
    /// margem em branco incluída. Módulos pequenos demais são anotados em Avisos.
    procedure QRCode(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: string;
      ANivel: TNivelQR = qrM; ACor: TCor = corPreto);

    /// Imagem PNG ou JPEG dentro das células informadas. A mesma imagem usada várias vezes é
    /// gravada uma vez só nas saídas.
    procedure Imagem(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const AArquivo: string;
      AAjuste: TAjusteImagem = aiProporcional); overload;
    /// Idem, com o conteúdo do arquivo já na memória.
    procedure Imagem(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: TBytes;
      AAjuste: TAjusteImagem = aiProporcional); overload;

    /// Texto com quebra por palavra entre as duas colunas, uma linha da grade para cada linha
    /// de texto, a partir de ALinha. Devolve quantas linhas foram usadas. O que passar do fim
    /// da página, ou de AMaximoDeLinhas, é cortado e registrado em Avisos.
    function Paragrafo(ALinha, AColunaInicial, AColunaFinal: Integer; const ATexto: string;
      AEstilos: TEstilos = []; ACor: TCor = corPreto;
      AAlinhamento: TAlinhamento = alinEsquerda; AMaximoDeLinhas: Integer = 0): Integer;
    /// Como Paragrafo dividiria o texto, sem escrever: serve para reservar o espaço antes.
    function QuebrarParagrafo(AColunaInicial, AColunaFinal: Integer; const ATexto: string;
      AEstilos: TEstilos = []): TArray<string>;

    procedure ExportarPDF(const AArquivo: string);
    procedure SalvarPDF(ADestino: TStream);
    procedure ExportarHTML(const AArquivo: string);
    procedure SalvarHTML(ADestino: TStream);
    /// Texto simples. Para escolher as opções, use TExportadorTXT (Remalina.Saida.TXT).
    procedure ExportarTXT(const AArquivo: string);
    procedure SalvarTXT(ADestino: TStream);

    property Documento: TDocumento read FDocumento;
    /// Número da página em montagem; 0 antes de Iniciar.
    property PaginaAtual: Integer read GetPaginaAtual;
    property Titulo: string read GetTitulo write SetTitulo;
    /// Textos que precisaram ser cortados para caber na página.
    property Avisos: TStringList read FAvisos;
    property AoIniciarPagina: TEventoPagina read FAoIniciarPagina write FAoIniciarPagina;
    property AoEncerrarPagina: TEventoPagina read FAoEncerrarPagina write FAoEncerrarPagina;
  end;

implementation

uses
  System.IOUtils,
  Remalina.Texto, Remalina.Desenho, Remalina.Codigos, Remalina.QRCode,
  Remalina.Saida.PDF, Remalina.Saida.HTML, Remalina.Saida.TXT;

const
  Folga = 0.000001;
  /// Abaixo destas medidas, em milímetros no papel, a leitura começa a falhar.
  BarraMinima = 0.25;
  ModuloQRMinimo = 0.33;

constructor TRemalina.Create;
begin
  inherited Create;
  FDocumento := TDocumento.Create;
  FAvisos := TStringList.Create;
  FFormato := TFormatSettings.Create;
  FFormato.DecimalSeparator := ',';
  FFormato.ThousandSeparator := '.';
end;

destructor TRemalina.Destroy;
begin
  FAvisos.Free;
  FDocumento.Free;
  inherited;
end;

function TRemalina.GetPaginaAtual: Integer;
begin
  Result := FDocumento.Paginas.Count;
end;

function TRemalina.GetTitulo: string;
begin
  Result := FDocumento.Titulo;
end;

procedure TRemalina.SetTitulo(const AValor: string);
begin
  FDocumento.Titulo := AValor;
end;

procedure TRemalina.ConfigurarPagina(ALinhas, AColunas: Integer; ADensidade: TDensidade;
  AEntrelinha: TEntrelinha; APapel: TPapel; AOrientacao: TOrientacao);
begin
  if FDocumento.Paginas.Count > 0 then
    raise ERemalina.Create('ConfigurarPagina deve ser chamada antes de Iniciar.');
  if (ALinhas < 1) or (AColunas < 1) then
    raise ERemalina.CreateFmt('Grade inválida: %d linhas e %d colunas.', [ALinhas, AColunas]);
  FDocumento.Configuracao.Linhas := ALinhas;
  FDocumento.Configuracao.Colunas := AColunas;
  FDocumento.Configuracao.Densidade := ADensidade;
  FDocumento.Configuracao.Entrelinha := AEntrelinha;
  FDocumento.Configuracao.Papel := APapel;
  FDocumento.Configuracao.Orientacao := AOrientacao;
end;

procedure TRemalina.Disparar(AEvento: TEventoPagina);
begin
  if not Assigned(AEvento) then
    Exit;
  FEmEvento := True;
  try
    AEvento(Self, PaginaAtual);
  finally
    FEmEvento := False;
  end;
end;

procedure TRemalina.Iniciar;
begin
  if FEmEvento then
    raise ERemalina.Create('Iniciar não pode ser chamada dentro de um evento de página.');
  FDocumento.Limpar;
  FAvisos.Clear;
  FFinalizado := False;
  FDocumento.NovaPagina;
  Disparar(FAoIniciarPagina);
end;

procedure TRemalina.NovaPagina;
begin
  ExigirAberto;
  if FEmEvento then
    raise ERemalina.Create('NovaPagina não pode ser chamada dentro de um evento de página.');
  Disparar(FAoEncerrarPagina);
  FDocumento.NovaPagina;
  Disparar(FAoIniciarPagina);
end;

procedure TRemalina.Finalizar;
begin
  if FFinalizado then
    Exit;
  ExigirAberto;
  if FEmEvento then
    raise ERemalina.Create('Finalizar não pode ser chamada dentro de um evento de página.');
  Disparar(FAoEncerrarPagina);
  FFinalizado := True;
end;

procedure TRemalina.ExigirAberto;
begin
  if FDocumento.Paginas.Count = 0 then
    raise ERemalina.Create('Chame Iniciar antes de montar o relatório.');
  if FFinalizado then
    raise ERemalina.Create('O relatório já foi finalizado.');
end;

procedure TRemalina.ExigirPosicao(ALinha, AColuna: Integer);
begin
  ExigirAberto;
  if (ALinha < 1) or (ALinha > FDocumento.Configuracao.Linhas) then
    raise ERemalina.CreateFmt('Linha %d fora da página (1 a %d).',
      [ALinha, FDocumento.Configuracao.Linhas]);
  if (AColuna < 1) or (AColuna > FDocumento.Configuracao.Colunas) then
    raise ERemalina.CreateFmt('Coluna %d fora da página (1 a %d).',
      [AColuna, FDocumento.Configuracao.Colunas]);
end;

procedure TRemalina.ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2: Integer);
begin
  ExigirPosicao(ALinha1, AColuna1);
  ExigirPosicao(ALinha2, AColuna2);
  if (ALinha2 < ALinha1) or (AColuna2 < AColuna1) then
    raise ERemalina.Create('A posição final não pode vir antes da inicial.');
end;

procedure TRemalina.Adicionar(AComando: TComando);
begin
  FDocumento.Paginas.Last.Comandos.Add(AComando);
end;

procedure TRemalina.AdicionarTexto(ALinha: Integer; AAncora: Double; AAlinhamento: TAlinhamento;
  const ATexto: string; AEstilos: TEstilos; ACor: TCor; APodeCortar: Boolean);
var
  Comando: TComandoTexto;
  Largura, Inicio, Limite, Disponivel: Double;
  Cabem: Integer;
begin
  if ATexto = '' then
    Exit;

  Comando := TComandoTexto.Create(ACor);
  try
    Comando.Linha := ALinha;
    Comando.Ancora := AAncora;
    Comando.Alinhamento := AAlinhamento;
    Comando.Texto := ATexto;
    Comando.Estilos := AEstilos;

    // Textos com marcas só têm o tamanho final na geração da saída.
    if (Pos(MarcaPagina, ATexto) = 0) and (Pos(MarcaPaginas, ATexto) = 0) then
    begin
      Limite := FDocumento.Configuracao.Colunas + 1;
      Largura := LarguraEmColunas(ATexto, AEstilos, FDocumento.Configuracao);
      Inicio := ColunaInicial(Comando, ATexto, FDocumento.Configuracao);

      if (Inicio < 1 - Folga) or (Inicio + Largura > Limite + Folga) then
      begin
        if not APodeCortar then
          raise ERemalina.CreateFmt('"%s" não cabe na linha %d, coluna %g.',
            [ATexto, ALinha, AAncora]);
        case AAlinhamento of
          alinDireita: Disponivel := AAncora;
          alinCentro: Disponivel := 2 * Min(AAncora - 1, Limite - AAncora);
        else
          Disponivel := Limite - AAncora;
        end;
        Cabem := Floor((Disponivel + Folga) / (Largura / Length(ATexto)));
        Comando.Texto := Copy(ATexto, 1, Max(0, Cabem));
        FAvisos.Add(Format('Página %d, linha %d: texto cortado: %s', [PaginaAtual, ALinha, ATexto]));
      end;
    end;
  except
    Comando.Free;
    raise;
  end;
  Adicionar(Comando);
end;

procedure TRemalina.Texto(ALinha, AColuna: Integer; const ATexto: string; AEstilos: TEstilos;
  ACor: TCor);
begin
  ExigirPosicao(ALinha, AColuna);
  AdicionarTexto(ALinha, AColuna, alinEsquerda, ATexto, AEstilos, ACor, True);
end;

procedure TRemalina.TextoDireita(ALinha, AColunaFinal: Integer; const ATexto: string;
  AEstilos: TEstilos; ACor: TCor);
begin
  ExigirPosicao(ALinha, AColunaFinal);
  AdicionarTexto(ALinha, AColunaFinal, alinDireita, ATexto, AEstilos, ACor, True);
end;

procedure TRemalina.TextoCentralizado(ALinha, AColunaInicial, AColunaFinal: Integer;
  const ATexto: string; AEstilos: TEstilos; ACor: TCor);
begin
  ExigirArea(ALinha, AColunaInicial, ALinha, AColunaFinal);
  AdicionarTexto(ALinha, (AColunaInicial + AColunaFinal + 1) / 2, alinCentro, ATexto,
    AEstilos, ACor, True);
end;

procedure TRemalina.Valor(ALinha, AColunaFinal: Integer; const AValor: Extended;
  const AMascara: string; AEstilos: TEstilos; ACor: TCor);
begin
  ExigirPosicao(ALinha, AColunaFinal);
  AdicionarTexto(ALinha, AColunaFinal, alinDireita, FormatFloat(AMascara, AValor, FFormato),
    AEstilos, ACor, False);
end;

procedure TRemalina.LinhaHorizontal(ALinha, AColunaInicial, AColunaFinal: Integer;
  ATraco: TTraco; ACor: TCor);
var
  Comando: TComandoTraco;
begin
  ExigirArea(ALinha, AColunaInicial, ALinha, AColunaFinal);
  Comando := TComandoTraco.Create(ALinha, AColunaInicial, ALinha, AColunaFinal, ACor);
  Comando.Traco := ATraco;
  Adicionar(Comando);
end;

procedure TRemalina.LinhaVertical(AColuna, ALinhaInicial, ALinhaFinal: Integer; ATraco: TTraco;
  ACor: TCor);
var
  Comando: TComandoTraco;
begin
  ExigirArea(ALinhaInicial, AColuna, ALinhaFinal, AColuna);
  Comando := TComandoTraco.Create(ALinhaInicial, AColuna, ALinhaFinal, AColuna, ACor);
  Comando.Traco := ATraco;
  Adicionar(Comando);
end;

procedure TRemalina.Caixa(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ATraco: TTraco;
  ACor: TCor);
var
  Comando: TComandoCaixa;
begin
  ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2);
  Comando := TComandoCaixa.Create(ALinha1, AColuna1, ALinha2, AColuna2, ACor);
  Comando.Traco := ATraco;
  Adicionar(Comando);
end;

procedure TRemalina.Preencher(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ACor: TCor);
begin
  ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2);
  Adicionar(TComandoPreenchimento.Create(ALinha1, AColuna1, ALinha2, AColuna2, ACor));
end;

procedure TRemalina.ConferirModulo(const ANome: string; ALinha: Integer;
  AModulo, AMinimo: Double);
var
  Milimetros: Double;
begin
  // De pontos antes da escala para milímetros no papel.
  Milimetros := AModulo * CalcularGeometria(FDocumento.Configuracao).Escala * 25.4 / 72;
  if Milimetros < AMinimo then
    FAvisos.Add(Format('Página %d, linha %d: %s com módulo de %.2f mm, menor que %.2f mm: ' +
      'a leitura pode falhar. Aumente a área.', [PaginaAtual, ALinha, ANome, Milimetros,
      AMinimo], FFormato));
end;

procedure TRemalina.CodigoDeBarras(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
  ASimbologia: TSimbologia; const ADados: string; AMostrarTexto: Boolean; ACor: TCor);
var
  Comando: TComandoBarras;
  Codigo: TCodigoDeBarras;
begin
  ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2);
  if AMostrarTexto and (ALinha2 = ALinha1) then
    raise ERemalina.Create('Um código de barras com texto precisa de pelo menos duas linhas.');
  // Os dados são conferidos antes de o comando entrar na página.
  Codigo := CodificarBarras(ASimbologia, ADados);
  Comando := TComandoBarras.Create(ALinha1, AColuna1, ALinha2, AColuna2, ACor);
  Comando.Simbologia := ASimbologia;
  Comando.Dados := ADados;
  Comando.Codigo := Codigo;
  Comando.MostrarTexto := AMostrarTexto;
  Adicionar(Comando);
  ConferirModulo('código de barras', ALinha1,
    ModuloDasBarras(Comando, CalcularGeometria(FDocumento.Configuracao)), BarraMinima);
end;

procedure TRemalina.QRCode(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: string;
  ANivel: TNivelQR; ACor: TCor);
var
  Comando: TComandoQR;
  Matriz: TMatrizQR;
begin
  ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2);
  Matriz := GerarQRCode(ADados, ANivel);
  Comando := TComandoQR.Create(ALinha1, AColuna1, ALinha2, AColuna2, ACor);
  Comando.Dados := ADados;
  Comando.Matriz := Matriz;
  Adicionar(Comando);
  ConferirModulo('QR Code', ALinha1,
    ModuloDoQR(Comando, CalcularGeometria(FDocumento.Configuracao)), ModuloQRMinimo);
end;

procedure TRemalina.Imagem(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const AArquivo: string;
  AAjuste: TAjusteImagem);
begin
  if not FileExists(AArquivo) then
    raise ERemalina.CreateFmt('Imagem não encontrada: "%s".', [AArquivo]);
  Imagem(ALinha1, AColuna1, ALinha2, AColuna2, TFile.ReadAllBytes(AArquivo), AAjuste);
end;

procedure TRemalina.Imagem(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: TBytes;
  AAjuste: TAjusteImagem);
var
  Comando: TComandoImagem;
  Figura: TImagem;
begin
  ExigirArea(ALinha1, AColuna1, ALinha2, AColuna2);
  Figura := FDocumento.RegistrarImagem(ADados);
  Comando := TComandoImagem.Create(ALinha1, AColuna1, ALinha2, AColuna2, corPreto);
  Comando.Imagem := Figura;
  Comando.Ajuste := AAjuste;
  Adicionar(Comando);
end;

function TRemalina.QuebrarParagrafo(AColunaInicial, AColunaFinal: Integer; const ATexto: string;
  AEstilos: TEstilos): TArray<string>;
var
  Cabem: Integer;
begin
  if (AColunaInicial < 1) or (AColunaFinal > FDocumento.Configuracao.Colunas) or
    (AColunaFinal < AColunaInicial) then
    raise ERemalina.CreateFmt('Colunas %d a %d inválidas para o parágrafo (página de 1 a %d).',
      [AColunaInicial, AColunaFinal, FDocumento.Configuracao.Colunas]);
  // Um texto condensado põe mais caracteres no mesmo intervalo; um expandido, menos.
  Cabem := Floor((AColunaFinal - AColunaInicial + 1 + Folga) /
    LarguraEmColunas(' ', AEstilos, FDocumento.Configuracao));
  Result := QuebrarPorPalavra(ATexto, Cabem);
end;

function TRemalina.Paragrafo(ALinha, AColunaInicial, AColunaFinal: Integer; const ATexto: string;
  AEstilos: TEstilos; ACor: TCor; AAlinhamento: TAlinhamento; AMaximoDeLinhas: Integer): Integer;
var
  Linhas: TArray<string>;
  I: Integer;
  Ancora: Double;
begin
  ExigirArea(ALinha, AColunaInicial, ALinha, AColunaFinal);
  Linhas := QuebrarParagrafo(AColunaInicial, AColunaFinal, ATexto, AEstilos);

  Result := Min(Length(Linhas), FDocumento.Configuracao.Linhas - ALinha + 1);
  if AMaximoDeLinhas > 0 then
    Result := Min(Result, AMaximoDeLinhas);
  if Result < Length(Linhas) then
    FAvisos.Add(Format('Página %d, linha %d: parágrafo cortado em %d de %d linhas: %s',
      [PaginaAtual, ALinha, Result, Length(Linhas), ATexto]));

  case AAlinhamento of
    alinDireita: Ancora := AColunaFinal;
    alinCentro: Ancora := (AColunaInicial + AColunaFinal + 1) / 2;
  else
    Ancora := AColunaInicial;
  end;
  for I := 0 to Result - 1 do
    AdicionarTexto(ALinha + I, Ancora, AAlinhamento, Linhas[I], AEstilos, ACor, True);
end;

procedure TRemalina.SalvarHTML(ADestino: TStream);
var
  Exportador: TExportadorHTML;
begin
  Finalizar;
  Exportador := TExportadorHTML.Create;
  try
    Exportador.Salvar(FDocumento, ADestino);
  finally
    Exportador.Free;
  end;
end;

procedure TRemalina.ExportarHTML(const AArquivo: string);
var
  Exportador: TExportadorHTML;
begin
  Finalizar;
  Exportador := TExportadorHTML.Create;
  try
    Exportador.SalvarEmArquivo(FDocumento, AArquivo);
  finally
    Exportador.Free;
  end;
end;

procedure TRemalina.SalvarTXT(ADestino: TStream);
var
  Exportador: TExportadorTXT;
begin
  Finalizar;
  Exportador := TExportadorTXT.Create;
  try
    Exportador.Salvar(FDocumento, ADestino);
  finally
    Exportador.Free;
  end;
end;

procedure TRemalina.ExportarTXT(const AArquivo: string);
var
  Exportador: TExportadorTXT;
begin
  Finalizar;
  Exportador := TExportadorTXT.Create;
  try
    Exportador.SalvarEmArquivo(FDocumento, AArquivo);
  finally
    Exportador.Free;
  end;
end;

procedure TRemalina.SalvarPDF(ADestino: TStream);
var
  Exportador: TExportadorPDF;
begin
  Finalizar;
  Exportador := TExportadorPDF.Create;
  try
    Exportador.Salvar(FDocumento, ADestino);
  finally
    Exportador.Free;
  end;
end;

procedure TRemalina.ExportarPDF(const AArquivo: string);
var
  Exportador: TExportadorPDF;
begin
  Finalizar;
  Exportador := TExportadorPDF.Create;
  try
    Exportador.SalvarEmArquivo(FDocumento, AArquivo);
  finally
    Exportador.Free;
  end;
end;

end.
