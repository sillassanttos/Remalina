/// DANFE NFC-e: leitura do XML, formatação dos campos, divisões do manual, contingência,
/// QR Code e as saídas. Todos os dados são fictícios; nada é enviado a impressoras.
unit Testes.DANFE.NFCe;

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Math, System.Generics.Collections,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Desenho,
  Remalina.QRCode, Remalina.DFe, Remalina.NFCe, Remalina.DANFE.NFCe,
  Remalina.Saida.ESCPOS, Remalina.Saida.PDF,
  Exemplos.NFCe,
  Testes.Bytes;

type
  [TestFixture]
  TTestesDFe = class
  public
    [Test] procedure FormataDocumentosEChave;
    [Test] procedure FormataNumerosSemArredondar;
    [Test] procedure NumeroInvalidoGeraErro;
    [Test] procedure LeDataEHoraComFuso;
    [Test] procedure DataInvalidaGeraErro;
    [Test] procedure DecodificaUTF8ComESemBOM;
    [Test] procedure OutraCodificacaoGeraErro;
    [Test] procedure RecusaDOCTYPEeXMLQuebrado;
  end;

  [TestFixture]
  TTestesLeituraDaNFCe = class
  private
    procedure Recusa(const AXML, ATrechoDaMensagem: string);
  public
    [Test] procedure LeONormalAutorizado;
    [Test] procedure LeAContingenciaSemProtocolo;
    [Test] procedure LeDeArquivoEDeBytes;
    [Test] procedure AceitaPrefixoNosElementos;
    [Test] procedure AceitaAutorizacaoForaDePrazo;
    [Test] procedure LeAsMensagensDaSefaz;
    [Test] procedure NormalSemProtocoloNaoEImpressa;
    [Test] procedure SituacaoNaoAutorizadaNaoEImpressa;
    [Test] procedure ProtocoloDeOutraNotaGeraErro;
    [Test] procedure ModeloETipoDeEmissaoNaoAtendidos;
    [Test] procedure CamposObrigatoriosAusentesGeramErro;
    [Test] procedure OutroDocumentoGeraErro;
  end;

  [TestFixture]
  TTestesDANFENFCe = class
  private
    FRel: TRemalina;
    FDanfe: TDanfeNFCe;
    procedure Montar(const AXML: string);
    /// Os textos de todas as páginas, na ordem em que foram escritos.
    function Textos: string;
    function Tem(const ATexto: string): Boolean;
    function Quantos(const ATexto: string): Integer;
    /// Confere se os trechos aparecem nesta ordem.
    procedure NaOrdem(const ATrechos: array of string);
    function QR(out APagina: Integer): TComandoQR;
    procedure ConferirQR;
    /// Dois textos da mesma linha não ocupam as mesmas colunas.
    procedure ConferirSemSobreposicao;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure DivisoesNaOrdemDoManual;
    [Test] procedure ItensComCodigoQuantidadeEValores;
    [Test] procedure ValorAPagarSoComAcrescimoOuDesconto;
    [Test] procedure AcrescimosSaoListados;
    [Test] procedure ConsumidorIdentificado;
    [Test] procedure ConsumidorEstrangeiro;
    [Test] procedure EmitentePessoaFisica;
    [Test] procedure ProducaoNaoTemAvisoDeHomologacao;
    [Test] procedure ContingenciaPendente;
    [Test] procedure ViaDoEstabelecimento;
    [Test] procedure ContingenciaSempreTemOsItens;
    [Test] procedure ContingenciaJaAutorizada;
    [Test] procedure ResumidoSemOsItens;
    [Test] procedure TributosPodemFicarDeFora;
    [Test] procedure HorarioDaAutorizacaoNoFusoDoEmitente;
    [Test] procedure NomesDosPagamentos;
    [Test] procedure TotalComReformaEAvisado;
    [Test] procedure QRCodeNoTamanhoMinimo;
    [Test] procedure LargurasDe32A64Colunas;
    [Test] procedure ColunasInvalidasGeramErro;
    [Test] procedure NumerosECodigosLongosNaoSaoCortados;
    [Test] procedure MarcasDePaginaDoXMLNaoSaoTrocadas;
    [Test] procedure NotaMuitoLongaContinuaEmOutraPagina;
    [Test] procedure MontarDeNovoSubstituiOConteudo;
    [Test] procedure SaiEmTodasAsSaidas;
    [Test] procedure TermicaDe80E58mmSemAvisos;
  end;

implementation

const
  Contingencia = True;
  Normal = False;

function Exemplo(AContingencia: Boolean): string;
begin
  Result := XMLDaNFCeDeExemplo(AContingencia);
end;

// O trecho precisa existir, para um teste não passar por acaso.
function Trocar(const AXML, AAntigo, ANovo: string): string;
begin
  Assert.IsTrue(Pos(AAntigo, AXML) > 0, 'Trecho ausente no XML de teste: ' + AAntigo);
  Result := StringReplace(AXML, AAntigo, ANovo, [rfReplaceAll]);
end;

function SemTrecho(const AXML, AInicio, AFim: string): string;
var
  Inicio, Fim: Integer;
begin
  Inicio := Pos(AInicio, AXML);
  Fim := Pos(AFim, AXML);
  Assert.IsTrue((Inicio > 0) and (Fim > Inicio), 'Trecho ausente no XML de teste: ' + AInicio);
  Result := Copy(AXML, 1, Inicio - 1) + Copy(AXML, Fim + Length(AFim), MaxInt);
end;

{ TTestesDFe }

procedure TTestesDFe.FormataDocumentosEChave;
begin
  Assert.AreEqual('12.345.678/0001-95', FormatarCNPJ('12345678000195'));
  Assert.AreEqual('12.ABC.345/01DE-35', FormatarCNPJ('12ABC34501DE35'));
  Assert.AreEqual('123', FormatarCNPJ('123'));
  Assert.AreEqual('123.456.789-09', FormatarCPF('12345678909'));
  Assert.AreEqual('01234-567', FormatarCEP('01234567'));
  Assert.AreEqual('1234 5678 9ABC DE', FormatarChaveDeAcesso('123456789ABCDE'));
  Assert.AreEqual(54, Length(FormatarChaveDeAcesso(StringOfChar('1', 44))));
end;

procedure TTestesDFe.FormataNumerosSemArredondar;
begin
  Assert.AreEqual('10,00', FormatarDecimalDFe('10.00', 2));
  Assert.AreEqual('2', FormatarDecimalDFe('2.0000', 0));
  Assert.AreEqual('1,25', FormatarDecimalDFe('1.2500', 0));
  Assert.AreEqual('5,00', FormatarDecimalDFe('5.0000000000', 2));
  Assert.AreEqual('5,1234567891', FormatarDecimalDFe('5.1234567891', 2));
  Assert.AreEqual('1.234.567,80', FormatarDecimalDFe('1234567.8', 2));
  Assert.AreEqual('1.000', FormatarDecimalDFe('1000', 0));
  Assert.AreEqual('100,00', FormatarDecimalDFe('100', 2));
  Assert.AreEqual('-1.000,50', FormatarDecimalDFe('-1000.50', 2));
  Assert.AreEqual('0,00', FormatarDecimalDFe('0', 2));
  Assert.AreEqual(Currency(1234.5), ValorDFe('1234.50'));
end;

procedure TTestesDFe.NumeroInvalidoGeraErro;
var
  Texto: string;
begin
  for Texto in TArray<string>.Create('', 'abc', '1,50', '1.', '.5', '1.2.3', '1e5') do
    Assert.WillRaise(
      procedure
      begin
        ValorDFe(Texto);
      end, ERemalina, Texto);
end;

procedure TTestesDFe.LeDataEHoraComFuso;
var
  Data: TDataHoraDFe;
begin
  Data := LerDataHoraDFe('2026-11-30T14:05:09-03:00');
  Assert.AreEqual(-180, Data.Deslocamento);
  Assert.AreEqual('30112026140509', FormatDateTime('ddmmyyyyhhnnss', Data.Horario));
  Assert.AreEqual('30112026170509', FormatDateTime('ddmmyyyyhhnnss', Data.NoFuso(0)));
  Data := LerDataHoraDFe('2026-01-01T00:30:00+00:00');
  Assert.AreEqual(0, Data.Deslocamento);
  Assert.AreEqual('31122025213000', FormatDateTime('ddmmyyyyhhnnss', Data.NoFuso(-180)));
  Assert.AreEqual(0, LerDataHoraDFe('2026-01-01T00:30:00Z').Deslocamento);
end;

procedure TTestesDFe.DataInvalidaGeraErro;
var
  Texto: string;
begin
  for Texto in TArray<string>.Create('', '30/11/2026', '2026-11-30', '2026-13-01T00:00:00-03:00',
    '2026-11-30T14:05:09', '2026-11-30T14:05:09-0300', '2026-11-30 14:05:09-03:00') do
    Assert.WillRaise(
      procedure
      begin
        LerDataHoraDFe(Texto);
      end, ERemalina, Texto);
end;

procedure TTestesDFe.DecodificaUTF8ComESemBOM;
var
  Bytes: TBytes;
begin
  Bytes := TEncoding.UTF8.GetBytes('<a>Ação</a>');
  Assert.AreEqual('<a>Ação</a>', DecodificarXMLDFe(Bytes));
  Assert.AreEqual('<a>Ação</a>', DecodificarXMLDFe(TBytes.Create($EF, $BB, $BF) + Bytes));
  Assert.AreEqual('Ação', TextoDFe(CarregarXMLDFe(DecodificarXMLDFe(Bytes)).DocumentElement, ''));
end;

procedure TTestesDFe.OutraCodificacaoGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      // "Ação" em Windows-1252.
      DecodificarXMLDFe(TBytes.Create(Ord('<'), Ord('a'), Ord('>'), Ord('A'), $E7, $E3, Ord('o'),
        Ord('<'), Ord('/'), Ord('a'), Ord('>')));
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      DecodificarXMLDFe(nil);
    end, ERemalina);
end;

procedure TTestesDFe.RecusaDOCTYPEeXMLQuebrado;
var
  XML: string;
begin
  for XML in TArray<string>.Create('<!DOCTYPE a [<!ENTITY b "c">]><a>&b;</a>', '<a><b></a>',
    'texto solto', '   ') do
    Assert.WillRaise(
      procedure
      begin
        CarregarXMLDFe(XML);
      end, ERemalina, XML);
end;

{ TTestesLeituraDaNFCe }

procedure TTestesLeituraDaNFCe.Recusa(const AXML, ATrechoDaMensagem: string);
begin
  try
    LerNFCe(AXML);
    Assert.Fail('Deveria recusar: ' + ATrechoDaMensagem);
  except
    on E: ERemalina do
      Assert.IsTrue(Pos(ATrechoDaMensagem, E.Message) > 0,
        'Mensagem inesperada: ' + E.Message);
  end;
end;

procedure TTestesLeituraDaNFCe.LeONormalAutorizado;
var
  Nota: TNFCe;
begin
  Nota := LerNFCe(Exemplo(Normal));
  Assert.AreEqual(44, Length(Nota.Chave));
  Assert.AreEqual('65', Copy(Nota.Chave, 21, 2));
  Assert.AreEqual('1', Nota.Numero);
  Assert.AreEqual('1', Nota.Serie);
  Assert.IsTrue(Nota.Homologacao);
  Assert.IsFalse(Nota.Contingencia);
  Assert.AreEqual(-180, Nota.Emissao.Deslocamento);
  Assert.AreEqual(Ord(tiCNPJ), Ord(Nota.Emitente.Tipo));
  Assert.AreEqual('EMPRESA DEMO', Nota.Emitente.Nome);
  Assert.AreEqual('Logradouro de Exemplo, s/n, Bairro de Exemplo, ' +
    'Município de Exemplo - XX, CEP 00000-000', Nota.Emitente.Endereco);
  Assert.IsFalse(Nota.TemConsumidor);
  Assert.AreEqual(3, Integer(Length(Nota.Itens)));
  Assert.AreEqual('000003', Nota.Itens[2].Codigo);
  Assert.AreEqual('Maçã orgânica', Nota.Itens[2].Descricao);
  Assert.AreEqual('1.2500', Nota.Itens[2].Quantidade);
  Assert.AreEqual('KG', Nota.Itens[2].Unidade);
  Assert.AreEqual('45.90', Nota.ValorDosProdutos);
  Assert.AreEqual('45.00', Nota.ValorDaNota);
  Assert.AreEqual('6.00', Nota.TributosTotais);
  Assert.AreEqual(1, Integer(Length(Nota.Pagamentos)));
  Assert.AreEqual('01', Nota.Pagamentos[0].Codigo);
  Assert.AreEqual('5.00', Nota.Troco);
  // O QR Code vem em CDATA e com barras verticais.
  Assert.AreEqual('https://exemplo.invalid/nfce/qrcode?p=' + Nota.Chave + '|3|2', Nota.QRCode);
  Assert.AreEqual('https://exemplo.invalid/nfce/consulta', Nota.EnderecoDeConsulta);
  Assert.IsTrue(Nota.Autorizada);
  Assert.AreEqual('000000000000000', Nota.Protocolo);
  Assert.AreEqual(0, Integer(Length(Nota.MensagensDaSefaz)));
end;

procedure TTestesLeituraDaNFCe.LeAContingenciaSemProtocolo;
var
  Nota: TNFCe;
begin
  Nota := LerNFCe(Exemplo(Contingencia));
  Assert.IsTrue(Nota.Contingencia);
  Assert.IsFalse(Nota.Autorizada);
  Assert.AreEqual('', Nota.Protocolo);
  Assert.IsTrue(Nota.TemConsumidor);
  Assert.AreEqual(Ord(tiCPF), Ord(Nota.Consumidor.Tipo));
  Assert.AreEqual('Cliente Exemplo', Nota.Consumidor.Nome);
  Assert.AreEqual(2, Integer(Length(Nota.Pagamentos)));
  Assert.AreEqual('', Nota.Troco);
  Assert.AreEqual('5.00', Nota.Frete);
end;

procedure TTestesLeituraDaNFCe.LeDeArquivoEDeBytes;
var
  Arquivo: string;
begin
  Arquivo := TPath.Combine(TPath.GetTempPath, 'remalina-teste-nfce.xml');
  TFile.WriteAllBytes(Arquivo, TBytes.Create($EF, $BB, $BF) +
    TEncoding.UTF8.GetBytes(Exemplo(Normal)));
  try
    Assert.AreEqual('EMPRESA DEMO', LerNFCeDeArquivo(Arquivo).Emitente.Nome);
    Assert.AreEqual('Pão de queijo',
      LerNFCe(TFile.ReadAllBytes(Arquivo)).Itens[0].Descricao);
  finally
    TFile.Delete(Arquivo);
  end;
  Assert.WillRaise(
    procedure
    begin
      LerNFCeDeArquivo(Arquivo);
    end, ERemalina);
end;

procedure TTestesLeituraDaNFCe.AceitaPrefixoNosElementos;
var
  XML: string;
begin
  XML := Trocar(Exemplo(Normal), '<nfeProc xmlns=', '<n:nfeProc xmlns:n=');
  XML := Trocar(XML, '</nfeProc>', '</n:nfeProc>');
  Assert.AreEqual('1', LerNFCe(XML).Numero);
end;

procedure TTestesLeituraDaNFCe.AceitaAutorizacaoForaDePrazo;
begin
  Assert.IsTrue(LerNFCe(Trocar(Exemplo(Normal), '<cStat>100</cStat>',
    '<cStat>150</cStat>')).Autorizada);
end;

procedure TTestesLeituraDaNFCe.LeAsMensagensDaSefaz;
var
  Nota: TNFCe;
begin
  Nota := LerNFCe(Trocar(Exemplo(Normal), '</xMotivo>',
    '</xMotivo><cMsg>1</cMsg><xMsg>Primeira mensagem de exemplo</xMsg>' +
    '<cMsg>2</cMsg><xMsg>Segunda mensagem de exemplo</xMsg>'));
  Assert.AreEqual(2, Integer(Length(Nota.MensagensDaSefaz)));
  Assert.AreEqual('Segunda mensagem de exemplo', Nota.MensagensDaSefaz[1]);
end;

procedure TTestesLeituraDaNFCe.NormalSemProtocoloNaoEImpressa;
begin
  Recusa(SemTrecho(Exemplo(Normal), '<protNFe', '</protNFe>'), 'protocolo de autorização');
  // A NFe assinada sozinha, fora do nfeProc, também não.
  Recusa(Trocar(Exemplo(Contingencia), '<tpEmis>9</tpEmis>', '<tpEmis>1</tpEmis>'),
    'protocolo de autorização');
end;

procedure TTestesLeituraDaNFCe.SituacaoNaoAutorizadaNaoEImpressa;
var
  Status: string;
begin
  for Status in TArray<string>.Create('101', '110', '204', '302') do
    Recusa(Trocar(Exemplo(Normal), '<cStat>100</cStat>', '<cStat>' + Status + '</cStat>'),
      'não está autorizada');
end;

procedure TTestesLeituraDaNFCe.ProtocoloDeOutraNotaGeraErro;
begin
  Recusa(Trocar(Exemplo(Normal), '<chNFe>0', '<chNFe>1'), 'outra chave');
  Recusa(Trocar(Exemplo(Normal), '<protNFe versao="4.00"><infProt><tpAmb>2</tpAmb>',
    '<protNFe versao="4.00"><infProt><tpAmb>1</tpAmb>'), 'outro ambiente');
end;

procedure TTestesLeituraDaNFCe.ModeloETipoDeEmissaoNaoAtendidos;
begin
  Recusa(Trocar(Exemplo(Normal), '<mod>65</mod>', '<mod>55</mod>'), 'modelo 55');
  Recusa(Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>4</tpEmis>'), 'EPEC');
  Recusa(Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>2</tpEmis>'), 'tpEmis');
  Recusa(Trocar(Exemplo(Normal), '<infNFe versao="4.00"', '<infNFe versao="3.10"'), '4.00');
end;

procedure TTestesLeituraDaNFCe.CamposObrigatoriosAusentesGeramErro;
var
  XML: string;
begin
  XML := Exemplo(Normal);
  Recusa(SemTrecho(XML, '<infNFeSupl>', '</infNFeSupl>'), 'QR Code');
  Recusa(SemTrecho(XML, '<urlChave>', '</urlChave>'), 'consulta');
  Recusa(SemTrecho(XML, '<total>', '</total>'), 'totais');
  Recusa(SemTrecho(XML, '<pag>', '</pag>'), 'pagamento');
  Recusa(SemTrecho(XML, '<det nItem="1">', '</transp>'), 'itens');
  Recusa(SemTrecho(XML, '<enderEmit>', '</enderEmit>'), 'endereço');
  Recusa(Trocar(XML, '<xNome>EMPRESA DEMO</xNome>', ''), 'xNome');
  Recusa(Trocar(XML, '<CNPJ>00000000000000</CNPJ>', ''), 'emitente');
  Recusa(Trocar(XML, '<vNF>45.00</vNF>', ''), 'vNF');
  Recusa(Trocar(XML, '<vNF>45.00</vNF>', '<vNF>45,00</vNF>'), 'Número inválido');
  Recusa(Trocar(XML, 'Id="NFe0', 'Id="NFe'), 'chave de acesso');
end;

procedure TTestesLeituraDaNFCe.OutroDocumentoGeraErro;
begin
  Recusa('<?xml version="1.0"?><cteProc/>', 'não é de uma NFC-e');
  Recusa('<nfeProc/>', 'não é de uma NFC-e');
end;

{ TTestesDANFENFCe }

procedure TTestesDANFENFCe.Preparar;
begin
  FRel := TRemalina.Create;
  FDanfe := TDanfeNFCe.Create;
end;

procedure TTestesDANFENFCe.Limpar;
begin
  FDanfe.Free;
  FRel.Free;
end;

procedure TTestesDANFENFCe.Montar(const AXML: string);
begin
  FDanfe.Montar(LerNFCe(AXML), FRel);
end;

function TTestesDANFENFCe.Textos: string;
var
  Pagina: TPagina;
  Comando: TComando;
  Texto: TStringBuilder;
begin
  Texto := TStringBuilder.Create;
  try
    for Pagina in FRel.Documento.Paginas do
      for Comando in Pagina.Comandos do
        if Comando is TComandoTexto then
          Texto.Append(TComandoTexto(Comando).Texto).Append(#10);
    Result := Texto.ToString;
  finally
    Texto.Free;
  end;
end;

function TTestesDANFENFCe.Tem(const ATexto: string): Boolean;
begin
  Result := Pos(ATexto, Textos) > 0;
end;

function TTestesDANFENFCe.Quantos(const ATexto: string): Integer;
var
  Todos: string;
  Posicao: Integer;
begin
  Result := 0;
  Todos := Textos;
  Posicao := Pos(ATexto, Todos);
  while Posicao > 0 do
  begin
    Inc(Result);
    Posicao := Pos(ATexto, Todos, Posicao + Length(ATexto));
  end;
end;

procedure TTestesDANFENFCe.NaOrdem(const ATrechos: array of string);
var
  Todos, Trecho: string;
  Posicao, Achado: Integer;
begin
  Todos := Textos;
  Posicao := 1;
  for Trecho in ATrechos do
  begin
    Achado := Pos(Trecho, Todos, Posicao);
    Assert.IsTrue(Achado > 0, 'Ausente ou fora de ordem: ' + Trecho + #10 + Todos);
    Posicao := Achado + Length(Trecho);
  end;
end;

function TTestesDANFENFCe.QR(out APagina: Integer): TComandoQR;
var
  I, Quantidade: Integer;
  Comando: TComando;
begin
  Result := nil;
  Quantidade := 0;
  APagina := -1;
  for I := 0 to FRel.Documento.Paginas.Count - 1 do
    for Comando in FRel.Documento.Paginas[I].Comandos do
      if Comando is TComandoQR then
      begin
        Result := TComandoQR(Comando);
        APagina := I;
        Inc(Quantidade);
      end;
  Assert.AreEqual(1, Quantidade, 'O DANFE tem exatamente um QR Code.');
end;

// Pelo manual, a imagem tem pelo menos 25 mm, sendo 22 mm sem a margem, e o nível é o M.
procedure TTestesDANFENFCe.ConferirQR;
var
  Comando: TComandoQR;
  Geometria: TGeometria;
  Modulo, Conteudo: Double;
  Pagina, Linha: Integer;
begin
  Comando := QR(Pagina);
  Assert.AreEqual(Ord(qrM), Ord(Comando.Matriz.Nivel));
  Geometria := CalcularGeometria(FRel.Documento.Configuracao);
  Modulo := ModuloDoQR(Comando, Geometria) * Geometria.Escala * 25.4 / 72;
  Conteudo := Modulo * Comando.Matriz.Tamanho;
  Assert.IsTrue(Conteudo >= 22, Format('QR Code com %.1f mm.', [Conteudo]));
  Assert.IsTrue(Modulo * (Comando.Matriz.Tamanho + 2 * ZonaQR) >= 25);
  Assert.IsTrue(Modulo >= 0.33, Format('Módulo de %.2f mm.', [Modulo]));
  // Centralizado e dentro do papel.
  Assert.AreEqual(Comando.Coluna1 - 1,
    FRel.Documento.Configuracao.Colunas - Comando.Coluna2);
  // Nada escrito nas linhas dele.
  for Linha := 0 to FRel.Documento.Paginas[Pagina].Comandos.Count - 1 do
    if FRel.Documento.Paginas[Pagina].Comandos[Linha] is TComandoTexto then
      Assert.IsFalse(InRange(
        TComandoTexto(FRel.Documento.Paginas[Pagina].Comandos[Linha]).Linha,
        Comando.Linha1, Comando.Linha2));
end;

procedure TTestesDANFENFCe.ConferirSemSobreposicao;
var
  Pagina: TPagina;
  I, J: Integer;
  A, B: TComandoTexto;
  InicioA, FimA, InicioB, FimB: Double;
  Textos: TList<TComandoTexto>;
begin
  Textos := TList<TComandoTexto>.Create;
  try
    for Pagina in FRel.Documento.Paginas do
    begin
      Textos.Clear;
      for I := 0 to Pagina.Comandos.Count - 1 do
        if Pagina.Comandos[I] is TComandoTexto then
          Textos.Add(TComandoTexto(Pagina.Comandos[I]));
      for I := 0 to Textos.Count - 2 do
        for J := I + 1 to Textos.Count - 1 do
        begin
          A := Textos[I];
          B := Textos[J];
          if A.Linha <> B.Linha then
            Continue;
          InicioA := ColunaInicial(A, A.Texto, FRel.Documento.Configuracao);
          FimA := InicioA + LarguraEmColunas(A.Texto, A.Estilos, FRel.Documento.Configuracao);
          InicioB := ColunaInicial(B, B.Texto, FRel.Documento.Configuracao);
          FimB := InicioB + LarguraEmColunas(B.Texto, B.Estilos, FRel.Documento.Configuracao);
          Assert.IsFalse((InicioA < FimB - 0.001) and (InicioB < FimA - 0.001),
            Format('Linha %d: "%s" encobre "%s".', [A.Linha, B.Texto, A.Texto]));
        end;
    end;
  finally
    Textos.Free;
  end;
end;

procedure TTestesDANFENFCe.DivisoesNaOrdemDoManual;
begin
  Montar(Exemplo(Normal));
  NaOrdem([
    // I - cabeçalho
    'CNPJ: 00.000.000/0000-00', 'EMPRESA DEMO', 'Logradouro de Exemplo, s/n',
    'Documento Auxiliar da Nota Fiscal de Consumidor', 'Eletrônica',
    // II - itens
    'Código  Descrição', 'Vl Unit', 'Vl Total', 'Pão de queijo',
    // III - totais
    'Qtde. total de itens', 'Valor total R$', 'FORMA PAGAMENTO', 'VALOR PAGO R$', 'Troco R$',
    // IV - chave de acesso
    'Consulte pela Chave de Acesso em', 'https://exemplo.invalid/nfce/consulta',
    '0000 0000 0000 0000 0000 6500 1000 0000 0110 0000 0000',
    // VI - consumidor
    'CONSUMIDOR NÃO IDENTIFICADO',
    // VII - identificação
    'NFC-e nº 000000001 Série 001 30/11/2026 10:00:00',
    'Protocolo de autorização: 000000000000000', 'Data de autorização: 30/11/2026 10:00:03',
    // VIII - mensagem fiscal
    'EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO – SEM VALOR', 'FISCAL',
    // IX - contribuinte
    'Tributos Totais Incidentes', 'Exemplo do Remalina com dados fictícios.']);
  Assert.IsFalse(Tem('CONTINGÊNCIA'));
  Assert.IsFalse(Tem('Via do'));
  Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
  Assert.AreEqual(1, FRel.Documento.Paginas.Count);
  ConferirQR;
end;

procedure TTestesDANFENFCe.ItensComCodigoQuantidadeEValores;
begin
  Montar(Exemplo(Normal));
  NaOrdem(['000001', 'Pão de queijo', '2', 'UN', '5,00', '10,00',
    '000002', 'Café torrado e moído', 'descrição longa', '1', 'PCT', '25,90', '25,90',
    '000003', 'Maçã orgânica', '1,25', 'KG', '8,00', '10,00']);
end;

procedure TTestesDANFENFCe.ValorAPagarSoComAcrescimoOuDesconto;
var
  XML: string;
begin
  Montar(Exemplo(Normal));
  NaOrdem(['Valor total R$', '45,90', 'Desconto R$', '0,90', 'Valor a Pagar R$', '45,00']);

  XML := Trocar(Exemplo(Normal), '<vDesc>0.90</vDesc>', '<vDesc>0.00</vDesc>');
  Montar(Trocar(XML, '<vNF>45.00</vNF>', '<vNF>45.90</vNF>'));
  Assert.IsFalse(Tem('Desconto'));
  Assert.IsFalse(Tem('Valor a Pagar'));
  // Um valor da nota diferente do total, mesmo sem desconto, é mostrado.
  Montar(XML);
  Assert.IsTrue(Tem('Valor a Pagar R$'));
end;

procedure TTestesDANFENFCe.AcrescimosSaoListados;
var
  XML: string;
begin
  XML := Trocar(Exemplo(Normal), '<vSeg>0.00</vSeg>', '<vSeg>1.50</vSeg>');
  XML := Trocar(XML, '<vOutro>0.00</vOutro>', '<vOutro>2.00</vOutro>');
  XML := Trocar(XML, '<vFrete>0.00</vFrete>', '<vFrete>1234.50</vFrete>');
  // Serviços somam ao valor total.
  XML := Trocar(XML, '</ICMSTot>', '</ICMSTot><ISSQNtot><vServ>10.00</vServ></ISSQNtot>');
  Montar(XML);
  NaOrdem(['Valor total R$', '55,90', 'Desconto R$', '0,90', 'Frete R$', '1.234,50',
    'Seguro R$', '1,50', 'Outras despesas R$', '2,00', 'Valor a Pagar R$']);
end;

procedure TTestesDANFENFCe.ConsumidorIdentificado;
begin
  Montar(Exemplo(Contingencia));
  NaOrdem(['CONSUMIDOR CPF: 000.000.000-00', 'Cliente Exemplo', 'Logradouro de Exemplo']);
  Assert.IsFalse(Tem('NÃO IDENTIFICADO'));
  Montar(Trocar(Exemplo(Contingencia), '<CPF>00000000000</CPF>',
    '<CNPJ>12ABC34501DE35</CNPJ>'));
  Assert.IsTrue(Tem('CONSUMIDOR CNPJ: 12.ABC.345/01DE-35'));
  // Só com o nome.
  Montar(Trocar(Exemplo(Contingencia), '<CPF>00000000000</CPF>', ''));
  NaOrdem(['CONSUMIDOR', 'Cliente Exemplo']);
end;

procedure TTestesDANFENFCe.EmitentePessoaFisica;
begin
  Montar(Trocar(Exemplo(Normal), '<CNPJ>00000000000000</CNPJ>', '<CPF>00000000000</CPF>'));
  NaOrdem(['CPF: 000.000.000-00', 'EMPRESA DEMO']);
  Assert.IsFalse(Tem('CNPJ'));
end;

procedure TTestesDANFENFCe.ConsumidorEstrangeiro;
begin
  Montar(Trocar(Exemplo(Contingencia), '<CPF>00000000000</CPF>',
    '<idEstrangeiro>EXEMPLO0001</idEstrangeiro>'));
  Assert.IsTrue(Tem('CONSUMIDOR Id. Estrangeiro: EXEMPLO0001'));
end;

procedure TTestesDANFENFCe.ProducaoNaoTemAvisoDeHomologacao;
var
  XML: string;
begin
  XML := Trocar(Exemplo(Normal), '<tpAmb>2</tpAmb>', '<tpAmb>1</tpAmb>');
  Montar(XML);
  Assert.IsFalse(Tem('HOMOLOGAÇÃO'));
  Assert.IsFalse(Tem('SEM VALOR'));
end;

procedure TTestesDANFENFCe.ContingenciaPendente;
begin
  Montar(Exemplo(Contingencia));
  // Abaixo do cabeçalho e abaixo da identificação.
  Assert.AreEqual(2, Quantos('EMITIDA EM CONTINGÊNCIA'));
  Assert.AreEqual(2, Quantos('Pendente de autorização'));
  NaOrdem(['Eletrônica', 'EMITIDA EM CONTINGÊNCIA', 'Pendente de autorização', 'Código',
    'Consulte pela Chave', 'NFC-e nº 000000002', 'Via do Consumidor',
    'HOMOLOGAÇÃO', 'EMITIDA EM CONTINGÊNCIA', 'Pendente de autorização', 'Tributos']);
  Assert.IsFalse(Tem('Protocolo'));
  Assert.IsFalse(Tem('Data de autorização'));
  Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
  ConferirQR;
end;

procedure TTestesDANFENFCe.ViaDoEstabelecimento;
begin
  FDanfe.Via := viaEstabelecimento;
  Montar(Exemplo(Contingencia));
  Assert.IsTrue(Tem('Via do Estabelecimento'));
  Assert.IsFalse(Tem('Via do Consumidor'));
  // Na emissão normal não há vias.
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('Via do'));
end;

procedure TTestesDANFENFCe.ContingenciaSempreTemOsItens;
begin
  FDanfe.ImprimirItens := False;
  Montar(Exemplo(Contingencia));
  Assert.IsTrue(Tem('Pão de queijo'));
  Assert.AreEqual(1, FRel.Avisos.Count, FRel.Avisos.Text);
end;

procedure TTestesDANFENFCe.ContingenciaJaAutorizada;
var
  XML: string;
begin
  XML := Trocar(Exemplo(Normal), '<tpEmis>1</tpEmis>', '<tpEmis>9</tpEmis>');
  Montar(XML);
  Assert.AreEqual(2, Quantos('EMITIDA EM CONTINGÊNCIA'));
  Assert.IsFalse(Tem('Pendente'));
  Assert.IsTrue(Tem('Protocolo de autorização: 000000000000000'));
end;

procedure TTestesDANFENFCe.ResumidoSemOsItens;
var
  Completo: Integer;
begin
  Montar(Exemplo(Normal));
  Completo := FRel.Documento.Configuracao.Linhas;
  FDanfe.ImprimirItens := False;
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('Pão de queijo'));
  Assert.IsFalse(Tem('Vl Unit'));
  Assert.IsTrue(Tem('Qtde. total de itens'));
  Assert.IsTrue(FRel.Documento.Configuracao.Linhas < Completo);
  Assert.AreEqual(0, FRel.Avisos.Count);
end;

procedure TTestesDANFENFCe.TributosPodemFicarDeFora;
begin
  FDanfe.ImprimirTributos := False;
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('Tributos'));
  FDanfe.ImprimirTributos := True;
  Montar(Trocar(Exemplo(Normal), '<vTotTrib>6.00</vTotTrib>', ''));
  Assert.IsFalse(Tem('Tributos'));
end;

procedure TTestesDANFENFCe.HorarioDaAutorizacaoNoFusoDoEmitente;
begin
  Montar(Trocar(Exemplo(Normal), '2026-11-30T10:00:03-03:00', '2026-11-30T13:00:03+00:00'));
  Assert.IsTrue(Tem('Data de autorização: 30/11/2026 10:00:03'));
  Montar(Trocar(Exemplo(Normal), '2026-11-30T10:00:00-03:00', '2026-11-30T09:00:00-04:00'));
  Assert.IsTrue(Tem('30/11/2026 09:00:00'));
  Assert.IsTrue(Tem('Data de autorização: 30/11/2026 09:00:03'));
end;

procedure TTestesDANFENFCe.NomesDosPagamentos;
var
  Pagamento: TPagamentoNFCe;

  function Nome(const ACodigo, ADescricao: string): string;
  begin
    Pagamento.Codigo := ACodigo;
    Pagamento.Descricao := ADescricao;
    Result := DescricaoDoPagamento(Pagamento);
  end;

begin
  Assert.AreEqual('Dinheiro', Nome('01', ''));
  Assert.AreEqual('Cartão de Crédito', Nome('03', 'outro texto'));
  Assert.AreEqual('Pagamento Instantâneo (PIX) - Dinâmico', Nome('17', ''));
  Assert.AreEqual('TEF - "Book Transfer"', Nome('24', ''));
  Assert.AreEqual('Pagamento Posterior', Nome('91', ''));
  Assert.AreEqual('Vale de exemplo', Nome('99', 'Vale de exemplo'));
  Assert.AreEqual('Outros', Nome('99', ''));
  Assert.AreEqual('Forma de pagamento 88', Nome('88', ''));
  // Um nome longo ocupa mais de uma linha, com o valor na primeira.
  Montar(Trocar(Exemplo(Normal), '<tPag>01</tPag>', '<tPag>22</tPag>'));
  NaOrdem(['Pagamento Eletrônico não Informado', '50,00', 'sistema emissor']);
  Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
end;

procedure TTestesDANFENFCe.TotalComReformaEAvisado;
begin
  Montar(Trocar(Exemplo(Normal), '</ICMSTot>', '</ICMSTot><vNFTot>45.00</vNFTot>'));
  Assert.AreEqual(0, FRel.Avisos.Count);
  Montar(Trocar(Exemplo(Normal), '</ICMSTot>', '</ICMSTot><vNFTot>46.00</vNFTot>'));
  Assert.AreEqual(1, FRel.Avisos.Count);
  Assert.IsFalse(Tem('46,00'));
end;

procedure TTestesDANFENFCe.QRCodeNoTamanhoMinimo;
var
  Tamanho, Pagina: Integer;
  Dados: string;
begin
  // Textos de vários tamanhos, até perto do máximo que o XML aceita.
  for Tamanho in TArray<Integer>.Create(0, 40, 150, 400, 880) do
  begin
    Dados := 'https://exemplo.invalid/nfce/qrcode?p=' + StringOfChar('1', Tamanho);
    Montar(Trocar(Exemplo(Normal),
      'https://exemplo.invalid/nfce/qrcode?p=' + StringOfChar('0', 20) +
      '65001000000001' + '1000000000|3|2', Dados));
    Assert.AreEqual(Dados, QR(Pagina).Dados);
    Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
    ConferirQR;
  end;
end;

procedure TTestesDANFENFCe.LargurasDe32A64Colunas;
var
  Colunas: Integer;
  Emissao: Boolean;
  Comando: TComando;
  Texto: TComandoTexto;
  Inicio, Largura: Double;
begin
  for Colunas in TArray<Integer>.Create(32, 33, 40, 42, 48, 57, 64) do
    for Emissao in TArray<Boolean>.Create(Normal, Contingencia) do
    begin
      FDanfe.Colunas := Colunas;
      Montar(Exemplo(Emissao));
      Assert.AreEqual(Colunas, FRel.Documento.Configuracao.Colunas);
      Assert.AreEqual(0, FRel.Avisos.Count, Format('%d colunas: %s', [Colunas,
        FRel.Avisos.Text]));
      // Nenhum texto sai do papel nem encobre outro da mesma linha.
      for Comando in FRel.Documento.Paginas[0].Comandos do
        if Comando is TComandoTexto then
        begin
          Texto := TComandoTexto(Comando);
          Inicio := ColunaInicial(Texto, Texto.Texto, FRel.Documento.Configuracao);
          Largura := LarguraEmColunas(Texto.Texto, Texto.Estilos,
            FRel.Documento.Configuracao);
          Assert.IsTrue((Inicio >= 0.999) and (Inicio + Largura <= Colunas + 1.001),
            Format('%d colunas: %s', [Colunas, Texto.Texto]));
        end;
      ConferirSemSobreposicao;
      ConferirQR;
    end;
end;

procedure TTestesDANFENFCe.ColunasInvalidasGeramErro;
var
  Colunas: Integer;
begin
  for Colunas in TArray<Integer>.Create(0, 31, 65) do
  begin
    FDanfe.Colunas := Colunas;
    Assert.WillRaise(
      procedure
      begin
        Montar(Exemplo(Normal));
      end, ERemalina);
  end;
  FDanfe.Colunas := 48;
  Assert.WillRaise(
    procedure
    begin
      FDanfe.Montar(Default(TNFCe), FRel);
    end, ERemalina);
end;

procedure TTestesDANFENFCe.NumerosECodigosLongosNaoSaoCortados;
var
  XML, Codigo: string;
  Colunas: Integer;
begin
  Codigo := 'CODIGO-LONGO-DE-EXEMPLO-0000000000000000000000000000000001';
  XML := Trocar(Exemplo(Normal), '<cProd>000001</cProd>', '<cProd>' + Codigo + '</cProd>');
  XML := Trocar(XML, '<qCom>2.0000</qCom>', '<qCom>12345678901.2345</qCom>');
  XML := Trocar(XML, '<vUnCom>5.0000000000</vUnCom>',
    '<vUnCom>12345678901.1234567891</vUnCom>');
  XML := Trocar(XML, '<vProd>10.00</vProd><cEANTrib>', '<vProd>9999999999999.99</vProd><cEANTrib>');
  for Colunas in TArray<Integer>.Create(32, 48) do
  begin
    FDanfe.Colunas := Colunas;
    Montar(XML);
    Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
    Assert.IsTrue(Textos.Replace(#10, '').Contains(Copy(Codigo, 1, 30)));
    Assert.IsTrue(Tem('12.345.678.901,2345'));
    Assert.IsTrue(Tem('12.345.678.901,1234567891'));
    Assert.IsTrue(Tem('9.999.999.999.999,99'));
    ConferirSemSobreposicao;
  end;
end;

procedure TTestesDANFENFCe.MarcasDePaginaDoXMLNaoSaoTrocadas;
begin
  Montar(Trocar(Exemplo(Normal), 'Pão de queijo', 'Item {pagina} de {paginas}'));
  Assert.IsTrue(Tem('Item (pagina) de (paginas)'));
end;

procedure TTestesDANFENFCe.NotaMuitoLongaContinuaEmOutraPagina;
var
  XML, Item: string;
  Inicio, Fim, I, Pagina: Integer;
  Muitos: TStringBuilder;
  Fluxo: TMemoryStream;
  Comando: TComandoQR;
begin
  XML := Exemplo(Normal);
  Inicio := Pos('<det nItem="1">', XML);
  Fim := Pos('<det nItem="2">', XML);
  Item := Copy(XML, Inicio, Fim - Inicio);
  Muitos := TStringBuilder.Create;
  try
    for I := 1 to 990 do
      Muitos.Append(Item);
    Insert(Muitos.ToString, XML, Inicio);
  finally
    Muitos.Free;
  end;
  Montar(XML);
  Assert.IsTrue(FRel.Documento.Paginas.Count > 1);
  Assert.IsTrue(FRel.Documento.Configuracao.Linhas <= 1500);
  Assert.AreEqual(0, FRel.Avisos.Count, FRel.Avisos.Text);
  Assert.AreEqual(991, Quantos('Pão de queijo'));
  Comando := QR(Pagina);
  Assert.AreEqual(FRel.Documento.Paginas.Count - 1, Pagina);
  Assert.IsTrue(Comando.Linha2 <= FRel.Documento.Configuracao.Linhas);
  ConferirSemSobreposicao;
  Fluxo := TMemoryStream.Create;
  try
    FRel.SalvarPDF(Fluxo);
    Assert.IsTrue(Fluxo.Size > 0);
  finally
    Fluxo.Free;
  end;
end;

procedure TTestesDANFENFCe.MontarDeNovoSubstituiOConteudo;
begin
  FRel.ConfigurarPagina(10, 80);
  FRel.Iniciar;
  FRel.Texto(1, 1, 'conteúdo anterior');
  Montar(Exemplo(Normal));
  Montar(Exemplo(Normal));
  Assert.IsFalse(Tem('conteúdo anterior'));
  Assert.AreEqual(1, Quantos('EMPRESA DEMO'));
  Assert.AreEqual('DANFE NFC-e 1', FRel.Titulo);
  // O papel tem a altura do conteúdo.
  Assert.IsTrue(FRel.Documento.Configuracao.Linhas < 100);
  // Já sai finalizado.
  Assert.WillRaise(
    procedure
    begin
      FRel.Texto(1, 1, 'depois');
    end, ERemalina);
end;

procedure TTestesDANFENFCe.SaiEmTodasAsSaidas;
var
  Fluxo: TMemoryStream;
begin
  Montar(Exemplo(Contingencia));
  Fluxo := TMemoryStream.Create;
  try
    FRel.SalvarPDF(Fluxo);
    Assert.IsTrue(Fluxo.Size > 0);
    Fluxo.Clear;
    FRel.SalvarHTML(Fluxo);
    Assert.IsTrue(Fluxo.Size > 0);
    Fluxo.Clear;
    FRel.SalvarTXT(Fluxo);
    Assert.IsTrue(Fluxo.Size > 0);
  finally
    Fluxo.Free;
  end;
end;

procedure TTestesDANFENFCe.TermicaDe80E58mmSemAvisos;
var
  Gerador: TGeradorESCPOS;
  Emissao: Boolean;
  Pontos, Pagina: Integer;
  Bytes, Dados: TBytes;
  Modo: TModoDosCodigos;
begin
  Gerador := TGeradorESCPOS.Create;
  try
    for Pontos in TArray<Integer>.Create(576, 384) do
      for Emissao in TArray<Boolean>.Create(Normal, Contingencia) do
        for Modo := Low(TModoDosCodigos) to High(TModoDosCodigos) do
        begin
          if Pontos = 576 then
            FDanfe.Colunas := 48
          else
            FDanfe.Colunas := 32;
          Montar(Exemplo(Emissao));
          Gerador.LarguraEmPontos := Pontos;
          Gerador.Codigos := Modo;
          Bytes := Gerador.Gerar(FRel.Documento);
          Assert.AreEqual(0, Gerador.Avisos.Count,
            Format('%d pontos: %s', [Pontos, Gerador.Avisos.Text]));
          Dados := TEncoding.UTF8.GetBytes(QR(Pagina).Dados);
          if Modo = mcDaImpressora then
            // Os dados vão ao comando do QR Code da impressora como vieram no XML.
            Assert.IsTrue(Procurar(Bytes, Dados) > 0)
          else
            Assert.IsTrue(Procurar(Bytes, LerHexa('1D 76 30 00')) > 0);
        end;
  finally
    Gerador.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesDFe);
  TDUnitX.RegisterTestFixture(TTestesLeituraDaNFCe);
  TDUnitX.RegisterTestFixture(TTestesDANFENFCe);

end.
