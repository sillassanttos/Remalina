program ExemplosRemalina;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Remalina.Tipos in '..\src\Remalina.Tipos.pas',
  Remalina.Documento in '..\src\Remalina.Documento.pas',
  Remalina.Desenho in '..\src\Remalina.Desenho.pas',
  Remalina.Relatorio in '..\src\Remalina.Relatorio.pas',
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Exemplos.Relatorios in 'Exemplos.Relatorios.pas';

var
  Pasta: string;
begin
  try
    // Uso: ExemplosRemalina [pasta de saída]
    if ParamCount > 0 then
      Pasta := ExpandFileName(ParamStr(1))
    else
      Pasta := ExpandFileName('saida');
    GerarExemplos(Pasta);
    Writeln('PDFs gerados em ', Pasta);
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
