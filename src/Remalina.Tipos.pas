/// Tipos básicos usados por todo o Remalina.
unit Remalina.Tipos;

interface

uses
  System.SysUtils;

type
  /// Erro de uso da biblioteca (posição inválida, ordem errada de chamadas etc.).
  ERemalina = class(Exception);

  /// Estilos de um texto. Os estilos "es..cpp" trocam a densidade só daquele texto. Os
  /// estilos "es..pt" trocam a altura da letra, em pontos, e valem nas saídas gráficas
  /// (PDF, HTML, tela e impressora do Windows); o TXT, o ESC/P e o ESC/POS os ignoram.
  TEstilo = (esNegrito, esItalico, esSublinhado, esExpandido,
    es10cpp, es12cpp, es15cpp, es17cpp, es20cpp,
    es5pt, es6pt, es7pt, es8pt, es10pt, es12pt);
  TEstilos = set of TEstilo;

  /// Densidade horizontal, em caracteres por polegada.
  TDensidade = (cpp10, cpp12, cpp15, cpp17, cpp20);

  /// Densidade vertical, em linhas por polegada. lpp12 serve a formulários desenhados, como o
  /// DANFE, e só vale nas saídas gráficas e no TXT.
  TEntrelinha = (lpp6, lpp8, lpp12);

  TAlinhamento = (alinEsquerda, alinCentro, alinDireita);

  TTraco = (trSimples, trDuplo);

  /// paFormulario: a página tem o tamanho da grade (formulário contínuo, bobina, etiqueta).
  /// paA4 e paCarta: a grade é centralizada e, se não couber, reduzida.
  TPapel = (paFormulario, paA4, paCarta);

  TOrientacao = (orRetrato, orPaisagem);

  /// Como uma imagem ocupa a área dela: mantendo a proporção, centralizada, ou esticada.
  TAjusteImagem = (aiProporcional, aiEsticar);

  /// Códigos de barras de uma dimensão. O QR Code é um comando à parte.
  TSimbologia = (sbEAN13, sbEAN8, sbCode128, sbITF, sbCode39);

  /// Quanto de um QR Code pode estar danificado e ainda ser lido: cerca de 7% (L), 15% (M),
  /// 25% (Q) e 30% (H). Quanto maior o nível, maior o símbolo para os mesmos dados.
  TNivelQR = (qrL, qrM, qrQ, qrH);

  /// Cor no formato $RRGGBB.
  TCor = type Cardinal;

const
  corPreto = TCor($000000);
  corBranco = TCor($FFFFFF);
  corCinza = TCor($808080);
  corCinzaClaro = TCor($E8E8E8);
  corVermelho = TCor($C00000);
  corVerde = TCor($007A33);
  corAzul = TCor($0033A0);

function CaracteresPorPolegada(ADensidade: TDensidade): Double;
function LinhasPorPolegada(AEntrelinha: TEntrelinha): Double;

implementation

function CaracteresPorPolegada(ADensidade: TDensidade): Double;
begin
  case ADensidade of
    cpp12: Result := 12;
    cpp15: Result := 15;
    cpp17: Result := 120 / 7; // 17,14 cpp
    cpp20: Result := 20;
  else
    Result := 10;
  end;
end;

function LinhasPorPolegada(AEntrelinha: TEntrelinha): Double;
begin
  case AEntrelinha of
    lpp8: Result := 8;
    lpp12: Result := 12;
  else
    Result := 6;
  end;
end;

end.
