/// DANFE NFC-e: o documento auxiliar da Nota Fiscal de Consumidor Eletrônica, em bobina, a
/// partir do XML lido por Remalina.NFCe. Só desenha: não assina, não transmite e não
/// consulta a SEFAZ.
///
/// Leiaute conforme os documentos do Portal Nacional da NF-e vigentes em 30/11/2026:
/// - Manual de Padrões do DANFE NFC-e e QR Code, versão 6.0 (março de 2025), com o QR Code
///   centralizado; o QR Code (versões 2.00 e 3.00) é o texto que vem no XML;
/// - Contingência off-line para NFC-e, versão 2.0;
/// - NT 2025.001, versão 1.03 (QR Code versão 3);
/// - NT 2026.004, versão 1.01 (CNPJ e chave de acesso com letras);
/// - tabela de meios de pagamento publicada em 06/03/2026 (IT 2024.002, versão 1.11).
/// A NT 2025.002, versão 1.53 (reforma tributária), ainda não muda o DANFE, e o leiaute da
/// NT 2026.010 é só da NF-e (modelo 55).
unit Remalina.DANFE.NFCe;

interface

uses
  System.SysUtils, System.Math, System.DateUtils,
  Remalina.Tipos, Remalina.Relatorio, Remalina.QRCode, Remalina.DFe, Remalina.NFCe;

type
  /// Na contingência, qual das vias está sendo impressa.
  TViaDoDANFE = (viaConsumidor, viaEstabelecimento);

  /// Monta o DANFE NFC-e em um relatório de bobina, em 17 colunas por polegada e 8 linhas
  /// por polegada. Serve a todas as saídas gráficas e à impressão em térmica; o TXT e o
  /// ESC/P não desenham o QR Code, que é obrigatório, e não servem como DANFE.
  TDanfeNFCe = class
  private
    FColunas: Integer;
    FImprimirItens: Boolean;
    FImprimirTributos: Boolean;
    FVia: TViaDoDANFE;

    // Estado durante a montagem.
    FRelatorio: TRemalina;
    FNota: TNFCe;
    FDesenhar: Boolean;
    FLinha: Integer;
    FLinhasPorPagina: Integer;
    /// Diferença para o UTC, em minutos, do horário local mostrado.
    FFuso: Integer;

    function Reservar(AAltura: Integer = 1): Integer;
    procedure Pular;
    procedure Separador;
    procedure Paragrafo(const ATexto: string; AAlinhamento: TAlinhamento = alinCentro;
      AEstilos: TEstilos = []);
    procedure Par(const ARotulo, AValor: string; AEstilos: TEstilos = []);
    procedure Cabecalho;
    procedure AvisoDeContingencia;
    procedure CabecalhoDosItens(AColunaDaQuantidade, AColunaDaUnidade, AColunaDoPreco: Integer);
    procedure Itens;
    procedure Totais;
    procedure Consulta;
    procedure Consumidor;
    procedure Identificacao;
    procedure MensagemFiscal;
    procedure CodigoQR;
    procedure MensagemDoContribuinte;
    procedure Conteudo;
    function DataLocal(const AData: TDataHoraDFe): string;
  public
    constructor Create;

    /// Descarta o conteúdo de ARelatorio, define a página, desenha o DANFE e o finaliza.
    /// O que merecer atenção fica em ARelatorio.Avisos.
    procedure Montar(const ANota: TNFCe; ARelatorio: TRemalina);

    /// Largura do cupom: de 32 (bobina de 58 mm) a 64 colunas; 48 serve à de 80 mm.
    property Colunas: Integer read FColunas write FColunas;
    /// Desligado, imprime o DANFE resumido, sem o detalhe dos itens, onde a UF permitir. Na
    /// contingência os itens são sempre impressos.
    property ImprimirItens: Boolean read FImprimirItens write FImprimirItens;
    /// A linha dos tributos totais (Lei 12.741/2012), quando o XML informa vTotTrib.
    property ImprimirTributos: Boolean read FImprimirTributos write FImprimirTributos;
    property Via: TViaDoDANFE read FVia write FVia;
  end;

/// O nome da forma de pagamento pela tabela oficial; em "Outros", a descrição do emitente.
function DescricaoDoPagamento(const APagamento: TPagamentoNFCe): string;

implementation

const
  ColunasMinimas = 32;
  ColunasMaximas = 64;
  /// Uma página PDF não pode passar de 200 polegadas; notas maiores continuam em outra.
  MaximoDeLinhas = 1500;

  /// O QR Code é dimensionado para uma impressora de 203 pontos por polegada.
  PontosPorMilimetro = 203 / 25.4;
  /// O manual exige a imagem de pelo menos 25 x 25 mm (22 mm sem a margem).
  LadoDoQR = 25;
  ModuloMinimoDoQR = 0.33;
  /// Pontos de uma linha em 8 linhas por polegada e de uma coluna na térmica e no PDF.
  PontosPorLinha = 25;
  PontosPorColuna = 11.8;

type
  TMeioDePagamento = record
    Codigo: string;
    Descricao: string;
  end;

const
  MeiosDePagamento: array[0..21] of TMeioDePagamento = (
    (Codigo: '01'; Descricao: 'Dinheiro'),
    (Codigo: '02'; Descricao: 'Cheque'),
    (Codigo: '03'; Descricao: 'Cartão de Crédito'),
    (Codigo: '04'; Descricao: 'Cartão de Débito'),
    (Codigo: '05'; Descricao: 'Cartão da Loja (Private Label), Crediário Digital, ' +
      'Outros Crediários'),
    (Codigo: '10'; Descricao: 'Vale Alimentação'),
    (Codigo: '11'; Descricao: 'Vale Refeição'),
    (Codigo: '12'; Descricao: 'Vale Presente'),
    (Codigo: '13'; Descricao: 'Vale Combustível'),
    (Codigo: '14'; Descricao: 'Duplicata Mercantil'),
    (Codigo: '15'; Descricao: 'Boleto Bancário'),
    (Codigo: '16'; Descricao: 'Depósito Bancário'),
    (Codigo: '17'; Descricao: 'Pagamento Instantâneo (PIX) - Dinâmico'),
    (Codigo: '18'; Descricao: 'TED (Transferência Eletrônica Disponível)'),
    (Codigo: '19'; Descricao: 'Programa de fidelidade, Cashback, Crédito Virtual'),
    (Codigo: '20'; Descricao: 'Pagamento Instantâneo (PIX) - Estático'),
    (Codigo: '21'; Descricao: 'Crédito em Loja'),
    (Codigo: '22'; Descricao: 'Pagamento Eletrônico não Informado - falha de hardware do ' +
      'sistema emissor'),
    (Codigo: '23'; Descricao: 'Pagamento Instantâneo (PIX) - Automático'),
    (Codigo: '24'; Descricao: 'TEF - "Book Transfer"'),
    (Codigo: '90'; Descricao: 'Sem Pagamento'),
    (Codigo: '91'; Descricao: 'Pagamento Posterior'));

  Outros = '99';

function DescricaoDoPagamento(const APagamento: TPagamentoNFCe): string;
var
  Meio: TMeioDePagamento;
begin
  for Meio in MeiosDePagamento do
    if Meio.Codigo = APagamento.Codigo then
      Exit(Meio.Descricao);
  // "Outros" e códigos que a tabela ainda não tinha.
  if APagamento.Descricao <> '' then
    Result := APagamento.Descricao
  else if APagamento.Codigo = Outros then
    Result := 'Outros'
  else
    Result := 'Forma de pagamento ' + APagamento.Codigo;
end;

// Os textos do XML não podem virar marcas de página nem levar caracteres de controle.
function Limpar(const ATexto: string): string;
var
  I: Integer;
begin
  Result := ATexto.Replace('{pagina}', '(pagina)').Replace('{paginas}', '(paginas)');
  for I := 1 to Length(Result) do
    if (Result[I] < ' ') and (Result[I] <> #10) and (Result[I] <> #13) then
      Result[I] := ' ';
end;

function UmaLinha(const ATexto: string): string;
begin
  Result := Limpar(ATexto).Replace(#13, ' ').Replace(#10, ' ');
end;

function Dinheiro(const AValor: Currency): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DecimalSeparator := '.';
  Result := FormatarDecimalDFe(FormatCurr('0.00##', AValor, Formato), 2);
end;

function ValorOuZero(const ATexto: string): Currency;
begin
  if ATexto = '' then
    Result := 0
  else
    Result := ValorDFe(ATexto);
end;

function ComZeros(const ATexto: string; ATamanho: Integer): string;
begin
  Result := ATexto;
  while Length(Result) < ATamanho do
    Result := '0' + Result;
end;

constructor TDanfeNFCe.Create;
begin
  inherited Create;
  FColunas := 48;
  FImprimirItens := True;
  FImprimirTributos := True;
  FVia := viaConsumidor;
end;

// A primeira das próximas AAltura linhas, passando de página quando não couberem.
function TDanfeNFCe.Reservar(AAltura: Integer): Integer;
begin
  if (FLinhasPorPagina > 0) and (FLinha + AAltura - 1 > FLinhasPorPagina) then
  begin
    if FDesenhar then
      FRelatorio.NovaPagina;
    FLinha := 1;
  end;
  Result := FLinha;
  Inc(FLinha, AAltura);
end;

procedure TDanfeNFCe.Pular;
begin
  Reservar;
end;

procedure TDanfeNFCe.Separador;
var
  Linha: Integer;
begin
  Linha := Reservar;
  if FDesenhar then
    FRelatorio.LinhaHorizontal(Linha, 1, FColunas);
end;

// Texto quebrado por palavra na largura do cupom. Vazio, não ocupa linha.
procedure TDanfeNFCe.Paragrafo(const ATexto: string; AAlinhamento: TAlinhamento;
  AEstilos: TEstilos);
var
  Texto: string;
  Linha: Integer;
begin
  for Texto in FRelatorio.QuebrarParagrafo(1, FColunas, Limpar(ATexto), AEstilos) do
  begin
    Linha := Reservar;
    if FDesenhar then
      case AAlinhamento of
        alinDireita: FRelatorio.TextoDireita(Linha, FColunas, Texto, AEstilos);
        alinCentro: FRelatorio.TextoCentralizado(Linha, 1, FColunas, Texto, AEstilos);
      else
        FRelatorio.Texto(Linha, 1, Texto, AEstilos);
      end;
  end;
end;

// Rótulo à esquerda, quebrado se preciso, e valor à direita na primeira linha dele.
procedure TDanfeNFCe.Par(const ARotulo, AValor: string; AEstilos: TEstilos);
var
  Linhas: TArray<string>;
  I, Linha, Largura: Integer;
begin
  Largura := Max(1, FColunas - Length(AValor) - 1);
  Linhas := FRelatorio.QuebrarParagrafo(1, Largura, UmaLinha(ARotulo), AEstilos);
  for I := 0 to Max(0, High(Linhas)) do
  begin
    Linha := Reservar;
    if not FDesenhar then
      Continue;
    if I <= High(Linhas) then
      FRelatorio.Texto(Linha, 1, Linhas[I], AEstilos);
    if I = 0 then
      FRelatorio.TextoDireita(Linha, FColunas, AValor, AEstilos);
  end;
end;

// Divisão I: informações do cabeçalho.
procedure TDanfeNFCe.Cabecalho;
begin
  if FNota.Emitente.Tipo = tiCPF then
    Paragrafo('CPF: ' + FormatarCPF(FNota.Emitente.Identificacao))
  else
    Paragrafo('CNPJ: ' + FormatarCNPJ(FNota.Emitente.Identificacao));
  Paragrafo(UmaLinha(FNota.Emitente.Nome), alinCentro, [esNegrito]);
  Paragrafo(UmaLinha(FNota.Emitente.Endereco));
  Paragrafo('Documento Auxiliar da Nota Fiscal de Consumidor Eletrônica');
end;

procedure TDanfeNFCe.AvisoDeContingencia;
const
  Aviso = 'EMITIDA EM CONTINGÊNCIA';
var
  Estilos: TEstilos;
begin
  Estilos := [esNegrito];
  if 2 * Length(Aviso) <= FColunas then
    Include(Estilos, esExpandido);
  Paragrafo(Aviso, alinCentro, Estilos);
  // Uma nota reimpressa depois de autorizada já não está pendente.
  if not FNota.Autorizada then
    Paragrafo('Pendente de autorização', alinCentro, [esNegrito]);
end;

procedure TDanfeNFCe.CabecalhoDosItens(AColunaDaQuantidade, AColunaDaUnidade,
  AColunaDoPreco: Integer);
var
  Linha: Integer;
begin
  Linha := Reservar(2);
  if not FDesenhar then
    Exit;
  FRelatorio.Texto(Linha, 1, 'Código  Descrição', [esNegrito]);
  FRelatorio.TextoDireita(Linha + 1, AColunaDaQuantidade, 'Qtde', [esNegrito]);
  FRelatorio.Texto(Linha + 1, AColunaDaUnidade, 'UN', [esNegrito]);
  FRelatorio.TextoDireita(Linha + 1, AColunaDoPreco, 'Vl Unit', [esNegrito]);
  FRelatorio.TextoDireita(Linha + 1, FColunas, 'Vl Total', [esNegrito]);
end;

// Divisão II: detalhe dos produtos e serviços, em duas linhas ou mais por item.
procedure TDanfeNFCe.Itens;
var
  ColunaDaQuantidade, ColunaDaUnidade, ColunaDoPreco: Integer;

  // Códigos curtos ficam ao lado da descrição; os longos, em uma linha antes dela.
  procedure Descricao(const ACodigo, ADescricao: string);
  var
    Linhas: TArray<string>;
    I, Linha, Coluna: Integer;
  begin
    if Length(ACodigo) > FColunas div 3 then
    begin
      Paragrafo(ACodigo, alinEsquerda);
      Paragrafo(ADescricao, alinEsquerda);
      Exit;
    end;
    Coluna := Length(ACodigo) + 2;
    Linhas := FRelatorio.QuebrarParagrafo(Coluna, FColunas, ADescricao);
    for I := 0 to Max(0, High(Linhas)) do
    begin
      Linha := Reservar;
      if not FDesenhar then
        Continue;
      if I = 0 then
        FRelatorio.Texto(Linha, 1, ACodigo);
      if I <= High(Linhas) then
        FRelatorio.Texto(Linha, Coluna, Linhas[I]);
    end;
  end;

var
  Item: TItemNFCe;
  Quantidade, Unidade, Preco, Total: string;
  Linha: Integer;
begin
  ColunaDaQuantidade := Max(8, FColunas div 4);
  ColunaDaUnidade := ColunaDaQuantidade + 2;
  ColunaDoPreco := FColunas - IfThen(FColunas >= 44, 13, 10);
  CabecalhoDosItens(ColunaDaQuantidade, ColunaDaUnidade, ColunaDoPreco);

  for Item in FNota.Itens do
  begin
    Descricao(UmaLinha(Item.Codigo), UmaLinha(Item.Descricao));

    Quantidade := FormatarDecimalDFe(Item.Quantidade, 0);
    Unidade := UmaLinha(Item.Unidade);
    Preco := FormatarDecimalDFe(Item.ValorUnitario, 2);
    Total := FormatarDecimalDFe(Item.ValorTotal, 2);
    if (Length(Quantidade) <= ColunaDaQuantidade) and
      (ColunaDoPreco - Length(Preco) >= ColunaDaUnidade + Length(Unidade)) and
      (Length(Total) < FColunas - ColunaDoPreco) then
    begin
      Linha := Reservar;
      if FDesenhar then
      begin
        FRelatorio.TextoDireita(Linha, ColunaDaQuantidade, Quantidade);
        FRelatorio.Texto(Linha, ColunaDaUnidade, Unidade);
        FRelatorio.TextoDireita(Linha, ColunaDoPreco, Preco);
        FRelatorio.TextoDireita(Linha, FColunas, Total);
      end;
    end
    else
    begin
      // Números longos: quantidade e preço em uma linha própria, total em outra.
      Paragrafo(Quantidade + ' ' + Unidade + ' x ' + Preco, alinDireita);
      Paragrafo(Total, alinDireita);
    end;
  end;
end;

// Divisão III: totais e pagamentos.
procedure TDanfeNFCe.Totais;
var
  Subtotal, ValorDaNota: Currency;
  TemAjuste: Boolean;
  Pagamento: TPagamentoNFCe;

  procedure Ajuste(const ARotulo, AValor: string);
  begin
    if ValorOuZero(AValor) = 0 then
      Exit;
    Par(ARotulo, FormatarDecimalDFe(AValor, 2));
    TemAjuste := True;
  end;

begin
  Par('Qtde. total de itens', IntToStr(Length(FNota.Itens)));
  Subtotal := ValorOuZero(FNota.ValorDosProdutos) + ValorOuZero(FNota.ValorDosServicos);
  Par('Valor total R$', Dinheiro(Subtotal));
  TemAjuste := False;
  Ajuste('Desconto R$', FNota.Desconto);
  Ajuste('Frete R$', FNota.Frete);
  Ajuste('Seguro R$', FNota.Seguro);
  Ajuste('Outras despesas R$', FNota.OutrasDespesas);
  ValorDaNota := ValorOuZero(FNota.ValorDaNota);
  // Também quando o valor da nota difere por outro motivo, como o ICMS desonerado.
  if TemAjuste or (ValorDaNota <> Subtotal) then
    Par('Valor a Pagar R$', Dinheiro(ValorDaNota), [esNegrito]);

  Par('FORMA PAGAMENTO', 'VALOR PAGO R$');
  for Pagamento in FNota.Pagamentos do
    Par(DescricaoDoPagamento(Pagamento), FormatarDecimalDFe(Pagamento.Valor, 2));
  if FNota.Troco <> '' then
    Par('Troco R$', FormatarDecimalDFe(FNota.Troco, 2));
end;

// Divisão IV: consulta pela chave de acesso.
procedure TDanfeNFCe.Consulta;
begin
  Paragrafo('Consulte pela Chave de Acesso em', alinCentro, [esNegrito]);
  Paragrafo(UmaLinha(FNota.EnderecoDeConsulta));
  // Condensada, para os onze blocos caberem em uma linha de 48 colunas.
  Paragrafo(FormatarChaveDeAcesso(FNota.Chave), alinCentro, [es20cpp]);
end;

// Divisão VI: consumidor.
procedure TDanfeNFCe.Consumidor;
var
  Documento, Titulo: string;
begin
  Documento := UmaLinha(FNota.Consumidor.Identificacao);
  if not FNota.TemConsumidor or
    ((FNota.Consumidor.Tipo = tiNenhum) and (FNota.Consumidor.Nome = '')) then
    Titulo := 'CONSUMIDOR NÃO IDENTIFICADO'
  else
    case FNota.Consumidor.Tipo of
      tiCNPJ: Titulo := 'CONSUMIDOR CNPJ: ' + FormatarCNPJ(Documento);
      tiCPF: Titulo := 'CONSUMIDOR CPF: ' + FormatarCPF(Documento);
      tiEstrangeiro: Titulo := 'CONSUMIDOR Id. Estrangeiro: ' + Documento;
    else
      Titulo := 'CONSUMIDOR';
    end;
  Paragrafo(Titulo, alinCentro, [esNegrito]);
  if FNota.TemConsumidor then
  begin
    Paragrafo(UmaLinha(FNota.Consumidor.Nome));
    Paragrafo(UmaLinha(FNota.Consumidor.Endereco));
  end;
end;

function TDanfeNFCe.DataLocal(const AData: TDataHoraDFe): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DateSeparator := '/';
  Formato.TimeSeparator := ':';
  Result := FormatDateTime('dd/mm/yyyy hh:nn:ss', AData.NoFuso(FFuso), Formato);
end;

// Divisão VII: identificação da NFC-e e protocolo de autorização.
procedure TDanfeNFCe.Identificacao;
begin
  Paragrafo(Format('NFC-e nº %s Série %s %s', [ComZeros(FNota.Numero, 9),
    ComZeros(FNota.Serie, 3), DataLocal(FNota.Emissao)]), alinCentro, [esNegrito]);
  if FNota.Contingencia then
    if FVia = viaEstabelecimento then
      Paragrafo('Via do Estabelecimento', alinCentro, [esNegrito])
    else
      Paragrafo('Via do Consumidor', alinCentro, [esNegrito]);
  // Na contingência ainda não autorizada não há protocolo.
  if FNota.Autorizada then
  begin
    Paragrafo('Protocolo de autorização: ' + UmaLinha(FNota.Protocolo));
    Paragrafo('Data de autorização: ' + DataLocal(FNota.Autorizacao));
  end;
end;

// Divisão VIII: mensagens de interesse do fisco.
procedure TDanfeNFCe.MensagemFiscal;
var
  Mensagem: string;
begin
  Paragrafo(FNota.InformacoesDoFisco);
  for Mensagem in FNota.MensagensDaSefaz do
    Paragrafo(Mensagem);
  if FNota.Homologacao then
  begin
    Pular;
    Paragrafo('EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO – SEM VALOR FISCAL', alinCentro, [esNegrito]);
  end;
  if FNota.Contingencia then
  begin
    Pular;
    AvisoDeContingencia;
  end;
end;

// Divisão V: o QR Code centralizado, com a margem em branco dentro da área.
procedure TDanfeNFCe.CodigoQR;
var
  Modulos, Ponto, Lado, Linhas, Largura, Linha, Coluna: Integer;
begin
  Modulos := GerarQRCode(FNota.QRCode, qrM).Tamanho;
  // Pontos de cada módulo: inteiros, como a impressora térmica desenha.
  Ponto := Max(Ceil(LadoDoQR * PontosPorMilimetro / Modulos),
    Ceil(ModuloMinimoDoQR * PontosPorMilimetro));
  Lado := Ponto * (Modulos + 2 * ZonaQR);
  Linhas := Ceil(Lado / PontosPorLinha);
  Largura := Min(FColunas, Ceil(Lado / PontosPorColuna));
  // A mesma quantidade de colunas dos dois lados.
  if Odd(FColunas - Largura) and (Largura < FColunas) then
    Inc(Largura);
  Coluna := (FColunas - Largura) div 2 + 1;
  Linha := Reservar(Linhas);
  if FDesenhar then
    FRelatorio.QRCode(Linha, Coluna, Linha + Linhas - 1, Coluna + Largura - 1, FNota.QRCode, qrM);
end;

// Divisão IX: mensagens de interesse do contribuinte.
procedure TDanfeNFCe.MensagemDoContribuinte;
begin
  if FImprimirTributos and (ValorOuZero(FNota.TributosTotais) > 0) then
    Paragrafo('Tributos Totais Incidentes (Lei Federal 12.741/2012): R$ ' +
      FormatarDecimalDFe(FNota.TributosTotais, 2));
  Paragrafo(FNota.InformacoesComplementares);
end;

procedure TDanfeNFCe.Conteudo;
begin
  FLinha := 1;
  Cabecalho;
  // A contingência fica logo abaixo do cabeçalho, entre dois traços.
  if FNota.Contingencia then
  begin
    Separador;
    AvisoDeContingencia;
  end;
  Separador;
  if FImprimirItens or FNota.Contingencia then
  begin
    Itens;
    Separador;
  end;
  Totais;
  Separador;
  Consulta;
  Pular;
  Consumidor;
  Pular;
  Identificacao;
  MensagemFiscal;
  CodigoQR;
  MensagemDoContribuinte;
end;

procedure TDanfeNFCe.Montar(const ANota: TNFCe; ARelatorio: TRemalina);
var
  Total: Integer;
begin
  if ARelatorio = nil then
    raise ERemalina.Create('Informe o relatório do DANFE.');
  if (FColunas < ColunasMinimas) or (FColunas > ColunasMaximas) then
    raise ERemalina.CreateFmt('O DANFE NFC-e aceita de %d a %d colunas; foram pedidas %d.',
      [ColunasMinimas, ColunasMaximas, FColunas]);
  if (ANota.Chave = '') or (ANota.QRCode = '') then
    raise ERemalina.Create('A NFC-e está vazia: leia o XML com LerNFCe.');

  FRelatorio := ARelatorio;
  FNota := ANota;
  // O horário local é o do emitente, escrito na data de emissão. Se ela vier em UTC, é
  // usado o fuso deste computador.
  FFuso := ANota.Emissao.Deslocamento;
  if FFuso = 0 then
    FFuso := Round((TTimeZone.Local.ToLocalTime(ANota.Emissao.Horario) -
      ANota.Emissao.Horario) * MinsPerDay);

  ARelatorio.Documento.Limpar;
  ARelatorio.ConfigurarPagina(MaximoDeLinhas, FColunas, cpp17, lpp8);
  ARelatorio.Titulo := 'DANFE NFC-e ' + ANota.Numero;

  // Primeiro mede, para o papel ter só a altura do conteúdo.
  FDesenhar := False;
  FLinhasPorPagina := 0;
  Conteudo;
  Total := FLinha - 1;

  FLinhasPorPagina := Min(Total, MaximoDeLinhas);
  ARelatorio.ConfigurarPagina(FLinhasPorPagina, FColunas, cpp17, lpp8);
  ARelatorio.Iniciar;
  if not FImprimirItens and ANota.Contingencia then
    ARelatorio.Avisos.Add('Na contingência o detalhe dos itens é obrigatório e foi impresso.');
  if (ANota.ValorTotalComReforma <> '') and
    (ValorDFe(ANota.ValorTotalComReforma) <> ValorDFe(ANota.ValorDaNota)) then
    ARelatorio.Avisos.Add('O total com IBS, CBS e IS (vNFTot) difere do valor da nota (vNF). ' +
      'O DANFE mostra o vNF, como pede o manual vigente.');
  FDesenhar := True;
  Conteudo;
  ARelatorio.Finalizar;
end;

end.
