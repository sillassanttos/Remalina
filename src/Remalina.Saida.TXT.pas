/// Saída em texto simples: cada linha da grade vira uma linha do arquivo e cada coluna, um
/// caractere. Negrito, cores, fundos e imagens não existem em texto e ficam de fora.
///
/// Códigos de barras viram apenas o texto legível, centralizado na última linha da área deles.
/// QR Codes e códigos sem texto legível não aparecem, e o caso é anotado em Avisos.
///
/// Os textos mantêm o alinhamento nas colunas. Textos condensados ocupam mais colunas aqui do
/// que no PDF: se um encostar no seguinte, o seguinte vai para a direita e o caso é anotado em
/// Avisos. Nenhum texto é cortado.
unit Remalina.Saida.TXT;

interface

uses
  System.SysUtils, System.Classes, System.Math, System.Generics.Collections,
  System.Generics.Defaults,
  Remalina.Tipos, Remalina.Documento, Remalina.Desenho, Remalina.Saida.Arquivo;

type
  /// Como mostrar linhas e caixas: com - = | +, com os caracteres gráficos do Unicode ou nada.
  TMolduraTXT = (mtSimples, mtGrafica, mtNenhuma);

  /// Windows-1252 serve a programas antigos; nela as molduras gráficas viram as simples.
  TCodificacaoTXT = (ctUTF8, ctWindows1252);

  TExportadorTXT = class
  private
    FMoldura: TMolduraTXT;
    FCodificacao: TCodificacaoTXT;
    FSepararPaginas: Boolean;
    FAvisos: TStringList;
    procedure GerarPagina(ADocumento: TDocumento; AIndice: Integer; ASaida: TStringList);
  public
    constructor Create;
    destructor Destroy; override;
    /// O relatório inteiro, com linhas terminadas em CR LF.
    function Gerar(ADocumento: TDocumento): string;
    procedure Salvar(ADocumento: TDocumento; ADestino: TStream);
    /// Grava em arquivo, criando a pasta se preciso.
    procedure SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);

    property Moldura: TMolduraTXT read FMoldura write FMoldura;
    property Codificacao: TCodificacaoTXT read FCodificacao write FCodificacao;
    /// Põe o caractere de nova página (form feed) entre as páginas (ligado por padrão). Sem
    /// ele, cada página sai com todas as linhas da grade.
    property SepararPaginas: Boolean read FSepararPaginas write FSepararPaginas;
    /// Textos deslocados para não encobrir outro e códigos que ficaram de fora, na última
    /// geração.
    property Avisos: TStringList read FAvisos;
  end;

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

type
  TTrecho = record
    Coluna: Integer;
    /// Ordem de criação, para desempatar.
    Ordem: Integer;
    Texto: string;
  end;

constructor TExportadorTXT.Create;
begin
  inherited Create;
  FAvisos := TStringList.Create;
  FSepararPaginas := True;
end;

destructor TExportadorTXT.Destroy;
begin
  FAvisos.Free;
  inherited;
end;

procedure TExportadorTXT.GerarPagina(ADocumento: TDocumento; AIndice: Integer;
  ASaida: TStringList);
var
  Config: TConfiguracaoPagina;
  Ligacoes: TArray<TArray<Byte>>;
  Trechos: TArray<TList<TTrecho>>;
  Graficas: Boolean;

  procedure Ligar(ALinha, AColuna: Integer; ABits: Byte);
  begin
    Ligacoes[ALinha - 1][AColuna - 1] := Ligacoes[ALinha - 1][AColuna - 1] or ABits;
  end;

  // Como no PDF, um traço de uma célula só não aparece.
  procedure Horizontal(ALinha, AColuna1, AColuna2: Integer; ATraco: TTraco);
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

  procedure Vertical(AColuna, ALinha1, ALinha2: Integer; ATraco: TTraco);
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

  function CaractereDaMoldura(ABits: Byte): Char;
  var
    TemHorizontal, TemVertical, Dupla: Boolean;
  begin
    TemHorizontal := ABits and (paraDireita or paraEsquerda) <> 0;
    TemVertical := ABits and (paraCima or paraBaixo) <> 0;
    if not (TemHorizontal or TemVertical) then
      Exit(' ');

    // No encontro de traços diferentes, o desenho é duplo só se os dois forem.
    Dupla := (not TemHorizontal or (ABits and horizontalDupla <> 0)) and
      (not TemVertical or (ABits and verticalDupla <> 0));

    if Graficas then
    begin
      if Dupla then
        Result := Duplos[ABits and 15]
      else
        Result := Simples[ABits and 15];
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

  procedure Anotar(ALinha: Integer; AAncora: Double; AAlinhamento: TAlinhamento;
    const ATexto: string; AOrdem: Integer);
  var
    Trecho: TTrecho;
    I: Integer;
  begin
    Trecho.Texto := ATexto;
    for I := 1 to Length(Trecho.Texto) do
      if (Trecho.Texto[I] < ' ') or (Trecho.Texto[I] = #127) then
        Trecho.Texto[I] := ' ';
    if Trecho.Texto = '' then
      Exit;

    // Aqui cada caractere ocupa uma coluna, qualquer que seja o estilo.
    case AAlinhamento of
      alinDireita: Trecho.Coluna := Floor(AAncora + 0.000001) - Length(Trecho.Texto) + 1;
      alinCentro: Trecho.Coluna := Floor(AAncora - Length(Trecho.Texto) / 2 + 0.000001);
    else
      Trecho.Coluna := Floor(AAncora + 0.000001);
    end;
    Trecho.Coluna := Max(1, Trecho.Coluna);
    Trecho.Ordem := AOrdem;
    Trechos[ALinha - 1].Add(Trecho);
  end;

  procedure AnotarTexto(AComando: TComandoTexto; AOrdem: Integer);
  begin
    Anotar(AComando.Linha, AComando.Ancora, AComando.Alinhamento,
      ResolverTexto(AComando.Texto, AIndice + 1, ADocumento.Paginas.Count), AOrdem);
  end;

  procedure FicouDeFora(AComando: TComandoArea; const ANome: string);
  begin
    FAvisos.Add(Format('Página %d, linha %d: %s não aparece no TXT.',
      [AIndice + 1, AComando.Linha1, ANome]));
  end;

  procedure AnotarBarras(AComando: TComandoBarras; AOrdem: Integer);
  begin
    if AComando.MostrarTexto then
      // Centralizado nas colunas do código, na linha em que aparece nas outras saídas.
      Anotar(AComando.Linha2, Max((AComando.Coluna1 + AComando.Coluna2 + 1) / 2,
        AComando.Coluna1 + Length(AComando.Codigo.Texto) / 2), alinCentro,
        AComando.Codigo.Texto, AOrdem)
    else
      FicouDeFora(AComando, 'código de barras sem texto legível');
  end;

  function MontarLinha(ALinha: Integer): string;
  var
    Celulas: TStringBuilder;
    Trecho: TTrecho;
    Coluna, Posicao, Fim, I: Integer;
  begin
    Celulas := TStringBuilder.Create;
    try
      for Coluna := 0 to Config.Colunas - 1 do
        Celulas.Append(CaractereDaMoldura(Ligacoes[ALinha][Coluna]));

      Trechos[ALinha].Sort(TComparer<TTrecho>.Construct(
        function(const A, B: TTrecho): Integer
        begin
          Result := A.Coluna - B.Coluna;
          if Result = 0 then
            Result := A.Ordem - B.Ordem;
        end));

      // Última coluna ocupada por um texto.
      Fim := 0;
      for Trecho in Trechos[ALinha] do
      begin
        Posicao := Trecho.Coluna;
        if Posicao <= Fim then
        begin
          // Deixa um espaço entre os dois.
          Posicao := Fim + 2;
          FAvisos.Add(Format('Página %d, linha %d: texto deslocado da coluna %d para a %d: %s',
            [AIndice + 1, ALinha + 1, Trecho.Coluna, Posicao, Trecho.Texto]));
        end;
        Fim := Posicao + Length(Trecho.Texto) - 1;
        while Celulas.Length < Fim do
          Celulas.Append(' ');
        for I := 1 to Length(Trecho.Texto) do
          // Um espaço não apaga a linha que passa por ali.
          if Trecho.Texto[I] <> ' ' then
            Celulas.Chars[Posicao + I - 2] := Trecho.Texto[I];
      end;
      Result := Celulas.ToString.TrimRight([' ']);
    finally
      Celulas.Free;
    end;
  end;

var
  Pagina: TPagina;
  Comando: TComando;
  Area: TComandoArea;
  I, Ordem, Ultima: Integer;
  Linhas: TArray<string>;
begin
  Config := ADocumento.Configuracao;
  Pagina := ADocumento.Paginas[AIndice];
  Graficas := (FMoldura = mtGrafica) and (FCodificacao = ctUTF8);

  SetLength(Ligacoes, Config.Linhas);
  SetLength(Trechos, Config.Linhas);
  try
    for I := 0 to Config.Linhas - 1 do
    begin
      SetLength(Ligacoes[I], Config.Colunas);
      Trechos[I] := TList<TTrecho>.Create;
    end;

    Ordem := 0;
    for Comando in Pagina.Comandos do
    begin
      Inc(Ordem);
      if Comando is TComandoTexto then
        AnotarTexto(TComandoTexto(Comando), Ordem)
      else if Comando is TComandoBarras then
        AnotarBarras(TComandoBarras(Comando), Ordem)
      else if Comando is TComandoQR then
        FicouDeFora(TComandoQR(Comando), 'QR Code')
      else if (FMoldura <> mtNenhuma) and (Comando is TComandoTraco) then
      begin
        Area := TComandoArea(Comando);
        if Area.Linha1 = Area.Linha2 then
          Horizontal(Area.Linha1, Area.Coluna1, Area.Coluna2, TComandoTraco(Comando).Traco)
        else
          Vertical(Area.Coluna1, Area.Linha1, Area.Linha2, TComandoTraco(Comando).Traco);
      end
      else if (FMoldura <> mtNenhuma) and (Comando is TComandoCaixa) then
      begin
        Area := TComandoArea(Comando);
        Horizontal(Area.Linha1, Area.Coluna1, Area.Coluna2, TComandoCaixa(Comando).Traco);
        Horizontal(Area.Linha2, Area.Coluna1, Area.Coluna2, TComandoCaixa(Comando).Traco);
        Vertical(Area.Coluna1, Area.Linha1, Area.Linha2, TComandoCaixa(Comando).Traco);
        Vertical(Area.Coluna2, Area.Linha1, Area.Linha2, TComandoCaixa(Comando).Traco);
      end;
    end;

    SetLength(Linhas, Config.Linhas);
    Ultima := -1;
    for I := 0 to Config.Linhas - 1 do
    begin
      Linhas[I] := MontarLinha(I);
      if Linhas[I] <> '' then
        Ultima := I;
    end;
    // Com o separador de páginas, as linhas vazias do fim não são necessárias.
    if not FSepararPaginas then
      Ultima := Config.Linhas - 1;
    for I := 0 to Ultima do
      ASaida.Add(Linhas[I]);
  finally
    for I := 0 to High(Trechos) do
      Trechos[I].Free;
  end;
end;

function TExportadorTXT.Gerar(ADocumento: TDocumento): string;
var
  Saida: TStringBuilder;
  Linhas: TStringList;
  Linha: string;
  I: Integer;
begin
  ADocumento.ExigirPaginas;
  FAvisos.Clear;
  Linhas := nil;
  Saida := TStringBuilder.Create;
  try
    Linhas := TStringList.Create;
    for I := 0 to ADocumento.Paginas.Count - 1 do
    begin
      Linhas.Clear;
      GerarPagina(ADocumento, I, Linhas);
      if FSepararPaginas and (I > 0) then
        Saida.Append(#12);
      for Linha in Linhas do
        Saida.Append(Linha).Append(#13#10);
    end;
    Result := Saida.ToString;
  finally
    Linhas.Free;
    Saida.Free;
  end;
end;

procedure TExportadorTXT.Salvar(ADocumento: TDocumento; ADestino: TStream);
var
  Texto: string;
  Bytes: TBytes;
begin
  Texto := Gerar(ADocumento);
  if FCodificacao = ctWindows1252 then
    Bytes := CodificarWinAnsi(Texto)
  else
    // A marca no começo ajuda os programas a reconhecer os acentos.
    Bytes := TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes(Texto);
  if Length(Bytes) > 0 then
    ADestino.WriteBuffer(Bytes[0], Length(Bytes));
end;

procedure TExportadorTXT.SalvarEmArquivo(ADocumento: TDocumento; const AArquivo: string);
begin
  GravarArquivo(AArquivo,
    procedure(ADestino: TStream)
    begin
      Salvar(ADocumento, ADestino);
    end);
end;

end.
