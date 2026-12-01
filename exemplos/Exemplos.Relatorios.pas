/// Relatórios de demonstração. Todos os dados são fictícios.
unit Exemplos.Relatorios;

interface

uses
  Remalina.Relatorio;

type
  TExemplo = (exListagem, exPedido, exCupom, exEstilos, exCatalogo, exCodigos,
    exTermica, exDanfeNFCe, exDanfeContingencia, exDanfeNFe, exDanfeNFeContingencia,
    exPedidosItens, exPedidoCalculos, exNotasItens, exNiveis, exDanfeNFePaisagem,
    exDanfeSimplificado, exDanfeSimplificadoCupom);

const
  NomeDoExemplo: array[TExemplo] of string = ('Listagem de clientes', 'Pedido', 'Cupom',
    'Estilos', 'Catálogo com grupos e totais', 'Códigos de barras e QR Code',
    'Teste da impressora térmica', 'DANFE NFC-e (dados fictícios)',
    'DANFE NFC-e em contingência', 'DANFE NF-e (dados fictícios)',
    'DANFE NF-e em contingência', 'Pedidos com vários itens (mestre-detalhe)',
    'Pedido com cálculos por item', 'Notas com itens e impostos (sem valor fiscal)',
    'Cinco níveis de detalhe', 'DANFE NF-e em paisagem (dados fictícios)',
    'DANFE Simplificado Tipo 2 (dados fictícios)', 'DANFE Simplificado Tipo 2 em cupom 80 mm (dados fictícios)');
  ArquivoDoExemplo: array[TExemplo] of string = ('listagem.pdf', 'pedido.pdf', 'cupom.pdf',
    'estilos.pdf', 'catalogo.pdf', 'codigos.pdf', 'termica.pdf', 'danfe-nfce.pdf',
    'danfe-nfce-contingencia.pdf', 'danfe-nfe.pdf', 'danfe-nfe-contingencia.pdf',
    'pedidos-itens.pdf', 'pedido-calculos.pdf', 'notas-itens.pdf', 'niveis.pdf',
    'danfe-nfe-paisagem.pdf', 'danfe-simplificado-tipo2.pdf', 'danfe-simplificado-tipo2-cupom.pdf');

/// Monta um dos relatórios, já finalizado. Quem chama libera o objeto.
function MontarExemplo(AExemplo: TExemplo): TRemalina;
/// Gera os exemplos em PDF, HTML e TXT na pasta informada.
procedure GerarExemplos(const APasta: string);

implementation

uses
  System.SysUtils, System.IOUtils,
  Remalina.Tipos,
  Exemplos.Catalogo, Exemplos.Codigos, Exemplos.Termica, Exemplos.NFCe, Exemplos.NFe,
  Exemplos.MestreDetalhe;

type
  /// Listagem com agrupamento, subtotais, faixas alternadas e "Página X de Y".
  TListagemClientes = class
  private
    FLinha: Integer;
    procedure Cabecalho(ARel: TRemalina; ANumeroPagina: Integer);
    procedure Rodape(ARel: TRemalina; ANumeroPagina: Integer);
    procedure Reservar(ARel: TRemalina; ALinhas: Integer);
  public
    procedure Montar(ARel: TRemalina);
  end;

procedure TListagemClientes.Cabecalho(ARel: TRemalina; ANumeroPagina: Integer);
begin
  ARel.TextoCentralizado(2, 1, 96, 'RELATÓRIO DE CLIENTES', [esNegrito, esExpandido], corAzul);
  ARel.Texto(4, 1, 'Empresa Demonstração');
  ARel.TextoDireita(4, 96, 'Página {pagina} de {paginas}');
  ARel.LinhaHorizontal(5, 1, 96, trDuplo, corAzul);
  ARel.Texto(6, 1, 'Código', [esNegrito]);
  ARel.Texto(6, 10, 'Nome', [esNegrito]);
  ARel.Texto(6, 56, 'Cadastro', [esNegrito]);
  ARel.TextoDireita(6, 96, 'Valor em R$', [esNegrito]);
  ARel.LinhaHorizontal(7, 1, 96);
  FLinha := 8;
end;

procedure TListagemClientes.Rodape(ARel: TRemalina; ANumeroPagina: Integer);
begin
  ARel.LinhaHorizontal(64, 1, 96, trSimples, corCinza);
  ARel.Texto(65, 1, 'Dados fictícios gerados pelo exemplo do Remalina', [esItalico, es17cpp],
    corCinza);
end;

procedure TListagemClientes.Reservar(ARel: TRemalina; ALinhas: Integer);
begin
  if FLinha + ALinhas - 1 > 62 then
    ARel.NovaPagina;
end;

procedure TListagemClientes.Montar(ARel: TRemalina);
const
  Cidades: array[0..3] of string = ('Cidade Alfa', 'Cidade Beta', 'Cidade Gama', 'Cidade Delta');
  PorCidade = 28;
var
  Cidade, I, Codigo, Pagina: Integer;
  Quantia, Subtotal, Total: Currency;
begin
  ARel.Titulo := 'Relatório de clientes';
  ARel.ConfigurarPagina(66, 96, cpp12, lpp6, paA4);
  ARel.AoIniciarPagina := Cabecalho;
  ARel.AoEncerrarPagina := Rodape;
  ARel.Iniciar;
  Codigo := 0;
  Total := 0;
  for Cidade := Low(Cidades) to High(Cidades) do
  begin
    Reservar(ARel, 3);
    ARel.Texto(FLinha, 1, Cidades[Cidade], [esNegrito], corVermelho);
    Inc(FLinha);
    Subtotal := 0;
    for I := 1 to PorCidade do
    begin
      Pagina := ARel.PaginaAtual;
      Reservar(ARel, 1);
      // Se o grupo continuou em outra página, repete o nome da cidade.
      if ARel.PaginaAtual <> Pagina then
      begin
        ARel.Texto(FLinha, 1, Cidades[Cidade] + ' (continuação)', [esNegrito], corVermelho);
        Inc(FLinha);
      end;
      Inc(Codigo);
      Quantia := 100 + (Codigo * 7919 mod 250000) / 100;
      if Odd(I) then
        ARel.Preencher(FLinha, 1, FLinha, 96, corCinzaClaro);
      ARel.Texto(FLinha, 1, Format('%.4d', [Codigo]));
      ARel.Texto(FLinha, 10, Format('Cliente Exemplo %.3d', [Codigo]));
      ARel.Texto(FLinha, 56, FormatDateTime('dd"/"mm"/"yyyy', EncodeDate(2026, 1, 1) + Codigo * 2));
      ARel.Valor(FLinha, 96, Quantia);
      Subtotal := Subtotal + Quantia;
      Inc(FLinha);
    end;
    Reservar(ARel, 3);
    ARel.LinhaHorizontal(FLinha, 70, 96);
    Inc(FLinha);
    ARel.TextoDireita(FLinha, 78, 'Total da cidade', [esNegrito]);
    ARel.Valor(FLinha, 96, Subtotal, '#,##0.00', [esNegrito]);
    Inc(FLinha, 2);
    Total := Total + Subtotal;
  end;
  Reservar(ARel, 2);
  ARel.LinhaHorizontal(FLinha, 1, 96, trDuplo);
  Inc(FLinha);
  ARel.Texto(FLinha, 1, 'TOTAL GERAL', [esNegrito]);
  ARel.Valor(FLinha, 96, Total, '#,##0.00', [esNegrito]);
  // Finaliza aqui, enquanto os eventos deste objeto ainda existem.
  ARel.Finalizar;
  ARel.AoIniciarPagina := nil;
  ARel.AoEncerrarPagina := nil;
end;

/// Formulário com caixas e colunas, no estilo de formulário pré-impresso.
procedure MontarPedido(ARel: TRemalina);
const
  Produtos: array[0..5] of string = ('Papel para formulário contínuo', 'Fita para impressora',
    'Bobina térmica 80 mm', 'Etiqueta adesiva', 'Cabo de comunicação', 'Suporte de mesa');
var
  I, Linha, Quantidade: Integer;
  Preco, Total: Currency;
begin
  ARel.Titulo := 'Pedido de demonstração';
  ARel.ConfigurarPagina(40, 80, cpp10, lpp6, paA4);
  ARel.Iniciar;

  ARel.Caixa(1, 1, 5, 80, trDuplo);
  ARel.Texto(2, 3, 'EMPRESA DEMONSTRAÇÃO', [esNegrito, esExpandido]);
  ARel.Texto(4, 3, 'Documento de exemplo, sem valor fiscal', [esItalico]);
  ARel.TextoDireita(2, 78, 'PEDIDO 000123', [esNegrito], corVermelho);

  ARel.Caixa(7, 1, 11, 80);
  ARel.Texto(8, 3, 'Cliente: Cliente Exemplo 001');
  ARel.Texto(9, 3, 'Cidade.: Cidade Alfa');
  ARel.Texto(10, 3, 'Emissão: 01/01/2026');

  ARel.Caixa(13, 1, 31, 80);
  ARel.Preencher(14, 2, 14, 79, corCinzaClaro);
  ARel.Texto(14, 3, 'Produto', [esNegrito]);
  ARel.TextoDireita(14, 50, 'Qtd', [esNegrito]);
  ARel.TextoDireita(14, 64, 'Unitário', [esNegrito]);
  ARel.TextoDireita(14, 78, 'Subtotal', [esNegrito]);
  ARel.LinhaHorizontal(15, 1, 80);
  ARel.LinhaVertical(44, 13, 31);
  ARel.LinhaVertical(52, 13, 31);
  ARel.LinhaVertical(66, 13, 31);

  Linha := 16;
  Total := 0;
  for I := Low(Produtos) to High(Produtos) do
  begin
    Quantidade := I + 1;
    Preco := 10 * (I + 1);
    ARel.Texto(Linha, 3, Produtos[I]);
    ARel.Valor(Linha, 50, Quantidade, '0');
    ARel.Valor(Linha, 64, Preco);
    ARel.Valor(Linha, 78, Quantidade * Preco);
    Total := Total + Quantidade * Preco;
    Inc(Linha);
  end;

  ARel.Caixa(33, 50, 35, 80, trDuplo);
  ARel.Texto(34, 52, 'TOTAL R$', [esNegrito]);
  ARel.Valor(34, 78, Total, '#,##0.00', [esNegrito]);
  ARel.Finalizar;
end;

/// Cupom para bobina de 80 mm: a altura da página acompanha a quantidade de itens.
procedure MontarCupom(ARel: TRemalina);
const
  Itens = 8;
var
  I, Linha: Integer;
  Total: Currency;
begin
  ARel.Titulo := 'Cupom de demonstração';
  ARel.ConfigurarPagina(Itens + 12, 48, cpp17, lpp8);
  ARel.Iniciar;
  ARel.TextoCentralizado(1, 1, 48, 'LOJA DEMONSTRAÇÃO', [esNegrito, esExpandido]);
  ARel.TextoCentralizado(3, 1, 48, 'Cupom de exemplo - sem valor fiscal');
  ARel.LinhaHorizontal(4, 1, 48);
  ARel.Texto(5, 1, 'Item  Descrição');
  ARel.TextoDireita(5, 48, 'Valor');
  ARel.LinhaHorizontal(6, 1, 48);
  Linha := 7;
  Total := 0;
  for I := 1 to Itens do
  begin
    ARel.Texto(Linha, 1, Format('%.3d   Produto de exemplo %d', [I, I]));
    ARel.Valor(Linha, 48, I * 5);
    Total := Total + I * 5;
    Inc(Linha);
  end;
  ARel.LinhaHorizontal(Linha, 1, 48);
  ARel.Texto(Linha + 1, 1, 'TOTAL R$', [esNegrito, esExpandido]);
  ARel.Valor(Linha + 1, 48, Total, '#,##0.00', [esNegrito, esExpandido]);
  ARel.TextoCentralizado(Linha + 4, 1, 48, 'Obrigado pela preferência');
  ARel.Finalizar;
end;

/// Mostruário de densidades, estilos, alinhamentos, cores e traços.
procedure MontarEstilos(ARel: TRemalina);
const
  Densidades: array[0..4] of TEstilo = (es10cpp, es12cpp, es15cpp, es17cpp, es20cpp);
  Nomes: array[0..4] of string = ('10 cpp', '12 cpp', '15 cpp', '17 cpp', '20 cpp');
var
  I: Integer;
begin
  ARel.Titulo := 'Estilos';
  ARel.ConfigurarPagina(45, 80, cpp10, lpp6, paA4);
  ARel.Iniciar;
  for I := 1 to 80 do
    ARel.Texto(1, I, IntToStr(I mod 10), [], corCinza);

  for I := 0 to 4 do
    ARel.Texto(3 + I, 1, Nomes[I] + ': The quick brown fox - ação, coração, pão',
      [Densidades[I]]);

  ARel.Texto(9, 1, 'Normal');
  ARel.Texto(10, 1, 'Negrito', [esNegrito]);
  ARel.Texto(11, 1, 'Itálico', [esItalico]);
  ARel.Texto(12, 1, 'Sublinhado', [esSublinhado]);
  ARel.Texto(13, 1, 'Expandido', [esExpandido]);
  ARel.Texto(14, 1, 'Tudo junto', [esNegrito, esItalico, esSublinhado, esExpandido], corAzul);

  ARel.LinhaVertical(40, 16, 22, trSimples, corCinza);
  ARel.Texto(17, 40, 'Esquerda');
  ARel.TextoDireita(19, 40, 'Direita');
  ARel.TextoCentralizado(21, 20, 60, 'Centralizado');

  ARel.Caixa(24, 1, 28, 24);
  ARel.TextoCentralizado(26, 1, 24, 'Caixa simples');
  ARel.Caixa(24, 28, 28, 52, trDuplo, corVerde);
  ARel.TextoCentralizado(26, 28, 52, 'Caixa dupla', [], corVerde);
  ARel.Preencher(24, 56, 28, 80, corCinzaClaro);
  ARel.TextoCentralizado(26, 56, 80, 'Fundo');
  ARel.LinhaHorizontal(31, 1, 80);
  ARel.LinhaHorizontal(33, 1, 80, trDuplo, corVermelho);
  ARel.Finalizar;
end;

function MontarExemplo(AExemplo: TExemplo): TRemalina;
var
  Listagem: TListagemClientes;
begin
  Result := TRemalina.Create;
  try
    case AExemplo of
      exListagem:
        begin
          Listagem := TListagemClientes.Create;
          try
            Listagem.Montar(Result);
          finally
            Listagem.Free;
          end;
        end;
      exPedido: MontarPedido(Result);
      exCupom: MontarCupom(Result);
      exEstilos: MontarEstilos(Result);
      exCatalogo: MontarCatalogo(Result);
      exCodigos: MontarCodigos(Result);
      exTermica: MontarTermica(Result);
      exDanfeNFCe: MontarDanfeDeExemplo(Result, False);
      exDanfeContingencia: MontarDanfeDeExemplo(Result, True);
      exDanfeNFe: MontarDanfeNFeDeExemplo(Result, False);
      exDanfeNFeContingencia: MontarDanfeNFeDeExemplo(Result, True);
      exPedidosItens: MontarPedidosComItens(Result);
      exPedidoCalculos: MontarPedidoComCalculos(Result);
      exNotasItens: MontarNotasComItens(Result);
      exNiveis: MontarNiveisDeDetalhe(Result);
      exDanfeNFePaisagem: MontarDanfeNFePaisagemDeExemplo(Result);
      exDanfeSimplificado: MontarDanfeSimplificadoDeExemplo(Result);
      exDanfeSimplificadoCupom: MontarDanfeSimplificadoCupomDeExemplo(Result);
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure GerarExemplos(const APasta: string);
var
  Exemplo: TExemplo;
  Rel: TRemalina;
  Arquivo: string;
begin
  for Exemplo := Low(TExemplo) to High(TExemplo) do
  begin
    Rel := MontarExemplo(Exemplo);
    try
      Arquivo := TPath.Combine(APasta, ArquivoDoExemplo[Exemplo]);
      Rel.ExportarPDF(Arquivo);
      Rel.ExportarHTML(ChangeFileExt(Arquivo, '.html'));
      Rel.ExportarTXT(ChangeFileExt(Arquivo, '.txt'));
    finally
      Rel.Free;
    end;
  end;
end;

end.
