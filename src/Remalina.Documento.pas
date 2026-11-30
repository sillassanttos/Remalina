/// Modelo neutro do relatório: páginas e comandos de desenho.
/// Não depende de VCL. Todas as saídas (PDF, tela, HTML, TXT e, no futuro, impressora) leem este
/// modelo.
unit Remalina.Documento;

interface

uses
  System.SysUtils, System.Math, System.Generics.Collections,
  Remalina.Tipos, Remalina.Imagem, Remalina.Codigos, Remalina.QRCode;

const
  /// Trocada pelo número da página na hora de gerar a saída.
  MarcaPagina = '{pagina}';
  /// Trocada pelo total de páginas na hora de gerar a saída.
  MarcaPaginas = '{paginas}';

type
  TComando = class
  private
    FCor: TCor;
  public
    constructor Create(ACor: TCor);
    property Cor: TCor read FCor;
  end;

  TComandoTexto = class(TComando)
  public
    Linha: Integer;
    /// Coluna de referência: início, centro ou fim do texto, conforme o alinhamento.
    Ancora: Double;
    Alinhamento: TAlinhamento;
    Texto: string;
    Estilos: TEstilos;
  end;

  /// Base dos comandos que ocupam uma região da grade.
  TComandoArea = class(TComando)
  public
    Linha1: Integer;
    Coluna1: Integer;
    Linha2: Integer;
    Coluna2: Integer;
    constructor Create(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ACor: TCor);
  end;

  /// Linha horizontal ou vertical, do centro da primeira célula ao centro da última.
  TComandoTraco = class(TComandoArea)
  public
    Traco: TTraco;
  end;

  TComandoCaixa = class(TComandoArea)
  public
    Traco: TTraco;
  end;

  /// Fundo colorido sobre as células inteiras. É desenhado antes dos demais comandos.
  TComandoPreenchimento = class(TComandoArea);

  /// Imagem dentro das células informadas.
  TComandoImagem = class(TComandoArea)
  public
    /// Pertence ao documento.
    Imagem: TImagem;
    Ajuste: TAjusteImagem;
  end;

  /// Código de barras ocupando as células informadas, com as margens em branco incluídas.
  TComandoBarras = class(TComandoArea)
  public
    Simbologia: TSimbologia;
    /// Os dados como foram informados; Codigo.Texto é o que aparece escrito.
    Dados: string;
    Codigo: TCodigoDeBarras;
    /// Escreve o texto legível na última linha da área.
    MostrarTexto: Boolean;
  end;

  /// QR Code quadrado, o maior que couber nas células informadas, centralizado.
  TComandoQR = class(TComandoArea)
  public
    Dados: string;
    Matriz: TMatrizQR;
  end;

  TPagina = class
  private
    FComandos: TObjectList<TComando>;
  public
    constructor Create;
    destructor Destroy; override;
    property Comandos: TObjectList<TComando> read FComandos;
  end;

  TConfiguracaoPagina = record
    Linhas: Integer;
    Colunas: Integer;
    Densidade: TDensidade;
    Entrelinha: TEntrelinha;
    Papel: TPapel;
    Orientacao: TOrientacao;
    /// Margem mínima, em pontos (72 pontos = 1 polegada).
    Margem: Double;
    class function Padrao: TConfiguracaoPagina; static;
  end;

  /// Medidas da página em pontos. Largura de coluna e altura de linha são antes da escala.
  TGeometria = record
    LarguraPagina: Double;
    AlturaPagina: Double;
    MargemEsquerda: Double;
    MargemSuperior: Double;
    LarguraColuna: Double;
    AlturaLinha: Double;
    Escala: Double;
  end;

  TDocumento = class
  private
    FPaginas: TObjectList<TPagina>;
    FImagens: TObjectList<TImagem>;
  public
    Titulo: string;
    Configuracao: TConfiguracaoPagina;
    constructor Create;
    destructor Destroy; override;
    function NovaPagina: TPagina;
    /// Devolve a imagem com este conteúdo, criando-a se ainda não existir. Assim um logotipo
    /// repetido em todas as páginas é gravado uma vez só.
    function RegistrarImagem(const ADados: TBytes): TImagem;
    /// Descarta as páginas e as imagens.
    procedure Limpar;
    /// Gera erro se não houver o que mostrar ou gravar.
    procedure ExigirPaginas;
    property Paginas: TObjectList<TPagina> read FPaginas;
    property Imagens: TObjectList<TImagem> read FImagens;
  end;

function CalcularGeometria(const AConfiguracao: TConfiguracaoPagina): TGeometria;
/// Densidade efetiva de um texto: a do estilo "es..cpp" ou a da página.
function DensidadeDoTexto(AEstilos: TEstilos; APadrao: TDensidade): TDensidade;
/// Largura do texto medida em colunas da página.
function LarguraEmColunas(const ATexto: string; AEstilos: TEstilos;
  const AConfiguracao: TConfiguracaoPagina): Double;
function ResolverTexto(const ATexto: string; ANumeroPagina, ATotalPaginas: Integer): string;
/// Coluna (começando em 1, pode ser fracionária) onde o texto começa.
function ColunaInicial(AComando: TComandoTexto; const ATextoResolvido: string;
  const AConfiguracao: TConfiguracaoPagina): Double;

implementation

constructor TComando.Create(ACor: TCor);
begin
  inherited Create;
  FCor := ACor;
end;

constructor TComandoArea.Create(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ACor: TCor);
begin
  inherited Create(ACor);
  Linha1 := ALinha1;
  Coluna1 := AColuna1;
  Linha2 := ALinha2;
  Coluna2 := AColuna2;
end;

constructor TPagina.Create;
begin
  inherited Create;
  FComandos := TObjectList<TComando>.Create(True);
end;

destructor TPagina.Destroy;
begin
  FComandos.Free;
  inherited;
end;

class function TConfiguracaoPagina.Padrao: TConfiguracaoPagina;
begin
  Result.Linhas := 66;
  Result.Colunas := 80;
  Result.Densidade := cpp10;
  Result.Entrelinha := lpp6;
  Result.Papel := paFormulario;
  Result.Orientacao := orRetrato;
  Result.Margem := 18;
end;

constructor TDocumento.Create;
begin
  inherited Create;
  FPaginas := TObjectList<TPagina>.Create(True);
  FImagens := TObjectList<TImagem>.Create(True);
  Configuracao := TConfiguracaoPagina.Padrao;
end;

destructor TDocumento.Destroy;
begin
  FPaginas.Free;
  FImagens.Free;
  inherited;
end;

function TDocumento.NovaPagina: TPagina;
begin
  Result := TPagina.Create;
  FPaginas.Add(Result);
end;

function TDocumento.RegistrarImagem(const ADados: TBytes): TImagem;
begin
  for Result in FImagens do
    if Result.MesmosDados(ADados) then
      Exit;
  Result := TImagem.Create(ADados);
  FImagens.Add(Result);
end;

procedure TDocumento.Limpar;
begin
  // As páginas apontam para as imagens, então saem primeiro.
  FPaginas.Clear;
  FImagens.Clear;
end;

procedure TDocumento.ExigirPaginas;
begin
  if FPaginas.Count = 0 then
    raise ERemalina.Create('O documento não tem páginas.');
end;

function CalcularGeometria(const AConfiguracao: TConfiguracaoPagina): TGeometria;
const
  LarguraA4 = 595.28;
  AlturaA4 = 841.89;
  LarguraCarta = 612.0;
  AlturaCarta = 792.0;
var
  LarguraGrade, AlturaGrade, Troca: Double;
begin
  Result.LarguraColuna := 72 / CaracteresPorPolegada(AConfiguracao.Densidade);
  Result.AlturaLinha := 72 / LinhasPorPolegada(AConfiguracao.Entrelinha);
  LarguraGrade := AConfiguracao.Colunas * Result.LarguraColuna;
  AlturaGrade := AConfiguracao.Linhas * Result.AlturaLinha;

  if AConfiguracao.Papel = paFormulario then
  begin
    Result.LarguraPagina := LarguraGrade + 2 * AConfiguracao.Margem;
    Result.AlturaPagina := AlturaGrade + 2 * AConfiguracao.Margem;
    Result.MargemEsquerda := AConfiguracao.Margem;
    Result.MargemSuperior := AConfiguracao.Margem;
    Result.Escala := 1;
    Exit;
  end;

  if AConfiguracao.Papel = paA4 then
  begin
    Result.LarguraPagina := LarguraA4;
    Result.AlturaPagina := AlturaA4;
  end
  else
  begin
    Result.LarguraPagina := LarguraCarta;
    Result.AlturaPagina := AlturaCarta;
  end;

  if AConfiguracao.Orientacao = orPaisagem then
  begin
    Troca := Result.LarguraPagina;
    Result.LarguraPagina := Result.AlturaPagina;
    Result.AlturaPagina := Troca;
  end;

  // Reduz para caber, mas nunca amplia.
  Result.Escala := Min(1.0, Min(
    (Result.LarguraPagina - 2 * AConfiguracao.Margem) / LarguraGrade,
    (Result.AlturaPagina - 2 * AConfiguracao.Margem) / AlturaGrade));
  Result.MargemEsquerda := (Result.LarguraPagina - LarguraGrade * Result.Escala) / 2;
  Result.MargemSuperior := AConfiguracao.Margem;
end;

function DensidadeDoTexto(AEstilos: TEstilos; APadrao: TDensidade): TDensidade;
begin
  // Se vierem várias, vale a mais condensada.
  if es20cpp in AEstilos then
    Result := cpp20
  else if es17cpp in AEstilos then
    Result := cpp17
  else if es15cpp in AEstilos then
    Result := cpp15
  else if es12cpp in AEstilos then
    Result := cpp12
  else if es10cpp in AEstilos then
    Result := cpp10
  else
    Result := APadrao;
end;

function LarguraEmColunas(const ATexto: string; AEstilos: TEstilos;
  const AConfiguracao: TConfiguracaoPagina): Double;
begin
  Result := Length(ATexto) * CaracteresPorPolegada(AConfiguracao.Densidade) /
    CaracteresPorPolegada(DensidadeDoTexto(AEstilos, AConfiguracao.Densidade));
  if esExpandido in AEstilos then
    Result := Result * 2;
end;

function ResolverTexto(const ATexto: string; ANumeroPagina, ATotalPaginas: Integer): string;
begin
  Result := StringReplace(ATexto, MarcaPaginas, IntToStr(ATotalPaginas), [rfReplaceAll]);
  Result := StringReplace(Result, MarcaPagina, IntToStr(ANumeroPagina), [rfReplaceAll]);
end;

function ColunaInicial(AComando: TComandoTexto; const ATextoResolvido: string;
  const AConfiguracao: TConfiguracaoPagina): Double;
var
  Largura: Double;
begin
  Largura := LarguraEmColunas(ATextoResolvido, AComando.Estilos, AConfiguracao);
  case AComando.Alinhamento of
    alinDireita: Result := AComando.Ancora + 1 - Largura;
    alinCentro: Result := AComando.Ancora - Largura / 2;
  else
    Result := AComando.Ancora;
  end;
end;

end.
