/// Contas da pré-visualização: navegação, zoom, rolagem e posição da página.
/// Não depende de VCL nem de Windows, para poder ser testada sem janela.
unit Remalina.Preview.Calculos;

interface

uses
  System.SysUtils, System.Math,
  Remalina.Documento;

const
  /// Zoom 1 é o tamanho real: 72 pontos ocupam uma polegada da tela.
  ZoomMinimo = 0.1;
  ZoomMaximo = 4.0;
  /// Passos percorridos ao aumentar e diminuir o zoom.
  NiveisDeZoom: array[0..13] of Double = (ZoomMinimo, 0.25, 0.33, 0.5, 0.67, 0.75, 0.9, 1, 1.1,
    1.25, 1.5, 2, 3, ZoomMaximo);

type
  TModoZoom = (zmPercentual, zmLarguraPagina, zmPaginaInteira);

  /// Qual página está na tela. As páginas começam em 1.
  TNavegacao = record
  private
    FPagina: Integer;
    FTotal: Integer;
  public
    class function Criar(ATotal: Integer): TNavegacao; static;
    /// Páginas fora do intervalo levam à primeira ou à última. Indica se a página mudou.
    function IrPara(APagina: Integer): Boolean;
    /// Interpreta o que o usuário digitou. Devolve False se não for um número.
    function IrParaTexto(const ATexto: string): Boolean;
    function Primeira: Boolean;
    function Anterior: Boolean;
    function Proxima: Boolean;
    function Ultima: Boolean;
    function PodeVoltar: Boolean;
    function PodeAvancar: Boolean;
    property Pagina: Integer read FPagina;
    property Total: Integer read FTotal;
  end;

  /// Quais barras de rolagem aparecem e quanto sobra para o conteúdo.
  TRolagem = record
    Horizontal: Boolean;
    Vertical: Boolean;
    LarguraArea: Integer;
    AlturaArea: Integer;
  end;

function PixelsPorPonto(AZoom: Double; APontosPorPolegadaDaTela: Integer): Double;

/// Próximo nível acima. No máximo, devolve o próprio valor.
function ZoomAcima(AZoom: Double): Double;
/// Próximo nível abaixo. No mínimo (ou abaixo dele), devolve o próprio valor.
function ZoomAbaixo(AZoom: Double): Double;
function LimitarZoom(AZoom: Double): Double;
/// Zoom dos modos "largura da página" e "página inteira" para uma área em pixels, com
/// AMargem pixels em volta da página. Pode ficar abaixo de ZoomMinimo em páginas enormes.
/// ALarguraBarra é descontada quando a largura ajustada exige rolagem vertical.
function ZoomAjustado(AModo: TModoZoom; const AGeometria: TGeometria;
  APontosPorPolegadaDaTela, ALargura, AAltura, AMargem, ALarguraBarra: Integer): Double;

function CalcularRolagem(ALarguraConteudo, AAlturaConteudo, ALargura, AAltura,
  ALarguraBarraVertical, AAlturaBarraHorizontal: Integer): TRolagem;
function LimitarRolagem(APosicao, AArea, AConteudo: Integer): Integer;
/// Nova posição de rolagem para o mesmo ponto continuar no meio da tela após o zoom.
/// Se antes tudo cabia, mostra o começo (AInicioSeCabia) ou o meio.
function RolagemMantendoCentro(APosicao, AAreaAnterior, AConteudoAnterior, AArea,
  AConteudo: Integer; AInicioSeCabia: Boolean = False): Integer;
/// Onde a página começa em um dos eixos: centralizada se sobrar espaço, senão conforme
/// a rolagem.
function PosicaoDaPagina(ATamanhoPagina, AArea, AMargem, ARolagem: Integer): Integer;

/// Nome de arquivo PDF a partir do título do relatório.
function NomeDeArquivoSugerido(const ATitulo: string): string;

implementation

const
  Folga = 0.000001;

class function TNavegacao.Criar(ATotal: Integer): TNavegacao;
begin
  Result.FTotal := Max(1, ATotal);
  Result.FPagina := 1;
end;

function TNavegacao.IrPara(APagina: Integer): Boolean;
var
  Nova: Integer;
begin
  Nova := EnsureRange(APagina, 1, FTotal);
  Result := Nova <> FPagina;
  FPagina := Nova;
end;

function TNavegacao.IrParaTexto(const ATexto: string): Boolean;
var
  Digitado: string;
  C: Char;
  Numero: Int64;
begin
  Digitado := Trim(ATexto);
  if Digitado = '' then
    Exit(False);
  for C in Digitado do
    if (C < '0') or (C > '9') then
      Exit(False);
  // Um número grande demais também leva à última página.
  Numero := StrToInt64Def(Digitado, FTotal);
  IrPara(Integer(Min(Numero, Int64(FTotal))));
  Result := True;
end;

function TNavegacao.Primeira: Boolean;
begin
  Result := IrPara(1);
end;

function TNavegacao.Anterior: Boolean;
begin
  Result := IrPara(FPagina - 1);
end;

function TNavegacao.Proxima: Boolean;
begin
  Result := IrPara(FPagina + 1);
end;

function TNavegacao.Ultima: Boolean;
begin
  Result := IrPara(FTotal);
end;

function TNavegacao.PodeVoltar: Boolean;
begin
  Result := FPagina > 1;
end;

function TNavegacao.PodeAvancar: Boolean;
begin
  Result := FPagina < FTotal;
end;

function PixelsPorPonto(AZoom: Double; APontosPorPolegadaDaTela: Integer): Double;
begin
  Result := AZoom * APontosPorPolegadaDaTela / 72;
end;

function ZoomAcima(AZoom: Double): Double;
var
  Nivel: Double;
begin
  for Nivel in NiveisDeZoom do
    if Nivel > AZoom + Folga then
      Exit(Nivel);
  Result := AZoom;
end;

function ZoomAbaixo(AZoom: Double): Double;
var
  I: Integer;
begin
  for I := High(NiveisDeZoom) downto Low(NiveisDeZoom) do
    if NiveisDeZoom[I] < AZoom - Folga then
      Exit(NiveisDeZoom[I]);
  Result := AZoom;
end;

function LimitarZoom(AZoom: Double): Double;
begin
  Result := Max(ZoomMinimo, Min(ZoomMaximo, AZoom));
end;

function ZoomAjustado(AModo: TModoZoom; const AGeometria: TGeometria;
  APontosPorPolegadaDaTela, ALargura, AAltura, AMargem, ALarguraBarra: Integer): Double;
const
  /// Evita zoom zero ou negativo quando a janela é menor que as margens.
  MenorAjuste = 0.01;
var
  LarguraReal, AlturaReal: Double;

  function Limitado(AZoom: Double): Double;
  begin
    Result := Max(MenorAjuste, Min(ZoomMaximo, AZoom));
  end;

begin
  // Tamanho da página em pixels com zoom 1.
  LarguraReal := AGeometria.LarguraPagina * PixelsPorPonto(1, APontosPorPolegadaDaTela);
  AlturaReal := AGeometria.AlturaPagina * PixelsPorPonto(1, APontosPorPolegadaDaTela);

  case AModo of
    zmLarguraPagina:
      begin
        Result := Limitado((ALargura - 2 * AMargem) / LarguraReal);
        if Round(AlturaReal * Result) + 2 * AMargem > AAltura then
          Result := Limitado((ALargura - ALarguraBarra - 2 * AMargem) / LarguraReal);
      end;
    zmPaginaInteira:
      Result := Limitado(Min((ALargura - 2 * AMargem) / LarguraReal,
        (AAltura - 2 * AMargem) / AlturaReal));
  else
    raise EArgumentException.Create('O modo percentual não é calculado pela área.');
  end;
end;

function CalcularRolagem(ALarguraConteudo, AAlturaConteudo, ALargura, AAltura,
  ALarguraBarraVertical, AAlturaBarraHorizontal: Integer): TRolagem;
begin
  Result.Vertical := AAlturaConteudo > AAltura;
  Result.Horizontal := ALarguraConteudo >
    ALargura - IfThen(Result.Vertical, ALarguraBarraVertical, 0);
  // A barra horizontal tira altura e pode tornar a vertical necessária.
  if Result.Horizontal and not Result.Vertical then
  begin
    Result.Vertical := AAlturaConteudo > AAltura - AAlturaBarraHorizontal;
  end;
  Result.LarguraArea := Max(0, ALargura - IfThen(Result.Vertical, ALarguraBarraVertical, 0));
  Result.AlturaArea := Max(0, AAltura - IfThen(Result.Horizontal, AAlturaBarraHorizontal, 0));
end;

function LimitarRolagem(APosicao, AArea, AConteudo: Integer): Integer;
begin
  Result := Max(0, Min(APosicao, AConteudo - AArea));
end;

function RolagemMantendoCentro(APosicao, AAreaAnterior, AConteudoAnterior, AArea,
  AConteudo: Integer; AInicioSeCabia: Boolean): Integer;
var
  Centro: Double;
begin
  // Se tudo cabia na tela, o centro visto era o meio do conteúdo.
  if AConteudoAnterior <= AAreaAnterior then
  begin
    if AInicioSeCabia then
      Exit(0);
    Centro := 0.5;
  end
  else
    Centro := (APosicao + AAreaAnterior / 2) / AConteudoAnterior;
  Result := LimitarRolagem(Round(Centro * AConteudo - AArea / 2), AArea, AConteudo);
end;

function PosicaoDaPagina(ATamanhoPagina, AArea, AMargem, ARolagem: Integer): Integer;
begin
  if ATamanhoPagina + 2 * AMargem <= AArea then
    Result := (AArea - ATamanhoPagina) div 2
  else
    Result := AMargem - ARolagem;
end;

function NomeDeArquivoSugerido(const ATitulo: string): string;
const
  TamanhoMaximo = 100;
var
  C: Char;
begin
  Result := '';
  for C in ATitulo do
    if (C < ' ') or CharInSet(C, ['\', '/', ':', '*', '?', '"', '<', '>', '|']) then
      Result := Result + ' '
    else
      Result := Result + C;
  Result := Trim(Copy(Trim(Result), 1, TamanhoMaximo));
  // O Windows não aceita nome terminado em ponto.
  while (Result <> '') and CharInSet(Result[Length(Result)], ['.', ' ']) do
    Delete(Result, Length(Result), 1);
  if Result = '' then
    Result := 'relatorio';
  Result := Result + '.pdf';
end;

end.
