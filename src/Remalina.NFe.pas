/// Leitura do XML de uma NF-e (modelo 55, leiaute 4.00), só com o que o DANFE imprime.
///
/// A leitura confere se o documento pode ser impresso: é preciso o protocolo de autorização,
/// menos na contingência com formulário de segurança (FS e FS-DA) e na EPEC. Assinatura,
/// regras fiscais e a situação atual da nota (um cancelamento posterior, por exemplo) NÃO são
/// conferidos.
unit Remalina.NFe;

interface

uses
  System.SysUtils, System.IOUtils,
  Xml.XMLIntf,
  Remalina.Tipos, Remalina.DFe;

type
  /// Forma de emissão (tpEmis).
  TEmissaoNFe = (emNormal, emContingenciaFS, emContingenciaEPEC, emContingenciaFSDA,
    emContingenciaSVCAN, emContingenciaSVCRS);

  /// Emitente, destinatário ou transportador. Os campos vêm como no XML, sem formatação.
  TParticipanteNFe = record
    Tipo: TTipoDeIdentificacao;
    Identificacao: string;
    Nome: string;
    InscricaoEstadual: string;
    Logradouro: string;
    Numero: string;
    Complemento: string;
    Bairro: string;
    CodigoDoMunicipio: string;
    Municipio: string;
    UF: string;
    CEP: string;
    Fone: string;
  end;

  /// Os números vêm como no XML ("10.00"); use FormatarDecimalDFe para mostrá-los. Fica
  /// vazio o que o XML não informa.
  TItemNFe = record
    Codigo: string;
    Descricao: string;
    NCM: string;
    CFOP: string;
    Unidade: string;
    Quantidade: string;
    ValorUnitario: string;
    ValorTotal: string;
    UnidadeTributavel: string;
    QuantidadeTributavel: string;
    ValorUnitarioTributavel: string;
    Desconto: string;
    InformacoesAdicionais: string;

    /// Origem da mercadoria e CST ou CSOSN do ICMS.
    Origem: string;
    CST: string;
    CSOSN: string;
    BaseDoICMS: string;
    AliquotaDoICMS: string;
    ValorDoICMS: string;
    BaseDoIPI: string;
    AliquotaDoIPI: string;
    ValorDoIPI: string;

    ClassificacaoTributaria: string;
    BaseDoIBSCBS: string;
    /// As alíquotas efetivas, quando há redução (grupo gRed); senão, as vigentes.
    AliquotaDoIBSUF: string;
    AliquotaDoIBSMunicipio: string;
    AliquotaDaCBS: string;
    ValorDoIBSUF: string;
    ValorDoIBSMunicipio: string;
    ValorDaCBS: string;
    BaseDoIS: string;
    AliquotaDoIS: string;
    ValorDoIS: string;
  end;

  /// Os totais, como no XML. Fica vazio o que o XML não informa.
  TTotaisNFe = record
    BaseDoICMS: string;
    ValorDoICMS: string;
    BaseDoICMSST: string;
    ValorDoICMSST: string;
    ValorDoFCP: string;
    ValorDoFCPST: string;
    ValorDoDIFALNoDestino: string;
    ValorDoFCPNoDestino: string;
    BaseDoICMSMonofasico: string;
    ValorDoICMSMonofasico: string;
    BaseDoICMSMonofasicoPorRetencao: string;
    ValorDoICMSMonofasicoPorRetencao: string;
    ValorDosProdutos: string;
    Frete: string;
    Seguro: string;
    Desconto: string;
    OutrasDespesas: string;
    ValorDoIPI: string;
    ValorDaNota: string;

    ValorDaCBS: string;
    ValorDoIBSUF: string;
    ValorDoIBSMunicipio: string;
    ValorDoIS: string;
    ValorDoIBSMonofasico: string;
    ValorDaCBSMonofasica: string;
    ValorDoIBSMonofasicoPorRetencao: string;
    ValorDaCBSMonofasicaPorRetencao: string;
    /// Total com IBS, CBS e IS (vNFTot).
    ValorTotalComReforma: string;

    TemISSQN: Boolean;
    ValorDosServicos: string;
    BaseDoISSQN: string;
    ValorDoISSQN: string;
  end;

  TVolumeNFe = record
    Quantidade: string;
    Especie: string;
    Marca: string;
    Numeracao: string;
    PesoBruto: string;
    PesoLiquido: string;
  end;

  TTransporteNFe = record
    /// modFrete: 0, 1, 2, 3, 4 ou 9.
    Modalidade: string;
    TemTransportador: Boolean;
    Transportador: TParticipanteNFe;
    CodigoANTT: string;
    Placa: string;
    UFDaPlaca: string;
    Volumes: TArray<TVolumeNFe>;
  end;

  TDuplicataNFe = record
    Numero: string;
    /// "AAAA-MM-DD".
    Vencimento: string;
    Valor: string;
  end;

  TCobrancaNFe = record
    TemFatura: Boolean;
    NumeroDaFatura: string;
    ValorOriginal: string;
    Desconto: string;
    ValorLiquido: string;
    Duplicatas: TArray<TDuplicataNFe>;
  end;

  TPagamentoNFe = record
    /// tPag: código de dois dígitos (01 a 99).
    Codigo: string;
    /// xPag: só vem quando tPag é 99.
    Descricao: string;
    /// vPag.
    Valor: string;
  end;

  TNFe = record
    /// Chave de acesso, 44 caracteres.
    Chave: string;
    Numero: string;
    Serie: string;
    NaturezaDaOperacao: string;
    /// tpNF: "0" entrada, "1" saída.
    TipoDeOperacao: string;
    /// tpImp: o formato do DANFE pedido pelo emitente.
    FormatoDoDANFE: string;
    Homologacao: Boolean;
    TipoDeEmissao: TEmissaoNFe;
    Emissao: TDataHoraDFe;
    TemSaida: Boolean;
    /// Data e hora da saída ou da entrada (dhSaiEnt).
    Saida: TDataHoraDFe;
    /// Preenchidos na contingência.
    TemEntradaEmContingencia: Boolean;
    EntradaEmContingencia: TDataHoraDFe;
    JustificativaDaContingencia: string;

    Emitente: TParticipanteNFe;
    InscricaoEstadualDoST: string;
    InscricaoMunicipal: string;
    /// CRT: de "1" a "4".
    RegimeTributario: string;
    TemDestinatario: Boolean;
    Destinatario: TParticipanteNFe;
    TemLocalDeRetirada: Boolean;
    TemLocalDeEntrega: Boolean;

    Itens: TArray<TItemNFe>;
    Totais: TTotaisNFe;
    Transporte: TTransporteNFe;
    Cobranca: TCobrancaNFe;
    /// Formas de pagamento (pag/detPag). Sem o grupo, a lista fica vazia.
    Pagamentos: TArray<TPagamentoNFe>;
    /// vTroco; vazio quando o XML não informa.
    Troco: string;
    /// infNFeSupl/urlChave: endereço de consulta pela chave (ZX-03 da NT 2026.003).
    UrlDeConsulta: string;

    InformacoesDoFisco: string;
    InformacoesComplementares: string;
    /// Só quando o XML traz o grupo infNFeSupl.
    QRCode: string;

    /// Falso só na contingência ainda não autorizada; os campos seguintes ficam vazios.
    Autorizada: Boolean;
    Protocolo: string;
    Autorizacao: TDataHoraDFe;
    MensagensDaSefaz: TArray<string>;
  end;

/// Lê o XML autorizado (nfeProc) ou, na contingência FS, FS-DA e EPEC, a NF-e assinada sem
/// protocolo. Gera ERemalina se o documento não puder ser impresso.
function LerNFe(const AXML: string): TNFe; overload;
/// O conteúdo de um arquivo em UTF-8.
function LerNFe(const ADados: TBytes): TNFe; overload;
function LerNFeDeArquivo(const AArquivo: string): TNFe;

implementation

function LerEmissao(const ACodigo: string): TEmissaoNFe;
begin
  if ACodigo = '1' then
    Result := emNormal
  else if ACodigo = '2' then
    Result := emContingenciaFS
  else if ACodigo = '4' then
    Result := emContingenciaEPEC
  else if ACodigo = '5' then
    Result := emContingenciaFSDA
  else if ACodigo = '6' then
    Result := emContingenciaSVCAN
  else if ACodigo = '7' then
    Result := emContingenciaSVCRS
  else
    raise ERemalina.CreateFmt('Tipo de emissão (tpEmis) não atendido na NF-e: %s.', [ACodigo]);
end;

procedure LerIdentificacao(const ANo: IXMLNode; var AParticipante: TParticipanteNFe);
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
end;

procedure LerEndereco(const ANo: IXMLNode; var AParticipante: TParticipanteNFe);
begin
  AParticipante.Logradouro := TextoDFe(ANo, 'xLgr');
  AParticipante.Numero := TextoDFe(ANo, 'nro');
  AParticipante.Complemento := TextoDFe(ANo, 'xCpl');
  AParticipante.Bairro := TextoDFe(ANo, 'xBairro');
  AParticipante.CodigoDoMunicipio := TextoDFe(ANo, 'cMun');
  AParticipante.Municipio := TextoDFe(ANo, 'xMun');
  AParticipante.UF := TextoDFe(ANo, 'UF');
  AParticipante.CEP := TextoDFe(ANo, 'CEP');
  AParticipante.Fone := TextoDFe(ANo, 'fone');
end;

// O grupo do ICMS é o único filho de imposto/ICMS: ICMS00, ICMS10, ICMSSN102 etc.
function PrimeiroElemento(const ANo: IXMLNode): IXMLNode;
var
  I: Integer;
begin
  Result := nil;
  if ANo <> nil then
    for I := 0 to ANo.ChildNodes.Count - 1 do
      if ANo.ChildNodes[I].NodeType = ntElement then
        Exit(ANo.ChildNodes[I]);
end;

procedure LerImpostos(const AImposto: IXMLNode; var AItem: TItemNFe);
var
  ICMS, IPI, Tributos, Grupo, Seletivo: IXMLNode;

  // Com redução de alíquota ou compra governamental, o DANFE mostra a alíquota efetiva.
  function Aliquota(const AGrupo, ACampo: string): string;
  begin
    Result := NumeroDFe(Grupo, AGrupo + '/gRed/pAliqEfet');
    if Result = '' then
      Result := NumeroDFe(Grupo, AGrupo + '/' + ACampo);
  end;

begin
  ICMS := PrimeiroElemento(ElementoDFe(AImposto, 'ICMS'));
  AItem.Origem := TextoDFe(ICMS, 'orig');
  AItem.CST := TextoDFe(ICMS, 'CST');
  AItem.CSOSN := TextoDFe(ICMS, 'CSOSN');
  AItem.BaseDoICMS := NumeroDFe(ICMS, 'vBC');
  AItem.AliquotaDoICMS := NumeroDFe(ICMS, 'pICMS');
  AItem.ValorDoICMS := NumeroDFe(ICMS, 'vICMS');

  IPI := ElementoDFe(AImposto, 'IPI/IPITrib');
  AItem.BaseDoIPI := NumeroDFe(IPI, 'vBC');
  AItem.AliquotaDoIPI := NumeroDFe(IPI, 'pIPI');
  AItem.ValorDoIPI := NumeroDFe(IPI, 'vIPI');

  Tributos := ElementoDFe(AImposto, 'IBSCBS');
  AItem.ClassificacaoTributaria := TextoDFe(Tributos, 'cClassTrib');
  Grupo := ElementoDFe(Tributos, 'gIBSCBS');
  AItem.BaseDoIBSCBS := NumeroDFe(Grupo, 'vBC');
  AItem.AliquotaDoIBSUF := Aliquota('gIBSUF', 'pIBSUF');
  AItem.ValorDoIBSUF := NumeroDFe(Grupo, 'gIBSUF/vIBSUF');
  AItem.AliquotaDoIBSMunicipio := Aliquota('gIBSMun', 'pIBSMun');
  AItem.ValorDoIBSMunicipio := NumeroDFe(Grupo, 'gIBSMun/vIBSMun');
  AItem.AliquotaDaCBS := Aliquota('gCBS', 'pCBS');
  AItem.ValorDaCBS := NumeroDFe(Grupo, 'gCBS/vCBS');

  Seletivo := ElementoDFe(AImposto, 'IS');
  AItem.BaseDoIS := NumeroDFe(Seletivo, 'vBCIS');
  AItem.AliquotaDoIS := NumeroDFe(Seletivo, 'pIS');
  AItem.ValorDoIS := NumeroDFe(Seletivo, 'vIS');
end;

procedure LerItens(const AInformacoes: IXMLNode; var ANota: TNFe);
var
  Detalhes: TArray<IXMLNode>;
  Produto: IXMLNode;
  Item: TItemNFe;
  I: Integer;
begin
  Detalhes := ElementosDFe(AInformacoes, 'det');
  if Length(Detalhes) = 0 then
    raise ERemalina.Create('A NF-e não tem itens (det).');
  SetLength(ANota.Itens, Length(Detalhes));
  for I := 0 to High(Detalhes) do
  begin
    Produto := ElementoDFe(Detalhes[I], 'prod');
    if Produto = nil then
      raise ERemalina.CreateFmt('O item %d não tem o grupo "prod".', [I + 1]);
    Item := Default(TItemNFe);
    Item.Codigo := CampoDFe(Produto, 'cProd');
    Item.Descricao := CampoDFe(Produto, 'xProd');
    Item.NCM := TextoDFe(Produto, 'NCM');
    Item.CFOP := CampoDFe(Produto, 'CFOP');
    Item.Unidade := CampoDFe(Produto, 'uCom');
    Item.Quantidade := NumeroObrigatorioDFe(Produto, 'qCom');
    Item.ValorUnitario := NumeroObrigatorioDFe(Produto, 'vUnCom');
    Item.ValorTotal := NumeroObrigatorioDFe(Produto, 'vProd');
    Item.UnidadeTributavel := TextoDFe(Produto, 'uTrib');
    Item.QuantidadeTributavel := NumeroDFe(Produto, 'qTrib');
    Item.ValorUnitarioTributavel := NumeroDFe(Produto, 'vUnTrib');
    Item.Desconto := NumeroDFe(Produto, 'vDesc');
    Item.InformacoesAdicionais := TextoDFe(Detalhes[I], 'infAdProd');
    LerImpostos(ElementoDFe(Detalhes[I], 'imposto'), Item);
    ANota.Itens[I] := Item;
  end;
end;

procedure LerTotais(const AInformacoes: IXMLNode; var ATotais: TTotaisNFe);
var
  Total, ICMS, Tributos, ISSQN: IXMLNode;
begin
  Total := ElementoDFe(AInformacoes, 'total');
  ICMS := ElementoDFe(Total, 'ICMSTot');
  if ICMS = nil then
    raise ERemalina.Create('A NF-e não tem os totais (total/ICMSTot).');
  ATotais.BaseDoICMS := NumeroDFe(ICMS, 'vBC');
  ATotais.ValorDoICMS := NumeroDFe(ICMS, 'vICMS');
  ATotais.BaseDoICMSST := NumeroDFe(ICMS, 'vBCST');
  ATotais.ValorDoICMSST := NumeroDFe(ICMS, 'vST');
  ATotais.ValorDoFCP := NumeroDFe(ICMS, 'vFCP');
  ATotais.ValorDoFCPST := NumeroDFe(ICMS, 'vFCPST');
  ATotais.ValorDoDIFALNoDestino := NumeroDFe(ICMS, 'vICMSUFDest');
  ATotais.ValorDoFCPNoDestino := NumeroDFe(ICMS, 'vFCPUFDest');
  ATotais.BaseDoICMSMonofasico := NumeroDFe(ICMS, 'qBCMono');
  ATotais.ValorDoICMSMonofasico := NumeroDFe(ICMS, 'vICMSMono');
  ATotais.BaseDoICMSMonofasicoPorRetencao := NumeroDFe(ICMS, 'qBCMonoReten');
  ATotais.ValorDoICMSMonofasicoPorRetencao := NumeroDFe(ICMS, 'vICMSMonoReten');
  ATotais.ValorDosProdutos := NumeroObrigatorioDFe(ICMS, 'vProd');
  ATotais.Frete := NumeroDFe(ICMS, 'vFrete');
  ATotais.Seguro := NumeroDFe(ICMS, 'vSeg');
  ATotais.Desconto := NumeroDFe(ICMS, 'vDesc');
  ATotais.OutrasDespesas := NumeroDFe(ICMS, 'vOutro');
  ATotais.ValorDoIPI := NumeroDFe(ICMS, 'vIPI');
  ATotais.ValorDaNota := NumeroObrigatorioDFe(ICMS, 'vNF');

  Tributos := ElementoDFe(Total, 'IBSCBSTot');
  ATotais.ValorDaCBS := NumeroDFe(Tributos, 'gCBS/vCBS');
  ATotais.ValorDoIBSUF := NumeroDFe(Tributos, 'gIBS/gIBSUF/vIBSUF');
  ATotais.ValorDoIBSMunicipio := NumeroDFe(Tributos, 'gIBS/gIBSMun/vIBSMun');
  ATotais.ValorDoIBSMonofasico := NumeroDFe(Tributos, 'gMono/vIBSMono');
  ATotais.ValorDaCBSMonofasica := NumeroDFe(Tributos, 'gMono/vCBSMono');
  ATotais.ValorDoIBSMonofasicoPorRetencao := NumeroDFe(Tributos, 'gMono/vIBSMonoReten');
  ATotais.ValorDaCBSMonofasicaPorRetencao := NumeroDFe(Tributos, 'gMono/vCBSMonoReten');
  ATotais.ValorDoIS := NumeroDFe(Total, 'ISTot/vIS');
  ATotais.ValorTotalComReforma := NumeroDFe(Total, 'vNFTot');

  ISSQN := ElementoDFe(Total, 'ISSQNtot');
  ATotais.TemISSQN := ISSQN <> nil;
  ATotais.ValorDosServicos := NumeroDFe(ISSQN, 'vServ');
  ATotais.BaseDoISSQN := NumeroDFe(ISSQN, 'vBC');
  ATotais.ValorDoISSQN := NumeroDFe(ISSQN, 'vISS');
end;

procedure LerTransporte(const AInformacoes: IXMLNode; var ATransporte: TTransporteNFe);
var
  Grupo, Transportador, Veiculo: IXMLNode;
  Volumes: TArray<IXMLNode>;
  I: Integer;
begin
  Grupo := ElementoDFe(AInformacoes, 'transp');
  ATransporte.Modalidade := TextoDFe(Grupo, 'modFrete');

  Transportador := ElementoDFe(Grupo, 'transporta');
  ATransporte.TemTransportador := Transportador <> nil;
  if ATransporte.TemTransportador then
  begin
    LerIdentificacao(Transportador, ATransporte.Transportador);
    ATransporte.Transportador.Nome := TextoDFe(Transportador, 'xNome');
    ATransporte.Transportador.InscricaoEstadual := TextoDFe(Transportador, 'IE');
    ATransporte.Transportador.Logradouro := TextoDFe(Transportador, 'xEnder');
    ATransporte.Transportador.Municipio := TextoDFe(Transportador, 'xMun');
    ATransporte.Transportador.UF := TextoDFe(Transportador, 'UF');
  end;

  Veiculo := ElementoDFe(Grupo, 'veicTransp');
  ATransporte.CodigoANTT := TextoDFe(Veiculo, 'RNTC');
  ATransporte.Placa := TextoDFe(Veiculo, 'placa');
  ATransporte.UFDaPlaca := TextoDFe(Veiculo, 'UF');

  Volumes := ElementosDFe(Grupo, 'vol');
  SetLength(ATransporte.Volumes, Length(Volumes));
  for I := 0 to High(Volumes) do
  begin
    ATransporte.Volumes[I].Quantidade := NumeroDFe(Volumes[I], 'qVol');
    ATransporte.Volumes[I].Especie := TextoDFe(Volumes[I], 'esp');
    ATransporte.Volumes[I].Marca := TextoDFe(Volumes[I], 'marca');
    ATransporte.Volumes[I].Numeracao := TextoDFe(Volumes[I], 'nVol');
    ATransporte.Volumes[I].PesoBruto := NumeroDFe(Volumes[I], 'pesoB');
    ATransporte.Volumes[I].PesoLiquido := NumeroDFe(Volumes[I], 'pesoL');
  end;
end;

procedure LerCobranca(const AInformacoes: IXMLNode; var ACobranca: TCobrancaNFe);
var
  Grupo, Fatura: IXMLNode;
  Duplicatas: TArray<IXMLNode>;
  I: Integer;
begin
  Grupo := ElementoDFe(AInformacoes, 'cobr');
  Fatura := ElementoDFe(Grupo, 'fat');
  ACobranca.TemFatura := Fatura <> nil;
  ACobranca.NumeroDaFatura := TextoDFe(Fatura, 'nFat');
  ACobranca.ValorOriginal := NumeroDFe(Fatura, 'vOrig');
  ACobranca.Desconto := NumeroDFe(Fatura, 'vDesc');
  ACobranca.ValorLiquido := NumeroDFe(Fatura, 'vLiq');

  Duplicatas := ElementosDFe(Grupo, 'dup');
  SetLength(ACobranca.Duplicatas, Length(Duplicatas));
  for I := 0 to High(Duplicatas) do
  begin
    ACobranca.Duplicatas[I].Numero := TextoDFe(Duplicatas[I], 'nDup');
    ACobranca.Duplicatas[I].Vencimento := TextoDFe(Duplicatas[I], 'dVenc');
    ACobranca.Duplicatas[I].Valor := NumeroDFe(Duplicatas[I], 'vDup');
  end;
end;

procedure LerPagamentos(const AInformacoes: IXMLNode; var ANota: TNFe);
var
  Grupo: IXMLNode;
  Detalhes: TArray<IXMLNode>;
  I: Integer;
begin
  Grupo := ElementoDFe(AInformacoes, 'pag');
  Detalhes := ElementosDFe(Grupo, 'detPag');
  SetLength(ANota.Pagamentos, Length(Detalhes));
  for I := 0 to High(Detalhes) do
  begin
    ANota.Pagamentos[I].Codigo := TextoDFe(Detalhes[I], 'tPag');
    ANota.Pagamentos[I].Descricao := TextoDFe(Detalhes[I], 'xPag');
    ANota.Pagamentos[I].Valor := NumeroDFe(Detalhes[I], 'vPag');
  end;
  ANota.Troco := NumeroDFe(Grupo, 'vTroco');
end;

function LerNFe(const AXML: string): TNFe;
var
  Documento: IXMLDocument;
  Raiz, NFe, ProtocoloNo, Informacoes, Identificacao, Emitente, Destinatario: IXMLNode;
  Modelo, Ambiente, Data: string;
  Protocolo: TProtocoloDFe;
begin
  Documento := CarregarXMLDFe(AXML);
  Raiz := Documento.DocumentElement;
  ProtocoloNo := nil;
  if NomeDFe(Raiz) = 'nfeProc' then
  begin
    NFe := ElementoDFe(Raiz, 'NFe');
    ProtocoloNo := ElementoDFe(Raiz, 'protNFe');
  end
  else if NomeDFe(Raiz) = 'NFe' then
    NFe := Raiz
  else
    NFe := nil;
  Informacoes := ElementoDFe(NFe, 'infNFe');
  if Informacoes = nil then
    raise ERemalina.Create('O XML não é de uma NF-e (esperado "nfeProc" ou "NFe").');
  if not (Informacoes.HasAttribute('versao') and (Informacoes.Attributes['versao'] = '4.00')) then
    raise ERemalina.Create('Só o leiaute 4.00 da NF-e é atendido.');

  Result := Default(TNFe);
  Identificacao := ElementoDFe(Informacoes, 'ide');
  Modelo := CampoDFe(Identificacao, 'mod');
  if Modelo <> '55' then
    raise ERemalina.CreateFmt('O documento é do modelo %s, e não uma NF-e (55).', [Modelo]);
  Result.Chave := ChaveDeAcessoDFe(Informacoes);
  Result.Numero := CampoDFe(Identificacao, 'nNF');
  Result.Serie := CampoDFe(Identificacao, 'serie');
  Result.NaturezaDaOperacao := TextoDFe(Identificacao, 'natOp');
  Result.TipoDeOperacao := CampoDFe(Identificacao, 'tpNF');
  if (Result.TipoDeOperacao <> '0') and (Result.TipoDeOperacao <> '1') then
    raise ERemalina.CreateFmt('Tipo de operação (tpNF) desconhecido: %s.',
      [Result.TipoDeOperacao]);
  Result.FormatoDoDANFE := TextoDFe(Identificacao, 'tpImp');
  Ambiente := CampoDFe(Identificacao, 'tpAmb');
  if (Ambiente <> '1') and (Ambiente <> '2') then
    raise ERemalina.CreateFmt('Ambiente (tpAmb) desconhecido: %s.', [Ambiente]);
  Result.Homologacao := Ambiente = '2';
  Result.TipoDeEmissao := LerEmissao(CampoDFe(Identificacao, 'tpEmis'));
  Result.Emissao := LerDataHoraDFe(CampoDFe(Identificacao, 'dhEmi'));
  Data := TextoDFe(Identificacao, 'dhSaiEnt');
  Result.TemSaida := Data <> '';
  if Result.TemSaida then
    Result.Saida := LerDataHoraDFe(Data);
  Data := TextoDFe(Identificacao, 'dhCont');
  Result.TemEntradaEmContingencia := Data <> '';
  if Result.TemEntradaEmContingencia then
    Result.EntradaEmContingencia := LerDataHoraDFe(Data);
  Result.JustificativaDaContingencia := TextoDFe(Identificacao, 'xJust');

  Emitente := ElementoDFe(Informacoes, 'emit');
  LerIdentificacao(Emitente, Result.Emitente);
  if not (Result.Emitente.Tipo in [tiCNPJ, tiCPF]) or (Result.Emitente.Identificacao = '') then
    raise ERemalina.Create('O XML não tem o CNPJ ou o CPF do emitente.');
  Result.Emitente.Nome := CampoDFe(Emitente, 'xNome');
  if ElementoDFe(Emitente, 'enderEmit') = nil then
    raise ERemalina.Create('O XML não tem o endereço do emitente (enderEmit).');
  LerEndereco(ElementoDFe(Emitente, 'enderEmit'), Result.Emitente);
  Result.Emitente.InscricaoEstadual := TextoDFe(Emitente, 'IE');
  Result.InscricaoEstadualDoST := TextoDFe(Emitente, 'IEST');
  Result.InscricaoMunicipal := TextoDFe(Emitente, 'IM');
  Result.RegimeTributario := TextoDFe(Emitente, 'CRT');

  Destinatario := ElementoDFe(Informacoes, 'dest');
  Result.TemDestinatario := Destinatario <> nil;
  if Result.TemDestinatario then
  begin
    LerIdentificacao(Destinatario, Result.Destinatario);
    Result.Destinatario.Nome := TextoDFe(Destinatario, 'xNome');
    LerEndereco(ElementoDFe(Destinatario, 'enderDest'), Result.Destinatario);
    Result.Destinatario.InscricaoEstadual := TextoDFe(Destinatario, 'IE');
  end;
  Result.TemLocalDeRetirada := ElementoDFe(Informacoes, 'retirada') <> nil;
  Result.TemLocalDeEntrega := ElementoDFe(Informacoes, 'entrega') <> nil;

  LerItens(Informacoes, Result);
  LerTotais(Informacoes, Result.Totais);
  LerTransporte(Informacoes, Result.Transporte);
  LerCobranca(Informacoes, Result.Cobranca);
  LerPagamentos(Informacoes, Result);
  Result.InformacoesDoFisco := TextoDFe(Informacoes, 'infAdic/infAdFisco');
  Result.InformacoesComplementares := TextoDFe(Informacoes, 'infAdic/infCpl');
  Result.QRCode := TextoDFe(NFe, 'infNFeSupl/qrCode');
  Result.UrlDeConsulta := TextoDFe(NFe, 'infNFeSupl/urlChave');

  if ProtocoloNo <> nil then
  begin
    Protocolo := LerProtocoloDFe(ProtocoloNo, Result.Chave, Result.Homologacao, 'NF-e');
    Result.Autorizada := True;
    Result.Protocolo := Protocolo.Numero;
    Result.Autorizacao := Protocolo.Autorizacao;
    Result.MensagensDaSefaz := Protocolo.MensagensDaSefaz;
  end
  else if not (Result.TipoDeEmissao in
    [emContingenciaFS, emContingenciaEPEC, emContingenciaFSDA]) then
    raise ERemalina.Create('O XML não tem o protocolo de autorização (protNFe). Sem ele, só a ' +
      'NF-e em contingência com formulário de segurança ou EPEC pode ser impressa.');
end;

function LerNFe(const ADados: TBytes): TNFe;
begin
  Result := LerNFe(DecodificarXMLDFe(ADados));
end;

function LerNFeDeArquivo(const AArquivo: string): TNFe;
begin
  if not FileExists(AArquivo) then
    raise ERemalina.CreateFmt('XML não encontrado: "%s".', [AArquivo]);
  Result := LerNFe(TFile.ReadAllBytes(AArquivo));
end;

end.
