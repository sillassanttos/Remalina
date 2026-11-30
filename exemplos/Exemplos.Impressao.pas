/// Exemplo de impressão pela linha de comando. Só imprime quando chamado com a palavra
/// "imprimir" e o nome da impressora.
unit Exemplos.Impressao;

interface

procedure ExecutarImpressao;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils,
  Remalina.Tipos, Remalina.Relatorio, Remalina.Impressao, Remalina.Impressao.Windows,
  Remalina.Saida.ESCPOS, Remalina.NFCe, Remalina.DANFE.NFCe, Remalina.NFe,
  Remalina.DANFE.NFe,
  Exemplos.NFe, Exemplos.Relatorios;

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
  Writeln('             danfe     - o DANFE NFC-e de exemplo em ESC/POS');
  Writeln('             danfe-imagem  - o mesmo, com o QR Code enviado como imagem');
  Writeln('             danfe-windows - o mesmo, pelo driver do Windows');
  Writeln('             danfe-nfe - o DANFE da NF-e de exemplo, em A4, pelo driver do Windows');
  Writeln('      arquivo.ini: grava a configuração usada, para conferir ou reaproveitar.');
  Writeln('  ImpressaoRemalina imprimir-danfe <arquivo.xml> <forma> "<impressora>"');
  Writeln('      Imprime o DANFE do seu XML. NFC-e: escpos, imagem ou windows.');
  Writeln('      NF-e (A4): só windows.');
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
  else if SameText(AForma, 'danfe') then
  begin
    AConfiguracao.Modo := imESCPOS;
    Exemplo := exDanfeNFCe;
  end
  else if SameText(AForma, 'danfe-imagem') then
  begin
    AConfiguracao.Modo := imESCPOS;
    AConfiguracao.Codigos := mcImagem;
    Exemplo := exDanfeNFCe;
  end
  else if SameText(AForma, 'danfe-windows') then
  begin
    AConfiguracao.Modo := imWindows;
    Exemplo := exDanfeNFCe;
  end
  else if SameText(AForma, 'danfe-nfe') then
  begin
    AConfiguracao.Modo := imWindows;
    Exemplo := exDanfeNFe;
  end
  else
    raise ERemalina.CreateFmt('Forma de impressão desconhecida: "%s".', [AForma]);
  Result := MontarExemplo(Exemplo);
end;

procedure Gerar(const APasta: string);
const
  Formas: array[0..3] of string = ('termica', 'imagem', 'matricial', 'danfe');
  Arquivos: array[0..3] of string = ('termica.escpos.bin', 'termica-imagem.escpos.bin',
    'pedido.escp.prn', 'danfe-nfce.escpos.bin');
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

/// O DANFE de um arquivo XML, na impressora informada.
procedure ImprimirDanfe(const AArquivoXML, AForma, AImpressora: string);
var
  Configuracao: TConfiguracaoDeImpressao;
  Danfe: TDanfeNFCe;
  DanfeDaNFe: TDanfeNFe;
  NFe: Boolean;
  Rel: TRemalina;
  Avisos: TStringList;
begin
  if Trim(AImpressora) = '' then
    raise ERemalina.Create('Informe o nome da impressora (veja "listar").');
  NFe := ArquivoDeNFe(AArquivoXML);
  // O DANFE da NF-e é uma folha A4: a térmica não serve.
  if NFe and not SameText(AForma, 'windows') then
    raise ERemalina.Create('O DANFE da NF-e sai em A4: use a forma windows.');
  Danfe := nil;
  DanfeDaNFe := nil;
  Rel := nil;
  Avisos := nil;
  Configuracao := TConfiguracaoDeImpressao.Create;
  try
    if SameText(AForma, 'escpos') then
      Configuracao.Modo := imESCPOS
    else if SameText(AForma, 'imagem') then
    begin
      Configuracao.Modo := imESCPOS;
      Configuracao.Codigos := mcImagem;
    end
    else if SameText(AForma, 'windows') then
      Configuracao.Modo := imWindows
    else
      raise ERemalina.CreateFmt('Forma de impressão desconhecida: "%s".', [AForma]);
    Configuracao.Impressora := AImpressora;
    Rel := TRemalina.Create;
    Avisos := TStringList.Create;
    if NFe then
    begin
      DanfeDaNFe := TDanfeNFe.Create;
      DanfeDaNFe.Montar(LerNFeDeArquivo(AArquivoXML), Rel);
    end
    else
    begin
      Danfe := TDanfeNFCe.Create;
      Danfe.Montar(LerNFCeDeArquivo(AArquivoXML), Rel);
    end;
    MostrarAvisos(Rel.Avisos);
    Imprimir(Rel, Configuracao, Avisos);
    Writeln('Trabalho enviado para "', AImpressora, '".');
    MostrarAvisos(Avisos);
  finally
    Avisos.Free;
    Rel.Free;
    Danfe.Free;
    DanfeDaNFe.Free;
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
  else if SameText(Comando, 'imprimir-danfe') and (ParamCount = 4) then
    ImprimirDanfe(ParamStr(2), ParamStr(3), ParamStr(4))
  else
  begin
    Ajuda;
    if ParamCount > 0 then
      ExitCode := 1;
  end;
end;

end.
