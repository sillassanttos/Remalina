/// DANFE Simplificado Tipo 2 da NF-e (NT 2026.003 v1.00), em A4 retrato ou em cupom de 80 mm,
/// com o QR Code à esquerda das divisões VI e VII no A4 e centralizado no cupom. A partir do
/// XML lido por Remalina.NFe; só desenha: não assina, não transmite e não consulta a SEFAZ.
///
/// A ordem das divisões I a IX é a da NT. Os nomes das formas de pagamento não vêm na NT
/// 2026.003: aparecem só o código (tPag) e, quando há, o xPag.
unit Remalina.DANFE.Simplificado;

interface

uses
  System.SysUtils,
  Remalina.Tipos, Remalina.Relatorio, Remalina.DFe, Remalina.NFe;

type
  /// Monta o DANFE Simplificado Tipo 2 em A4 retrato (155 colunas por 134 linhas) ou, com
  /// Cupom verdadeiro, em uma bobina de 80 mm (48 colunas, com a altura do conteúdo). Serve ao
  /// PDF, ao HTML, à tela e à impressão do Windows.
  TDanfeSimplificado = class
  private
    FRelatorio: TRemalina;
    FNota: TNFe;
    FFuso: Integer;
    /// Primeira linha livre da folha atual.
    FY: Integer;
    FCupom: Boolean;
    /// Colunas da folha em uso (155 no A4, 48 no cupom).
    FColunas: Integer;
    /// Linhas da folha em uso (134 no A4; no cupom, a altura medida).
    FLinhasDaFolha: Integer;

    procedure Anotar(const AAviso: string);
    /// Abre uma folha nova e escreve o cabeçalho compacto. Só no A4.
    procedure NovaFolha;
    /// Passa para a folha seguinte se ALinhas não couberem na atual. No cupom não pagina.
    procedure Garantir(ALinhas: Integer);
    /// Rótulo à esquerda e valor à direita; o rótulo quebra quando o valor ocupa a largura.
    procedure Par(const ARotulo, AValor: string; AEstilos: TEstilos = []);
    /// Texto centralizado, quebrado por palavra, a partir de FY.
    procedure CentroQuebrado(const ATexto: string; AEstilos: TEstilos = []);
    /// Texto quebrado por palavra a partir de FY, na coluna AColuna até a borda direita.
    procedure Bloco(const ATexto: string; AColuna: Integer; AEstilos: TEstilos = []);
    /// Desenha o documento inteiro em ARel, numa folha de ALinhas linhas.
    procedure Desenhar(ARel: TRemalina; ALinhas: Integer);
    /// Recuo do texto corrido: 2 no A4, 1 no cupom.
    function Recuo: Integer;

    procedure DivisaoI;
    procedure DivisaoII;
    procedure ItemDaVenda(const AItem: TItemNFe);
    procedure DivisaoIII;
    procedure DivisaoIIIA;
    procedure DivisaoIV;
    procedure DivisaoVVII;
    procedure DivisaoVVIIDoA4;
    procedure DivisaoVVIIDoCupom;
    procedure DivisaoVIII;
    procedure DivisaoIX;
  public
    procedure Montar(const ANota: TNFe; ARelatorio: TRemalina);

    /// Bobina de 80 mm (48 colunas, a altura do conteúdo) em vez do A4 retrato.
    property Cupom: Boolean read FCupom write FCupom;
  end;

implementation

uses
  System.Math, Remalina.Texto;

const
  ColunasDoA4 = 155;
  LinhasDoA4 = 134;
  MargemDoA4 = 18;
  /// Bobina de 80 mm: 48 colunas a 17 por polegada, com 2 mm de margem em cada lado.
  ColunasDoCupom = 48;
  MargemDoCupom = 6;
  /// Altura provisória usada só para medir o cupom antes de desenhá-lo.
  LinhasDeMedicao = 400;
  /// Colunas da descrição dos itens no A4 (da 16 à 90); a quantidade fica à direita dela.
  DescricaoDe = 16;
  DescricaoAte = 90;
  /// Lado do QR Code à esquerda, no A4: 24 colunas (cerca de 30 mm) por 13 linhas.
  QRColunas = 24;
  QRLinhas = 13;
  /// QR Code centralizado no cupom: 24 colunas por 9 linhas (cerca de 28 mm de altura).
  QRLinhasDoCupom = 9;

function Dinheiro(const ATexto: string): string;
begin
  if ATexto = '' then
    Result := ''
  else
    Result := FormatarDecimalDFe(ATexto, 2);
end;

// Valor do XML como número; vazio conta como zero.
function Valor0(const ATexto: string): Currency;
begin
  if ATexto = '' then
    Result := 0
  else
    Result := ValorDFe(ATexto);
end;

// Um número em reais, no formato brasileiro.
function DinheiroDe(AValor: Currency): string;
begin
  Result := FormatFloat('#,##0.00', AValor, TFormatSettings.Create('pt-BR'));
end;

function EhZero(const ATexto: string): Boolean;
begin
  Result := (ATexto = '') or (ValorDFe(ATexto) = 0);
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

function DocumentoDe(const AParticipante: TParticipanteNFe): string;
begin
  case AParticipante.Tipo of
    tiCNPJ: Result := FormatarCNPJ(AParticipante.Identificacao);
    tiCPF: Result := FormatarCPF(AParticipante.Identificacao);
  else
    Result := AParticipante.Identificacao;
  end;
end;

// Data e hora no horário local do emitente, como a NT pede.
function HorarioLocal(const AHorario: TDataHoraDFe; AFuso: Integer): string;
begin
  Result := FormatDateTime('dd"/"mm"/"yyyy hh":"nn":"ss', AHorario.NoFuso(AFuso));
end;

function NomeDaFormaDePagamento(const ACodigo, ADescricao: string): string;
begin
  if ADescricao <> '' then
    Result := 'Forma de pagamento ' + ACodigo + ' - ' + EmUmaLinhaDFe(ADescricao)
  else
    Result := 'Forma de pagamento ' + ACodigo;
end;

procedure TDanfeSimplificado.Anotar(const AAviso: string);
begin
  FRelatorio.Avisos.Add(AAviso);
end;

procedure TDanfeSimplificado.NovaFolha;
begin
  FRelatorio.NovaPagina;
  FY := 1;
  FRelatorio.Texto(FY, 1, 'DANFE Simplificado Tipo 2 - ' + EmUmaLinhaDFe(FNota.Emitente.Nome),
    [esNegrito]);
  FRelatorio.TextoDireita(FY, FColunas, 'Página {pagina} de {paginas}');
  FRelatorio.LinhaHorizontal(FY + 1, 1, FColunas);
  FY := FY + 3;
end;

procedure TDanfeSimplificado.Garantir(ALinhas: Integer);
begin
  if FCupom then
    Exit;
  if FY + ALinhas - 1 > FLinhasDaFolha then
    NovaFolha;
end;

procedure TDanfeSimplificado.Par(const ARotulo, AValor: string; AEstilos: TEstilos);
var
  Partes: TArray<string>;
  I: Integer;
begin
  // A largura do rótulo é o que sobra depois do valor.
  Partes := QuebrarPorPalavra(ARotulo, Max(10, FColunas - Length(AValor) - 3));
  for I := 0 to High(Partes) do
  begin
    Garantir(1);
    FRelatorio.Texto(FY, 2, Partes[I], AEstilos);
    if I = 0 then
      FRelatorio.TextoDireita(FY, FColunas - 1, AValor, AEstilos);
    Inc(FY);
  end;
end;

procedure TDanfeSimplificado.CentroQuebrado(const ATexto: string; AEstilos: TEstilos);
var
  Parte: string;
begin
  if ATexto = '' then
    Exit;
  for Parte in QuebrarPorPalavra(ATexto, FColunas - 2) do
  begin
    Garantir(1);
    FRelatorio.TextoCentralizado(FY, 2, FColunas - 1, Parte, AEstilos);
    Inc(FY);
  end;
end;

procedure TDanfeSimplificado.Bloco(const ATexto: string; AColuna: Integer; AEstilos: TEstilos);
var
  Parte: string;
begin
  if ATexto = '' then
    Exit;
  for Parte in QuebrarPorPalavra(ATexto, FColunas - AColuna + 1) do
  begin
    Garantir(1);
    FRelatorio.Texto(FY, AColuna, Parte, AEstilos);
    Inc(FY);
  end;
end;

function TDanfeSimplificado.Recuo: Integer;
begin
  if FCupom then
    Result := 1
  else
    Result := 2;
end;

procedure TDanfeSimplificado.Desenhar(ARel: TRemalina; ALinhas: Integer);
begin
  FRelatorio := ARel;
  if FCupom then
    FColunas := ColunasDoCupom
  else
    FColunas := ColunasDoA4;
  FLinhasDaFolha := ALinhas;

  ARel.Documento.Limpar;
  if FCupom then
  begin
    ARel.ConfigurarPagina(ALinhas, FColunas, cpp17, lpp8);
    ARel.Documento.Configuracao.Margem := MargemDoCupom;
  end
  else
  begin
    ARel.ConfigurarPagina(ALinhas, FColunas, cpp20, lpp12, paA4, orRetrato);
    ARel.Documento.Configuracao.Margem := MargemDoA4;
  end;
  ARel.Titulo := 'DANFE Simplificado Tipo 2 NF-e ' + FNota.Numero;
  ARel.Iniciar;

  FY := 1;
  DivisaoI;
  DivisaoII;
  DivisaoIII;
  DivisaoIIIA;
  DivisaoIV;
  DivisaoVVII;
  DivisaoVIII;
  DivisaoIX;
  ARel.Finalizar;
end;

// Divisão I: emitente, com o texto "DANFE Simplificado Tipo 2".
procedure TDanfeSimplificado.DivisaoI;
var
  Emitente: TParticipanteNFe;
  Inicio: Integer;
  Endereco: string;
  Estilos: TEstilos;
begin
  Emitente := FNota.Emitente;
  Inicio := FY;
  Inc(FY);
  CentroQuebrado('CNPJ / CPF: ' + DocumentoDe(Emitente));
  Inc(FY);
  CentroQuebrado(EmUmaLinhaDFe(Emitente.Nome), [esNegrito]);
  Inc(FY);
  Endereco := EmUmaLinhaDFe(Emitente.Logradouro);
  if Emitente.Numero <> '' then
    Endereco := Endereco + ', ' + EmUmaLinhaDFe(Emitente.Numero);
  if Emitente.Bairro <> '' then
    Endereco := Endereco + ' - ' + EmUmaLinhaDFe(Emitente.Bairro);
  CentroQuebrado(Endereco);
  CentroQuebrado(EmUmaLinhaDFe(Emitente.Municipio) + ' - ' + EmUmaLinhaDFe(Emitente.UF) +
    ' - CEP ' + FormatarCEP(Emitente.CEP));
  Inc(FY);
  if FCupom then
    Estilos := [esNegrito]
  else
    Estilos := [esNegrito, esExpandido];
  CentroQuebrado('DANFE Simplificado Tipo 2', Estilos);
  Inc(FY);
  // Moldura da divisão, desenhada depois do texto que ela envolve.
  FRelatorio.Caixa(Inicio, 1, FY - 1, FColunas);
  Inc(FY);
end;

// Divisão II: detalhe da venda.
procedure TDanfeSimplificado.DivisaoII;
var
  Item: TItemNFe;
begin
  Garantir(3);
  FRelatorio.Texto(FY, Recuo, 'DETALHE DA VENDA', [esNegrito]);
  Inc(FY);
  if not FCupom then
  begin
    FRelatorio.Texto(FY, 2, 'Código', [esNegrito]);
    FRelatorio.Texto(FY, DescricaoDe, 'Descrição', [esNegrito]);
    FRelatorio.TextoDireita(FY, 100, 'Qtde', [esNegrito]);
    FRelatorio.Texto(FY, 102, 'Un', [esNegrito]);
    FRelatorio.TextoDireita(FY, 120, 'Vlr unit', [esNegrito]);
    FRelatorio.TextoDireita(FY, FColunas, 'Vlr total', [esNegrito]);
    Inc(FY);
  end;
  FRelatorio.LinhaHorizontal(FY, 1, FColunas);
  Inc(FY);

  for Item in FNota.Itens do
    ItemDaVenda(Item);

  Garantir(1);
  FRelatorio.LinhaHorizontal(FY, 1, FColunas);
  Inc(FY, 2);
end;

// Um item: no A4, uma linha por item (mais linhas quando a descrição é longa). No cupom, o
// código e a descrição na primeira linha, e a quantidade, o unitário e o total embaixo.
procedure TDanfeSimplificado.ItemDaVenda(const AItem: TItemNFe);
var
  Partes: TArray<string>;
  I, Altura: Integer;
begin
  if FCupom then
  begin
    Partes := QuebrarPorPalavra(EmUmaLinhaDFe(AItem.Descricao), FColunas - 9 + 1);
    Altura := Max(1, Length(Partes)) + 1;
    Garantir(Altura);
    FRelatorio.Texto(FY, 1, EmUmaLinhaDFe(AItem.Codigo));
    for I := 0 to High(Partes) do
      FRelatorio.Texto(FY + I, 9, Partes[I]);
    FY := FY + Max(1, Length(Partes));
    FRelatorio.Texto(FY, 9, FormatarDecimalDFe(AItem.Quantidade, 2) + ' ' +
      EmUmaLinhaDFe(AItem.Unidade) + ' x ' + Dinheiro(AItem.ValorUnitario));
    FRelatorio.TextoDireita(FY, FColunas, Dinheiro(AItem.ValorTotal));
    Inc(FY);
    Exit;
  end;

  Partes := QuebrarPorPalavra(EmUmaLinhaDFe(AItem.Descricao), DescricaoAte - DescricaoDe + 1);
  Altura := Max(1, Length(Partes));
  Garantir(Altura);
  FRelatorio.Texto(FY, 2, EmUmaLinhaDFe(AItem.Codigo));
  for I := 0 to High(Partes) do
    FRelatorio.Texto(FY + I, DescricaoDe, Partes[I]);
  FRelatorio.TextoDireita(FY, 100, FormatarDecimalDFe(AItem.Quantidade, 2));
  FRelatorio.Texto(FY, 102, EmUmaLinhaDFe(AItem.Unidade));
  FRelatorio.TextoDireita(FY, 120, Dinheiro(AItem.ValorUnitario));
  FRelatorio.TextoDireita(FY, FColunas, Dinheiro(AItem.ValorTotal));
  FY := FY + Altura;
end;

// Divisão III: totais, acréscimos e descontos, pagamentos e troco.
procedure TDanfeSimplificado.DivisaoIII;
var
  Totais: TTotaisNFe;
  Pagamento: TPagamentoNFe;
  Acrescimos: Boolean;
  Troco: string;
begin
  Totais := FNota.Totais;
  Garantir(4);
  FRelatorio.Texto(FY, Recuo, 'TOTAIS', [esNegrito]);
  Inc(FY);
  Par('Quantidade total de itens', IntToStr(Length(FNota.Itens)));
  Par('Valor total R$', Dinheiro(Totais.ValorDosProdutos));

  Acrescimos := not EhZero(Totais.Frete) or not EhZero(Totais.Seguro) or
    not EhZero(Totais.OutrasDespesas);
  if Acrescimos then
    Par('Acréscimos (frete, seguro e outras despesas) R$', DinheiroDe(Valor0(Totais.Frete) +
      Valor0(Totais.Seguro) + Valor0(Totais.OutrasDespesas)));
  if not EhZero(Totais.Desconto) then
    Par('Desconto R$', Dinheiro(Totais.Desconto));
  if Acrescimos or not EhZero(Totais.Desconto) then
    Par('Valor a pagar R$', Dinheiro(Totais.ValorDaNota), [esNegrito]);

  for Pagamento in FNota.Pagamentos do
  begin
    Par(NomeDaFormaDePagamento(Pagamento.Codigo, Pagamento.Descricao), '');
    Par('Valor pago R$', Dinheiro(Pagamento.Valor));
  end;
  // A informação do troco é obrigatória: sem vTroco no XML, sai zero.
  Troco := FNota.Troco;
  if Troco = '' then
    Troco := '0';
  Par('Troco R$', Dinheiro(Troco));
  Inc(FY);
end;

// Divisão III-A: CBS, IBS e IS, quando houver.
procedure TDanfeSimplificado.DivisaoIIIA;
var
  Totais: TTotaisNFe;
begin
  Totais := FNota.Totais;
  if EhZero(Totais.ValorDaCBS) and EhZero(Totais.ValorDoIBSUF) and
    EhZero(Totais.ValorDoIBSMunicipio) and EhZero(Totais.ValorDoIS) then
    Exit;
  Garantir(4);
  FRelatorio.Texto(FY, Recuo, 'TRIBUTOS DA REFORMA', [esNegrito]);
  Inc(FY);
  Par('(+) CBS R$', Dinheiro(Totais.ValorDaCBS));
  Par('(+) IBS R$ (UF e município)', DinheiroDe(Valor0(Totais.ValorDoIBSUF) +
    Valor0(Totais.ValorDoIBSMunicipio)));
  if not EhZero(Totais.ValorDoIS) then
    Par('(+) IS R$', Dinheiro(Totais.ValorDoIS));
  Inc(FY);
end;

// Divisão IV: consulta pela chave de acesso (URL do XML, ZX-03, e a chave em blocos).
procedure TDanfeSimplificado.DivisaoIV;
begin
  if FNota.UrlDeConsulta = '' then
  begin
    Anotar('O XML não traz a URL de consulta pela chave (infNFeSupl/urlChave).');
    Bloco('Consulte pela Chave de Acesso no portal da Fazenda', Recuo, [esNegrito]);
  end
  else
    Bloco('Consulte pela Chave de Acesso em ' + EmUmaLinhaDFe(FNota.UrlDeConsulta), Recuo,
      [esNegrito]);
  Bloco(FormatarChaveDeAcesso(FNota.Chave), Recuo);
  Inc(FY);
end;

// Divisões V, VI e VII: o QR Code e a identificação do consumidor e da NF-e.
procedure TDanfeSimplificado.DivisaoVVII;
begin
  if FCupom then
    DivisaoVVIIDoCupom
  else
    DivisaoVVIIDoA4;
end;

procedure TDanfeSimplificado.DivisaoVVIIDoA4;
var
  Destinatario: TParticipanteNFe;
begin
  Garantir(QRLinhas + 1);
  if FNota.QRCode <> '' then
    FRelatorio.QRCode(FY, 1, FY + QRLinhas - 1, QRColunas, FNota.QRCode)
  else
    Anotar('O XML não traz o QR Code (infNFeSupl/qrCode).');

  Destinatario := FNota.Destinatario;
  if FNota.TemDestinatario and (Destinatario.Tipo = tiCNPJ) then
    FRelatorio.Texto(FY, QRColunas + 2, 'CONSUMIDOR CNPJ: ' + FormatarCNPJ(Destinatario.Identificacao),
      [esNegrito])
  else if FNota.TemDestinatario then
    Anotar('Consumidor sem CNPJ: a NT 2026.003 só prevê o texto "CONSUMIDOR CNPJ:".');
  if FNota.TemDestinatario then
  begin
    FRelatorio.Texto(FY + 2, QRColunas + 2, EmUmaLinhaDFe(Destinatario.Nome));
    FRelatorio.Texto(FY + 3, QRColunas + 2, EmUmaLinhaDFe(Destinatario.Logradouro) + ', ' +
      EmUmaLinhaDFe(Destinatario.Numero));
  end;

  FRelatorio.Texto(FY + 5, QRColunas + 2, 'Nº ' + NumeroDaNota(FNota.Numero) + '  SÉRIE ' +
    ComZeros(FNota.Serie, 3), [esNegrito]);
  FRelatorio.Texto(FY + 7, QRColunas + 2, 'Data e hora de emissão: ' +
    HorarioLocal(FNota.Emissao, FFuso));
  // Sem protocolo na contingência: a NT suprime a informação.
  if FNota.Autorizada and (FNota.TipoDeEmissao = emNormal) then
    FRelatorio.Texto(FY + 9, QRColunas + 2, 'Protocolo de autorização: ' +
      EmUmaLinhaDFe(FNota.Protocolo) + ' - ' + HorarioLocal(FNota.Autorizacao, FFuso));
  FY := FY + QRLinhas + 1;
end;

procedure TDanfeSimplificado.DivisaoVVIIDoCupom;
var
  Destinatario: TParticipanteNFe;
  Inicio: Integer;
begin
  Garantir(QRLinhasDoCupom + 1);
  Inicio := FY;
  if FNota.QRCode <> '' then
    FRelatorio.QRCode(FY, 13, FY + QRLinhasDoCupom - 1, 36, FNota.QRCode)
  else
    Anotar('O XML não traz o QR Code (infNFeSupl/qrCode).');
  FY := Inicio + QRLinhasDoCupom + 1;

  Destinatario := FNota.Destinatario;
  if FNota.TemDestinatario and (Destinatario.Tipo = tiCNPJ) then
    Bloco('CONSUMIDOR CNPJ: ' + FormatarCNPJ(Destinatario.Identificacao), 1, [esNegrito])
  else if FNota.TemDestinatario then
    Anotar('Consumidor sem CNPJ: a NT 2026.003 só prevê o texto "CONSUMIDOR CNPJ:".');
  if FNota.TemDestinatario then
  begin
    Bloco(EmUmaLinhaDFe(Destinatario.Nome), 1);
    Bloco(EmUmaLinhaDFe(Destinatario.Logradouro) + ', ' + EmUmaLinhaDFe(Destinatario.Numero), 1);
  end;
  Bloco('Nº ' + NumeroDaNota(FNota.Numero) + '  SÉRIE ' + ComZeros(FNota.Serie, 3), 1,
    [esNegrito]);
  Bloco('Data e hora de emissão: ' + HorarioLocal(FNota.Emissao, FFuso), 1);
  if FNota.Autorizada and (FNota.TipoDeEmissao = emNormal) then
    Bloco('Protocolo de autorização: ' + EmUmaLinhaDFe(FNota.Protocolo) + ' - ' +
      HorarioLocal(FNota.Autorizacao, FFuso), 1);
  Inc(FY);
end;

// Divisão VIII: área de mensagem fiscal, contingência e homologação.
procedure TDanfeSimplificado.DivisaoVIII;
begin
  if FNota.TipoDeEmissao <> emNormal then
  begin
    CentroQuebrado('EMITIDA EM CONTINGÊNCIA', [esNegrito]);
    CentroQuebrado('Pendente de autorização', [esNegrito]);
    Inc(FY);
  end;
  if FNota.Homologacao then
  begin
    CentroQuebrado('EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO - SEM VALOR FISCAL', [esNegrito]);
    Inc(FY);
  end;
  Bloco(TextoParaImpressaoDFe(FNota.InformacoesDoFisco), Recuo);
end;

// Divisão IX: mensagem de interesse do contribuinte (infCpl).
procedure TDanfeSimplificado.DivisaoIX;
begin
  Bloco(TextoParaImpressaoDFe(FNota.InformacoesComplementares), Recuo);
end;

procedure TDanfeSimplificado.Montar(const ANota: TNFe; ARelatorio: TRemalina);
var
  Medicao: TRemalina;
  Altura: Integer;
begin
  if ARelatorio = nil then
    raise ERemalina.Create('Informe o relatório do DANFE Simplificado.');
  if (ANota.Chave = '') or (Length(ANota.Itens) = 0) then
    raise ERemalina.Create('A NF-e está vazia: leia o XML com LerNFe.');

  FNota := ANota;
  FFuso := FusoDoEmitenteDFe(ANota.Emissao);
  if FCupom then
  begin
    // A bobina tem a altura do conteúdo: mede-se o desenho em uma folha alta e depois
    // desenha-se na altura medida.
    Medicao := TRemalina.Create;
    try
      Desenhar(Medicao, LinhasDeMedicao);
      Altura := FY + 1;
    finally
      Medicao.Free;
    end;
    Desenhar(ARelatorio, Altura);
  end
  else
    Desenhar(ARelatorio, LinhasDoA4);
end;

end.
