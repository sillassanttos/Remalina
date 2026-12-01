/// DANFE: o documento auxiliar da Nota Fiscal Eletrônica (modelo 55), em A4 retrato (ou paisagem),
/// a partir do XML lido por Remalina.NFe. Só desenha: não assina, não transmite e não consulta a
/// SEFAZ.
///
/// Leiaute conforme os documentos do Portal Nacional da NF-e vigentes em 30/11/2026:
/// - NT 2026.010, versão 1.00 (DANFE da reforma tributária, produção em 01/12/2026), modelo
///   vertical;
/// - MOC 7.0, Anexo II (DANFE e código de barras), nas regras que a NT não muda;
/// - MOC 7.0, Anexo III (contingência da NF-e);
/// - NT 2026.004, versão 1.01, e NT Conjunta 2025.001 (CNPJ e chave de acesso com letras).
unit Remalina.DANFE.NFe;

interface

uses
  System.SysUtils, System.Math, System.Generics.Collections,
  Remalina.Tipos, Remalina.Relatorio, Remalina.Texto, Remalina.DFe, Remalina.NFe;

type
  /// Monta o DANFE em A4 retrato, em uma grade de 155 colunas (20 por polegada) por 134
  /// linhas (12 por polegada). Serve ao PDF, ao HTML, à tela e à impressora do Windows; o TXT,
  /// o ESC/P e o ESC/POS não desenham o documento.
  TDanfeNFe = class
  private type
    /// Um texto de um item, na posição dele dentro das linhas do item.
    TTextoDoItem = record
      Linha: Integer;
      Coluna: Integer;
      ADireita: Boolean;
      Texto: string;
    end;

    /// Um item já dividido em linhas.
    TLinhasDoItem = record
      Altura: Integer;
      Textos: TArray<TTextoDoItem>;
    end;

    /// Uma linha das informações complementares.
    TLinhaDeInformacao = record
      Texto: string;
      Negrito: Boolean;
    end;
  private
    FImprimirCanhoto: Boolean;
    FProtocoloEPEC: string;
    FPaisagem: Boolean;

    // Estado durante a montagem.
    FRelatorio: TRemalina;
    FNota: TNFe;
    /// Diferença para o UTC, em minutos, do horário local mostrado.
    FFuso: Integer;
    FInformacoes: TList<TLinhaDeInformacao>;
    FProximaInformacao: Integer;
    FLarguraDasInformacoes: Integer;
    /// O que não coube nos quadros e segue nas informações complementares.
    FExcedentes: TList<string>;
    /// Linhas da folha em uso (134 no retrato, 93 na paisagem).
    FLinhas: Integer;
    /// Primeira linha do quadro de dados adicionais da primeira folha (o título dele).
    FLinhaDosDadosAdicionais: Integer;
    /// Falso quando o quadro de dados adicionais não cabe na primeira folha (paisagem).
    FDadosNaPrimeiraFolha: Boolean;

    /// Coluna da grade lógica (155 colunas, como no retrato) para a coluna física da folha.
    /// No retrato é a mesma; na paisagem, as colunas lógicas se alargam na mesma proporção.
    function P(AColuna: Integer): Integer;
    // Desenho em colunas lógicas: convertem para a folha antes de escrever.
    procedure TextoDanfe(ALinha, AColuna: Integer; const ATexto: string;
      AEstilos: TEstilos = []; ACor: TCor = corPreto);
    procedure TextoDireitaDanfe(ALinha, AColunaFinal: Integer; const ATexto: string;
      AEstilos: TEstilos = []; ACor: TCor = corPreto);
    procedure TextoCentralizadoDanfe(ALinha, AColunaInicial, AColunaFinal: Integer;
      const ATexto: string; AEstilos: TEstilos = []; ACor: TCor = corPreto);
    procedure CaixaDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure LinhaHorizontalDanfe(ALinha, AColunaInicial, AColunaFinal: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure LinhaVerticalDanfe(AColuna, ALinhaInicial, ALinhaFinal: Integer;
      ATraco: TTraco = trSimples; ACor: TCor = corPreto);
    procedure CodigoDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
      ASimbologia: TSimbologia; const ADados: string; AMostrarTexto: Boolean = True);
    procedure QRDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: string);

    procedure Rotulo(ALinha, AColuna: Integer; const ATexto: string);
    procedure Valor(ALinha, AColuna1, AColuna2: Integer; const ATexto: string;
      AAlinhamento: TAlinhamento; AEstilos: TEstilos; const ARotulo: string);
    procedure Campo(ALinha, AColuna1, AColuna2: Integer; const ARotulo, AValor: string;
      AAlinhamento: TAlinhamento = alinEsquerda; AEstilos: TEstilos = []);
    /// Uma fileira de campos de valores, entre as colunas de AColunas.
    procedure Valores(ALinha: Integer; const AColunas: array of Integer;
      const ARotulos, AValores: array of string);
    procedure Titulo(ALinha: Integer; const ATexto: string);
    procedure Centralizado(ALinha, AColuna1, AColuna2: Integer; const ATexto: string;
      AEstilos: TEstilos);

    procedure Canhoto(ALinha: Integer);
    function Cabecalho(ALinha: Integer; APrimeiraFolha: Boolean): Integer;
    procedure Emitente(ALinha: Integer);
    procedure IdentificacaoDoDocumento(ALinha: Integer);
    procedure ChaveEProtocolo(ALinha: Integer);
    function Destinatario(ALinha: Integer): Integer;
    function Fatura(ALinha: Integer): Integer;
    function TotaisDaNota(ALinha: Integer): Integer;
    function TotaisDoICMS(ALinha: Integer): Integer;
    function TotaisDaReforma(ALinha: Integer): Integer;
    function TotaisDoISSQN(ALinha: Integer): Integer;
    function Transporte(ALinha: Integer): Integer;

    procedure PrepararInformacoes;
    procedure InformacaoNaLinha(ALinha, AColuna: Integer; const AInformacao: TLinhaDeInformacao);
    procedure DadosAdicionais;
    procedure ContinuacaoDasInformacoes(ALinha: Integer);

    function LinhasDoItem(const AItem: TItemNFe): TLinhasDoItem;
    procedure CabecalhoDosItens(ALinha, ABase: Integer);
    procedure DesenharFolhas(APrimeiraLinhaDosItens: Integer);
    procedure Anotar(const AAviso: string);
  public
    constructor Create;

    /// Descarta o conteúdo de ARelatorio, define a página, desenha o DANFE e o finaliza.
    /// O que merecer atenção fica em ARelatorio.Avisos.
    procedure Montar(const ANota: TNFe; ARelatorio: TRemalina);

    /// O recibo de entrega, no alto da primeira folha.
    property ImprimirCanhoto: Boolean read FImprimirCanhoto write FImprimirCanhoto;
    /// Número, data e hora do protocolo do evento EPEC, que não vem no XML da NF-e. É
    /// obrigatório na contingência EPEC ainda não autorizada.
    property ProtocoloEPEC: string read FProtocoloEPEC write FProtocoloEPEC;
    /// A4 deitado (223 colunas por 93 linhas) em vez do retrato (155 por 134). Padrão: retrato.
    property Paisagem: Boolean read FPaisagem write FPaisagem;
  end;

/// Os 36 caracteres do código de barras "Dados da NF-e", impresso na contingência com
/// formulário de segurança (MOC 7.0, Anexo II, item 3.9.2).
function DadosAdicionaisDaNFe(const ANota: TNFe): string;

implementation

const
  Colunas = 155;
  Linhas = 134;
  /// A4 paisagem com 18 pontos de margem, a 12 por polegada: 93 linhas.
  LinhasDaPaisagem = 93;
  /// Colunas físicas de A4 paisagem com 18 pontos de margem, a 20 por polegada.
  ColunasFisicasDaPaisagem = 223;
  /// A4 retrato com 0,63 cm de margem; o manual pede de 0,2 a 0,8 cm.
  Margem = 18;

  /// Colunas ocupadas por um caractere em cada densidade.
  ColunasEm17cpp = 7 / 6;
  ColunasEm15cpp = 4 / 3;

  /// Bordas das colunas do quadro dos itens.
  ItemCST = 26;
  ItemQuantidade = 37;
  ItemUnitario = 50;
  ItemTotal = 64;
  ItemBases = 78;
  ItemAliquotas = 98;
  ItemValores = 124;
  /// Primeira linha dos itens nas folhas seguintes: cabeçalho e títulos do quadro.
  PrimeiraLinhaDosItensSeguintes = 28;
  /// Menor espaço em que um item enorme começa já na primeira folha.
  MinimoDeLinhasDeItens = 6;

  /// Fileiras de duplicatas no quadro; as seguintes vão para as informações complementares.
  MaximoDeFileirasDeDuplicatas = 20;
  MaximoDeVolumes = 3;

  ConsultaDeAutenticidade = 'Consulta de autenticidade no portal nacional da NF-e';

// O número de caracteres que cabe entre duas bordas.
function Cabem(AColuna1, AColuna2: Integer; AColunasPorCaractere: Double = 1): Integer;
begin
  Result := Floor((AColuna2 - AColuna1 - 1) / AColunasPorCaractere + 0.000001);
end;

function ValorOuZero(const ATexto: string): Currency;
begin
  if ATexto = '' then
    Result := 0
  else
    Result := ValorDFe(ATexto);
end;

function Dinheiro(const ATexto: string): string;
begin
  if ATexto = '' then
    Result := ''
  else
    Result := FormatarDecimalDFe(ATexto, 2);
end;

function Porcentagem(const ATexto: string): string;
begin
  if ATexto = '' then
    Result := ''
  else
    Result := FormatarDecimalDFe(ATexto, 2) + '%';
end;

function Peso(const ATexto: string): string;
begin
  if ATexto = '' then
    Result := ''
  else
    Result := FormatarDecimalDFe(ATexto, 3);
end;

function ComZeros(const ATexto: string; ATamanho: Integer): string;
begin
  Result := ATexto;
  while Length(Result) < ATamanho do
    Result := '0' + Result;
end;

function NumeroDaNota(const ANumero: string): string;
begin
  Result := ComZeros(ANumero, 9);
  Insert('.', Result, Length(Result) - 2);
  Insert('.', Result, Length(Result) - 6);
end;

function Data(const AHorario: TDateTime; const AFormato: string = 'dd/mm/yyyy'): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DateSeparator := '/';
  Formato.TimeSeparator := ':';
  Result := FormatDateTime(AFormato, AHorario, Formato);
end;

// "AAAA-MM-DD" vira "DD/MM/AAAA"; outro conteúdo não é alterado.
function DataDoXML(const ATexto: string): string;
begin
  if (Length(ATexto) = 10) and (ATexto[5] = '-') and (ATexto[8] = '-') then
    Result := Copy(ATexto, 9, 2) + '/' + Copy(ATexto, 6, 2) + '/' + Copy(ATexto, 1, 4)
  else
    Result := ATexto;
end;

function Documento(const AParticipante: TParticipanteNFe): string;
begin
  case AParticipante.Tipo of
    tiCNPJ: Result := FormatarCNPJ(AParticipante.Identificacao);
    tiCPF: Result := FormatarCPF(AParticipante.Identificacao);
  else
    Result := AParticipante.Identificacao;
  end;
  Result := EmUmaLinhaDFe(Result);
end;

function Telefone(const AFone: string): string;
var
  C: Char;
begin
  Result := EmUmaLinhaDFe(AFone);
  for C in AFone do
    if not CharInSet(C, ['0'..'9']) then
      Exit;
  case Length(AFone) of
    10: Result := '(' + Copy(AFone, 1, 2) + ') ' + Copy(AFone, 3, 4) + '-' + Copy(AFone, 7, 4);
    11: Result := '(' + Copy(AFone, 1, 2) + ') ' + Copy(AFone, 3, 5) + '-' + Copy(AFone, 8, 4);
  end;
end;

// "Logradouro, número, complemento"
function Logradouro(const AParticipante: TParticipanteNFe): string;
begin
  Result := AParticipante.Logradouro;
  if AParticipante.Numero <> '' then
    Result := Result + ', ' + AParticipante.Numero;
  if AParticipante.Complemento <> '' then
    Result := Result + ', ' + AParticipante.Complemento;
  Result := EmUmaLinhaDFe(Result);
end;

function DescricaoDoRegime(const ACodigo: string): string;
begin
  if ACodigo = '1' then
    Result := '1 - SIMPLES NACIONAL'
  else if ACodigo = '2' then
    Result := '2 - SIMPLES NACIONAL, EXCESSO DE SUBLIMITE DE RECEITA BRUTA'
  else if ACodigo = '3' then
    Result := '3 - REGIME NORMAL'
  else if ACodigo = '4' then
    Result := '4 - SIMPLES NACIONAL - MEI'
  else
    Result := EmUmaLinhaDFe(ACodigo);
end;

function DescricaoDoFrete(const ACodigo: string): string;
begin
  if ACodigo = '0' then
    Result := '0 - Remetente'
  else if ACodigo = '1' then
    Result := '1 - Destinatário'
  else if ACodigo = '2' then
    Result := '2 - Terceiros'
  else if ACodigo = '3' then
    Result := '3 - Próprio Remetente'
  else if ACodigo = '4' then
    Result := '4 - Próprio Destinatário'
  else if ACodigo = '9' then
    Result := '9 - Sem Transporte'
  else
    Result := EmUmaLinhaDFe(ACodigo);
end;

function EmFormularioDeSeguranca(const ANota: TNFe): Boolean;
begin
  Result := ANota.TipoDeEmissao in [emContingenciaFS, emContingenciaFSDA];
end;

// "1" quando há o imposto destacado na nota; "2" quando não há.
function Destaque(const AValor: string): string;
begin
  if ValorOuZero(AValor) > 0 then
    Result := '1'
  else
    Result := '2';
end;

function DadosAdicionaisDaNFe(const ANota: TNFe): string;
var
  Estado, Identificacao, Total, Forma: string;
  Centavos: Int64;
  Ano, Mes, Dia: Word;
begin
  if not EmFormularioDeSeguranca(ANota) then
    raise ERemalina.Create('Os "Dados da NF-e" só existem na contingência FS ou FS-DA.');
  if not ANota.TemDestinatario then
    raise ERemalina.Create('O XML não tem o destinatário, necessário na contingência.');
  if ANota.TipoDeEmissao = emContingenciaFS then
    Forma := '2'
  else
    Forma := '5';

  // Operação com o exterior: estado 99 e identificação zerada.
  if SameText(ANota.Destinatario.UF, 'EX') or (ANota.Destinatario.Tipo = tiEstrangeiro) then
  begin
    Estado := '99';
    Identificacao := '';
  end
  else
  begin
    // Os dois primeiros dígitos do código do município são o código do estado.
    Estado := Copy(ANota.Destinatario.CodigoDoMunicipio, 1, 2);
    Identificacao := ANota.Destinatario.Identificacao;
  end;
  if Length(Estado) <> 2 then
    raise ERemalina.Create('O XML não tem o código do município do destinatário (cMun).');
  if Length(Identificacao) > 14 then
    raise ERemalina.Create('A identificação do destinatário é longa demais.');

  Centavos := Round(ValorDFe(ANota.Totais.ValorDaNota) * 100);
  Total := IntToStr(Centavos);
  if (Centavos < 0) or (Length(Total) > 14) then
    raise ERemalina.Create('O valor da nota não cabe nos "Dados da NF-e".');

  DecodeDate(ANota.Emissao.Horario, Ano, Mes, Dia);
  Result := Estado + Forma + ComZeros(Identificacao, 14) + ComZeros(Total, 14) +
    Destaque(ANota.Totais.ValorDoICMS) + Destaque(ANota.Totais.ValorDoICMSST) +
    ComZeros(IntToStr(Dia), 2);
  Result := Result + DigitoVerificadorDFe(Result);
end;

constructor TDanfeNFe.Create;
begin
  inherited Create;
  FImprimirCanhoto := True;
  FPaisagem := False;
  FLinhas := Linhas;
end;

procedure TDanfeNFe.Anotar(const AAviso: string);
begin
  FRelatorio.Avisos.Add(AAviso);
end;

function TDanfeNFe.P(AColuna: Integer): Integer;
begin
  if FPaisagem then
    Result := Floor(AColuna * ColunasFisicasDaPaisagem / Colunas + 0.5)
  else
    Result := AColuna;
end;

procedure TDanfeNFe.TextoDanfe(ALinha, AColuna: Integer; const ATexto: string;
  AEstilos: TEstilos; ACor: TCor);
begin
  FRelatorio.Texto(ALinha, P(AColuna), ATexto, AEstilos, ACor);
end;

procedure TDanfeNFe.TextoDireitaDanfe(ALinha, AColunaFinal: Integer; const ATexto: string;
  AEstilos: TEstilos; ACor: TCor);
begin
  FRelatorio.TextoDireita(ALinha, P(AColunaFinal), ATexto, AEstilos, ACor);
end;

procedure TDanfeNFe.TextoCentralizadoDanfe(ALinha, AColunaInicial, AColunaFinal: Integer;
  const ATexto: string; AEstilos: TEstilos; ACor: TCor);
begin
  FRelatorio.TextoCentralizado(ALinha, P(AColunaInicial), P(AColunaFinal), ATexto, AEstilos, ACor);
end;

procedure TDanfeNFe.CaixaDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer; ATraco: TTraco;
  ACor: TCor);
begin
  FRelatorio.Caixa(ALinha1, P(AColuna1), ALinha2, P(AColuna2), ATraco, ACor);
end;

procedure TDanfeNFe.LinhaHorizontalDanfe(ALinha, AColunaInicial, AColunaFinal: Integer;
  ATraco: TTraco; ACor: TCor);
begin
  FRelatorio.LinhaHorizontal(ALinha, P(AColunaInicial), P(AColunaFinal), ATraco, ACor);
end;

procedure TDanfeNFe.LinhaVerticalDanfe(AColuna, ALinhaInicial, ALinhaFinal: Integer;
  ATraco: TTraco; ACor: TCor);
begin
  FRelatorio.LinhaVertical(P(AColuna), ALinhaInicial, ALinhaFinal, ATraco, ACor);
end;

procedure TDanfeNFe.CodigoDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer;
  ASimbologia: TSimbologia; const ADados: string; AMostrarTexto: Boolean);
begin
  FRelatorio.CodigoDeBarras(ALinha1, P(AColuna1), ALinha2, P(AColuna2), ASimbologia, ADados,
    AMostrarTexto);
end;

procedure TDanfeNFe.QRDanfe(ALinha1, AColuna1, ALinha2, AColuna2: Integer; const ADados: string);
begin
  FRelatorio.QRCode(ALinha1, P(AColuna1), ALinha2, P(AColuna2), ADados);
end;

procedure TDanfeNFe.Rotulo(ALinha, AColuna: Integer; const ATexto: string);
begin
  TextoDanfe(ALinha, AColuna + 1, ATexto, [es6pt]);
end;

// O conteúdo de um campo: em 17 colunas por polegada e, se não couber, condensado. O que
// ainda assim passar do campo é cortado, com aviso.
procedure TDanfeNFe.Valor(ALinha, AColuna1, AColuna2: Integer; const ATexto: string;
  AAlinhamento: TAlinhamento; AEstilos: TEstilos; const ARotulo: string);
var
  Texto: string;
begin
  Texto := ATexto;
  if Length(Texto) <= Cabem(P(AColuna1), P(AColuna2), ColunasEm17cpp) then
    AEstilos := AEstilos + [es7pt, es17cpp]
  else
  begin
    AEstilos := AEstilos + [es7pt];
    if Length(Texto) > Cabem(P(AColuna1), P(AColuna2)) then
    begin
      Texto := Copy(Texto, 1, Cabem(P(AColuna1), P(AColuna2)));
      Anotar(Format('Campo "%s" cortado: %s', [ARotulo, ATexto]));
    end;
  end;
  case AAlinhamento of
    alinDireita: TextoDireitaDanfe(ALinha, AColuna2 - 1, Texto, AEstilos);
    alinCentro: TextoCentralizadoDanfe(ALinha, AColuna1 + 1, AColuna2 - 1, Texto, AEstilos);
  else
    TextoDanfe(ALinha, AColuna1 + 1, Texto, AEstilos);
  end;
end;

// Um campo ocupa quatro linhas da grade: borda, rótulo, conteúdo e borda.
procedure TDanfeNFe.Campo(ALinha, AColuna1, AColuna2: Integer; const ARotulo, AValor: string;
  AAlinhamento: TAlinhamento; AEstilos: TEstilos);
begin
  CaixaDanfe(ALinha, AColuna1, ALinha + 3, AColuna2);
  Rotulo(ALinha + 1, AColuna1, ARotulo);
  Valor(ALinha + 2, AColuna1, AColuna2, AValor, AAlinhamento, AEstilos, ARotulo);
end;

procedure TDanfeNFe.Valores(ALinha: Integer; const AColunas: array of Integer;
  const ARotulos, AValores: array of string);
var
  I: Integer;
begin
  for I := 0 to High(ARotulos) do
    Campo(ALinha, AColunas[I], AColunas[I + 1], ARotulos[I], AValores[I], alinDireita);
end;

procedure TDanfeNFe.Titulo(ALinha: Integer; const ATexto: string);
begin
  TextoDanfe(ALinha, 2, ATexto, [es6pt, esNegrito]);
end;

procedure TDanfeNFe.Centralizado(ALinha, AColuna1, AColuna2: Integer; const ATexto: string;
  AEstilos: TEstilos);
begin
  TextoCentralizadoDanfe(ALinha, AColuna1 + 1, AColuna2 - 1, ATexto, AEstilos);
end;

// Recibo de entrega, com a linha de corte embaixo.
procedure TDanfeNFe.Canhoto(ALinha: Integer);
const
  Divisa = 125;
  /// Cada traço do corte ocupa duas colunas, o mínimo que aparece também em caracteres.
  PassoDoCorte = 3;
var
  Texto: TArray<string>;
  I, Coluna: Integer;
begin
  CaixaDanfe(ALinha, 1, ALinha + 6, Colunas);
  LinhaVerticalDanfe(Divisa, ALinha, ALinha + 6);
  LinhaHorizontalDanfe(ALinha + 3, 1, Divisa);
  LinhaVerticalDanfe(32, ALinha + 3, ALinha + 6);

  Texto := QuebrarPorPalavra('RECEBEMOS DE ' + EmUmaLinhaDFe(FNota.Emitente.Nome) +
    ' OS PRODUTOS/SERVIÇOS CONSTANTES DA NOTA FISCAL ELETRÔNICA INDICADA AO LADO',
    Cabem(P(1), P(Divisa)));
  for I := 0 to Min(1, High(Texto)) do
    TextoDanfe(ALinha + 1 + I, 2, Texto[I], [es6pt, esNegrito]);
  Rotulo(ALinha + 4, 1, 'DATA DE RECEBIMENTO');
  Rotulo(ALinha + 4, 32, 'IDENTIFICAÇÃO E ASSINATURA DO RECEBEDOR');

  Centralizado(ALinha + 1, Divisa, Colunas, 'NF-e', [es10pt, es12cpp, esNegrito]);
  Centralizado(ALinha + 3, Divisa, Colunas, 'Nº ' + NumeroDaNota(FNota.Numero),
    [es10pt, es15cpp, esNegrito]);
  Centralizado(ALinha + 5, Divisa, Colunas, 'SÉRIE ' + ComZeros(FNota.Serie, 3),
    [es10pt, es15cpp, esNegrito]);

  // Traços desenhados, e não hífens: em letra miúda a linha quase sumia na tela.
  Coluna := 1;
  while Coluna < Colunas do
  begin
    LinhaHorizontalDanfe(ALinha + 7, Coluna, Coluna + 1, trSimples, corCinza);
    Inc(Coluna, PassoDoCorte);
  end;
end;

// Quadro dos dados do emitente: nome em destaque e endereço.
procedure TDanfeNFe.Emitente(ALinha: Integer);
const
  Fim = 62;
var
  Texto: string;
  Linha: Integer;

  procedure Escrever(const ATexto: string; AColunasPorCaractere: Double; AEstilos: TEstilos);
  var
    Parte: string;
  begin
    for Parte in QuebrarPorPalavra(ATexto, Cabem(P(1), P(Fim), AColunasPorCaractere)) do
    begin
      if Linha > ALinha + 14 then
      begin
        Anotar('Dados do emitente cortados: ' + ATexto);
        Exit;
      end;
      Centralizado(Linha, 1, Fim, Parte, AEstilos);
      Inc(Linha, 2);
    end;
  end;

begin
  CaixaDanfe(ALinha, 1, ALinha + 15, Fim);
  Linha := ALinha + 2;
  Escrever(EmUmaLinhaDFe(FNota.Emitente.Nome), ColunasEm15cpp, [es12pt, es15cpp, esNegrito]);
  Inc(Linha);
  Escrever(Logradouro(FNota.Emitente), ColunasEm17cpp, [es8pt, es17cpp, esNegrito]);
  Texto := EmUmaLinhaDFe(FNota.Emitente.Bairro);
  if FNota.Emitente.CEP <> '' then
    Texto := Texto + ' - CEP ' + FormatarCEP(FNota.Emitente.CEP);
  Escrever(Texto, ColunasEm17cpp, [es8pt, es17cpp, esNegrito]);
  Escrever(EmUmaLinhaDFe(FNota.Emitente.Municipio + ' - ' + FNota.Emitente.UF), ColunasEm17cpp,
    [es8pt, es17cpp, esNegrito]);
  if FNota.Emitente.Fone <> '' then
    Escrever('Fone: ' + Telefone(FNota.Emitente.Fone), ColunasEm17cpp,
      [es8pt, es17cpp, esNegrito]);
end;

// Quadro "DANFE": tipo de operação, número, série e folha.
procedure TDanfeNFe.IdentificacaoDoDocumento(ALinha: Integer);
const
  Inicio = 62;
  Fim = 90;
begin
  CaixaDanfe(ALinha, Inicio, ALinha + 15, Fim);
  Centralizado(ALinha + 2, Inicio, Fim, 'DANFE', [es12pt, es10cpp, esNegrito]);
  // De duas em duas linhas, para os acentos não encostarem na linha de cima.
  Centralizado(ALinha + 4, Inicio, Fim, 'DOCUMENTO AUXILIAR DA', [es8pt, es17cpp]);
  Centralizado(ALinha + 6, Inicio, Fim, 'NOTA FISCAL ELETRÔNICA', [es8pt, es17cpp]);
  TextoDanfe(ALinha + 8, Inicio + 3, '0 - ENTRADA', [es8pt, es17cpp]);
  TextoDanfe(ALinha + 10, Inicio + 3, '1 - SAÍDA', [es8pt, es17cpp]);
  CaixaDanfe(ALinha + 7, Fim - 9, ALinha + 11, Fim - 3);
  Centralizado(ALinha + 9, Fim - 9, Fim - 3, FNota.TipoDeOperacao,
    [es10pt, es10cpp, esNegrito]);
  Centralizado(ALinha + 12, Inicio, Fim, 'Nº ' + NumeroDaNota(FNota.Numero),
    [es10pt, es15cpp, esNegrito]);
  Centralizado(ALinha + 14, Inicio, Fim, 'SÉRIE ' + ComZeros(FNota.Serie, 3) +
    '  FOLHA {pagina}/{paginas}', [es10pt, es17cpp, esNegrito]);
end;

// Código de barras, chave de acesso, os dois campos de conteúdo variável e a natureza da
// operação.
procedure TDanfeNFe.ChaveEProtocolo(ALinha: Integer);
const
  Inicio = 90;
var
  RotuloDoCampo, Conteudo, Segunda: string;
begin
  CaixaDanfe(ALinha, Inicio, ALinha + 15, Colunas);
  CodigoDanfe(ALinha + 1, Inicio + 1, ALinha + 5, Colunas - 1, sbCode128,
    FNota.Chave, False);
  LinhaHorizontalDanfe(ALinha + 6, Inicio, Colunas);
  Rotulo(ALinha + 7, Inicio, 'CHAVE DE ACESSO');
  Centralizado(ALinha + 8, Inicio, Colunas, FormatarChaveDeAcesso(FNota.Chave),
    [es7pt, es17cpp, esNegrito]);
  LinhaHorizontalDanfe(ALinha + 9, Inicio, Colunas);

  if EmFormularioDeSeguranca(FNota) then
    CodigoDanfe(ALinha + 10, Inicio + 1, ALinha + 14, Colunas - 1, sbCode128,
      DadosAdicionaisDaNFe(FNota), False)
  else
  begin
    if (FNota.TipoDeEmissao = emContingenciaEPEC) and not FNota.Autorizada then
      Segunda := 'www.nfe.fazenda.gov.br/portal'
    else
      Segunda := 'www.nfe.fazenda.gov.br/portal ou no site da Sefaz Autorizadora';
    Centralizado(ALinha + 11, Inicio, Colunas, ConsultaDeAutenticidade, [es6pt]);
    Centralizado(ALinha + 13, Inicio, Colunas, Segunda, [es6pt]);
  end;

  Campo(ALinha + 15, 1, Inicio, 'NATUREZA DA OPERAÇÃO',
    EmUmaLinhaDFe(FNota.NaturezaDaOperacao));
  if EmFormularioDeSeguranca(FNota) then
  begin
    RotuloDoCampo := 'DADOS DA NF-e';
    Conteudo := FormatarChaveDeAcesso(DadosAdicionaisDaNFe(FNota));
  end
  else if FNota.Autorizada then
  begin
    RotuloDoCampo := 'PROTOCOLO DE AUTORIZAÇÃO DE USO';
    Conteudo := EmUmaLinhaDFe(FNota.Protocolo) + ' - ' +
      Data(FNota.Autorizacao.NoFuso(FFuso), 'dd/mm/yyyy hh:nn:ss');
  end
  else
  begin
    RotuloDoCampo := 'PROTOCOLO DE AUTORIZAÇÃO DO EPEC';
    Conteudo := EmUmaLinhaDFe(FProtocoloEPEC);
  end;
  Campo(ALinha + 15, Inicio, Colunas, RotuloDoCampo, Conteudo, alinCentro);
end;

// O cabeçalho que se repete em todas as folhas. Devolve a primeira linha livre.
function TDanfeNFe.Cabecalho(ALinha: Integer; APrimeiraFolha: Boolean): Integer;
begin
  Emitente(ALinha);
  IdentificacaoDoDocumento(ALinha);
  ChaveEProtocolo(ALinha);

  Campo(ALinha + 18, 1, 52, 'INSCRIÇÃO ESTADUAL',
    EmUmaLinhaDFe(FNota.Emitente.InscricaoEstadual));
  Campo(ALinha + 18, 52, 103, 'INSCRIÇÃO ESTADUAL DO SUBSTITUTO TRIBUTÁRIO',
    EmUmaLinhaDFe(FNota.InscricaoEstadualDoST));
  Campo(ALinha + 18, 103, Colunas, 'CNPJ / CPF', Documento(FNota.Emitente), alinDireita);
  if not APrimeiraFolha then
    Exit(ALinha + 22);

  Campo(ALinha + 21, 1, 80, 'CÓDIGO DO REGIME TRIBUTÁRIO',
    DescricaoDoRegime(FNota.RegimeTributario));
  // Reservado pela NT 2026.010: não há campo no XML definido para ele.
  Campo(ALinha + 21, 80, Colunas, 'TIPO DE REGIME DE APURAÇÃO DO IBS E DA CBS', '');
  Result := ALinha + 25;
end;

function TDanfeNFe.Destinatario(ALinha: Integer): Integer;
var
  Pessoa: TParticipanteNFe;
  DataDaSaida, HoraDaSaida: string;
begin
  Pessoa := FNota.Destinatario;
  DataDaSaida := '';
  HoraDaSaida := '';
  if FNota.TemSaida then
  begin
    DataDaSaida := Data(FNota.Saida.Horario);
    HoraDaSaida := Data(FNota.Saida.Horario, 'hh:nn:ss');
  end;

  Titulo(ALinha, 'DESTINATÁRIO / REMETENTE');
  Campo(ALinha + 1, 1, 96, 'NOME / RAZÃO SOCIAL', EmUmaLinhaDFe(Pessoa.Nome));
  Campo(ALinha + 1, 96, 126, 'CNPJ / CPF', Documento(Pessoa));
  Campo(ALinha + 1, 126, Colunas, 'DATA DE EMISSÃO', Data(FNota.Emissao.Horario), alinCentro);
  Campo(ALinha + 4, 1, 76, 'ENDEREÇO', Logradouro(Pessoa));
  Campo(ALinha + 4, 76, 108, 'BAIRRO / DISTRITO', EmUmaLinhaDFe(Pessoa.Bairro));
  Campo(ALinha + 4, 108, 126, 'CEP', EmUmaLinhaDFe(FormatarCEP(Pessoa.CEP)));
  Campo(ALinha + 4, 126, Colunas, 'DATA DE ENTRADA / SAÍDA', DataDaSaida, alinCentro);
  Campo(ALinha + 7, 1, 58, 'MUNICÍPIO', EmUmaLinhaDFe(Pessoa.Municipio));
  Campo(ALinha + 7, 58, 84, 'FONE / FAX', Telefone(Pessoa.Fone));
  Campo(ALinha + 7, 84, 91, 'UF', EmUmaLinhaDFe(Pessoa.UF));
  Campo(ALinha + 7, 91, 126, 'INSCRIÇÃO ESTADUAL', EmUmaLinhaDFe(Pessoa.InscricaoEstadual));
  Campo(ALinha + 7, 126, Colunas, 'HORA DE ENTRADA / SAÍDA', HoraDaSaida, alinCentro);
  Result := ALinha + 11;
end;

// Fatura e até quatro duplicatas por fileira. Sem esses dados, o quadro não é impresso.
function TDanfeNFe.Fatura(ALinha: Integer): Integer;
const
  Divisas: array[0..4] of Integer = (1, 39, 78, 116, Colunas);
var
  Cobranca: TCobrancaNFe;
  Duplicata: TDuplicataNFe;
  Texto, Numero: string;
  Linha, Inicio, Grupo, I, NoQuadro: Integer;

  procedure Juntar(const ARotulo, AValor: string);
  begin
    if AValor = '' then
      Exit;
    if Texto <> '' then
      Texto := Texto + '    ';
    Texto := Texto + ARotulo + ': ' + AValor;
  end;

begin
  Cobranca := FNota.Cobranca;
  if not Cobranca.TemFatura and (Length(Cobranca.Duplicatas) = 0) then
    Exit(ALinha);

  Titulo(ALinha, 'FATURA / DUPLICATAS');
  Linha := ALinha + 2;
  if Cobranca.TemFatura then
  begin
    Texto := '';
    Juntar('FATURA', EmUmaLinhaDFe(Cobranca.NumeroDaFatura));
    Juntar('VALOR ORIGINAL', Dinheiro(Cobranca.ValorOriginal));
    Juntar('DESCONTO', Dinheiro(Cobranca.Desconto));
    Juntar('VALOR LÍQUIDO', Dinheiro(Cobranca.ValorLiquido));
    Valor(Linha, 1, Colunas, Texto, alinEsquerda, [], 'FATURA');
    Inc(Linha);
    // Entre a fatura e as duplicatas vai um traço.
    if Length(Cobranca.Duplicatas) > 0 then
      Inc(Linha);
  end;

  NoQuadro := Min(Length(Cobranca.Duplicatas), 4 * MaximoDeFileirasDeDuplicatas);
  if NoQuadro > 0 then
  begin
    Inicio := Linha;
    for Grupo := 0 to 3 do
    begin
      Rotulo(Linha, Divisas[Grupo], 'DUPLICATA');
      Rotulo(Linha, Divisas[Grupo] + 13, 'VENCIMENTO');
      TextoDireitaDanfe(Linha, Divisas[Grupo + 1] - 1, 'VALOR', [es6pt]);
    end;
    for I := 0 to NoQuadro - 1 do
    begin
      Grupo := I mod 4;
      if Grupo = 0 then
        Inc(Linha);
      Duplicata := Cobranca.Duplicatas[I];
      Numero := EmUmaLinhaDFe(Duplicata.Numero);
      if Length(Numero) > 12 then
      begin
        Anotar('Número de duplicata cortado: ' + Numero);
        Numero := Copy(Numero, 1, 12);
      end;
      TextoDanfe(Linha, Divisas[Grupo] + 1, Numero, [es6pt]);
      TextoDanfe(Linha, Divisas[Grupo] + 14,
        EmUmaLinhaDFe(DataDoXML(Duplicata.Vencimento)), [es6pt]);
      TextoDireitaDanfe(Linha, Divisas[Grupo + 1] - 1, Dinheiro(Duplicata.Valor), [es6pt]);
    end;
    Inc(Linha);
    for Grupo := 1 to 3 do
      LinhaVerticalDanfe(Divisas[Grupo], Inicio - 1, Linha);
    if Inicio > ALinha + 2 then
      LinhaHorizontalDanfe(Inicio - 1, 1, Colunas);
  end;
  CaixaDanfe(ALinha + 1, 1, Linha, Colunas);

  for I := NoQuadro to High(Cobranca.Duplicatas) do
  begin
    Duplicata := Cobranca.Duplicatas[I];
    FExcedentes.Add(Format('Duplicata %s, vencimento %s, valor %s', [
      EmUmaLinhaDFe(Duplicata.Numero), EmUmaLinhaDFe(DataDoXML(Duplicata.Vencimento)),
      Dinheiro(Duplicata.Valor)]));
  end;
  if Length(Cobranca.Duplicatas) > NoQuadro then
    Anotar('Parte das duplicatas foi para as informações complementares.');
  Result := Linha + 1;
end;

function TDanfeNFe.TotaisDaNota(ALinha: Integer): Integer;
var
  Totais: TTotaisNFe;
begin
  Totais := FNota.Totais;
  Titulo(ALinha, 'TOTAL DOS PRODUTOS E TOTAL DA NOTA');
  Valores(ALinha + 1, [1, 32, 63, 94, 125, Colunas],
    ['VALOR TOTAL DOS PRODUTOS', 'VALOR DO FRETE', 'VALOR DO SEGURO', 'DESCONTO',
    'OUTRAS DESPESAS'],
    [Dinheiro(Totais.ValorDosProdutos), Dinheiro(Totais.Frete), Dinheiro(Totais.Seguro),
    Dinheiro(Totais.Desconto), Dinheiro(Totais.OutrasDespesas)]);
  Campo(ALinha + 4, 1, Colunas, 'VALOR TOTAL DA NOTA', Dinheiro(Totais.ValorDaNota),
    alinDireita, [esNegrito]);
  Result := ALinha + 8;
end;

// As fileiras facultativas só aparecem quando o XML traz algum valor diferente de zero.
function TDanfeNFe.TotaisDoICMS(ALinha: Integer): Integer;
var
  Totais: TTotaisNFe;
begin
  Totais := FNota.Totais;
  Titulo(ALinha, 'TOTAL DO ICMS / IPI');
  Valores(ALinha + 1, [1, 32, 63, 94, 125, Colunas],
    ['BASE DE CÁLCULO DO ICMS', 'VALOR DO ICMS', 'BASE DE CÁLCULO DO ICMS ST',
    'VALOR DO ICMS ST', 'VALOR DO IPI'],
    [Dinheiro(Totais.BaseDoICMS), Dinheiro(Totais.ValorDoICMS), Dinheiro(Totais.BaseDoICMSST),
    Dinheiro(Totais.ValorDoICMSST), Dinheiro(Totais.ValorDoIPI)]);
  Result := ALinha + 4;

  if (ValorOuZero(Totais.ValorDoFCP) <> 0) or (ValorOuZero(Totais.ValorDoFCPST) <> 0) or
    (ValorOuZero(Totais.ValorDoDIFALNoDestino) <> 0) or
    (ValorOuZero(Totais.ValorDoFCPNoDestino) <> 0) then
  begin
    Valores(Result, [1, 39, 77, 116, Colunas],
      ['VALOR DO FCP', 'VALOR DO FCP RETIDO POR ST', 'VALOR DO DIFAL NA UF DE DESTINO',
      'VALOR DO FCP NA UF DE DESTINO'],
      [Dinheiro(Totais.ValorDoFCP), Dinheiro(Totais.ValorDoFCPST),
      Dinheiro(Totais.ValorDoDIFALNoDestino), Dinheiro(Totais.ValorDoFCPNoDestino)]);
    Inc(Result, 3);
  end;

  if (ValorOuZero(Totais.BaseDoICMSMonofasico) <> 0) or
    (ValorOuZero(Totais.ValorDoICMSMonofasico) <> 0) or
    (ValorOuZero(Totais.BaseDoICMSMonofasicoPorRetencao) <> 0) or
    (ValorOuZero(Totais.ValorDoICMSMonofasicoPorRetencao) <> 0) then
  begin
    Valores(Result, [1, 34, 70, 112, Colunas],
      ['BC DO ICMS MONOFÁSICO', 'VALOR DO ICMS MONOFÁSICO',
      'BC DO ICMS MONOFÁSICO POR RETENÇÃO', 'VALOR DO ICMS MONOFÁSICO POR RETENÇÃO'],
      [Dinheiro(Totais.BaseDoICMSMonofasico), Dinheiro(Totais.ValorDoICMSMonofasico),
      Dinheiro(Totais.BaseDoICMSMonofasicoPorRetencao),
      Dinheiro(Totais.ValorDoICMSMonofasicoPorRetencao)]);
    Inc(Result, 3);
  end;
  Inc(Result);
end;

// O quadro novo da NT 2026.010. Sem os grupos no XML, os campos ficam em branco.
function TDanfeNFe.TotaisDaReforma(ALinha: Integer): Integer;
var
  Totais: TTotaisNFe;
begin
  Totais := FNota.Totais;
  Titulo(ALinha, 'TOTAL DO IBS / CBS / IS');
  Valores(ALinha + 1, [1, 39, 77, 116, Colunas],
    ['VALOR DA CBS', 'VALOR DO IBS UF', 'VALOR DO IBS MUNICÍPIO', 'VALOR DO IMPOSTO SELETIVO'],
    [Dinheiro(Totais.ValorDaCBS), Dinheiro(Totais.ValorDoIBSUF),
    Dinheiro(Totais.ValorDoIBSMunicipio), Dinheiro(Totais.ValorDoIS)]);
  Result := ALinha + 4;

  if (Totais.ValorDoIBSMonofasico <> '') or (Totais.ValorDaCBSMonofasica <> '') or
    (Totais.ValorDoIBSMonofasicoPorRetencao <> '') or
    (Totais.ValorDaCBSMonofasicaPorRetencao <> '') then
  begin
    Valores(Result, [1, 39, 77, 116, Colunas],
      ['VALOR DO IBS MONOFÁSICO', 'VALOR DA CBS MONOFÁSICA',
      'VALOR DO IBS MONOFÁSICO POR RETENÇÃO', 'VALOR DA CBS MONOFÁSICA POR RETENÇÃO'],
      [Dinheiro(Totais.ValorDoIBSMonofasico), Dinheiro(Totais.ValorDaCBSMonofasica),
      Dinheiro(Totais.ValorDoIBSMonofasicoPorRetencao),
      Dinheiro(Totais.ValorDaCBSMonofasicaPorRetencao)]);
    Inc(Result, 3);
  end;
  Inc(Result);
end;

function TDanfeNFe.TotaisDoISSQN(ALinha: Integer): Integer;
var
  Totais: TTotaisNFe;
begin
  Totais := FNota.Totais;
  if not Totais.TemISSQN then
    Exit(ALinha);
  Titulo(ALinha, 'CÁLCULO DO ISSQN');
  Valores(ALinha + 1, [1, 39, 77, 116, Colunas],
    ['INSCRIÇÃO MUNICIPAL', 'VALOR TOTAL DOS SERVIÇOS', 'BASE DE CÁLCULO DO ISSQN',
    'VALOR DO ISSQN'],
    [EmUmaLinhaDFe(FNota.InscricaoMunicipal), Dinheiro(Totais.ValorDosServicos),
    Dinheiro(Totais.BaseDoISSQN), Dinheiro(Totais.ValorDoISSQN)]);
  Result := ALinha + 5;
end;

function TDanfeNFe.Transporte(ALinha: Integer): Integer;
var
  Dados: TTransporteNFe;
  Pessoa: TParticipanteNFe;
  Volume: TVolumeNFe;
  I: Integer;
begin
  Dados := FNota.Transporte;
  Pessoa := Dados.Transportador;
  Titulo(ALinha, 'TRANSPORTADOR / VOLUMES TRANSPORTADOS');
  Campo(ALinha + 1, 1, 56, 'RAZÃO SOCIAL', EmUmaLinhaDFe(Pessoa.Nome));
  Campo(ALinha + 1, 56, 86, 'FRETE POR CONTA', DescricaoDoFrete(Dados.Modalidade));
  Campo(ALinha + 1, 86, 101, 'CÓDIGO ANTT', EmUmaLinhaDFe(Dados.CodigoANTT));
  Campo(ALinha + 1, 101, 120, 'PLACA DO VEÍCULO', EmUmaLinhaDFe(Dados.Placa));
  Campo(ALinha + 1, 120, 127, 'UF', EmUmaLinhaDFe(Dados.UFDaPlaca));
  Campo(ALinha + 1, 127, Colunas, 'CNPJ / CPF', Documento(Pessoa));
  Result := ALinha + 4;

  if Dados.TemTransportador then
  begin
    Campo(Result, 1, 86, 'ENDEREÇO', EmUmaLinhaDFe(Pessoa.Logradouro));
    Campo(Result, 86, 120, 'MUNICÍPIO', EmUmaLinhaDFe(Pessoa.Municipio));
    Campo(Result, 120, 127, 'UF', EmUmaLinhaDFe(Pessoa.UF));
    Campo(Result, 127, Colunas, 'INSCRIÇÃO ESTADUAL',
      EmUmaLinhaDFe(Pessoa.InscricaoEstadual));
    Inc(Result, 3);
  end;

  for I := 0 to High(Dados.Volumes) do
  begin
    Volume := Dados.Volumes[I];
    if I < MaximoDeVolumes then
    begin
      Campo(Result, 1, 26, 'QUANTIDADE', Peso(Volume.Quantidade).Replace(',000', ''));
      Campo(Result, 26, 56, 'ESPÉCIE', EmUmaLinhaDFe(Volume.Especie));
      Campo(Result, 56, 86, 'MARCA', EmUmaLinhaDFe(Volume.Marca));
      Campo(Result, 86, 104, 'NUMERAÇÃO', EmUmaLinhaDFe(Volume.Numeracao));
      Campo(Result, 104, 129, 'PESO BRUTO', Peso(Volume.PesoBruto), alinDireita);
      Campo(Result, 129, Colunas, 'PESO LÍQUIDO', Peso(Volume.PesoLiquido), alinDireita);
      Inc(Result, 3);
    end
    else
      FExcedentes.Add(EmUmaLinhaDFe(Format(
        'Volume %d: quantidade %s, espécie %s, marca %s, numeração %s, peso bruto %s, ' +
        'peso líquido %s', [I + 1, Peso(Volume.Quantidade).Replace(',000', ''),
        Volume.Especie, Volume.Marca, Volume.Numeracao, Peso(Volume.PesoBruto),
        Peso(Volume.PesoLiquido)])));
  end;
  if Length(Dados.Volumes) > MaximoDeVolumes then
    Anotar('Parte dos volumes foi para as informações complementares.');
  Inc(Result);
end;

// Todo o conteúdo do quadro "Informações Complementares", já dividido em linhas.
procedure TDanfeNFe.PrepararInformacoes;

  procedure Juntar(const ATexto: string; ANegrito: Boolean = False);
  var
    Linha: TLinhaDeInformacao;
    Parte: string;
  begin
    for Parte in QuebrarPorPalavra(TextoParaImpressaoDFe(ATexto), FLarguraDasInformacoes) do
    begin
      Linha.Texto := Parte;
      Linha.Negrito := ANegrito;
      FInformacoes.Add(Linha);
    end;
  end;

var
  Texto: string;
  EmContingencia: Boolean;
begin
  FInformacoes.Clear;
  FProximaInformacao := 0;
  EmContingencia := EmFormularioDeSeguranca(FNota) or
    (FNota.TipoDeEmissao = emContingenciaEPEC);
  if EmFormularioDeSeguranca(FNota) then
    Juntar('DANFE em Contingência - impresso em decorrência de problemas técnicos', True)
  else if (FNota.TipoDeEmissao = emContingenciaEPEC) and not FNota.Autorizada then
    Juntar('DANFE impresso em contingência - EPEC regularmente recebida pela Receita ' +
      'Federal do Brasil', True);
  if EmContingencia and FNota.TemEntradaEmContingencia then
    Juntar('Entrada em contingência: ' + Data(FNota.EntradaEmContingencia.Horario,
      'dd/mm/yyyy hh:nn:ss') + '. Justificativa: ' +
      EmUmaLinhaDFe(FNota.JustificativaDaContingencia));
  // No formulário de segurança o campo do protocolo mostra os dados da NF-e.
  if EmFormularioDeSeguranca(FNota) and FNota.Autorizada then
    Juntar('Protocolo de autorização de uso: ' + EmUmaLinhaDFe(FNota.Protocolo) + ' - ' +
      Data(FNota.Autorizacao.NoFuso(FFuso), 'dd/mm/yyyy hh:nn:ss'));
  if FNota.Homologacao then
    Juntar('EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO - SEM VALOR FISCAL', True);
  Juntar(FNota.InformacoesDoFisco);
  for Texto in FNota.MensagensDaSefaz do
    Juntar(Texto);
  Juntar(FNota.InformacoesComplementares);
  for Texto in FExcedentes do
    Juntar(Texto);
end;

procedure TDanfeNFe.InformacaoNaLinha(ALinha, AColuna: Integer;
  const AInformacao: TLinhaDeInformacao);
var
  Estilos: TEstilos;
begin
  Estilos := [es6pt];
  if AInformacao.Negrito then
    Include(Estilos, esNegrito);
  TextoDanfe(ALinha, AColuna, AInformacao.Texto, Estilos);
end;

// Informações complementares, reservado ao fisco e QR Code, no pé da primeira folha.
procedure TDanfeNFe.DadosAdicionais;
var
  Primeira, Fisco, Fim, Capacidade, Quantidade, I: Integer;
  Continua: TLinhaDeInformacao;
begin
  Primeira := FLinhaDosDadosAdicionais + 1;
  if FNota.QRCode <> '' then
  begin
    Fisco := 84;
    Fim := 122;
  end
  else
  begin
    Fisco := 104;
    Fim := Colunas;
  end;
  Titulo(FLinhaDosDadosAdicionais, 'DADOS ADICIONAIS');
  CaixaDanfe(Primeira, 1, FLinhas, Fim);
  LinhaVerticalDanfe(Fisco, Primeira, FLinhas);
  Rotulo(Primeira + 1, 1, 'INFORMAÇÕES COMPLEMENTARES');
  Rotulo(Primeira + 1, Fisco, 'RESERVADO AO FISCO');
  if FNota.QRCode <> '' then
  begin
    Centralizado(FLinhaDosDadosAdicionais, Fim, Colunas, 'QR CODE', [es6pt, esNegrito]);
    CaixaDanfe(Primeira, Fim, FLinhas, Colunas);
    QRDanfe(Primeira + 1, Fim + 1, FLinhas - 1, Colunas - 1, FNota.QRCode);
  end;

  Capacidade := FLinhas - 1 - (Primeira + 2) + 1;
  Quantidade := FInformacoes.Count;
  if Quantidade > Capacidade then
    Quantidade := Capacidade - 1;
  for I := 0 to Quantidade - 1 do
    InformacaoNaLinha(Primeira + 2 + I, 2, FInformacoes[I]);
  if Quantidade < FInformacoes.Count then
  begin
    Continua.Texto := 'CONTINUA NA PRÓXIMA FOLHA';
    Continua.Negrito := True;
    InformacaoNaLinha(Primeira + 2 + Quantidade, 2, Continua);
  end;
  FProximaInformacao := Quantidade;
end;

// O que sobrou das informações complementares, a partir de ALinha, até o fim da folha.
procedure TDanfeNFe.ContinuacaoDasInformacoes(ALinha: Integer);
var
  Linha: Integer;
begin
  Titulo(ALinha, 'INFORMAÇÕES COMPLEMENTARES (CONTINUAÇÃO)');
  Linha := ALinha + 2;
  while (Linha < FLinhas) and (FProximaInformacao < FInformacoes.Count) do
  begin
    InformacaoNaLinha(Linha, 2, FInformacoes[FProximaInformacao]);
    Inc(Linha);
    Inc(FProximaInformacao);
  end;
  CaixaDanfe(ALinha + 1, 1, Linha, Colunas);
end;

// Divide um item nas linhas de cada coluna. Nada é cortado: o que não couber na largura
// continua na linha seguinte.
function TDanfeNFe.LinhasDoItem(const AItem: TItemNFe): TLinhasDoItem;
var
  Textos: TList<TTextoDoItem>;
  Altura, Linha: Integer;

  procedure Por(ALinha, AColuna: Integer; ADireita: Boolean; const ATexto: string);
  var
    Texto: TTextoDoItem;
  begin
    if ATexto = '' then
      Exit;
    Texto.Linha := ALinha;
    Texto.Coluna := AColuna;
    Texto.ADireita := ADireita;
    Texto.Texto := ATexto;
    Textos.Add(Texto);
    Altura := Max(Altura, ALinha + 1);
  end;

  // Um conteúdo entre duas bordas, a partir de ALinha, que avança.
  procedure Coluna(var ALinha: Integer; AColuna1, AColuna2: Integer; ADireita: Boolean;
    const ATexto: string);
  var
    Parte: string;
  begin
    for Parte in QuebrarPorPalavra(ATexto, Cabem(P(AColuna1), P(AColuna2))) do
    begin
      if ADireita then
        Por(ALinha, AColuna2 - 1, True, Parte)
      else
        Por(ALinha, AColuna1 + 1, False, Parte);
      Inc(ALinha);
    end;
  end;

  // Rótulo à esquerda e valor à direita entre duas colunas (inclusive).
  procedure RotuloEValor(var ALinha: Integer; AColuna1, AColuna2: Integer;
    const ARotulo, AValor: string);
  begin
    if AValor = '' then
      Exit;
    Por(ALinha, AColuna1, False, ARotulo);
    if Length(ARotulo) + Length(AValor) < P(AColuna2) - P(AColuna1) + 1 then
      Por(ALinha, AColuna2, True, AValor)
    else
    begin
      Inc(ALinha);
      Coluna(ALinha, AColuna1 - 1, AColuna2 + 1, True, AValor);
      Exit;
    end;
    Inc(ALinha);
  end;

  // Dois tributos na mesma linha quando cabem; senão, um embaixo do outro.
  procedure Dupla(var ALinha: Integer; AColuna1, AMeio, AColuna2: Integer;
    const ARotulo1, AValor1, ARotulo2, AValor2: string);

    function Ocupa(const ARotulo, AValor: string; ALargura: Integer): Boolean;
    begin
      Result := (AValor = '') or (Length(ARotulo) + Length(AValor) < ALargura);
    end;

  var
    Primeira, Segunda: Integer;
  begin
    if (AValor1 = '') and (AValor2 = '') then
      Exit;
    Primeira := ALinha;
    if Ocupa(ARotulo1, AValor1, P(AMeio) - P(AColuna1)) and
      Ocupa(ARotulo2, AValor2, P(AColuna2) - P(AMeio)) then
    begin
      RotuloEValor(ALinha, AColuna1, AMeio - 1, ARotulo1, AValor1);
      Segunda := Primeira;
      RotuloEValor(Segunda, AMeio + 1, AColuna2, ARotulo2, AValor2);
      ALinha := Primeira + 1;
    end
    else
    begin
      RotuloEValor(ALinha, AColuna1, AColuna2, ARotulo1, AValor1);
      RotuloEValor(ALinha, AColuna1, AColuna2, ARotulo2, AValor2);
    end;
  end;

  function Tributavel: string;
  begin
    Result := '';
    if (AItem.UnidadeTributavel = '') or (AItem.ValorUnitarioTributavel = '') then
      Exit;
    if SameText(AItem.UnidadeTributavel, AItem.Unidade) and
      (FormatarDecimalDFe(AItem.ValorUnitarioTributavel, 2) =
      FormatarDecimalDFe(AItem.ValorUnitario, 2)) then
      Exit;
    Result := 'Unid. tributável: ';
    if AItem.QuantidadeTributavel <> '' then
      Result := Result + FormatarDecimalDFe(AItem.QuantidadeTributavel, 2) + ' ';
    Result := Result + EmUmaLinhaDFe(AItem.UnidadeTributavel) + ' x ' +
      Dinheiro(AItem.ValorUnitarioTributavel);
  end;

var
  Codigo: string;
begin
  Textos := TList<TTextoDoItem>.Create;
  try
    Altura := 1;

    Linha := 0;
    Coluna(Linha, 1, ItemCST, False, EmUmaLinhaDFe(AItem.Descricao));
    Coluna(Linha, 1, ItemCST, False, TextoParaImpressaoDFe(AItem.InformacoesAdicionais));
    Coluna(Linha, 1, ItemCST, False, Tributavel);
    if ValorOuZero(AItem.Desconto) <> 0 then
      Coluna(Linha, 1, ItemCST, False, 'Desconto: ' + Dinheiro(AItem.Desconto));
    Coluna(Linha, 1, ItemCST, False, 'Cód. ' + EmUmaLinhaDFe(AItem.Codigo));
    if AItem.NCM <> '' then
      Coluna(Linha, 1, ItemCST, False, 'NCM ' + EmUmaLinhaDFe(AItem.NCM));
    if AItem.ClassificacaoTributaria <> '' then
      Coluna(Linha, 1, ItemCST, False,
        'cClassTrib ' + EmUmaLinhaDFe(AItem.ClassificacaoTributaria));

    Linha := 0;
    if AItem.CSOSN <> '' then
      Codigo := 'CSOSN ' + AItem.Origem + AItem.CSOSN
    else if AItem.CST <> '' then
      Codigo := 'CST ' + AItem.Origem + AItem.CST
    else
      Codigo := '';
    Coluna(Linha, ItemCST, ItemQuantidade, False, EmUmaLinhaDFe(Codigo));
    Coluna(Linha, ItemCST, ItemQuantidade, False, 'CFOP ' + EmUmaLinhaDFe(AItem.CFOP));

    Linha := 0;
    Coluna(Linha, ItemQuantidade, ItemUnitario, True,
      FormatarDecimalDFe(AItem.Quantidade, 2));
    Coluna(Linha, ItemQuantidade, ItemUnitario, True, EmUmaLinhaDFe(AItem.Unidade));

    Linha := 0;
    Coluna(Linha, ItemUnitario, ItemTotal, True, Dinheiro(AItem.ValorUnitario));
    Linha := 0;
    Coluna(Linha, ItemTotal, ItemBases, True, Dinheiro(AItem.ValorTotal));

    Linha := 0;
    RotuloEValor(Linha, ItemBases + 1, ItemAliquotas - 1, 'ICMS', Dinheiro(AItem.BaseDoICMS));
    RotuloEValor(Linha, ItemBases + 1, ItemAliquotas - 1, 'IBS/CBS',
      Dinheiro(AItem.BaseDoIBSCBS));
    RotuloEValor(Linha, ItemBases + 1, ItemAliquotas - 1, 'IS', Dinheiro(AItem.BaseDoIS));
    RotuloEValor(Linha, ItemBases + 1, ItemAliquotas - 1, 'IPI', Dinheiro(AItem.BaseDoIPI));

    Linha := 0;
    Dupla(Linha, ItemAliquotas + 1, ItemAliquotas + 16, ItemValores - 1,
      'ICMS', Porcentagem(AItem.AliquotaDoICMS), 'CBS', Porcentagem(AItem.AliquotaDaCBS));
    Dupla(Linha, ItemAliquotas + 1, ItemAliquotas + 16, ItemValores - 1,
      'IBS UF', Porcentagem(AItem.AliquotaDoIBSUF), 'IPI', Porcentagem(AItem.AliquotaDoIPI));
    Dupla(Linha, ItemAliquotas + 1, ItemAliquotas + 16, ItemValores - 1,
      'IBS MUN', Porcentagem(AItem.AliquotaDoIBSMunicipio),
      'IS', Porcentagem(AItem.AliquotaDoIS));

    Linha := 0;
    Dupla(Linha, ItemValores + 1, ItemValores + 18, Colunas - 1,
      'ICMS', Dinheiro(AItem.ValorDoICMS), 'CBS', Dinheiro(AItem.ValorDaCBS));
    Dupla(Linha, ItemValores + 1, ItemValores + 18, Colunas - 1,
      'IBS UF', Dinheiro(AItem.ValorDoIBSUF), 'IPI', Dinheiro(AItem.ValorDoIPI));
    Dupla(Linha, ItemValores + 1, ItemValores + 18, Colunas - 1,
      'IBS MUN', Dinheiro(AItem.ValorDoIBSMunicipio), 'IS', Dinheiro(AItem.ValorDoIS));

    Result.Altura := Altura;
    Result.Textos := Textos.ToArray;
  finally
    Textos.Free;
  end;
end;

// Os títulos e as bordas do quadro dos itens, de ALinha (o título) até ABase.
procedure TDanfeNFe.CabecalhoDosItens(ALinha, ABase: Integer);
const
  Divisas: array[0..8] of Integer = (1, ItemCST, ItemQuantidade, ItemUnitario, ItemTotal,
    ItemBases, ItemAliquotas, ItemValores, Colunas);
  Primeiros: array[0..7] of string = ('DESCRIÇÃO DO PRODUTO', 'CST /', 'QTD /',
    'VLR UNIT', 'VLR TOTAL', 'BASES DE CÁLCULO', 'ALÍQUOTAS', 'VALOR DOS TRIBUTOS');
  Segundos: array[0..7] of string = ('/ SERVIÇO', 'CFOP', 'UN', '', '', '', '', '');
var
  I: Integer;
begin
  Titulo(ALinha, 'DADOS DOS PRODUTOS / SERVIÇOS');
  CaixaDanfe(ALinha + 1, 1, ABase, Colunas);
  LinhaHorizontalDanfe(ALinha + 4, 1, Colunas);
  for I := 0 to High(Primeiros) do
  begin
    Centralizado(ALinha + 2, Divisas[I], Divisas[I + 1], Primeiros[I], [es5pt, esNegrito]);
    if Segundos[I] <> '' then
      Centralizado(ALinha + 3, Divisas[I], Divisas[I + 1], Segundos[I], [es5pt, esNegrito]);
    if I > 0 then
      LinhaVerticalDanfe(Divisas[I], ALinha + 1, ABase);
  end;
end;

// Distribui os itens e o resto das informações complementares pelas folhas. O quadro dos
// itens vai até os dados adicionais na primeira folha e até o fim nas seguintes.
procedure TDanfeNFe.DesenharFolhas(APrimeiraLinhaDosItens: Integer);
var
  Itens: TArray<TLinhasDoItem>;
  Proximo, Pulada, Folha, Linha, Base, Livre, Usada, Quantidade, Separacao, I: Integer;
  Separadores: TList<Integer>;

  procedure Desenhar(const AItem: TLinhasDoItem; ALinha, ADe, AQuantidade: Integer);
  var
    Texto: TTextoDoItem;
  begin
    for Texto in AItem.Textos do
      if (Texto.Linha >= ADe) and (Texto.Linha < ADe + AQuantidade) then
        if Texto.ADireita then
          TextoDireitaDanfe(ALinha + Texto.Linha - ADe, Texto.Coluna, Texto.Texto, [es6pt])
        else
          TextoDanfe(ALinha + Texto.Linha - ADe, Texto.Coluna, Texto.Texto, [es6pt]);
  end;

begin
  SetLength(Itens, Length(FNota.Itens));
  for I := 0 to High(Itens) do
    Itens[I] := LinhasDoItem(FNota.Itens[I]);

  Proximo := 0;
  Pulada := 0;
  Folha := 1;
  Linha := APrimeiraLinhaDosItens;
  Separadores := TList<Integer>.Create;
  try
    while True do
    begin
      if (Folha = 1) and FDadosNaPrimeiraFolha then
        Base := FLinhaDosDadosAdicionais - 1
      else
        Base := FLinhas;

      // Linha + 5 é a primeira dos itens; a última fica antes da borda de baixo. Na
      // primeira folha o quadro só começa se o item couber nele, ou se ele for maior que
      // o quadro de uma folha inteira e tiver de ser dividido de qualquer modo.
      if (Proximo < Length(Itens)) and ((Folha > 1) or
        (Itens[Proximo].Altura <= Base - (Linha + 5)) or
        ((Itens[Proximo].Altura > FLinhas - PrimeiraLinhaDosItensSeguintes) and
        (Base - (Linha + 5) >= MinimoDeLinhasDeItens))) then
      begin
        Usada := Linha + 5;
        Separadores.Clear;
        while Proximo < Length(Itens) do
        begin
          // A partir do segundo item da folha, uma linha é do traço que os separa.
          Separacao := Ord(Usada > Linha + 5);
          Livre := Base - Usada - Separacao;
          Quantidade := Itens[Proximo].Altura - Pulada;
          if Quantidade <= Livre then
          begin
            if Separacao = 1 then
            begin
              Separadores.Add(Usada);
              Inc(Usada);
            end;
            Desenhar(Itens[Proximo], Usada, Pulada, Quantidade);
            Inc(Usada, Quantidade);
            Inc(Proximo);
            Pulada := 0;
          end
          else
          begin
            // Um item maior que o quadro inteiro é dividido entre folhas.
            if (Usada = Linha + 5) and (Livre > 0) then
            begin
              Desenhar(Itens[Proximo], Usada, Pulada, Livre);
              Inc(Pulada, Livre);
              Inc(Usada, Livre);
            end;
            Break;
          end;
        end;

        // Terminados os itens, o quadro encolhe para dar lugar às informações que faltam.
        if (Folha > 1) and (Proximo = Length(Itens)) and
          (FProximaInformacao < FInformacoes.Count) and (FLinhas - Usada >= 5) then
          Base := Usada;
        for I in Separadores do
          LinhaHorizontalDanfe(I, 1, Colunas);
        CabecalhoDosItens(Linha, Base);
        if (Base < FLinhas) and (Folha > 1) then
          ContinuacaoDasInformacoes(Base + 1);
      end
      else if (Proximo = Length(Itens)) and (Folha > 1) then
        ContinuacaoDasInformacoes(Linha);

      if (Proximo = Length(Itens)) and (FProximaInformacao >= FInformacoes.Count) then
        Break;
      FRelatorio.NovaPagina;
      Inc(Folha);
      Linha := Cabecalho(1, False);
    end;
  finally
    Separadores.Free;
  end;
end;

procedure TDanfeNFe.Montar(const ANota: TNFe; ARelatorio: TRemalina);
var
  Linha: Integer;
begin
  if ARelatorio = nil then
    raise ERemalina.Create('Informe o relatório do DANFE.');
  if (ANota.Chave = '') or (Length(ANota.Itens) = 0) then
    raise ERemalina.Create('A NF-e está vazia: leia o XML com LerNFe.');
  if (ANota.TipoDeEmissao = emContingenciaEPEC) and not ANota.Autorizada and
    (Trim(FProtocoloEPEC) = '') then
    raise ERemalina.Create('Na contingência EPEC, informe ProtocoloEPEC: o número, a data e ' +
      'a hora do protocolo do evento, que o DANFE precisa mostrar.');

  FRelatorio := ARelatorio;
  FNota := ANota;
  FFuso := FusoDoEmitenteDFe(ANota.Emissao);
  // Confere os dados da contingência antes de começar a desenhar.
  if EmFormularioDeSeguranca(ANota) then
    DadosAdicionaisDaNFe(ANota);

  FInformacoes := nil;
  FExcedentes := nil;
  try
    FInformacoes := TList<TLinhaDeInformacao>.Create;
    FExcedentes := TList<string>.Create;

    ARelatorio.Documento.Limpar;
    if FPaisagem then
      FLinhas := LinhasDaPaisagem
    else
      FLinhas := Linhas;
    // O quadro de dados adicionais fica nas últimas 20 linhas da primeira folha.
    FLinhaDosDadosAdicionais := FLinhas - 20;
    if FPaisagem then
      ARelatorio.ConfigurarPagina(FLinhas, P(Colunas), cpp20, lpp12, paA4, orPaisagem)
    else
      ARelatorio.ConfigurarPagina(FLinhas, P(Colunas), cpp20, lpp12, paA4, orRetrato);
    ARelatorio.Documento.Configuracao.Margem := Margem;
    ARelatorio.Titulo := 'DANFE NF-e ' + ANota.Numero;
    ARelatorio.Iniciar;

    if FPaisagem then
    begin
      if (ANota.FormatoDoDANFE <> '') and (ANota.FormatoDoDANFE <> '2') then
        Anotar(Format('O XML pede outro formato de DANFE (tpImp %s); foi montada a paisagem.',
          [ANota.FormatoDoDANFE]));
    end
    else if (ANota.FormatoDoDANFE <> '') and (ANota.FormatoDoDANFE <> '1') then
      Anotar(Format('O XML pede outro formato de DANFE (tpImp %s); foi montado o retrato.',
        [ANota.FormatoDoDANFE]));
    if (ANota.Totais.ValorTotalComReforma <> '') and
      (ValorDFe(ANota.Totais.ValorTotalComReforma) <> ValorDFe(ANota.Totais.ValorDaNota)) then
      Anotar('O total com IBS, CBS e IS (vNFTot) difere do valor da nota (vNF). O DANFE ' +
        'mostra o vNF, como no modelo da NT 2026.010.');
    if ANota.TemLocalDeRetirada then
      Anotar('O local de retirada do XML não é impresso.');
    if ANota.TemLocalDeEntrega then
      Anotar('O local de entrega do XML não é impresso.');

    Linha := 1;
    if FImprimirCanhoto then
    begin
      Canhoto(Linha);
      Inc(Linha, 8);
    end;
    Linha := Cabecalho(Linha, True);
    Linha := Destinatario(Linha);
    Linha := Fatura(Linha);
    Linha := TotaisDaNota(Linha);
    Linha := TotaisDoICMS(Linha);
    Linha := TotaisDaReforma(Linha);
    Linha := TotaisDoISSQN(Linha);
    Linha := Transporte(Linha);

    if ANota.QRCode <> '' then
      FLarguraDasInformacoes := Cabem(P(1), P(84))
    else
      FLarguraDasInformacoes := Cabem(P(1), P(104));
    PrepararInformacoes;
    // Na paisagem, o cabeçalho e os totais podem ocupar a primeira folha inteira: então os
    // dados adicionais e os itens seguem para a folha seguinte.
    FDadosNaPrimeiraFolha := not (FPaisagem and (Linha + 8 > FLinhaDosDadosAdicionais));
    if FDadosNaPrimeiraFolha then
      DadosAdicionais;
    DesenharFolhas(Linha);
    ARelatorio.Finalizar;
  finally
    FreeAndNil(FExcedentes);
    FreeAndNil(FInformacoes);
  end;
end;

end.
