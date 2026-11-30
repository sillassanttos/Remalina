program RemalinaTestes;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  Remalina.Tipos in '..\src\Remalina.Tipos.pas',
  Remalina.Documento in '..\src\Remalina.Documento.pas',
  Remalina.Desenho in '..\src\Remalina.Desenho.pas',
  Remalina.Saida.GDI in '..\src\Remalina.Saida.GDI.pas',
  Remalina.Preview.Calculos in '..\src\Remalina.Preview.Calculos.pas',
  Remalina.Relatorio in '..\src\Remalina.Relatorio.pas',
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Testes.Relatorio in 'Testes.Relatorio.pas',
  Testes.PDF in 'Testes.PDF.pas',
  Testes.Desenho in 'Testes.Desenho.pas',
  Testes.Preview in 'Testes.Preview.pas';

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
