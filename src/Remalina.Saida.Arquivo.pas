/// Gravação das saídas em arquivo.
unit Remalina.Saida.Arquivo;

interface

uses
  System.SysUtils, System.Classes,
  Remalina.Tipos;

/// Grava o que AGerar escrever, criando a pasta se preciso. Gera em memória antes, para não
/// deixar arquivo pela metade se algo falhar.
procedure GravarArquivo(const AArquivo: string; const AGerar: TProc<TStream>);

implementation

procedure GravarArquivo(const AArquivo: string; const AGerar: TProc<TStream>);
var
  Memoria: TMemoryStream;
  Pasta: string;
begin
  Memoria := TMemoryStream.Create;
  try
    AGerar(Memoria);
    Pasta := ExtractFilePath(ExpandFileName(AArquivo));
    if not ForceDirectories(Pasta) then
      raise ERemalina.CreateFmt('Não foi possível criar a pasta "%s".', [Pasta]);
    Memoria.SaveToFile(AArquivo);
  finally
    Memoria.Free;
  end;
end;

end.
