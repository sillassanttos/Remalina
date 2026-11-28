program PreVisualizacaoRemalina;

uses
  Vcl.Forms,
  Remalina.Tipos in '..\src\Remalina.Tipos.pas',
  Remalina.Documento in '..\src\Remalina.Documento.pas',
  Remalina.Desenho in '..\src\Remalina.Desenho.pas',
  Remalina.Relatorio in '..\src\Remalina.Relatorio.pas',
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Remalina.Saida.GDI in '..\src\Remalina.Saida.GDI.pas',
  Remalina.Preview.Calculos in '..\src\Remalina.Preview.Calculos.pas',
  Remalina.Preview in '..\src\Remalina.Preview.pas',
  Exemplos.Relatorios in 'Exemplos.Relatorios.pas',
  Exemplos.Janela in 'Exemplos.Janela.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Remalina - exemplos';
  Application.CreateForm(TJanelaExemplos, JanelaExemplos);
  Application.Run;
end.
