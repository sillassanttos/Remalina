program RemalinaTestes;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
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
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Remalina.Saida.HTML in '..\src\Remalina.Saida.HTML.pas',
  Remalina.Saida.TXT in '..\src\Remalina.Saida.TXT.pas',
  Remalina.Saida.GDI in '..\src\Remalina.Saida.GDI.pas',
  Remalina.Preview.Calculos in '..\src\Remalina.Preview.Calculos.pas',
  Remalina.Saida.Grade in '..\src\Remalina.Saida.Grade.pas',
  Remalina.Saida.ESCPOS in '..\src\Remalina.Saida.ESCPOS.pas',
  Remalina.Saida.ESCP in '..\src\Remalina.Saida.ESCP.pas',
  Remalina.Impressao in '..\src\Remalina.Impressao.pas',
  Remalina.Impressao.Windows in '..\src\Remalina.Impressao.Windows.pas',
  Testes.Relatorio in 'Testes.Relatorio.pas',
  Testes.PDF in 'Testes.PDF.pas',
  Testes.Desenho in 'Testes.Desenho.pas',
  Testes.Preview in 'Testes.Preview.pas',
  Testes.Imagem in 'Testes.Imagem.pas',
  Testes.Faixas in 'Testes.Faixas.pas',
  Testes.Saidas in 'Testes.Saidas.pas',
  Testes.Codigos in 'Testes.Codigos.pas',
  Testes.QRCode in 'Testes.QRCode.pas',
  Testes.Bytes in 'Testes.Bytes.pas',
  Testes.ESCPOS in 'Testes.ESCPOS.pas',
  Testes.ESCP in 'Testes.ESCP.pas',
  Testes.Impressao in 'Testes.Impressao.pas',
  Exemplos.NFCe in '..\exemplos\Exemplos.NFCe.pas',
  Exemplos.NFe in '..\exemplos\Exemplos.NFe.pas',
  Testes.DANFE.NFCe in 'Testes.DANFE.NFCe.pas',
  Testes.DANFE.NFe in 'Testes.DANFE.NFe.pas';

var
  Executor: ITestRunner;
  Resultado: IRunResults;
begin
  ReportMemoryLeaksOnShutdown := False;
  try
    TDUnitX.CheckCommandLine;
    Executor := TDUnitX.CreateRunner;
    Executor.UseRTTI := True;
    Executor.AddLogger(TDUnitXConsoleLogger.Create(True));
    Resultado := Executor.Execute;
    if not Resultado.AllPassed then
      ExitCode := 1;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 2;
    end;
  end;
end.
