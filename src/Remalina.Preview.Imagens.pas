/// Os ícones dos botões da pré-visualização, desenhados por código: setas, sinais de mais e de
/// menos, quadrados e uma folha. Não há arquivo de imagem nem licença de terceiros. Cada ícone
/// tem 16 por 16 pixels.
unit Remalina.Preview.Imagens;

interface

uses
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.ImgList;

type
  /// Os ícones, na ordem em que a lista os guarda.
  TImagemDoBotao = (imPrimeira, imAnterior, imProxima, imUltima, imMenos, imMais,
    imTamanhoReal, imLargura, imPaginaInteira, imSalvar);

/// Uma lista com um ícone para cada TImagemDoBotao, na mesma ordem. O dono é AComponente.
function CriarIconesDosBotoes(AComponente: TComponent): TImageList;

implementation

uses
  System.Types;

const
  Tamanho = 16;
  /// Cor que a lista trata como transparente.
  Fundo = clFuchsia;
  /// Cinza escuro, legível nos dois temas do Windows.
  Traco = TColor($2B2B2B);

procedure Limpar(ATela: TCanvas);
begin
  ATela.Brush.Style := bsSolid;
  ATela.Brush.Color := Fundo;
  ATela.Pen.Style := psClear;
  ATela.FillRect(Rect(0, 0, Tamanho, Tamanho));
  ATela.Brush.Color := Traco;
  ATela.Pen.Color := Traco;
end;

procedure Triangulo(ATela: TCanvas; AX1, AY1, AX2, AY2, AX3, AY3: Integer);
begin
  ATela.Polygon([Point(AX1, AY1), Point(AX2, AY2), Point(AX3, AY3)]);
end;

procedure Retangulo(ATela: TCanvas; AEsquerda, AAlto, ADireita, ABaixo: Integer);
begin
  ATela.FillRect(Rect(AEsquerda, AAlto, ADireita, ABaixo));
end;

procedure Contorno(ATela: TCanvas; AEsquerda, AAlto, ADireita, ABaixo: Integer);
begin
  ATela.FrameRect(Rect(AEsquerda, AAlto, ADireita, ABaixo));
end;

// Desenha o ícone de ATipo em ATela, 16 por 16.
procedure Desenhar(ATela: TCanvas; ATipo: TImagemDoBotao);
begin
  Limpar(ATela);
  case ATipo of
    imPrimeira:
    begin
      Retangulo(ATela, 2, 3, 4, 13);
      Triangulo(ATela, 13, 3, 13, 13, 5, 8);
    end;
    imAnterior:
      Triangulo(ATela, 11, 3, 11, 13, 4, 8);
    imProxima:
      Triangulo(ATela, 5, 3, 5, 13, 12, 8);
    imUltima:
    begin
      Triangulo(ATela, 3, 3, 3, 13, 11, 8);
      Retangulo(ATela, 12, 3, 14, 13);
    end;
    imMenos:
      Retangulo(ATela, 3, 7, 13, 9);
    imMais:
    begin
      Retangulo(ATela, 3, 7, 13, 9);
      Retangulo(ATela, 7, 3, 9, 13);
    end;
    imTamanhoReal:
    begin
      Contorno(ATela, 2, 2, 14, 14);
      Retangulo(ATela, 6, 6, 10, 10);
    end;
    imLargura:
    begin
      Retangulo(ATela, 4, 7, 12, 9);
      Triangulo(ATela, 1, 8, 5, 4, 5, 12);
      Triangulo(ATela, 15, 8, 11, 4, 11, 12);
    end;
    imPaginaInteira:
    begin
      Contorno(ATela, 3, 1, 13, 15);
      Retangulo(ATela, 5, 5, 11, 6);
      Retangulo(ATela, 5, 8, 11, 9);
      Retangulo(ATela, 5, 11, 9, 12);
    end;
    imSalvar:
    begin
      Retangulo(ATela, 7, 2, 9, 9);
      Triangulo(ATela, 3, 7, 13, 7, 8, 12);
      Retangulo(ATela, 2, 13, 14, 15);
    end;
  end;
end;

function CriarIconesDosBotoes(AComponente: TComponent): TImageList;
var
  Tipo: TImagemDoBotao;
  Imagem: TBitmap;
begin
  Result := TImageList.Create(AComponente);
  Result.Width := Tamanho;
  Result.Height := Tamanho;
  Result.Masked := True;
  Imagem := TBitmap.Create;
  try
    Imagem.SetSize(Tamanho, Tamanho);
    for Tipo := Low(TImagemDoBotao) to High(TImagemDoBotao) do
    begin
      Desenhar(Imagem.Canvas, Tipo);
      Result.AddMasked(Imagem, Fundo);
    end;
  finally
    Imagem.Free;
  end;
end;

end.
