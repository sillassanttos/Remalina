/// Catálogo montado com faixas: logotipo, dois níveis de grupo com totais, descrições com
/// quebra por palavra e resumo ao final. Todos os dados são fictícios.
unit Exemplos.Catalogo;

interface

uses
  Remalina.Relatorio;

/// Monta o relatório, já finalizado.
procedure MontarCatalogo(ARel: TRemalina);

implementation

uses
  System.SysUtils,
  Remalina.Tipos, Remalina.Faixas,
  Exemplos.Marca;

const
  Colunas = 96;
  // Colunas da descrição dos produtos.
  DescricaoDe = 9;
  DescricaoAte = 62;

  Categorias: array[0..2] of string = ('Papelaria', 'Informática', 'Limpeza');
  Subcategorias: array[0..2, 0..1] of string = (('Cadernos', 'Escrita'),
    ('Cabos', 'Acessórios'), ('Superfícies', 'Descartáveis'));
  Descricoes: array[0..3] of string = (
    'Item de demonstração para mostrar um texto curto.',
    'Descrição mais longa, que não cabe em uma linha só e por isso é quebrada por palavra, ' +
      'sem partir nenhuma delas ao meio.',
    'Modelo básico.',
    'Acompanha explicação detalhada, com acentuação (ação, coração, pão) e tamanho suficiente ' +
      'para ocupar três linhas da página, o que muda a altura da faixa de detalhe e obriga o ' +
      'relatório a escolher a página certa para ela.');

function Cabecalho: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Imagem(1, 1, 4, 8, MarcaPNG);
      Rel.Texto(2, 11, 'CATÁLOGO DE PRODUTOS', [esNegrito, esExpandido], corAzul);
      Rel.Texto(3, 11, 'Empresa Demonstração');
      Rel.TextoDireita(3, Colunas, 'Página {pagina} de {paginas}');
      Rel.LinhaHorizontal(5, 1, Colunas, trDuplo, corAzul);
      Rel.Texto(6, 1, 'Código', [esNegrito]);
      Rel.Texto(6, DescricaoDe, 'Produto', [esNegrito]);
      Rel.TextoDireita(6, 70, 'Qtd', [esNegrito]);
      Rel.TextoDireita(6, 82, 'Unitário', [esNegrito]);
      Rel.TextoDireita(6, Colunas, 'Valor em R$', [esNegrito]);
      Rel.LinhaHorizontal(7, 1, Colunas);
    end;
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

function CabecalhoDaCategoria(const ANome: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Texto: string;
    begin
      Texto := AnsiUpperCase(ANome);
      if AFaixa.Continuacao then
        Texto := Texto + ' (continuação)';
      AFaixa.Relatorio.Preencher(AFaixa.Linha, 1, AFaixa.Linha, Colunas, corCinzaClaro);
      AFaixa.Relatorio.Texto(AFaixa.Linha, 2, Texto, [esNegrito], corAzul);
    end;
end;

function CabecalhoDaSubcategoria(const ANome: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Texto: string;
    begin
      Texto := ANome;
      if AFaixa.Continuacao then
        Texto := Texto + ' (continuação)';
      AFaixa.Relatorio.Texto(AFaixa.Linha, 3, Texto, [esNegrito, esSublinhado], corVermelho);
    end;
end;

function RodapeDeTotais(AFaixas: TFaixas; const ATitulo: string; ADuplo: Boolean): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
      Traco: TTraco;
    begin
      Rel := AFaixa.Relatorio;
      if ADuplo then
        Traco := trDuplo
      else
        Traco := trSimples;
      Rel.LinhaHorizontal(AFaixa.Linha, 64, Colunas, Traco);
      Rel.Texto(AFaixa.Linha + 1, DescricaoDe, Format('Total de %s (%d itens)',
        [ATitulo, Trunc(AFaixas.Total('itens'))]), [esNegrito]);
      Rel.Valor(AFaixa.Linha + 1, 70, AFaixas.Total('quantidade'), '#,##0', [esNegrito]);
      Rel.Valor(AFaixa.Linha + 1, Colunas, AFaixas.Total('valor'), '#,##0.00', [esNegrito]);
    end;
end;

function Produto(ACodigo, AQuantidade: Integer; APreco: Currency;
  const ADescricao: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Rel: TRemalina;
    begin
      Rel := AFaixa.Relatorio;
      Rel.Texto(AFaixa.Linha, 1, Format('%.4d', [ACodigo]));
      Rel.Texto(AFaixa.Linha, DescricaoDe, Format('Produto de exemplo %.3d', [ACodigo]));
      Rel.Valor(AFaixa.Linha, 70, AQuantidade, '#,##0');
      Rel.Valor(AFaixa.Linha, 82, APreco);
      Rel.Valor(AFaixa.Linha, Colunas, AQuantidade * APreco);
      Rel.Paragrafo(AFaixa.Linha + 1, DescricaoDe, DescricaoAte, ADescricao,
        [esItalico, es15cpp], corCinza);
    end;
end;

function Resumo(AFaixas: TFaixas): TDesenhoFaixa;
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
      Rel.TextoCentralizado(L + 1, 1, Colunas, 'RESUMO DO CATÁLOGO', [esNegrito], corAzul);
      Rel.Texto(L + 2, 3, 'Produtos listados');
      Rel.Valor(L + 2, 94, AFaixas.TotalGeral('itens'), '#,##0');
      Rel.Texto(L + 3, 3, 'Quantidade em estoque');
      Rel.Valor(L + 3, 94, AFaixas.TotalGeral('quantidade'), '#,##0');
      Rel.Texto(L + 4, 3, 'VALOR TOTAL R$', [esNegrito, esExpandido]);
      Rel.Valor(L + 4, 94, AFaixas.TotalGeral('valor'), '#,##0.00', [esNegrito, esExpandido]);
    end;
end;

procedure MontarCatalogo(ARel: TRemalina);
const
  PorSubcategoria = 6;
var
  Faixas: TFaixas;
  Categoria, Subcategoria, I, Codigo, Quantidade, Altura: Integer;
  Preco: Currency;
  Descricao: string;
begin
  ARel.Titulo := 'Catálogo de produtos';
  ARel.ConfigurarPagina(66, Colunas, cpp12, lpp6, paA4);

  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(7, Cabecalho());
    Faixas.RodapeDePagina(2, Rodape());
    Faixas.Sumario(7, Resumo(Faixas));
    Faixas.Iniciar;

    Codigo := 0;
    for Categoria := Low(Categorias) to High(Categorias) do
    begin
      Faixas.AbrirGrupo(1, CabecalhoDaCategoria(Categorias[Categoria]),
        2, RodapeDeTotais(Faixas, Categorias[Categoria], True));

      for Subcategoria := 0 to 1 do
      begin
        Faixas.AbrirGrupo(1, CabecalhoDaSubcategoria(Subcategorias[Categoria, Subcategoria]),
          2, RodapeDeTotais(Faixas, Subcategorias[Categoria, Subcategoria], False));

        for I := 1 to PorSubcategoria do
        begin
          Inc(Codigo);
          Quantidade := 1 + (Codigo * 7) mod 23;
          Preco := (150 + (Codigo * 7919) mod 9000) / 100;
          Descricao := Descricoes[(Codigo * 3) mod Length(Descricoes)];
          // A altura do detalhe depende de quantas linhas a descrição ocupa.
          Altura := 1 + Length(ARel.QuebrarParagrafo(DescricaoDe, DescricaoAte, Descricao,
            [esItalico, es15cpp]));

          Faixas.Detalhe(Altura, Produto(Codigo, Quantidade, Preco, Descricao));
          Faixas.Somar('itens', 1);
          Faixas.Somar('quantidade', Quantidade);
          Faixas.Somar('valor', Quantidade * Preco);
        end;

        Faixas.FecharGrupo;
        Faixas.Espaco;
      end;

      Faixas.FecharGrupo;
      Faixas.Espaco;
    end;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;

end.
