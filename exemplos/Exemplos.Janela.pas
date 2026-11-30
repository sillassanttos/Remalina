/// Janela do exemplo: escolhe um relatório fictício e abre a pré-visualização.
unit Exemplos.Janela;

interface

uses
  System.Classes, System.Math,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Remalina.Relatorio, Remalina.Preview,
  Exemplos.Relatorios;

type
  TJanelaExemplos = class(TForm)
  private
    procedure AbrirExemplo(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  JanelaExemplos: TJanelaExemplos;

implementation

uses
  Winapi.Windows;

constructor TJanelaExemplos.Create(AOwner: TComponent);

  function Pixels(AValor: Integer): Integer;
  begin
    Result := MulDiv(AValor, Screen.PixelsPerInch, 96);
  end;

var
  Rotulo: TLabel;
  Botao: TButton;
  Exemplo: TExemplo;
  Topo: Integer;
begin
  // CreateNew: a janela é montada por código, sem arquivo .dfm.
  inherited CreateNew(AOwner);
  Caption := 'Remalina - exemplos';
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  BorderStyle := bsSingle;
  BorderIcons := [biSystemMenu, biMinimize];
  Position := poScreenCenter;
  ClientWidth := Pixels(320);

  Rotulo := TLabel.Create(Self);
  Rotulo.Parent := Self;
  Rotulo.SetBounds(Pixels(20), Pixels(16), Pixels(280), Pixels(20));
  Rotulo.Caption := 'Pré-visualizar um relatório (dados fictícios):';

  Topo := Pixels(44);
  for Exemplo := Low(TExemplo) to High(TExemplo) do
  begin
    Botao := TButton.Create(Self);
    Botao.Parent := Self;
    Botao.SetBounds(Pixels(20), Topo, Pixels(280), Pixels(32));
    Botao.Caption := NomeDoExemplo[Exemplo];
    Botao.Tag := Ord(Exemplo);
    Botao.OnClick := AbrirExemplo;
    Inc(Topo, Pixels(40));
  end;
  ClientHeight := Topo + Pixels(12);
end;

procedure TJanelaExemplos.AbrirExemplo(Sender: TObject);
var
  Rel: TRemalina;
begin
  Rel := MontarExemplo(TExemplo((Sender as TButton).Tag));
  try
    PreVisualizar(Rel);
  finally
    Rel.Free;
  end;
end;

end.
