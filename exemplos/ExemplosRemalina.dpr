program ExemplosRemalina;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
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
  Remalina.Saida.ESCPOS in '..\src\Remalina.Saida.ESCPOS.pas',
  Remalina.Saida.PDF in '..\src\Remalina.Saida.PDF.pas',
  Remalina.Saida.HTML in '..\src\Remalina.Saida.HTML.pas',
  Remalina.Saida.TXT in '..\src\Remalina.Saida.TXT.pas',
  Remalina.Saida.Grade in '..\src\Remalina.Saida.Grade.pas',
  Exemplos.Marca in 'Exemplos.Marca.pas',
  Exemplos.NFCe in 'Exemplos.NFCe.pas',
  Exemplos.Catalogo in 'Exemplos.Catalogo.pas',
  Exemplos.Codigos in 'Exemplos.Codigos.pas',
  Exemplos.Termica in 'Exemplos.Termica.pas',
  Exemplos.Relatorios in 'Exemplos.Relatorios.pas';

var
  Pasta: string;
begin
  try
    // Uso: ExemplosRemalina [pasta de saída]
    //      ExemplosRemalina danfe <arquivo.xml> [pasta de saída]
    if SameText(ParamStr(1), 'danfe') then
    begin
      if (ParamCount < 2) or (ParamCount > 3) then
        raise Exception.Create('Uso: ExemplosRemalina danfe <arquivo.xml> [pasta]');
      if ParamCount = 3 then
        Pasta := ExpandFileName(ParamStr(3))
      else
        Pasta := ExpandFileName('saida');
      GerarDanfe(ParamStr(2), Pasta);
      Writeln('DANFE em PDF, HTML e ESC/POS gerado em ', Pasta, '. Nada foi impresso.');
    end
    else
    begin
      if ParamCount > 0 then
        Pasta := ExpandFileName(ParamStr(1))
      else
        Pasta := ExpandFileName('saida');
      GerarExemplos(Pasta);
      Writeln('Exemplos em PDF, HTML e TXT gerados em ', Pasta);
    end;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
