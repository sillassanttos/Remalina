/// Faixas: monta o relatório em blocos de linhas, com quebra de página automática, grupos em
/// quantos níveis forem precisos e totais por grupo.
///
/// Uso: Create, CabecalhoDePagina, RodapeDePagina e Sumario (opcionais), Iniciar, AbrirGrupo,
/// Detalhe, Somar e FecharGrupo quantas vezes for preciso e, por fim, Finalizar. Libere este
/// objeto antes do relatório.
unit Remalina.Faixas;

interface

uses
  System.SysUtils, System.Generics.Collections, System.Generics.Defaults,
  Remalina.Tipos, Remalina.Relatorio;

type
  /// O que a faixa recebe na hora de ser desenhada.
  TFaixa = record
    Relatorio: TRemalina;
    /// Primeira linha da faixa na página.
    Linha: Integer;
    /// Quantas linhas foram reservadas para ela.
    Altura: Integer;
    /// Verdadeiro no cabeçalho de grupo repetido em uma nova página.
    Continuacao: Boolean;
  end;

  /// Desenha uma faixa. Aceita um procedimento anônimo ou um método com este parâmetro.
  TDesenhoFaixa = reference to procedure(const AFaixa: TFaixa);

  TFaixas = class
  private type
    TSituacao = (sitNovo, sitImpresso, sitRepetir);

    TGrupo = class
      Altura: Integer;
      Cabecalho: TDesenhoFaixa;
      AlturaRodape: Integer;
      Rodape: TDesenhoFaixa;
      Repetir: Boolean;
      Situacao: TSituacao;
      Totais: TDictionary<string, Currency>;
      constructor Create;
      destructor Destroy; override;
    end;
  private
    FRelatorio: TRemalina;
    FGrupos: TObjectList<TGrupo>;
    FGerais: TDictionary<string, Currency>;
    FCabecalho: TDesenhoFaixa;
    FAlturaCabecalho: Integer;
    FRodape: TDesenhoFaixa;
    FAlturaRodape: Integer;
    FSumario: TDesenhoFaixa;
    FAlturaSumario: Integer;
    FLinha: Integer;
    FAtivo: Boolean;
    FDesenhando: Boolean;
    function NovosTotais: TDictionary<string, Currency>;
    function PrimeiraLinha: Integer;
    function UltimaLinha: Integer;
    procedure ExigirParado;
    procedure ExigirAtivo;
    procedure ExigirAltura(AAltura: Integer);
    procedure InicioDePagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
    procedure FimDePagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
    procedure Desenhar(const ADesenho: TDesenhoFaixa; ALinha, AAltura: Integer;
      AContinuacao: Boolean);
    function AlturaDosCabecalhosPendentes: Integer;
    procedure Colocar(AAltura: Integer; const ADesenho: TDesenhoFaixa);
    procedure Desligar;
    function GetLinhasLivres: Integer;
    function GetNivel: Integer;
  public
    constructor Create(ARelatorio: TRemalina);
    destructor Destroy; override;

    /// Faixa no alto de todas as páginas. Definir antes de Iniciar.
    procedure CabecalhoDePagina(AAltura: Integer; const ADesenho: TDesenhoFaixa);
    /// Faixa no pé de todas as páginas, nas últimas linhas da grade. Definir antes de Iniciar.
    procedure RodapeDePagina(AAltura: Integer; const ADesenho: TDesenhoFaixa);
    /// Resumo ao final do relatório, depois do último grupo.
    procedure Sumario(AAltura: Integer; const ADesenho: TDesenhoFaixa);

    /// Inicia o relatório e abre a primeira página.
    procedure Iniciar;
    /// Abre um grupo dentro do atual. O cabeçalho só é escrito junto com a primeira faixa do
    /// grupo, para não ficar sozinho no pé de uma página. Com ARepetir, ele volta no alto das
    /// páginas seguintes, com Continuacao verdadeiro.
    procedure AbrirGrupo(AAlturaCabecalho: Integer; const ACabecalho: TDesenhoFaixa;
      AAlturaRodape: Integer = 0; const ARodape: TDesenhoFaixa = nil; ARepetir: Boolean = True);
    /// Escreve uma faixa, passando de página antes se ela não couber.
    procedure Detalhe(AAltura: Integer; const ADesenho: TDesenhoFaixa);
    /// Deixa linhas em branco. No fim da página elas não passam para a seguinte.
    procedure Espaco(AAltura: Integer = 1);
    /// Soma o valor no total geral e no de todos os grupos abertos. Os nomes não diferenciam
    /// maiúsculas de minúsculas.
    procedure Somar(const ANome: string; const AValor: Currency);
    /// Total do grupo atual (o mais interno); sem grupo aberto, o total geral. No rodapé,
    /// é o total do grupo que está sendo fechado.
    function Total(const ANome: string): Currency;
    function TotalGeral(const ANome: string): Currency;
    /// Escreve o rodapé do grupo atual e o encerra.
    procedure FecharGrupo;
    /// Força a passagem para uma nova página.
    procedure NovaPagina;
    /// Fecha os grupos abertos, escreve o sumário e finaliza o relatório.
    procedure Finalizar;

    /// Próxima linha a ser usada.
    property Linha: Integer read FLinha;
    /// Linhas que ainda cabem nesta página.
    property LinhasLivres: Integer read GetLinhasLivres;
    /// Quantidade de grupos abertos.
    property Nivel: Integer read GetNivel;
  end;

implementation

constructor TFaixas.TGrupo.Create;
begin
  inherited Create;
  Totais := TDictionary<string, Currency>.Create(TIStringComparer.Ordinal);
end;

destructor TFaixas.TGrupo.Destroy;
begin
  Totais.Free;
  inherited;
end;

constructor TFaixas.Create(ARelatorio: TRemalina);
begin
  inherited Create;
  if ARelatorio = nil then
    raise ERemalina.Create('Informe o relatório das faixas.');
  FRelatorio := ARelatorio;
  FGrupos := TObjectList<TGrupo>.Create(True);
  FGerais := NovosTotais;
end;

destructor TFaixas.Destroy;
begin
  // Se o relatório não foi finalizado, os eventos não podem apontar para um objeto liberado.
  if FAtivo then
    Desligar;
  FGerais.Free;
  FGrupos.Free;
  inherited;
end;

function TFaixas.NovosTotais: TDictionary<string, Currency>;
begin
  Result := TDictionary<string, Currency>.Create(TIStringComparer.Ordinal);
end;

function TFaixas.PrimeiraLinha: Integer;
begin
  Result := FAlturaCabecalho + 1;
end;

function TFaixas.UltimaLinha: Integer;
begin
  Result := FRelatorio.Documento.Configuracao.Linhas - FAlturaRodape;
end;

function TFaixas.GetLinhasLivres: Integer;
begin
  ExigirAtivo;
  Result := UltimaLinha - FLinha + 1;
  if Result < 0 then
    Result := 0;
end;

function TFaixas.GetNivel: Integer;
begin
  Result := FGrupos.Count;
end;

procedure TFaixas.ExigirParado;
begin
  if FAtivo then
    raise ERemalina.Create('Defina o cabeçalho e o rodapé de página antes de Iniciar.');
end;

procedure TFaixas.ExigirAtivo;
begin
  if not FAtivo then
    raise ERemalina.Create('Chame Iniciar das faixas antes de usá-las.');
end;

procedure TFaixas.ExigirAltura(AAltura: Integer);
begin
  if AAltura < 0 then
    raise ERemalina.Create('A altura de uma faixa não pode ser negativa.');
end;

procedure TFaixas.CabecalhoDePagina(AAltura: Integer; const ADesenho: TDesenhoFaixa);
begin
  ExigirParado;
  ExigirAltura(AAltura);
  FAlturaCabecalho := AAltura;
  FCabecalho := ADesenho;
end;

procedure TFaixas.RodapeDePagina(AAltura: Integer; const ADesenho: TDesenhoFaixa);
begin
  ExigirParado;
  ExigirAltura(AAltura);
  FAlturaRodape := AAltura;
  FRodape := ADesenho;
end;

procedure TFaixas.Sumario(AAltura: Integer; const ADesenho: TDesenhoFaixa);
begin
  ExigirAltura(AAltura);
  FAlturaSumario := AAltura;
  FSumario := ADesenho;
end;

procedure TFaixas.Desenhar(const ADesenho: TDesenhoFaixa; ALinha, AAltura: Integer;
  AContinuacao: Boolean);
var
  Faixa: TFaixa;
  Antes: Boolean;
begin
  if not Assigned(ADesenho) then
    Exit;
  Faixa.Relatorio := FRelatorio;
  Faixa.Linha := ALinha;
  Faixa.Altura := AAltura;
  Faixa.Continuacao := AContinuacao;
  Antes := FDesenhando;
  FDesenhando := True;
  try
    ADesenho(Faixa);
  finally
    FDesenhando := Antes;
  end;
end;

// O relatório avisa quando uma página começa e termina, mesmo que a troca tenha sido pedida
// direto a ele.

procedure TFaixas.InicioDePagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
var
  Grupo: TGrupo;
begin
  FLinha := PrimeiraLinha;
  for Grupo in FGrupos do
    if Grupo.Situacao = sitImpresso then
      Grupo.Situacao := sitRepetir;
  Desenhar(FCabecalho, 1, FAlturaCabecalho, False);
end;

procedure TFaixas.FimDePagina(ARelatorio: TRemalina; ANumeroPagina: Integer);
begin
  Desenhar(FRodape, UltimaLinha + 1, FAlturaRodape, False);
end;

procedure TFaixas.Iniciar;
begin
  if FAtivo then
    raise ERemalina.Create('As faixas já foram iniciadas.');
  if Assigned(FRelatorio.AoIniciarPagina) or Assigned(FRelatorio.AoEncerrarPagina) then
    raise ERemalina.Create('Com faixas, use CabecalhoDePagina e RodapeDePagina no lugar dos ' +
      'eventos de página do relatório.');
  if UltimaLinha < PrimeiraLinha then
    raise ERemalina.Create('O cabeçalho e o rodapé ocupam a página inteira.');

  FGrupos.Clear;
  FGerais.Clear;
  FRelatorio.AoIniciarPagina := InicioDePagina;
  FRelatorio.AoEncerrarPagina := FimDePagina;
  FAtivo := True;
  try
    FRelatorio.Iniciar;
  except
    Desligar;
    raise;
  end;
end;

procedure TFaixas.Desligar;
begin
  FRelatorio.AoIniciarPagina := nil;
  FRelatorio.AoEncerrarPagina := nil;
  FAtivo := False;
end;

procedure TFaixas.NovaPagina;
begin
  ExigirAtivo;
  if FDesenhando then
    raise ERemalina.Create('Não é possível trocar de página dentro de uma faixa.');
  FRelatorio.NovaPagina;
end;

function TFaixas.AlturaDosCabecalhosPendentes: Integer;
var
  Grupo: TGrupo;
begin
  Result := 0;
  for Grupo in FGrupos do
    if (Grupo.Situacao = sitNovo) or ((Grupo.Situacao = sitRepetir) and Grupo.Repetir) then
      Inc(Result, Grupo.Altura);
end;

// Coloca uma faixa na página, precedida dos cabeçalhos de grupo que ainda faltam nela.
procedure TFaixas.Colocar(AAltura: Integer; const ADesenho: TDesenhoFaixa);
var
  Grupo: TGrupo;
  Necessarias: Integer;
begin
  ExigirAtivo;
  if FDesenhando then
    raise ERemalina.Create('Uma faixa não pode ser colocada de dentro de outra.');

  Necessarias := AlturaDosCabecalhosPendentes + AAltura;
  if (FLinha + Necessarias - 1 > UltimaLinha) and (FLinha > PrimeiraLinha) then
  begin
    FRelatorio.NovaPagina;
    // Na página nova os cabeçalhos já impressos voltam a ser necessários.
    Necessarias := AlturaDosCabecalhosPendentes + AAltura;
  end;
  if FLinha + Necessarias - 1 > UltimaLinha then
    raise ERemalina.CreateFmt('A faixa precisa de %d linhas e a página oferece %d.',
      [Necessarias, UltimaLinha - FLinha + 1]);

  for Grupo in FGrupos do
  begin
    if (Grupo.Situacao = sitNovo) or ((Grupo.Situacao = sitRepetir) and Grupo.Repetir) then
    begin
      Desenhar(Grupo.Cabecalho, FLinha, Grupo.Altura, Grupo.Situacao = sitRepetir);
      Inc(FLinha, Grupo.Altura);
    end;
    Grupo.Situacao := sitImpresso;
  end;

  Desenhar(ADesenho, FLinha, AAltura, False);
  Inc(FLinha, AAltura);
end;

procedure TFaixas.AbrirGrupo(AAlturaCabecalho: Integer; const ACabecalho: TDesenhoFaixa;
  AAlturaRodape: Integer; const ARodape: TDesenhoFaixa; ARepetir: Boolean);
var
  Grupo: TGrupo;
begin
  ExigirAtivo;
  if FDesenhando then
    raise ERemalina.Create('Um grupo não pode ser aberto de dentro de uma faixa.');
  ExigirAltura(AAlturaCabecalho);
  ExigirAltura(AAlturaRodape);

  Grupo := TGrupo.Create;
  Grupo.Altura := AAlturaCabecalho;
  Grupo.Cabecalho := ACabecalho;
  Grupo.AlturaRodape := AAlturaRodape;
  Grupo.Rodape := ARodape;
  Grupo.Repetir := ARepetir;
  Grupo.Situacao := sitNovo;
  FGrupos.Add(Grupo);
end;

procedure TFaixas.Detalhe(AAltura: Integer; const ADesenho: TDesenhoFaixa);
begin
  ExigirAltura(AAltura);
  Colocar(AAltura, ADesenho);
end;

procedure TFaixas.Espaco(AAltura: Integer);
begin
  ExigirAtivo;
  ExigirAltura(AAltura);
  Inc(FLinha, AAltura);
end;

procedure TFaixas.Somar(const ANome: string; const AValor: Currency);
var
  Grupo: TGrupo;

  procedure Acumular(ATotais: TDictionary<string, Currency>);
  var
    Atual: Currency;
  begin
    if not ATotais.TryGetValue(ANome, Atual) then
      Atual := 0;
    ATotais.AddOrSetValue(ANome, Atual + AValor);
  end;

begin
  ExigirAtivo;
  Acumular(FGerais);
  for Grupo in FGrupos do
    Acumular(Grupo.Totais);
end;

function TFaixas.Total(const ANome: string): Currency;
begin
  if FGrupos.Count = 0 then
    Exit(TotalGeral(ANome));
  if not FGrupos.Last.Totais.TryGetValue(ANome, Result) then
    Result := 0;
end;

function TFaixas.TotalGeral(const ANome: string): Currency;
begin
  if not FGerais.TryGetValue(ANome, Result) then
    Result := 0;
end;

procedure TFaixas.FecharGrupo;
var
  Grupo: TGrupo;
begin
  ExigirAtivo;
  if FGrupos.Count = 0 then
    raise ERemalina.Create('Não há grupo aberto.');
  Grupo := FGrupos.Last;
  if Assigned(Grupo.Rodape) then
    Colocar(Grupo.AlturaRodape, Grupo.Rodape)
  else if Grupo.Situacao = sitNovo then
    // Um grupo sem nenhuma faixa ainda mostra o cabeçalho.
    Colocar(0, nil);
  FGrupos.Delete(FGrupos.Count - 1);
end;

procedure TFaixas.Finalizar;
begin
  ExigirAtivo;
  while FGrupos.Count > 0 do
    FecharGrupo;
  if Assigned(FSumario) then
    Colocar(FAlturaSumario, FSumario);
  // Só desliga depois: o rodapé da última página é escrito aqui.
  FRelatorio.Finalizar;
  Desligar;
end;

end.
