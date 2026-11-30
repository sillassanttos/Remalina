/// A página vista como uma grade de caracteres, para as saídas em texto e para as impressoras
/// que recebem comandos (ESC/POS e ESC/P). Não depende de VCL nem de Windows.
unit Remalina.Saida.Grade;

interface

uses
  System.SysUtils, System.Math, System.Generics.Collections, System.Generics.Defaults,
  Remalina.Tipos, Remalina.Documento;

type
  /// Como mostrar linhas e caixas: com os caracteres gráficos, com - = | + ou nada.
  TMolduraImpressa = (miGrafica, miSimples, miNenhuma);

  /// Páginas de código aceitas pelas impressoras, todas com os acentos do português.
  TPaginaDeCodigo = (pcPC850, pcPC860, pcPC858, pcWPC1252);

  /// Linhas e caixas de uma página vistas como caracteres. Linhas e colunas começam em 1.
  TGradeDeMolduras = class
  private
    FLigacoes: TArray<TArray<Byte>>;
    procedure Ligar(ALinha, AColuna: Integer; ABits: Byte);
    procedure Horizontal(ALinha, AColuna1, AColuna2: Integer; ATraco: TTraco);
    procedure Vertical(AColuna, ALinha1, ALinha2: Integer; ATraco: TTraco);
  public
    constructor Create(ALinhas, AColunas: Integer);
    /// Acrescenta um traço ou uma caixa; os outros comandos são ignorados.
    procedure Adicionar(AComando: TComando);
    /// O caractere da célula, ou espaço se nenhuma linha passa por ela.
    function Caractere(ALinha, AColuna: Integer; AGraficos: Boolean): Char;
  end;

  /// Um pedaço de uma linha impressa. As posições vêm na unidade da impressora, a partir da
  /// primeira coluna.
  TTrechoImpresso = record
    X: Double;
    Largura: Double;
    Texto: string;
    Estilos: TEstilos;
    /// Verdadeiro nos trechos formados pelas linhas e caixas.
    Moldura: Boolean;
  end;

  TLinhaImpressa = TArray<TTrechoImpresso>;

  /// Largura que a impressora usa para cada caractere de um texto com estes estilos.
  TLarguraDoCaractere = reference to function(AEstilos: TEstilos): Double;

/// As linhas de uma página, uma para cada linha da grade, com os trechos da esquerda para a
/// direita. AColuna é a largura de uma coluna da grade na unidade da impressora. Os textos
/// mantêm o alinhamento na grade; as linhas e caixas ocupam as colunas que nenhum texto usa.
/// Com ABarrasComoTexto, cada código de barras vira o texto legível dele, como no TXT.
function MontarLinhasImpressas(ADocumento: TDocumento; AIndice: Integer; AColuna: Double;
  const ALargura: TLarguraDoCaractere; AMoldura: TMolduraImpressa; AGraficos,
  ABarrasComoTexto: Boolean): TArray<TLinhaImpressa>;

/// Os bytes do texto na página de código, um por caractere. Caracteres de controle viram
/// espaço e os que a página não tem viram "?". Nunca devolve bytes de comando.
function CodificarParaImpressora(const ATexto: string; APagina: TPaginaDeCodigo): TBytes;
/// A página de código tem os caracteres de desenhar caixas.
function TemCaracteresGraficos(APagina: TPaginaDeCodigo): Boolean;

implementation

const
  // Ligações de uma célula com as vizinhas.
  paraCima = 1;
  paraBaixo = 2;
  paraDireita = 4;
  paraEsquerda = 8;
  horizontalDupla = 16;
  verticalDupla = 32;

  // Caracteres gráficos, pela soma das quatro ligações.
  Simples: array[0..15] of Char = (' ', #$2502, #$2502, #$2502, #$2500, #$2514, #$250C, #$251C,
    #$2500, #$2518, #$2510, #$2524, #$2500, #$2534, #$252C, #$253C);
  Duplos: array[0..15] of Char = (' ', #$2551, #$2551, #$2551, #$2550, #$255A, #$2554, #$2560,
    #$2550, #$255D, #$2557, #$2563, #$2550, #$2569, #$2566, #$256C);

  NumeroDaPagina: array[TPaginaDeCodigo] of Integer = (850, 860, 858, 1252);

  /// Folga para comparar posições calculadas.
  Folga = 0.000001;

constructor TGradeDeMolduras.Create(ALinhas, AColunas: Integer);
var
  I: Integer;
begin
  inherited Create;
  SetLength(FLigacoes, ALinhas);
  for I := 0 to ALinhas - 1 do
    SetLength(FLigacoes[I], AColunas);
end;

procedure TGradeDeMolduras.Ligar(ALinha, AColuna: Integer; ABits: Byte);
begin
  FLigacoes[ALinha - 1][AColuna - 1] := FLigacoes[ALinha - 1][AColuna - 1] or ABits;
end;

// Como no PDF, um traço de uma célula só não aparece.
procedure TGradeDeMolduras.Horizontal(ALinha, AColuna1, AColuna2: Integer; ATraco: TTraco);
var
  Coluna: Integer;
  Bits: Byte;
begin
  if AColuna2 <= AColuna1 then
    Exit;
  for Coluna := AColuna1 to AColuna2 do
  begin
    Bits := 0;
    if Coluna < AColuna2 then
      Bits := Bits or paraDireita;
    if Coluna > AColuna1 then
      Bits := Bits or paraEsquerda;
    if ATraco = trDuplo then
      Bits := Bits or horizontalDupla;
    Ligar(ALinha, Coluna, Bits);
  end;
end;

procedure TGradeDeMolduras.Vertical(AColuna, ALinha1, ALinha2: Integer; ATraco: TTraco);
var
  Linha: Integer;
  Bits: Byte;
begin
  if ALinha2 <= ALinha1 then
    Exit;
  for Linha := ALinha1 to ALinha2 do
  begin
    Bits := 0;
    if Linha < ALinha2 then
      Bits := Bits or paraBaixo;
    if Linha > ALinha1 then
      Bits := Bits or paraCima;
    if ATraco = trDuplo then
      Bits := Bits or verticalDupla;
    Ligar(Linha, AColuna, Bits);
  end;
end;

procedure TGradeDeMolduras.Adicionar(AComando: TComando);
var
  Area: TComandoArea;
  Traco: TTraco;
begin
  if AComando is TComandoTraco then
  begin
    Area := TComandoArea(AComando);
    Traco := TComandoTraco(AComando).Traco;
    if Area.Linha1 = Area.Linha2 then
      Horizontal(Area.Linha1, Area.Coluna1, Area.Coluna2, Traco)
    else
      Vertical(Area.Coluna1, Area.Linha1, Area.Linha2, Traco);
  end
  else if AComando is TComandoCaixa then
  begin
    Area := TComandoArea(AComando);
    Traco := TComandoCaixa(AComando).Traco;
    Horizontal(Area.Linha1, Area.Coluna1, Area.Coluna2, Traco);
    Horizontal(Area.Linha2, Area.Coluna1, Area.Coluna2, Traco);
    Vertical(Area.Coluna1, Area.Linha1, Area.Linha2, Traco);
    Vertical(Area.Coluna2, Area.Linha1, Area.Linha2, Traco);
  end;
end;

function TGradeDeMolduras.Caractere(ALinha, AColuna: Integer; AGraficos: Boolean): Char;
var
  Bits: Byte;
  TemHorizontal, TemVertical, Dupla: Boolean;
begin
  Bits := FLigacoes[ALinha - 1][AColuna - 1];
  TemHorizontal := Bits and (paraDireita or paraEsquerda) <> 0;
  TemVertical := Bits and (paraCima or paraBaixo) <> 0;
  if not (TemHorizontal or TemVertical) then
    Exit(' ');

  // No encontro de traços diferentes, o desenho é duplo só se os dois forem.
  Dupla := (not TemHorizontal or (Bits and horizontalDupla <> 0)) and
    (not TemVertical or (Bits and verticalDupla <> 0));

  if AGraficos then
  begin
    if Dupla then
      Result := Duplos[Bits and 15]
    else
      Result := Simples[Bits and 15];
  end
  else if TemHorizontal and TemVertical then
    Result := '+'
  else if TemVertical then
    Result := '|'
  else if Dupla then
    Result := '='
  else
    Result := '-';
end;

function MontarLinhasImpressas(ADocumento: TDocumento; AIndice: Integer; AColuna: Double;
  const ALargura: TLarguraDoCaractere; AMoldura: TMolduraImpressa; AGraficos,
  ABarrasComoTexto: Boolean): TArray<TLinhaImpressa>;
var
  Config: TConfiguracaoPagina;
  Molduras: TGradeDeMolduras;
  Textos: TArray<TList<TTrechoImpresso>>;
  /// Colunas de cada linha em que há um caractere de moldura que nenhum texto encobre.
  Visiveis: TArray<TArray<Char>>;

  // AAncora e AAlinhamento como no documento: coluna inicial, central ou final.
  procedure Anotar(ALinha: Integer; AAncora: Double; AAlinhamento: TAlinhamento;
    const ATexto: string; AEstilos: TEstilos);
  var
    Trecho: TTrechoImpresso;
    I: Integer;
  begin
    Trecho.Texto := ATexto;
    for I := 1 to Length(Trecho.Texto) do
      if (Trecho.Texto[I] < ' ') or (Trecho.Texto[I] = #127) then
        Trecho.Texto[I] := ' ';
    // Espaços sem sublinhado não imprimem nada.
    if (Trecho.Texto = '') or
      (not (esSublinhado in AEstilos) and (Trim(Trecho.Texto) = '')) then
      Exit;

    Trecho.Largura := Length(Trecho.Texto) * ALargura(AEstilos);
    case AAlinhamento of
      alinDireita: Trecho.X := AAncora * AColuna - Trecho.Largura;
      alinCentro: Trecho.X := (AAncora - 1) * AColuna - Trecho.Largura / 2;
    else
      Trecho.X := (AAncora - 1) * AColuna;
    end;
    Trecho.X := Max(0.0, Trecho.X);
    Trecho.Estilos := AEstilos;
    Trecho.Moldura := False;
    Textos[ALinha - 1].Add(Trecho);
  end;

  // Esconde as células cobertas por um caractere visível de algum texto.
  procedure EncobrirMolduras(ALinha: Integer);
  var
    Trecho: TTrechoImpresso;
    I, Coluna: Integer;
    Passo, Inicio: Double;
  begin
    for Trecho in Textos[ALinha] do
    begin
      Passo := Trecho.Largura / Length(Trecho.Texto);
      for I := 1 to Length(Trecho.Texto) do
        if (Trecho.Texto[I] <> ' ') or (esSublinhado in Trecho.Estilos) then
        begin
          Inicio := Trecho.X + (I - 1) * Passo;
          for Coluna := Max(0, Floor((Inicio + Folga) / AColuna)) to
            Min(Config.Colunas - 1, Ceil((Inicio + Passo - Folga) / AColuna) - 1) do
            Visiveis[ALinha][Coluna] := ' ';
        end;
    end;
  end;

  function SobreMoldura(ALinha: Integer; AInicio, ALarguraDoTrecho: Double): Boolean;
  var
    Coluna: Integer;
  begin
    for Coluna := Max(0, Floor((AInicio + Folga) / AColuna)) to
      Min(Config.Colunas - 1, Ceil((AInicio + ALarguraDoTrecho - Folga) / AColuna) - 1) do
      if Visiveis[ALinha][Coluna] <> ' ' then
        Exit(True);
    Result := False;
  end;

  // Um espaço do texto que passa sobre uma linha divide o texto, para ela continuar aparecendo.
  procedure Dividir(ALinha: Integer; const ATrecho: TTrechoImpresso;
    ASaida: TList<TTrechoImpresso>);
  var
    I, Primeiro: Integer;
    Passo: Double;

    procedure Guardar(AAte: Integer);
    var
      Pedaco: TTrechoImpresso;
    begin
      Pedaco := ATrecho;
      Pedaco.Texto := Copy(ATrecho.Texto, Primeiro, AAte - Primeiro + 1);
      if not (esSublinhado in ATrecho.Estilos) then
      begin
        Pedaco.Texto := Pedaco.Texto.TrimRight([' ']);
        while (Pedaco.Texto <> '') and (Pedaco.Texto[1] = ' ') do
        begin
          Delete(Pedaco.Texto, 1, 1);
          Inc(Primeiro);
        end;
      end;
      if Pedaco.Texto = '' then
        Exit;
      Pedaco.X := ATrecho.X + (Primeiro - 1) * Passo;
      Pedaco.Largura := Length(Pedaco.Texto) * Passo;
      ASaida.Add(Pedaco);
    end;

  begin
    Passo := ATrecho.Largura / Length(ATrecho.Texto);
    Primeiro := 1;
    for I := 1 to Length(ATrecho.Texto) do
      if (ATrecho.Texto[I] = ' ') and SobreMoldura(ALinha, ATrecho.X + (I - 1) * Passo, Passo) then
      begin
        if I > Primeiro then
          Guardar(I - 1);
        Primeiro := I + 1;
      end;
    if Primeiro <= Length(ATrecho.Texto) then
      Guardar(Length(ATrecho.Texto));
  end;

  procedure AnotarMolduras(ALinha: Integer; ASaida: TList<TTrechoImpresso>);
  var
    Coluna, Primeira: Integer;
    Trecho: TTrechoImpresso;
  begin
    Coluna := 0;
    while Coluna < Config.Colunas do
      if Visiveis[ALinha][Coluna] = ' ' then
        Inc(Coluna)
      else
      begin
        Primeira := Coluna;
        Trecho.Texto := '';
        while (Coluna < Config.Colunas) and (Visiveis[ALinha][Coluna] <> ' ') do
        begin
          Trecho.Texto := Trecho.Texto + Visiveis[ALinha][Coluna];
          Inc(Coluna);
        end;
        Trecho.X := Primeira * AColuna;
        Trecho.Largura := (Coluna - Primeira) * AColuna;
        Trecho.Estilos := [];
        Trecho.Moldura := True;
        ASaida.Add(Trecho);
      end;
  end;

  function Ordenar(ALista: TList<TTrechoImpresso>): TLinhaImpressa;
  var
    I, J: Integer;
    Atual: TTrechoImpresso;
  begin
    Result := ALista.ToArray;
    // Por inserção, para os trechos de mesma posição ficarem na ordem em que foram criados.
    for I := 1 to High(Result) do
    begin
      Atual := Result[I];
      J := I - 1;
      while (J >= 0) and (Result[J].X > Atual.X + Folga) do
      begin
        Result[J + 1] := Result[J];
        Dec(J);
      end;
      Result[J + 1] := Atual;
    end;
  end;

var
  Comando: TComando;
  Texto: TComandoTexto;
  Barras: TComandoBarras;
  Trecho: TTrechoImpresso;
  Saida: TList<TTrechoImpresso>;
  Linha, Coluna: Integer;
begin
  Config := ADocumento.Configuracao;
  Molduras := nil;
  Saida := nil;
  SetLength(Textos, Config.Linhas);
  try
    Molduras := TGradeDeMolduras.Create(Config.Linhas, Config.Colunas);
    Saida := TList<TTrechoImpresso>.Create;
    for Linha := 0 to Config.Linhas - 1 do
      Textos[Linha] := TList<TTrechoImpresso>.Create;

    for Comando in ADocumento.Paginas[AIndice].Comandos do
      if Comando is TComandoTexto then
      begin
        Texto := TComandoTexto(Comando);
        Anotar(Texto.Linha, Texto.Ancora, Texto.Alinhamento,
          ResolverTexto(Texto.Texto, AIndice + 1, ADocumento.Paginas.Count), Texto.Estilos);
      end
      else if ABarrasComoTexto and (Comando is TComandoBarras) then
      begin
        Barras := TComandoBarras(Comando);
        if Barras.MostrarTexto then
          // Centralizado nas colunas do código, na linha em que aparece nas outras saídas.
          Anotar(Barras.Linha2, Max((Barras.Coluna1 + Barras.Coluna2 + 1) / 2,
            Barras.Coluna1 + Length(Barras.Codigo.Texto) *
            ALargura([]) / AColuna / 2), alinCentro, Barras.Codigo.Texto, []);
      end
      else if AMoldura <> miNenhuma then
        Molduras.Adicionar(Comando);

    SetLength(Visiveis, Config.Linhas);
    SetLength(Result, Config.Linhas);
    for Linha := 0 to Config.Linhas - 1 do
    begin
      SetLength(Visiveis[Linha], Config.Colunas);
      for Coluna := 0 to Config.Colunas - 1 do
        Visiveis[Linha][Coluna] := Molduras.Caractere(Linha + 1, Coluna + 1,
          AGraficos and (AMoldura = miGrafica));
      EncobrirMolduras(Linha);

      Saida.Clear;
      AnotarMolduras(Linha, Saida);
      for Trecho in Textos[Linha] do
        Dividir(Linha, Trecho, Saida);
      Result[Linha] := Ordenar(Saida);
    end;
  finally
    for Linha := 0 to High(Textos) do
      Textos[Linha].Free;
    Saida.Free;
    Molduras.Free;
  end;
end;

function CodificarParaImpressora(const ATexto: string; APagina: TPaginaDeCodigo): TBytes;
var
  Limpo: TStringBuilder;
  Codificacao: TEncoding;
  I: Integer;
  C: Char;
begin
  Limpo := TStringBuilder.Create(Length(ATexto));
  try
    I := 1;
    while I <= Length(ATexto) do
    begin
      C := ATexto[I];
      if (C < ' ') or (C = #127) then
        Limpo.Append(' ')
      else if (C >= #$D800) and (C <= #$DFFF) then
      begin
        // Um caractere fora do plano básico ocupa uma posição só.
        Limpo.Append('?');
        if (C <= #$DBFF) and (I < Length(ATexto)) and (ATexto[I + 1] >= #$DC00) and
          (ATexto[I + 1] <= #$DFFF) then
          Inc(I);
      end
      else
        Limpo.Append(C);
      Inc(I);
    end;

    Codificacao := TEncoding.GetEncoding(NumeroDaPagina[APagina]);
    try
      Result := Codificacao.GetBytes(Limpo.ToString);
    finally
      Codificacao.Free;
    end;
  finally
    Limpo.Free;
  end;

  // A conversão do Windows troca alguns sinais por códigos de controle (a seta para a esquerda
  // viraria ESC): um texto nunca pode virar um comando da impressora.
  for I := 0 to High(Result) do
    if (Result[I] < 32) or (Result[I] = 127) then
      Result[I] := Ord('?');
end;

function TemCaracteresGraficos(APagina: TPaginaDeCodigo): Boolean;
begin
  Result := APagina <> pcWPC1252;
end;

end.
