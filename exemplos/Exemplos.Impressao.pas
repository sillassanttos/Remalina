/// Exemplo de impressão pela linha de comando. Só imprime quando chamado com a palavra
/// "imprimir" e o nome da impressora.
unit Exemplos.Impressao;

interface

procedure ExecutarImpressao;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils,
  Remalina.Tipos, Remalina.Relatorio, Remalina.Impressao, Remalina.Impressao.Windows,
  Remalina.Saida.ESCPOS,
  Exemplos.Relatorios;

procedure Ajuda;
begin
  Writeln('Uso:');
  Writeln('  ImpressaoRemalina listar');
  Writeln('      Mostra as impressoras instaladas. Nada é impresso.');
  Writeln('  ImpressaoRemalina gerar [pasta]');
  Writeln('      Grava os comandos ESC/POS e ESC/P em arquivos. Nada é impresso.');
  Writeln('  ImpressaoRemalina imprimir <forma> "<impressora>" [arquivo.ini]');
  Writeln('      Envia um exemplo com dados fictícios à impressora informada.');
  Writeln('      forma: termica  - cupom de teste em ESC/POS, códigos pela impressora');
  Writeln('             imagem   - o mesmo, com os códigos enviados como imagem');
  Writeln('             windows  - o mesmo cupom, pelo driver do Windows');
  Writeln('             pagina   - o pedido em A4, pelo driver do Windows');
  Writeln('             matricial - o pedido em ESC/P');
  Writeln('      arquivo.ini: grava a configuração usada, para conferir ou reaproveitar.');
end;

procedure Listar;
var
  Nome, Padrao: string;
begin
  Padrao := ImpressoraPadrao;
  for Nome in ListarImpressoras do
    if Nome = Padrao then
      Writeln(Nome, '  (padrão)')
    else
      Writeln(Nome);
end;

procedure MostrarAvisos(AAvisos: TStrings);
var
  Aviso: string;
begin
  for Aviso in AAvisos do
    Writeln('  Aviso: ', Aviso);
end;

/// Monta o exemplo e a configuração de uma forma de impressão.
function Preparar(const AForma: string; AConfiguracao: TConfiguracaoDeImpressao): TRemalina;
var
  Exemplo: TExemplo;
begin
  Exemplo := exTermica;
  if SameText(AForma, 'termica') then
    AConfiguracao.Modo := imESCPOS
  else if SameText(AForma, 'imagem') then
  begin
    AConfiguracao.Modo := imESCPOS;
    AConfiguracao.Codigos := mcImagem;
  end
  else if SameText(AForma, 'windows') then
    AConfiguracao.Modo := imWindows
  else if SameText(AForma, 'pagina') then
  begin
    AConfiguracao.Modo := imWindows;
    Exemplo := exPedido;
  end
  else if SameText(AForma, 'matricial') then
  begin
    AConfiguracao.Modo := imESCP;
    Exemplo := exPedido;
  end
  else
    raise ERemalina.CreateFmt('Forma de impressão desconhecida: "%s".', [AForma]);
  Result := MontarExemplo(Exemplo);
end;

procedure Gerar(const APasta: string);
const
  Formas: array[0..2] of string = ('termica', 'imagem', 'matricial');
  Arquivos: array[0..2] of string = ('termica.escpos.bin', 'termica-imagem.escpos.bin',
    'pedido.escp.prn');
var
  I: Integer;
  Configuracao: TConfiguracaoDeImpressao;
  Rel: TRemalina;
  Avisos: TStringList;
begin
  ForceDirectories(APasta);
  for I := 0 to High(Formas) do
  begin
    Rel := nil;
    Avisos := nil;
    Configuracao := TConfiguracaoDeImpressao.Create;
    try
      Avisos := TStringList.Create;
      Rel := Preparar(Formas[I], Configuracao);
      TFile.WriteAllBytes(TPath.Combine(APasta, Arquivos[I]),
        Configuracao.GerarBytes(Rel.Documento, Avisos));
      Writeln(Arquivos[I]);
      MostrarAvisos(Avisos);
    finally
      Rel.Free;
      Avisos.Free;
      Configuracao.Free;
    end;
  end;
  Writeln('Comandos gravados em ', APasta, '. Nada foi impresso.');
end;

procedure ImprimirExemplo(const AForma, AImpressora, AArquivoINI: string);
var
  Configuracao: TConfiguracaoDeImpressao;
  Rel: TRemalina;
  Avisos: TStringList;
begin
  if Trim(AImpressora) = '' then
    raise ERemalina.Create('Informe o nome da impressora (veja "listar").');
  Rel := nil;
  Avisos := nil;
  Configuracao := TConfiguracaoDeImpressao.Create;
  try
    Avisos := TStringList.Create;
    Configuracao.Impressora := AImpressora;
    Rel := Preparar(AForma, Configuracao);
    if AArquivoINI <> '' then
      Configuracao.Salvar(AArquivoINI);
    Imprimir(Rel, Configuracao, Avisos);
    Writeln('Trabalho enviado para "', AImpressora, '".');
    MostrarAvisos(Avisos);
  finally
    Rel.Free;
    Avisos.Free;
    Configuracao.Free;
  end;
end;

procedure ExecutarImpressao;
var
  Comando, Pasta: string;
begin
  Comando := ParamStr(1);
  if SameText(Comando, 'listar') and (ParamCount = 1) then
    Listar
  else if SameText(Comando, 'gerar') and (ParamCount <= 2) then
  begin
    if ParamCount = 2 then
      Pasta := ExpandFileName(ParamStr(2))
    else
      Pasta := ExpandFileName('saida');
    Gerar(Pasta);
  end
  else if SameText(Comando, 'imprimir') and (ParamCount >= 3) and (ParamCount <= 4) then
    ImprimirExemplo(ParamStr(2), ParamStr(3), ParamStr(4))
  else
  begin
    Ajuda;
    if ParamCount > 0 then
      ExitCode := 1;
  end;
end;

end.
