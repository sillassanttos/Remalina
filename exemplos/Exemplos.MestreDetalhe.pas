/// Exemplos mestre-detalhe, montados com faixas: pedidos com vários itens, pedido com cálculos
/// por item, notas com itens e impostos (sem valor fiscal) e cinco níveis de detalhe. Todos os
/// dados são fictícios.
unit Exemplos.MestreDetalhe;

interface

uses
  Remalina.Relatorio;

/// Pedidos com vários itens: cada pedido é um grupo (o mestre) e os itens são as faixas de
/// detalhe, com total por pedido.
procedure MontarPedidosComItens(ARel: TRemalina);
/// Pedido com cálculos por item (preço, desconto e total) e totais por pedido.
procedure MontarPedidoComCalculos(ARel: TRemalina);
/// Notas com itens, impostos e totalizadores. Sem valor fiscal e sem layout de DANFE.
procedure MontarNotasComItens(ARel: TRemalina);
/// Cinco níveis de grupo (região, vendedor, cliente, pedido e produto), com total em cada um.
procedure MontarNiveisDeDetalhe(ARel: TRemalina);

implementation

uses
  System.SysUtils,
  Remalina.Tipos, Remalina.Faixas;

const
  Colunas = 96;
  Produtos: array[0..5] of string = ('Caderno universitário 200 folhas',
    'Caneta esferográfica azul', 'Cabo USB de 1 metro', 'Mouse óptico sem fio',
    'Papel A4 pacote com 500 folhas', 'Etiqueta adesiva 100 unidades');
  Clientes: array[0..3] of string = ('Cliente Exemplo 001', 'Cliente Exemplo 002',
    'Cliente Exemplo 003', 'Cliente Exemplo 004');

function PrecoDe(ANumero: Integer): Currency;
begin
  Result := (250 + (ANumero * 7919) mod 9000) / 100;
end;

function DescricaoDo(ANumero: Integer): string;
begin
  Result := Produtos[ANumero mod Length(Produtos)];
end;

function ClienteDo(ANumero: Integer): string;
begin
  Result := Clientes[ANumero mod Length(Clientes)];
end;

function Rodape: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.LinhaHorizontal(AFaixa.Linha, 1, Colunas, trSimples, corCinza);
      AFaixa.Relatorio.Texto(AFaixa.Linha + 1, 1,
        'Dados fictícios gerados pelo exemplo do Remalina', [esItalico, es17cpp], corCinza);
    end;
end;

// ---------------------------------------------------------------------------------------------
// 1. Pedidos com vários itens
// ---------------------------------------------------------------------------------------------

function CabecalhoDePedidos: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(1, 1, 'PEDIDOS DE VENDA', [esNegrito, esExpandido], corAzul);
      Rel.Texto(2, 1, 'Empresa Demonstração');
      Rel.TextoDireita(2, Colunas, 'Página {pagina} de {paginas}');
      Rel.LinhaHorizontal(4, 1, Colunas, trDuplo, corAzul);
      Rel.Texto(5, 1, 'Item', [esNegrito]);
      Rel.Texto(5, 8, 'Código', [esNegrito]);
      Rel.Texto(5, 16, 'Produto', [esNegrito]);
      Rel.TextoDireita(5, 70, 'Qtd', [esNegrito]);
      Rel.TextoDireita(5, 82, 'Unitário', [esNegrito]);
      Rel.TextoDireita(5, Colunas, 'Valor em R$', [esNegrito]);
      Rel.LinhaHorizontal(6, 1, Colunas);
    end;
end;

function CabecalhoDoPedido(ANumero: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Titulo: string;
    begin
      Titulo := Format('PEDIDO %.4d - %s', [ANumero, ClienteDo(ANumero)]);
      if AFaixa.Continuacao then
        Titulo := Titulo + ' (continuação)';
      AFaixa.Relatorio.Preencher(AFaixa.Linha, 1, AFaixa.Linha, Colunas, corCinzaClaro);
      AFaixa.Relatorio.Texto(AFaixa.Linha, 2, Titulo, [esNegrito], corAzul);
    end;
end;

function RodapeDoPedido(AFaixas: TFaixas): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.LinhaHorizontal(AFaixa.Linha, 64, Colunas, trSimples);
      Rel.Texto(AFaixa.Linha + 1, 16, Format('Total do pedido (%d itens)',
        [Trunc(AFaixas.Total('itens'))]), [esNegrito]);
      Rel.Valor(AFaixa.Linha + 1, 70, AFaixas.Total('quantidade'), '#,##0', [esNegrito]);
      Rel.Valor(AFaixa.Linha + 1, Colunas, AFaixas.Total('valor'), '#,##0.00', [esNegrito]);
    end;
end;

function ItemDoPedido(ASequencia, ACodigo, AQuantidade: Integer; APreco: Currency): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(AFaixa.Linha, 1, Format('%.3d', [ASequencia]));
      Rel.Texto(AFaixa.Linha, 8, Format('%.4d', [ACodigo]));
      Rel.Texto(AFaixa.Linha, 16, DescricaoDo(ACodigo));
      Rel.Valor(AFaixa.Linha, 70, AQuantidade, '#,##0');
      Rel.Valor(AFaixa.Linha, 82, APreco);
      Rel.Valor(AFaixa.Linha, Colunas, AQuantidade * APreco);
    end;
end;

function ResumoDePedidos(AFaixas: TFaixas; APedidos: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      L: Integer;
    begin
      Rel := AFaixa.Relatorio;
      L := AFaixa.Linha + 1;
      Rel.Caixa(L, 1, L + 5, Colunas, trDuplo, corAzul);
      Rel.TextoCentralizado(L + 1, 1, Colunas, 'RESUMO DOS PEDIDOS', [esNegrito], corAzul);
      Rel.Texto(L + 2, 3, 'Pedidos');
      Rel.Valor(L + 2, Colunas - 2, APedidos, '#,##0');
      Rel.Texto(L + 3, 3, 'Itens');
      Rel.Valor(L + 3, Colunas - 2, AFaixas.TotalGeral('itens'), '#,##0');
      Rel.Texto(L + 4, 3, 'VALOR TOTAL R$', [esNegrito, esExpandido]);
      Rel.Valor(L + 4, Colunas - 2, AFaixas.TotalGeral('valor'), '#,##0.00',
        [esNegrito, esExpandido]);
    end;
end;

procedure MontarPedidosComItens(ARel: TRemalina);
const
  Pedidos = 4;
var
  Faixas: TFaixas;
  P, I, Itens, Codigo, Quantidade: Integer;
  Preco: Currency;
begin
  ARel.Titulo := 'Pedidos com itens';
  ARel.ConfigurarPagina(66, Colunas, cpp12, lpp6, paA4);

  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(6, CabecalhoDePedidos());
    Faixas.RodapeDePagina(2, Rodape());
    Faixas.Sumario(7, ResumoDePedidos(Faixas, Pedidos));
    Faixas.Iniciar;

    Codigo := 0;
    for P := 1 to Pedidos do
    begin
      Faixas.AbrirGrupo(1, CabecalhoDoPedido(P), 2, RodapeDoPedido(Faixas));
      Itens := 3 + P mod 3;
      for I := 1 to Itens do
      begin
        Inc(Codigo);
        Quantidade := 1 + (Codigo * 5) mod 9;
        Preco := PrecoDe(Codigo);
        Faixas.Detalhe(1, ItemDoPedido(I, Codigo, Quantidade, Preco));
        Faixas.Somar('itens', 1);
        Faixas.Somar('quantidade', Quantidade);
        Faixas.Somar('valor', Quantidade * Preco);
      end;
      Faixas.FecharGrupo;
      Faixas.Espaco;
    end;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;

// ---------------------------------------------------------------------------------------------
// 2. Pedido com cálculos
// ---------------------------------------------------------------------------------------------

function CabecalhoDeCalculos: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(1, 1, 'PEDIDOS COM CÁLCULOS', [esNegrito, esExpandido], corAzul);
      Rel.Texto(2, 1, 'Empresa Demonstração');
      Rel.TextoDireita(2, Colunas, 'Página {pagina} de {paginas}');
      Rel.LinhaHorizontal(4, 1, Colunas, trDuplo, corAzul);
      Rel.Texto(5, 1, 'Item', [esNegrito]);
      Rel.Texto(5, 7, 'Código', [esNegrito]);
      Rel.Texto(5, 14, 'Produto', [esNegrito]);
      Rel.TextoDireita(5, 54, 'Qtd', [esNegrito]);
      Rel.TextoDireita(5, 66, 'Unitário', [esNegrito]);
      Rel.TextoDireita(5, 74, 'Desc.', [esNegrito]);
      Rel.TextoDireita(5, 85, 'Desconto', [esNegrito]);
      Rel.TextoDireita(5, Colunas, 'Total R$', [esNegrito]);
      Rel.LinhaHorizontal(6, 1, Colunas);
    end;
end;

function CabecalhoDoPedidoCalculado(ANumero: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Titulo: string;
    begin
      Titulo := Format('PEDIDO %.4d - %s', [ANumero, ClienteDo(ANumero)]);
      if AFaixa.Continuacao then
        Titulo := Titulo + ' (continuação)';
      AFaixa.Relatorio.Preencher(AFaixa.Linha, 1, AFaixa.Linha, Colunas, corCinzaClaro);
      AFaixa.Relatorio.Texto(AFaixa.Linha, 2, Titulo, [esNegrito], corAzul);
    end;
end;

function RodapeDoPedidoCalculado(AFaixas: TFaixas): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.LinhaHorizontal(AFaixa.Linha, 56, Colunas, trSimples);
      Rel.Texto(AFaixa.Linha + 1, 56, 'Subtotal bruto');
      Rel.Valor(AFaixa.Linha + 1, Colunas, AFaixas.Total('bruto'), '#,##0.00');
      Rel.Texto(AFaixa.Linha + 2, 56, 'Descontos');
      Rel.Valor(AFaixa.Linha + 2, Colunas, AFaixas.Total('desconto'), '#,##0.00');
      Rel.Texto(AFaixa.Linha + 3, 56, 'Total do pedido', [esNegrito]);
      Rel.Valor(AFaixa.Linha + 3, Colunas, AFaixas.Total('liquido'), '#,##0.00', [esNegrito]);
    end;
end;

function ItemCalculado(ASequencia, ACodigo, AQuantidade, APercentual: Integer;
  APreco, ADesconto, ALiquido: Currency): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(AFaixa.Linha, 1, Format('%.3d', [ASequencia]));
      Rel.Texto(AFaixa.Linha, 7, Format('%.4d', [ACodigo]));
      Rel.Texto(AFaixa.Linha, 14, DescricaoDo(ACodigo));
      Rel.Valor(AFaixa.Linha, 54, AQuantidade, '#,##0');
      Rel.Valor(AFaixa.Linha, 66, APreco);
      Rel.TextoDireita(AFaixa.Linha, 74, Format('%d%%', [APercentual]));
      Rel.Valor(AFaixa.Linha, 85, ADesconto);
      Rel.Valor(AFaixa.Linha, Colunas, ALiquido);
    end;
end;

function ResumoDeCalculos(AFaixas: TFaixas; APedidos: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      L: Integer;
    begin
      Rel := AFaixa.Relatorio;
      L := AFaixa.Linha + 1;
      Rel.Caixa(L, 1, L + 6, Colunas, trDuplo, corAzul);
      Rel.TextoCentralizado(L + 1, 1, Colunas, 'RESUMO DOS PEDIDOS', [esNegrito], corAzul);
      Rel.Texto(L + 2, 3, 'Pedidos');
      Rel.Valor(L + 2, Colunas - 2, APedidos, '#,##0');
      Rel.Texto(L + 3, 3, 'Valor bruto R$');
      Rel.Valor(L + 3, Colunas - 2, AFaixas.TotalGeral('bruto'), '#,##0.00');
      Rel.Texto(L + 4, 3, 'Descontos R$');
      Rel.Valor(L + 4, Colunas - 2, AFaixas.TotalGeral('desconto'), '#,##0.00');
      Rel.Texto(L + 5, 3, 'VALOR LÍQUIDO R$', [esNegrito, esExpandido]);
      Rel.Valor(L + 5, Colunas - 2, AFaixas.TotalGeral('liquido'), '#,##0.00',
        [esNegrito, esExpandido]);
    end;
end;

procedure MontarPedidoComCalculos(ARel: TRemalina);
const
  Pedidos = 2;
var
  Faixas: TFaixas;
  P, I, Itens, Codigo, Quantidade, Percentual: Integer;
  Preco, Bruto, Desconto, Liquido: Currency;
begin
  ARel.Titulo := 'Pedidos com cálculos';
  ARel.ConfigurarPagina(66, Colunas, cpp12, lpp6, paA4);

  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(6, CabecalhoDeCalculos());
    Faixas.RodapeDePagina(2, Rodape());
    Faixas.Sumario(8, ResumoDeCalculos(Faixas, Pedidos));
    Faixas.Iniciar;

    Codigo := 0;
    for P := 1 to Pedidos do
    begin
      Faixas.AbrirGrupo(1, CabecalhoDoPedidoCalculado(P), 4, RodapeDoPedidoCalculado(Faixas));
      Itens := 4 + P;
      for I := 1 to Itens do
      begin
        Inc(Codigo);
        Quantidade := 1 + (Codigo * 7) mod 11;
        Preco := PrecoDe(Codigo);
        // Desconto em porcentagem inteira; o valor sai em centavos, arredondado.
        Percentual := (Codigo mod 4) * 5;
        Bruto := Quantidade * Preco;
        Desconto := Round(Extended(Bruto) * Percentual) / 100;
        Liquido := Bruto - Desconto;
        Faixas.Detalhe(1, ItemCalculado(I, Codigo, Quantidade, Percentual, Preco,
          Desconto, Liquido));
        Faixas.Somar('bruto', Bruto);
        Faixas.Somar('desconto', Desconto);
        Faixas.Somar('liquido', Liquido);
      end;
      Faixas.FecharGrupo;
      Faixas.Espaco;
    end;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;

// ---------------------------------------------------------------------------------------------
// 3. Notas com itens, impostos e totalizadores (sem valor fiscal)
// ---------------------------------------------------------------------------------------------

function CabecalhoDeNotas: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(1, 1, 'NOTA DE DEMONSTRAÇÃO', [esNegrito, esExpandido], corAzul);
      Rel.Texto(2, 1, 'SEM VALOR FISCAL: layout de exemplo, não é DANFE', [esNegrito], corVermelho);
      Rel.TextoDireita(2, Colunas, 'Página {pagina} de {paginas}');
      Rel.Texto(3, 1, 'Empresa Demonstração');
      Rel.LinhaHorizontal(5, 1, Colunas, trDuplo, corAzul);
      Rel.Texto(6, 1, 'Item', [esNegrito]);
      Rel.Texto(6, 7, 'Descrição', [esNegrito]);
      Rel.TextoDireita(6, 46, 'Qtd', [esNegrito]);
      Rel.TextoDireita(6, 56, 'Unitário', [esNegrito]);
      Rel.TextoDireita(6, 66, 'Base', [esNegrito]);
      Rel.TextoDireita(6, 76, 'ICMS', [esNegrito]);
      Rel.TextoDireita(6, 84, 'IPI', [esNegrito]);
      Rel.TextoDireita(6, Colunas, 'Total', [esNegrito]);
      Rel.LinhaHorizontal(7, 1, Colunas);
    end;
end;

function CabecalhoDaNota(ANumero: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Titulo: string;
    begin
      Titulo := Format('NOTA %.4d - %s', [ANumero, ClienteDo(ANumero)]);
      if AFaixa.Continuacao then
        Titulo := Titulo + ' (continuação)';
      AFaixa.Relatorio.Preencher(AFaixa.Linha, 1, AFaixa.Linha, Colunas, corCinzaClaro);
      AFaixa.Relatorio.Texto(AFaixa.Linha, 2, Titulo, [esNegrito], corAzul);
      AFaixa.Relatorio.Texto(AFaixa.Linha + 1, 2,
        'Natureza da operação: venda de demonstração', [esItalico], corCinza);
    end;
end;

function RodapeDaNota(AFaixas: TFaixas): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      L: Integer;
    begin
      Rel := AFaixa.Relatorio;
      L := AFaixa.Linha;
      Rel.LinhaHorizontal(L, 1, Colunas, trDuplo);
      Rel.Texto(L + 1, 1, 'Base de cálculo');
      Rel.Valor(L + 1, Colunas, AFaixas.Total('base'), '#,##0.00');
      Rel.Texto(L + 2, 1, 'ICMS destacado (alíquota de demonstração de 12%)');
      Rel.Valor(L + 2, Colunas, AFaixas.Total('icms'), '#,##0.00');
      Rel.Texto(L + 3, 1, 'IPI (alíquota de demonstração de 5%)');
      Rel.Valor(L + 3, Colunas, AFaixas.Total('ipi'), '#,##0.00');
      Rel.Texto(L + 4, 1, 'TOTAL DA NOTA', [esNegrito]);
      Rel.Valor(L + 4, Colunas, AFaixas.Total('total'), '#,##0.00', [esNegrito]);
    end;
end;

function ItemDaNota(ASequencia, ACodigo, AQuantidade: Integer; APreco, ABase, AIcms,
  AIpi: Currency): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(AFaixa.Linha, 1, Format('%.3d', [ASequencia]));
      Rel.Texto(AFaixa.Linha, 7, DescricaoDo(ACodigo));
      Rel.Valor(AFaixa.Linha, 46, AQuantidade, '#,##0');
      Rel.Valor(AFaixa.Linha, 56, APreco);
      Rel.Valor(AFaixa.Linha, 66, ABase);
      Rel.Valor(AFaixa.Linha, 76, AIcms);
      Rel.Valor(AFaixa.Linha, 84, AIpi);
      Rel.Valor(AFaixa.Linha, Colunas, ABase + AIpi);
    end;
end;

function ResumoDeNotas(AFaixas: TFaixas; ANotas: Integer): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      L: Integer;
    begin
      Rel := AFaixa.Relatorio;
      L := AFaixa.Linha + 1;
      Rel.Caixa(L, 1, L + 7, Colunas, trDuplo, corAzul);
      Rel.TextoCentralizado(L + 1, 1, Colunas, 'TOTAIS DAS NOTAS (SEM VALOR FISCAL)',
        [esNegrito], corAzul);
      Rel.Texto(L + 2, 3, 'Notas');
      Rel.Valor(L + 2, Colunas - 2, ANotas, '#,##0');
      Rel.Texto(L + 3, 3, 'Base de cálculo');
      Rel.Valor(L + 3, Colunas - 2, AFaixas.TotalGeral('base'), '#,##0.00');
      Rel.Texto(L + 4, 3, 'ICMS destacado');
      Rel.Valor(L + 4, Colunas - 2, AFaixas.TotalGeral('icms'), '#,##0.00');
      Rel.Texto(L + 5, 3, 'IPI');
      Rel.Valor(L + 5, Colunas - 2, AFaixas.TotalGeral('ipi'), '#,##0.00');
      Rel.Texto(L + 6, 3, 'TOTAL R$', [esNegrito, esExpandido]);
      Rel.Valor(L + 6, Colunas - 2, AFaixas.TotalGeral('total'), '#,##0.00',
        [esNegrito, esExpandido]);
    end;
end;

procedure MontarNotasComItens(ARel: TRemalina);
const
  Notas = 2;
var
  Faixas: TFaixas;
  N, I, Itens, Codigo, Quantidade: Integer;
  Preco, Base, Icms, Ipi: Currency;
begin
  ARel.Titulo := 'Notas com itens (sem valor fiscal)';
  ARel.ConfigurarPagina(66, Colunas, cpp12, lpp6, paA4);

  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(7, CabecalhoDeNotas());
    Faixas.RodapeDePagina(2, Rodape());
    Faixas.Sumario(9, ResumoDeNotas(Faixas, Notas));
    Faixas.Iniciar;

    Codigo := 0;
    for N := 1 to Notas do
    begin
      Faixas.AbrirGrupo(2, CabecalhoDaNota(N), 5, RodapeDaNota(Faixas));
      Itens := 4 + N;
      for I := 1 to Itens do
      begin
        Inc(Codigo);
        Quantidade := 1 + (Codigo * 3) mod 7;
        Preco := PrecoDe(Codigo);
        Base := Quantidade * Preco;
        // Impostos em centavos, arredondados (alíquotas fictícias, só para o layout).
        Icms := Round(Extended(Base) * 12) / 100;
        Ipi := Round(Extended(Base) * 5) / 100;
        Faixas.Detalhe(1, ItemDaNota(I, Codigo, Quantidade, Preco, Base, Icms, Ipi));
        Faixas.Somar('itens', 1);
        Faixas.Somar('base', Base);
        Faixas.Somar('icms', Icms);
        Faixas.Somar('ipi', Ipi);
        Faixas.Somar('total', Base + Ipi);
      end;
      Faixas.FecharGrupo;
      Faixas.Espaco(2);
    end;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;

// ---------------------------------------------------------------------------------------------
// 4. Cinco níveis de detalhe
// ---------------------------------------------------------------------------------------------

function CabecalhoDeNiveis: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(1, 1, 'NÍVEIS DE DETALHE', [esNegrito, esExpandido], corAzul);
      Rel.Texto(2, 1, 'Região > vendedor > cliente > pedido > produto > entrega');
      Rel.TextoDireita(2, Colunas, 'Página {pagina} de {paginas}');
      Rel.LinhaHorizontal(4, 1, Colunas, trDuplo, corAzul);
      Rel.Texto(5, 1, 'Nível', [esNegrito]);
      Rel.TextoDireita(5, Colunas, 'Valor em R$', [esNegrito]);
      Rel.LinhaHorizontal(6, 1, Colunas);
    end;
end;

/// Cabeçalho de um nível: o recuo cresce com a profundidade.
function CabecalhoDeNivel(ACol: Integer; const ATexto: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Texto: string;
    begin
      Texto := ATexto;
      if AFaixa.Continuacao then
        Texto := Texto + ' (continuação)';
      AFaixa.Relatorio.Texto(AFaixa.Linha, ACol, Texto, [esNegrito], corAzul);
    end;
end;

/// Rodapé de um nível: o total do grupo que está sendo fechado.
function RodapeDeNivel(AFaixas: TFaixas; ACol: Integer; const ATexto: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.Texto(AFaixa.Linha, ACol, Format('Total: %s (%d entregas)',
        [ATexto, Trunc(AFaixas.Total('entregas'))]), [esItalico]);
      AFaixa.Relatorio.Valor(AFaixa.Linha, Colunas, AFaixas.Total('valor'), '#,##0.00',
        [esNegrito]);
    end;
end;

function EntregaDoProduto(ANumero: Integer; AValor: Currency): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.Texto(AFaixa.Linha, 11, Format('Entrega %.3d em %s', [ANumero,
        FormatDateTime('dd"/"mm"/"yyyy', EncodeDate(2026, 3, 1) + ANumero * 3)]));
      AFaixa.Relatorio.Valor(AFaixa.Linha, Colunas, AValor, '#,##0.00');
    end;
end;

function ResumoDeNiveis(AFaixas: TFaixas): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      L: Integer;
    begin
      Rel := AFaixa.Relatorio;
      L := AFaixa.Linha + 1;
      Rel.Caixa(L, 1, L + 4, Colunas, trDuplo, corAzul);
      Rel.TextoCentralizado(L + 1, 1, Colunas, 'RESUMO GERAL', [esNegrito], corAzul);
      Rel.Texto(L + 2, 3, 'Entregas');
      Rel.Valor(L + 2, Colunas - 2, AFaixas.TotalGeral('entregas'), '#,##0');
      Rel.Texto(L + 3, 3, 'VALOR TOTAL R$', [esNegrito, esExpandido]);
      Rel.Valor(L + 3, Colunas - 2, AFaixas.TotalGeral('valor'), '#,##0.00',
        [esNegrito, esExpandido]);
    end;
end;

procedure MontarNiveisDeDetalhe(ARel: TRemalina);
const
  Regioes: array[0..1] of string = ('Região Norte', 'Região Sul');
  Vendedores: array[0..1] of string = ('Vendedor Alfa', 'Vendedor Beta');
  PedidosPorCliente = 2;
  ProdutosPorPedido = 2;
  EntregasPorProduto = 2;
var
  Faixas: TFaixas;
  R, V, C, P, Pr, E, Pedido, Entrega: Integer;
begin
  ARel.Titulo := 'Níveis de detalhe';
  ARel.ConfigurarPagina(66, Colunas, cpp12, lpp6, paA4);

  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(6, CabecalhoDeNiveis());
    Faixas.RodapeDePagina(2, Rodape());
    Faixas.Sumario(6, ResumoDeNiveis(Faixas));
    Faixas.Iniciar;

    Pedido := 0;
    Entrega := 0;
    for R := 0 to High(Regioes) do
    begin
      // Nível 1 (pai).
      Faixas.AbrirGrupo(1, CabecalhoDeNivel(1, Regioes[R]), 1,
        RodapeDeNivel(Faixas, 1, Regioes[R]));
      for V := 0 to High(Vendedores) do
      begin
        // Nível 2 (filho).
        Faixas.AbrirGrupo(1, CabecalhoDeNivel(3, Vendedores[V]), 1,
          RodapeDeNivel(Faixas, 3, Vendedores[V]));
        for C := 0 to 1 do
        begin
          // Nível 3 (neto).
          Faixas.AbrirGrupo(1, CabecalhoDeNivel(5, ClienteDo(R * 4 + V * 2 + C)), 1,
            RodapeDeNivel(Faixas, 5, ClienteDo(R * 4 + V * 2 + C)));
          for P := 1 to PedidosPorCliente do
          begin
            Inc(Pedido);
            // Nível 4 (bisneto).
            Faixas.AbrirGrupo(1, CabecalhoDeNivel(7, Format('Pedido %.4d', [Pedido])), 1,
              RodapeDeNivel(Faixas, 7, Format('pedido %.4d', [Pedido])));
            for Pr := 0 to ProdutosPorPedido - 1 do
            begin
              // Nível 5 (tataraneto), que tem as entregas como detalhe.
              Faixas.AbrirGrupo(1, CabecalhoDeNivel(9, DescricaoDo(Pedido + Pr)), 1,
                RodapeDeNivel(Faixas, 9, DescricaoDo(Pedido + Pr)));
              for E := 1 to EntregasPorProduto do
              begin
                Inc(Entrega);
                Faixas.Detalhe(1, EntregaDoProduto(Entrega,
                  PrecoDe(Entrega) * (1 + E mod 3)));
                Faixas.Somar('entregas', 1);
                Faixas.Somar('valor', PrecoDe(Entrega) * (1 + E mod 3));
              end;
              Faixas.FecharGrupo;
            end;
            Faixas.FecharGrupo;
          end;
          Faixas.FecharGrupo;
          Faixas.Espaco;
        end;
        Faixas.FecharGrupo;
      end;
      Faixas.FecharGrupo;
      Faixas.Espaco(2);
    end;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;

end.
