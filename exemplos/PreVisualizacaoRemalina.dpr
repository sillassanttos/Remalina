program PreVisualizacaoRemalina;

uses
  Vcl.Forms,
  Remalina.Tipos in '..\src\Remalina.Tipos.pas',
  Remalina.Imagem in '..\src\Remalina.Imagem.pas',
  Remalina.Codigos in '..\src\Remalina.Codigos.pas',
  Remalina.QRCode in '..\src\Remalina.QRCode.pas',
  Remalina.Documento in '..\src\Remalina.Documento.pas',
  Remalina.Texto in '..\src\Remalina.Texto.pas',
  Remalina.Desenho in '..\src\Remalina.Desenho.pas',
  Remalina.Saida.Arquivo in '..\src\Remalina.Saida.Arquivo.pas',
  Remalina.Relatorio in '..\src\Remalina.Relatorio.pas',
  Remalina.Faixas in '..\src\Remalina.Faixas.pas',
  Remalina.DFe in '..\src\Remalina.DFe.pas',
  Remalina.NFCe in '..\src\Remalina.NFCe.pas',
  Remalina.DANFE.NFCe in '..\src\Remalina.DANFE.NFCe.pas',
  Remalina.NFe in '..\src\Remalina.NFe.pas',
  Remalina.DANFE.NFe in '..\src\Remalina.DANFE.NFe.pas',
  Remalina.DANFE.Simplificado in '..\src\Remalina.DANFE.Simplificado.pas',
  Remalina.Saida.ESCPOS in '..\src\Remalina.Saida.ESCPOS.pas',
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Remalina.Saida.HTML in '..\src\Remalina.Saida.HTML.pas',
  Remalina.Saida.TXT in '..\src\Remalina.Saida.TXT.pas',
  Remalina.Saida.Grade in '..\src\Remalina.Saida.Grade.pas',
  Remalina.Saida.GDI in '..\src\Remalina.Saida.GDI.pas',
  Remalina.Preview.Calculos in '..\src\Remalina.Preview.Calculos.pas',
  Remalina.Preview in '..\src\Remalina.Preview.pas',
  Remalina.Preview.Imagens in '..\src\Remalina.Preview.Imagens.pas',
  Exemplos.Marca in 'Exemplos.Marca.pas',
  Exemplos.NFCe in 'Exemplos.NFCe.pas',
  Exemplos.NFe in 'Exemplos.NFe.pas',
  Exemplos.Catalogo in 'Exemplos.Catalogo.pas',
  Exemplos.Codigos in 'Exemplos.Codigos.pas',
  Exemplos.Termica in 'Exemplos.Termica.pas',
  Exemplos.Relatorios in 'Exemplos.Relatorios.pas',
  Exemplos.MestreDetalhe in 'Exemplos.MestreDetalhe.pas',
  Exemplos.Janela in 'Exemplos.Janela.pas';

{$R *.res}
{$R '..\recursos\remalina.res'}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'Remalina - exemplos';
  Application.CreateForm(TJanelaExemplos, JanelaExemplos);
  Application.Run;
end.
