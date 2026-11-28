/// Relatórios de demonstração. Todos os dados são fictícios.
unit Exemplos.Relatorios;

interface

/// Gera os PDFs de exemplo na pasta informada.
procedure GerarExemplos(const APasta: string);

implementation

uses
  System.SysUtils, System.IOUtils,
  Remalina.Tipos, Remalina.Relatorio;

type
  /// Listagem com agrupamento, subtotais, faixas alternadas e "Página X de Y".
  TListagemClientes = class
  private
    FLinha: Integer;
    procedure Cabecalho(ARel: TRemalina; ANumeroPagina: Integer);
    procedure Rodape(ARel: TRemalina; ANumeroPagina: Integer);
    procedure Reservar(ARel: TRemalina; ALinhas: Integer);
  public
    procedure Gerar(const AArquivo: string);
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

procedure TListagemClientes.Gerar(const AArquivo: string);
const
  Cidades: array[0..3] of string = ('Cidade Alfa', 'Cidade Beta', 'Cidade Gama', 'Cidade Delta');
  PorCidade = 28;
var
  Rel: TRemalina;
  Cidade, I, Codigo, Pagina: Integer;
  Quantia, Subtotal, Total: Currency;
begin
  Rel := TRemalina.Create;
  try
    Rel.Titulo := 'Relatório de clientes';
    Rel.ConfigurarPagina(66, 96, cpp12, lpp6, paA4);
    Rel.AoIniciarPagina := Cabecalho;
    Rel.AoEncerrarPagina := Rodape;
    Rel.Iniciar;
    Codigo := 0;
    Total := 0;
    for Cidade := Low(Cidades) to High(Cidades) do
    begin
      Reservar(Rel, 3);
      Rel.Texto(FLinha, 1, Cidades[Cidade], [esNegrito], corVermelho);
      Inc(FLinha);
      Subtotal := 0;
      for I := 1 to PorCidade do
      begin
        Pagina := Rel.PaginaAtual;
        Reservar(Rel, 1);
        // Se o grupo continuou em outra página, repete o nome da cidade.
        if Rel.PaginaAtual <> Pagina then
        begin
          Rel.Texto(FLinha, 1, Cidades[Cidade] + ' (continuação)', [esNegrito], corVermelho);
          Inc(FLinha);
        end;
        Inc(Codigo);
        Quantia := 100 + (Codigo * 7919 mod 250000) / 100;
        if Odd(I) then
          Rel.Preencher(FLinha, 1, FLinha, 96, corCinzaClaro);
        Rel.Texto(FLinha, 1, Format('%.4d', [Codigo]));
        Rel.Texto(FLinha, 10, Format('Cliente Exemplo %.3d', [Codigo]));
        Rel.Texto(FLinha, 56, FormatDateTime('dd"/"mm"/"yyyy', EncodeDate(2026, 1, 1) + Codigo * 2));
        Rel.Valor(FLinha, 96, Quantia);
        Subtotal := Subtotal + Quantia;
        Inc(FLinha);
      end;
      Reservar(Rel, 3);
      Rel.LinhaHorizontal(FLinha, 70, 96);
      Inc(FLinha);
      Rel.TextoDireita(FLinha, 78, 'Total da cidade', [esNegrito]);
      Rel.Valor(FLinha, 96, Subtotal, '#,##0.00', [esNegrito]);
      Inc(FLinha, 2);
      Total := Total + Subtotal;
    end;
    Reservar(Rel, 2);
    Rel.LinhaHorizontal(FLinha, 1, 96, trDuplo);
    Inc(FLinha);
    Rel.Texto(FLinha, 1, 'TOTAL GERAL', [esNegrito]);
    Rel.Valor(FLinha, 96, Total, '#,##0.00', [esNegrito]);
    Rel.ExportarPDF(AArquivo);
  finally
    Rel.Free;
  end;
end;

/// Formulário com caixas e colunas, no estilo de formulário pré-impresso.
procedure GerarPedido(const AArquivo: string);
const
  Produtos: array[0..5] of string = ('Papel para formulário contínuo', 'Fita para impressora',
    'Bobina térmica 80 mm', 'Etiqueta adesiva', 'Cabo de comunicação', 'Suporte de mesa');
var
  Rel: TRemalina;
  I, Linha, Quantidade: Integer;
  Preco, Total: Currency;
begin
  Rel := TRemalina.Create;
  try
    Rel.Titulo := 'Pedido de demonstração';
    Rel.ConfigurarPagina(40, 80, cpp10, lpp6, paA4);
    Rel.Iniciar;

    Rel.Caixa(1, 1, 5, 80, trDuplo);
    Rel.Texto(2, 3, 'EMPRESA DEMONSTRAÇÃO', [esNegrito, esExpandido]);
    Rel.Texto(4, 3, 'Documento de exemplo, sem valor fiscal', [esItalico]);
    Rel.TextoDireita(2, 78, 'PEDIDO 000123', [esNegrito], corVermelho);

    Rel.Caixa(7, 1, 11, 80);
    Rel.Texto(8, 3, 'Cliente: Cliente Exemplo 001');
    Rel.Texto(9, 3, 'Cidade.: Cidade Alfa');
    Rel.Texto(10, 3, 'Emissão: 01/01/2026');

    Rel.Caixa(13, 1, 31, 80);
    Rel.Preencher(14, 2, 14, 79, corCinzaClaro);
    Rel.Texto(14, 3, 'Produto', [esNegrito]);
    Rel.TextoDireita(14, 50, 'Qtd', [esNegrito]);
    Rel.TextoDireita(14, 64, 'Unitário', [esNegrito]);
    Rel.TextoDireita(14, 78, 'Subtotal', [esNegrito]);
    Rel.LinhaHorizontal(15, 1, 80);
    Rel.LinhaVertical(44, 13, 31);
    Rel.LinhaVertical(52, 13, 31);
    Rel.LinhaVertical(66, 13, 31);

    Linha := 16;
    Total := 0;
    for I := Low(Produtos) to High(Produtos) do
    begin
      Quantidade := I + 1;
      Preco := 10 * (I + 1);
      Rel.Texto(Linha, 3, Produtos[I]);
      Rel.Valor(Linha, 50, Quantidade, '0');
      Rel.Valor(Linha, 64, Preco);
      Rel.Valor(Linha, 78, Quantidade * Preco);
      Total := Total + Quantidade * Preco;
      Inc(Linha);
    end;

    Rel.Caixa(33, 50, 35, 80, trDuplo);
    Rel.Texto(34, 52, 'TOTAL R$', [esNegrito]);
    Rel.Valor(34, 78, Total, '#,##0.00', [esNegrito]);
    Rel.ExportarPDF(AArquivo);
  finally
    Rel.Free;
  end;
end;

/// Cupom para bobina de 80 mm: a altura da página acompanha a quantidade de itens.
procedure GerarCupom(const AArquivo: string);
const
  Itens = 8;
var
  Rel: TRemalina;
  I, Linha: Integer;
  Total: Currency;
begin
  Rel := TRemalina.Create;
  try
    Rel.Titulo := 'Cupom de demonstração';
    Rel.ConfigurarPagina(Itens + 12, 48, cpp17, lpp8);
    Rel.Iniciar;
    Rel.TextoCentralizado(1, 1, 48, 'LOJA DEMONSTRAÇÃO', [esNegrito, esExpandido]);
    Rel.TextoCentralizado(3, 1, 48, 'Cupom de exemplo - sem valor fiscal');
    Rel.LinhaHorizontal(4, 1, 48);
    Rel.Texto(5, 1, 'Item  Descrição');
    Rel.TextoDireita(5, 48, 'Valor');
    Rel.LinhaHorizontal(6, 1, 48);
    Linha := 7;
    Total := 0;
    for I := 1 to Itens do
    begin
      Rel.Texto(Linha, 1, Format('%.3d   Produto de exemplo %d', [I, I]));
      Rel.Valor(Linha, 48, I * 5);
      Total := Total + I * 5;
      Inc(Linha);
    end;
    Rel.LinhaHorizontal(Linha, 1, 48);
    Rel.Texto(Linha + 1, 1, 'TOTAL R$', [esNegrito, esExpandido]);
    Rel.Valor(Linha + 1, 48, Total, '#,##0.00', [esNegrito, esExpandido]);
    Rel.TextoCentralizado(Linha + 4, 1, 48, 'Obrigado pela preferência');
    Rel.ExportarPDF(AArquivo);
  finally
    Rel.Free;
  end;
end;

/// Mostruário de densidades, estilos, alinhamentos, cores e traços.
procedure GerarEstilos(const AArquivo: string);
const
  Densidades: array[0..4] of TEstilo = (es10cpp, es12cpp, es15cpp, es17cpp, es20cpp);
  Nomes: array[0..4] of string = ('10 cpp', '12 cpp', '15 cpp', '17 cpp', '20 cpp');
var
  Rel: TRemalina;
  I: Integer;
begin
  Rel := TRemalina.Create;
  try
    Rel.Titulo := 'Estilos';
    Rel.ConfigurarPagina(45, 80, cpp10, lpp6, paA4);
    Rel.Iniciar;
    for I := 1 to 80 do
      Rel.Texto(1, I, IntToStr(I mod 10), [], corCinza);

    for I := 0 to 4 do
      Rel.Texto(3 + I, 1, Nomes[I] + ': The quick brown fox - ação, coração, pão',
        [Densidades[I]]);

    Rel.Texto(9, 1, 'Normal');
    Rel.Texto(10, 1, 'Negrito', [esNegrito]);
    Rel.Texto(11, 1, 'Itálico', [esItalico]);
    Rel.Texto(12, 1, 'Sublinhado', [esSublinhado]);
    Rel.Texto(13, 1, 'Expandido', [esExpandido]);
    Rel.Texto(14, 1, 'Tudo junto', [esNegrito, esItalico, esSublinhado, esExpandido], corAzul);

    Rel.LinhaVertical(40, 16, 22, trSimples, corCinza);
    Rel.Texto(17, 40, 'Esquerda');
    Rel.TextoDireita(19, 40, 'Direita');
    Rel.TextoCentralizado(21, 20, 60, 'Centralizado');

    Rel.Caixa(24, 1, 28, 24);
    Rel.TextoCentralizado(26, 1, 24, 'Caixa simples');
    Rel.Caixa(24, 28, 28, 52, trDuplo, corVerde);
    Rel.TextoCentralizado(26, 28, 52, 'Caixa dupla', [], corVerde);
    Rel.Preencher(24, 56, 28, 80, corCinzaClaro);
    Rel.TextoCentralizado(26, 56, 80, 'Fundo');
    Rel.LinhaHorizontal(31, 1, 80);
    Rel.LinhaHorizontal(33, 1, 80, trDuplo, corVermelho);
    Rel.ExportarPDF(AArquivo);
  finally
    Rel.Free;
  end;
end;

procedure GerarExemplos(const APasta: string);
var
  Listagem: TListagemClientes;
begin
  Listagem := TListagemClientes.Create;
  try
    Listagem.Gerar(TPath.Combine(APasta, 'listagem.pdf'));
  finally
    Listagem.Free;
  end;
  GerarPedido(TPath.Combine(APasta, 'pedido.pdf'));
  GerarCupom(TPath.Combine(APasta, 'cupom.pdf'));
  GerarEstilos(TPath.Combine(APasta, 'estilos.pdf'));
end;

end.
