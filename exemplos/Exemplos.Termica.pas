/// Cupom para conferir uma impressora térmica de 80 mm: largura, acentos, estilos, linhas,
/// códigos e corte. Todos os dados são fictícios.
unit Exemplos.Termica;

interface

uses
  Remalina.Relatorio;

procedure MontarTermica(ARel: TRemalina);

implementation

uses
  System.SysUtils,
  Remalina.Tipos;

const
  /// Quarenta e oito colunas, a largura da fonte A em 80 mm.
  Regua = '123456789012345678901234567890123456789012345678';
  TextoDoQR = 'Remalina: teste de impressão, sem valor fiscal. Ação e coração.';

procedure MontarTermica(ARel: TRemalina);
const
  Itens: array[0..2] of string = ('Pão de queijo', 'Café com canela', 'Maçã orgânica');
var
  I: Integer;
  Total: Currency;
begin
  ARel.Titulo := 'Teste da impressora térmica';
  ARel.ConfigurarPagina(62, 48, cpp17, lpp8);
  ARel.Iniciar;

  ARel.TextoCentralizado(1, 1, 48, 'TESTE DE IMPRESSÃO', [esNegrito, esExpandido]);
  ARel.TextoCentralizado(2, 1, 48, 'Dados fictícios - sem valor fiscal');

  // Largura: a régua inteira em uma linha, com as duas pontas visíveis.
  ARel.Texto(4, 1, Regua);
  ARel.Texto(5, 1, '|<-- coluna 1');
  ARel.TextoDireita(5, 48, 'coluna 48 -->|');
  ARel.LinhaHorizontal(6, 1, 48, trDuplo);

  // Acentos.
  ARel.Texto(7, 1, 'ÁÀÂÃ ÉÊ Í ÓÔÕ ÚÜ Ç  áàâã éê í óôõ úü ç');
  ARel.Texto(8, 1, 'Ação, coração, maçã, pão, informação, três.');
  ARel.LinhaHorizontal(9, 1, 48);

  // Estilos.
  ARel.Texto(10, 1, 'Normal');
  ARel.Texto(10, 13, 'Negrito', [esNegrito]);
  ARel.Texto(10, 25, 'Sublinhado', [esSublinhado]);
  ARel.Texto(11, 1, 'Expandido', [esExpandido]);
  ARel.Texto(12, 1, 'Condensado: letra menor, a fonte B da térmica', [es20cpp]);
  ARel.Texto(13, 1, 'Esquerda');
  ARel.TextoCentralizado(13, 1, 48, 'Centro');
  ARel.TextoDireita(13, 48, 'Direita');

  // Linhas e caixas.
  ARel.Caixa(15, 1, 19, 48);
  ARel.LinhaHorizontal(17, 1, 48);
  ARel.LinhaVertical(33, 15, 19);
  ARel.Texto(16, 3, 'Caixa simples');
  ARel.TextoDireita(16, 46, 'Valor');
  ARel.Texto(18, 3, 'Linhas cruzadas');
  ARel.TextoDireita(18, 46, '12,34');
  ARel.Caixa(20, 1, 22, 48, trDuplo);
  ARel.TextoCentralizado(21, 2, 47, 'Caixa dupla');

  // Valores alinhados à direita.
  Total := 0;
  for I := 0 to High(Itens) do
  begin
    ARel.Texto(24 + I, 1, Format('%.2d  %s', [I + 1, Itens[I]]));
    ARel.Valor(24 + I, 48, (I + 1) * 11.11);
    Total := Total + (I + 1) * 11.11;
  end;
  ARel.LinhaHorizontal(27, 1, 48);
  ARel.Texto(28, 1, 'TOTAL R$', [esNegrito, esExpandido]);
  ARel.Valor(28, 48, Total, '#,##0.00', [esNegrito, esExpandido]);

  // Códigos.
  ARel.TextoCentralizado(30, 1, 48, 'EAN-13: deve ler 2000000123455');
  ARel.CodigoDeBarras(31, 9, 35, 40, sbEAN13, '200000012345');
  ARel.TextoCentralizado(37, 1, 48, 'Code 128: deve ler Remalina 123456');
  ARel.CodigoDeBarras(38, 1, 42, 48, sbCode128, 'Remalina 123456');
  ARel.TextoCentralizado(44, 1, 48, 'QR Code: a frase com acentos');
  ARel.QRCode(45, 13, 58, 36, TextoDoQR);

  ARel.TextoCentralizado(60, 1, 48, 'Fim do teste: o corte vem depois desta linha');
  ARel.LinhaHorizontal(62, 1, 48, trDuplo);
  ARel.Finalizar;
end;

end.
