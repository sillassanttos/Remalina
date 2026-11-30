/// Leitura do XML de uma NFC-e (modelo 65, leiaute 4.00), só com o que o DANFE imprime.
///
/// A leitura confere se o documento pode ser impresso: emissão normal precisa do protocolo de
/// autorização; sem protocolo, só a contingência offline. Assinatura, regras fiscais e a
/// situação atual da nota (um cancelamento posterior, por exemplo) NÃO são conferidos.
unit Remalina.NFCe;

interface

uses
  System.SysUtils, System.IOUtils,
  Xml.XMLIntf,
  Remalina.Tipos, Remalina.DFe;

type
  TTipoDeIdentificacao = (tiNenhum, tiCNPJ, tiCPF, tiEstrangeiro);

  /// Emitente ou consumidor. Os campos vêm como no XML, sem formatação.
  TParticipanteNFCe = record
    Tipo: TTipoDeIdentificacao;
    Identificacao: string;
    Nome: string;
    Logradouro: string;
    Numero: string;
    Complemento: string;
    Bairro: string;
    Municipio: string;
    UF: string;
    CEP: string;
    /// O endereço em uma linha, sem o país; vazio se o XML não tiver endereço.
    function Endereco: string;
  end;

  /// Os números vêm como no XML ("10.00"); use FormatarDecimalDFe para mostrá-los.
  TItemNFCe = record
    Codigo: string;
    Descricao: string;
    Quantidade: string;
    Unidade: string;
    ValorUnitario: string;
    ValorTotal: string;
  end;

  TPagamentoNFCe = record
    /// Código de dois dígitos (tPag).
    Codigo: string;
    /// Descrição informada pelo emitente (xPag); pode ser vazia.
    Descricao: string;
    Valor: string;
  end;

  TNFCe = record
    /// Chave de acesso, 44 caracteres.
    Chave: string;
    Numero: string;
    Serie: string;
    Homologacao: Boolean;
    /// Emitida em contingência offline.
    Contingencia: Boolean;
    Emissao: TDataHoraDFe;

    Emitente: TParticipanteNFCe;
    TemConsumidor: Boolean;
    Consumidor: TParticipanteNFCe;
    Itens: TArray<TItemNFCe>;

    ValorDosProdutos: string;
    /// Vazios quando o XML não os informa.
    ValorDosServicos: string;
    Desconto: string;
    Frete: string;
    Seguro: string;
    OutrasDespesas: string;
    ValorDaNota: string;
    /// Total com IBS, CBS e IS (vNFTot), quando informado.
    ValorTotalComReforma: string;
    TributosTotais: string;
    Pagamentos: TArray<TPagamentoNFCe>;
    Troco: string;

    InformacoesDoFisco: string;
    InformacoesComplementares: string;
    QRCode: string;
    EnderecoDeConsulta: string;

    /// Falso só na contingência ainda não autorizada; os campos seguintes ficam vazios.
    Autorizada: Boolean;
    Protocolo: string;
    Autorizacao: TDataHoraDFe;
    MensagensDaSefaz: TArray<string>;
  end;

/// Lê o XML autorizado (nfeProc) ou, na contingência offline, a NFC-e assinada sem
/// protocolo. Gera ERemalina se o documento não puder ser impresso.
function LerNFCe(const AXML: string): TNFCe; overload;
/// O conteúdo de um arquivo em UTF-8.
function LerNFCe(const ADados: TBytes): TNFCe; overload;
function LerNFCeDeArquivo(const AArquivo: string): TNFCe;

implementation

const
  Normal = '1';
  ContingenciaEPEC = '4';
  ContingenciaOffline = '9';

function TParticipanteNFCe.Endereco: string;
var
  Partes: TStringBuilder;

  procedure Juntar(const AAntes, ATexto: string);
  begin
    if ATexto = '' then
      Exit;
    if Partes.Length > 0 then
      Partes.Append(AAntes);
    Partes.Append(ATexto);
  end;

begin
  Partes := TStringBuilder.Create;
  try
    Juntar(', ', Logradouro);
    Juntar(', ', Numero);
    Juntar(', ', Complemento);
    Juntar(', ', Bairro);
    Juntar(', ', Municipio);
    Juntar(' - ', UF);
    if CEP <> '' then
      Juntar(', ', 'CEP ' + FormatarCEP(CEP));
    Result := Partes.ToString;
  finally
    Partes.Free;
  end;
end;

// Um número que existe precisa ser válido já na leitura.
function Numero(const ANo: IXMLNode; const ACaminho: string): string;
begin
  Result := TextoDFe(ANo, ACaminho);
  if Result <> '' then
    ValorDFe(Result);
end;

function NumeroObrigatorio(const ANo: IXMLNode; const ACaminho: string): string;
begin
  Result := CampoDFe(ANo, ACaminho);
  ValorDFe(Result);
end;

procedure LerEndereco(const ANo: IXMLNode; var AParticipante: TParticipanteNFCe);
begin
  AParticipante.Logradouro := TextoDFe(ANo, 'xLgr');
  AParticipante.Numero := TextoDFe(ANo, 'nro');
  AParticipante.Complemento := TextoDFe(ANo, 'xCpl');
  AParticipante.Bairro := TextoDFe(ANo, 'xBairro');
  AParticipante.Municipio := TextoDFe(ANo, 'xMun');
  AParticipante.UF := TextoDFe(ANo, 'UF');
  AParticipante.CEP := TextoDFe(ANo, 'CEP');
end;

procedure LerIdentificacao(const ANo: IXMLNode; var AParticipante: TParticipanteNFCe);
begin
  AParticipante.Tipo := tiNenhum;
  if ElementoDFe(ANo, 'CNPJ') <> nil then
  begin
    AParticipante.Tipo := tiCNPJ;
    AParticipante.Identificacao := TextoDFe(ANo, 'CNPJ');
  end
  else if ElementoDFe(ANo, 'CPF') <> nil then
  begin
    AParticipante.Tipo := tiCPF;
    AParticipante.Identificacao := TextoDFe(ANo, 'CPF');
  end
  else if ElementoDFe(ANo, 'idEstrangeiro') <> nil then
  begin
    // O campo pode vir vazio: estrangeiro sem documento informado.
    AParticipante.Tipo := tiEstrangeiro;
    AParticipante.Identificacao := TextoDFe(ANo, 'idEstrangeiro');
  end;
  AParticipante.Nome := TextoDFe(ANo, 'xNome');
end;

function LerChave(const AInformacoes: IXMLNode): string;
var
  Id: string;
  I: Integer;
  Valida: Boolean;
begin
  Id := '';
  if AInformacoes.HasAttribute('Id') then
    Id := Trim(AInformacoes.Attributes['Id']);
  Result := Copy(Id, 4, MaxInt);
  Valida := Id.StartsWith('NFe') and (Length(Result) = 44);
  if Valida then
    for I := 1 to Length(Result) do
      if not CharInSet(Result[I], ['0'..'9', 'A'..'Z']) then
        Valida := False;
  if not Valida then
    raise ERemalina.Create('A chave de acesso (atributo "Id" de infNFe) está ausente ou inválida.');
end;

procedure LerItens(const AInformacoes: IXMLNode; var ANota: TNFCe);
var
  Detalhes: TArray<IXMLNode>;
  Produto: IXMLNode;
  I: Integer;
begin
  Detalhes := ElementosDFe(AInformacoes, 'det');
  if Length(Detalhes) = 0 then
    raise ERemalina.Create('A NFC-e não tem itens (det).');
  SetLength(ANota.Itens, Length(Detalhes));
  for I := 0 to High(Detalhes) do
  begin
    Produto := ElementoDFe(Detalhes[I], 'prod');
    if Produto = nil then
      raise ERemalina.CreateFmt('O item %d não tem o grupo "prod".', [I + 1]);
    ANota.Itens[I].Codigo := CampoDFe(Produto, 'cProd');
    ANota.Itens[I].Descricao := CampoDFe(Produto, 'xProd');
    ANota.Itens[I].Unidade := CampoDFe(Produto, 'uCom');
    ANota.Itens[I].Quantidade := NumeroObrigatorio(Produto, 'qCom');
    ANota.Itens[I].ValorUnitario := NumeroObrigatorio(Produto, 'vUnCom');
    ANota.Itens[I].ValorTotal := NumeroObrigatorio(Produto, 'vProd');
  end;
end;

procedure LerTotais(const AInformacoes: IXMLNode; var ANota: TNFCe);
var
  Total, ICMS: IXMLNode;
begin
  Total := ElementoDFe(AInformacoes, 'total');
  ICMS := ElementoDFe(Total, 'ICMSTot');
  if ICMS = nil then
    raise ERemalina.Create('A NFC-e não tem os totais (total/ICMSTot).');
  ANota.ValorDosProdutos := NumeroObrigatorio(ICMS, 'vProd');
  ANota.ValorDaNota := NumeroObrigatorio(ICMS, 'vNF');
  ANota.Desconto := Numero(ICMS, 'vDesc');
  ANota.Frete := Numero(ICMS, 'vFrete');
  ANota.Seguro := Numero(ICMS, 'vSeg');
  ANota.OutrasDespesas := Numero(ICMS, 'vOutro');
  ANota.TributosTotais := Numero(ICMS, 'vTotTrib');
  ANota.ValorDosServicos := Numero(Total, 'ISSQNtot/vServ');
  ANota.ValorTotalComReforma := Numero(Total, 'vNFTot');
end;

procedure LerPagamentos(const AInformacoes: IXMLNode; var ANota: TNFCe);
var
  Grupo: IXMLNode;
  Detalhes: TArray<IXMLNode>;
  I: Integer;
begin
  Grupo := ElementoDFe(AInformacoes, 'pag');
  Detalhes := ElementosDFe(Grupo, 'detPag');
  if Length(Detalhes) = 0 then
    raise ERemalina.Create('A NFC-e não tem formas de pagamento (pag/detPag).');
  SetLength(ANota.Pagamentos, Length(Detalhes));
  for I := 0 to High(Detalhes) do
  begin
    ANota.Pagamentos[I].Codigo := CampoDFe(Detalhes[I], 'tPag');
    ANota.Pagamentos[I].Descricao := TextoDFe(Detalhes[I], 'xPag');
    ANota.Pagamentos[I].Valor := NumeroObrigatorio(Detalhes[I], 'vPag');
  end;
  ANota.Troco := Numero(Grupo, 'vTroco');
end;

procedure LerProtocolo(const AProtocolo: IXMLNode; var ANota: TNFCe);
var
  Informacoes: IXMLNode;
  Mensagens: TArray<IXMLNode>;
  Status, Ambiente: string;
  I: Integer;
begin
  Informacoes := ElementoDFe(AProtocolo, 'infProt');
  if Informacoes = nil then
    raise ERemalina.Create('O protocolo não tem o grupo "infProt".');
  // 100: autorizado o uso. 150: autorizado fora de prazo.
  Status := CampoDFe(Informacoes, 'cStat');
  if (Status <> '100') and (Status <> '150') then
    raise ERemalina.CreateFmt('A NFC-e não está autorizada: situação %s (%s).',
      [Status, TextoDFe(Informacoes, 'xMotivo')]);
  if CampoDFe(Informacoes, 'chNFe') <> ANota.Chave then
    raise ERemalina.Create('O protocolo é de outra chave de acesso.');
  Ambiente := CampoDFe(Informacoes, 'tpAmb');
  if (Ambiente = '2') <> ANota.Homologacao then
    raise ERemalina.Create('O protocolo é de outro ambiente (tpAmb).');

  ANota.Autorizada := True;
  ANota.Protocolo := CampoDFe(Informacoes, 'nProt');
  ANota.Autorizacao := LerDataHoraDFe(CampoDFe(Informacoes, 'dhRecbto'));

  Mensagens := ElementosDFe(Informacoes, 'xMsg');
  SetLength(ANota.MensagensDaSefaz, Length(Mensagens));
  for I := 0 to High(Mensagens) do
    ANota.MensagensDaSefaz[I] := TextoDFe(Mensagens[I], '');
end;

function LerNFCe(const AXML: string): TNFCe;
var
  Documento: IXMLDocument;
  Raiz, NFe, Protocolo, Informacoes, Identificacao, Emitente, Destinatario: IXMLNode;
  Modelo, Ambiente, Emissao: string;
begin
  Documento := CarregarXMLDFe(AXML);
  Raiz := Documento.DocumentElement;
  Protocolo := nil;
  if NomeDFe(Raiz) = 'nfeProc' then
  begin
    NFe := ElementoDFe(Raiz, 'NFe');
    Protocolo := ElementoDFe(Raiz, 'protNFe');
  end
  else if NomeDFe(Raiz) = 'NFe' then
    NFe := Raiz
  else
    NFe := nil;
  Informacoes := ElementoDFe(NFe, 'infNFe');
  if Informacoes = nil then
    raise ERemalina.Create('O XML não é de uma NFC-e (esperado "nfeProc" ou "NFe").');
  if not (Informacoes.HasAttribute('versao') and (Informacoes.Attributes['versao'] = '4.00')) then
    raise ERemalina.Create('Só o leiaute 4.00 da NFC-e é atendido.');

  Result := Default(TNFCe);
  Identificacao := ElementoDFe(Informacoes, 'ide');
  Modelo := CampoDFe(Identificacao, 'mod');
  if Modelo <> '65' then
    raise ERemalina.CreateFmt('O documento é do modelo %s, e não uma NFC-e (65).', [Modelo]);
  Result.Chave := LerChave(Informacoes);
  Result.Numero := CampoDFe(Identificacao, 'nNF');
  Result.Serie := CampoDFe(Identificacao, 'serie');
  Ambiente := CampoDFe(Identificacao, 'tpAmb');
  if (Ambiente <> '1') and (Ambiente <> '2') then
    raise ERemalina.CreateFmt('Ambiente (tpAmb) desconhecido: %s.', [Ambiente]);
  Result.Homologacao := Ambiente = '2';
  Emissao := CampoDFe(Identificacao, 'tpEmis');
  if Emissao = ContingenciaEPEC then
    raise ERemalina.Create('A contingência EPEC (tpEmis 4) não é atendida.');
  if (Emissao <> Normal) and (Emissao <> ContingenciaOffline) then
    raise ERemalina.CreateFmt('Tipo de emissão (tpEmis) não atendido na NFC-e: %s.', [Emissao]);
  Result.Contingencia := Emissao = ContingenciaOffline;
  Result.Emissao := LerDataHoraDFe(CampoDFe(Identificacao, 'dhEmi'));

  Emitente := ElementoDFe(Informacoes, 'emit');
  LerIdentificacao(Emitente, Result.Emitente);
  if not (Result.Emitente.Tipo in [tiCNPJ, tiCPF]) or (Result.Emitente.Identificacao = '') then
    raise ERemalina.Create('O XML não tem o CNPJ ou o CPF do emitente.');
  Result.Emitente.Nome := CampoDFe(Emitente, 'xNome');
  if ElementoDFe(Emitente, 'enderEmit') = nil then
    raise ERemalina.Create('O XML não tem o endereço do emitente (enderEmit).');
  LerEndereco(ElementoDFe(Emitente, 'enderEmit'), Result.Emitente);

  Destinatario := ElementoDFe(Informacoes, 'dest');
  Result.TemConsumidor := Destinatario <> nil;
  if Result.TemConsumidor then
  begin
    LerIdentificacao(Destinatario, Result.Consumidor);
    LerEndereco(ElementoDFe(Destinatario, 'enderDest'), Result.Consumidor);
  end;

  LerItens(Informacoes, Result);
  LerTotais(Informacoes, Result);
  LerPagamentos(Informacoes, Result);
  Result.InformacoesDoFisco := TextoDFe(Informacoes, 'infAdic/infAdFisco');
  Result.InformacoesComplementares := TextoDFe(Informacoes, 'infAdic/infCpl');

  Result.QRCode := TextoDFe(NFe, 'infNFeSupl/qrCode');
  Result.EnderecoDeConsulta := TextoDFe(NFe, 'infNFeSupl/urlChave');
  if (Result.QRCode = '') or (Result.EnderecoDeConsulta = '') then
    raise ERemalina.Create('O XML não tem o QR Code e o endereço de consulta (infNFeSupl).');

  if Protocolo <> nil then
    LerProtocolo(Protocolo, Result)
  else if not Result.Contingencia then
    raise ERemalina.Create('O XML não tem o protocolo de autorização (protNFe). Sem ele, só a ' +
      'NFC-e em contingência offline pode ser impressa.');
end;

function LerNFCe(const ADados: TBytes): TNFCe;
begin
  Result := LerNFCe(DecodificarXMLDFe(ADados));
end;

function LerNFCeDeArquivo(const AArquivo: string): TNFCe;
begin
  if not FileExists(AArquivo) then
    raise ERemalina.CreateFmt('XML não encontrado: "%s".', [AArquivo]);
  Result := LerNFCe(TFile.ReadAllBytes(AArquivo));
end;

end.
