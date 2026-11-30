/// Página com todos os códigos de barras e QR Codes, para conferir a leitura. Todos os dados
/// são fictícios.
unit Exemplos.Codigos;

interface

uses
  Remalina.Relatorio;

procedure MontarCodigos(ARel: TRemalina);

implementation

uses
  Remalina.Tipos, Remalina.Codigos;

const
  /// Chave de 44 posições com letras, no formato das chaves de documentos fiscais. É
  /// inventada: o código de estado 99 não existe.
  ChaveFicticia = '99' + '2601' + 'ABCDE000000000' + '55' + '001' + '000000123' + '1' +
    '00000001' + '0';
  TextoDoQR = 'Remalina: exemplo com dados fictícios. Pedido 000123, total R$ 1.234,56. ' +
    'Atenção: sem valor fiscal.';
  TextoDoSegundoQR = 'REMALINA PEDIDO 000123';
  /// Os treze primeiros dígitos de um ITF-14; o verificador é calculado.
  NumeroITF = '1200000012345';

procedure MontarCodigos(ARel: TRemalina);

  procedure Rotulo(ALinha, AColuna: Integer; const ATexto: string);
  begin
    ARel.Texto(ALinha, AColuna, ATexto, [esNegrito], corAzul);
  end;

begin
  ARel.Titulo := 'Códigos de barras e QR Code';
  ARel.ConfigurarPagina(66, 80, cpp10, lpp6, paA4);
  ARel.Iniciar;
  ARel.TextoCentralizado(1, 1, 80, 'CÓDIGOS DE BARRAS E QR CODE', [esNegrito, esExpandido]);
  ARel.TextoCentralizado(3, 1, 80, 'Dados fictícios para conferir a leitura, sem valor fiscal',
    [esItalico]);
  ARel.LinhaHorizontal(4, 1, 80, trDuplo, corAzul);

  Rotulo(6, 1, 'EAN-13');
  ARel.CodigoDeBarras(7, 1, 12, 32, sbEAN13, '200000012345');
  Rotulo(6, 46, 'EAN-8');
  ARel.CodigoDeBarras(7, 46, 12, 68, sbEAN8, '2001234');

  Rotulo(14, 1, 'ITF (14 dígitos)');
  ARel.CodigoDeBarras(15, 1, 20, 46, sbITF, NumeroITF + DigitoVerificadorGS1(NumeroITF));

  Rotulo(22, 1, 'Code 39');
  ARel.CodigoDeBarras(23, 1, 28, 60, sbCode39, 'REMALINA-123');

  Rotulo(30, 1, 'Code 128');
  ARel.CodigoDeBarras(31, 1, 36, 56, sbCode128, 'Remalina 2026/000123');

  Rotulo(38, 1, 'Code 128 com letras e muitos dígitos (chave fictícia)');
  ARel.CodigoDeBarras(39, 1, 45, 80, sbCode128, ChaveFicticia);

  Rotulo(47, 1, 'QR Code, nível M, com acentos');
  ARel.QRCode(48, 1, 60, 26, TextoDoQR);
  Rotulo(47, 46, 'QR Code, nível H');
  ARel.QRCode(48, 46, 60, 71, TextoDoSegundoQR, qrH);

  ARel.Texto(62, 1, 'O primeiro QR Code deve mostrar:', [esNegrito, es12cpp]);
  ARel.Paragrafo(63, 1, 80, TextoDoQR, [es12cpp]);
  ARel.Texto(65, 1, 'O segundo: ' + TextoDoSegundoQR, [es12cpp]);
  ARel.Finalizar;
end;

end.
